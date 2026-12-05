#!/usr/bin/env tclsh
# scripts/gcl-doc.tcl - Unified Tcl/C Documentation Generator for Gtk4Tcl
# Copyright 2026 William Giddings & Antigravity

package require Tcl 8.6-

namespace eval ::gcl_doc {
    variable author "William Giddings"
    variable version "1.0.0"
    variable date [clock format [clock seconds] -format "%Y-%m-%d"]
    
    # Global AST database
    variable db [dict create]

    # Initialize FFI mapping structure
    dict set db ffi_mappings [dict create]
    dict set db functions [dict create]
    dict set db modules [dict create]
}

# @desc    Parses a Tcl source file and extracts procedure signatures, comments, and bodies.
# @param   fn: Path to the Tcl source file.
proc ::gcl_doc::parse_tcl_file {fn} {
    set fp [open $fn r]
    set content [read $fp]
    close $fp

    set lines [split $content "\n"]
    set module [file rootname [file tail $fn]]
    
    dict set ::gcl_doc::db modules $module type "Tcl"
    dict set ::gcl_doc::db modules $module description ""

    set current_desc ""
    set current_params [dict create]
    set current_return ""
    set current_tags [dict create]
    set in_doc_comment 0
    
    set in_proc 0
    set proc_name ""
    set proc_args ""
    set proc_body_lines {}
    set brace_depth 0

    foreach line $lines {
        set trimmed [string trim $line]
        
        # Check if we are inside a procedure body
        if {$in_proc} {
            lappend proc_body_lines $line
            # Count braces for indentation and closure
            set open_braces [regsub -all {\x7b} $trimmed "" tmp]
            set close_braces [regsub -all {\x7d} $trimmed "" tmp]
            incr brace_depth [expr {$open_braces - $close_braces}]
            if {$brace_depth <= 0} {
                dict set ::gcl_doc::db functions $proc_name body [join $proc_body_lines "\n"]
                set in_proc 0
                set proc_name ""
                set proc_args ""
                set proc_body_lines {}
            }
            continue
        }

        # Match custom comments and tags
        if {[regexp {^\s*#\s*@param\s+(\S+)\s+(.*)} $trimmed -> pName pDesc]} {
            dict set current_params $pName [string trim $pDesc]
            set in_doc_comment 1
            continue
        } elseif {[regexp {^\s*#\s*@return\s+(.*)} $trimmed -> rDesc]} {
            set current_return [string trim $rDesc]
            set in_doc_comment 1
            continue
        } elseif {[regexp {^\s*#\s*@(\w+)\s+(.*)} $trimmed -> tag detail]} {
            dict set current_tags $tag [string trim $detail]
            set in_doc_comment 1
            continue
        } elseif {[regexp {^\s*#\s*(.*)} $trimmed -> comment_text]} {
            set clean_comment [string trim $comment_text]
            if {$in_doc_comment} {
                if {$current_desc eq ""} {
                    set current_desc $clean_comment
                } else {
                    append current_desc " " $clean_comment
                }
                continue
            }
        }

        # Match Tcl procedures (using hex codes to prevent unbalanced brace parsing)
        if {[regexp {^\s*proc\s+([^\s\x7b]+)\s+\x7b?([^\x7d]*)\x7d?} $trimmed -> name args]} {
            set proc_name $name
            set proc_args $args
            
            dict set ::gcl_doc::db functions $proc_name name $proc_name
            dict set ::gcl_doc::db functions $proc_name module $module
            dict set ::gcl_doc::db functions $proc_name args $proc_args
            
            if {$current_desc eq ""} {
                set current_desc "No description provided."
            }
            dict set ::gcl_doc::db functions $proc_name desc $current_desc
            dict set ::gcl_doc::db functions $proc_name params $current_params
            dict set ::gcl_doc::db functions $proc_name return $current_return
            dict set ::gcl_doc::db functions $proc_name tags $current_tags
            
            set current_desc ""
            set current_params [dict create]
            set current_return ""
            set current_tags [dict create]
            set in_doc_comment 0
            
            set in_proc 1
            set brace_depth 0
            lappend proc_body_lines $line
            set open_braces [regsub -all {\x7b} $trimmed "" tmp]
            set close_braces [regsub -all {\x7d} $trimmed "" tmp]
            incr brace_depth [expr {$open_braces - $close_braces}]
            if {$brace_depth <= 0} {
                dict set ::gcl_doc::db functions $proc_name body $line
                set in_proc 0
                set proc_name ""
                set proc_args ""
                set proc_body_lines {}
            }
            continue
        }
        
        # Reset comment buffers on non-comment code lines
        if {$trimmed ne "" && [string index $trimmed 0] ne "#"} {
            set current_desc ""
            set current_params [dict create]
            set current_return ""
            set current_tags [dict create]
            set in_doc_comment 0
        }
    }
}

# @desc    Parses a C source file to extract ObjCmd signatures and Tcl FFI command registrations.
# @param   fn: Path to the C source file.
proc ::gcl_doc::parse_c_file {fn} {
    set fp [open $fn r]
    set content [read $fp]
    close $fp

    set lines [split $content "\n"]
    set module [file rootname [file tail $fn]]
    
    dict set ::gcl_doc::db modules $module type "C"
    dict set ::gcl_doc::db modules $module description "Core FFI implementation layer in C."

    set in_func 0
    set func_name ""
    set func_body_lines {}
    set brace_depth 0

    foreach line $lines {
        set trimmed [string trim $line]
        
        # Check if inside C function body
        if {$in_func} {
            lappend func_body_lines $line
            set open_braces [regsub -all {\x7b} $trimmed "" tmp]
            set close_braces [regsub -all {\x7d} $trimmed "" tmp]
            incr brace_depth [expr {$open_braces - $close_braces}]
            if {$brace_depth <= 0} {
                dict set ::gcl_doc::db functions $func_name body [join $func_body_lines "\n"]
                set in_func 0
                set func_name ""
                set func_body_lines {}
            }
            continue
        }

        # Match Tcl command registration mapping
        if {[regexp {Tcl_CreateObjCommand\s*\(\s*[^,]+,\s*"([^"]+)"\s*,\s*([a-zA-Z_]\w*)} $trimmed -> tclCmd cFunc]} {
            dict set ::gcl_doc::db ffi_mappings $tclCmd $cFunc
            dict set ::gcl_doc::db functions $cFunc mapped_to $tclCmd
            continue
        }

        # Match C procedure/ObjCmd definitions
        if {[regexp {^\s*(static\s+|inline\s+)?([a-zA-Z_]\w*(?:\s*\*+)?)\s+([a-zA-Z_]\w*)\s*\(([^)]*)\)} $trimmed -> modifiers returnType funcName argsList]} {
            if {[string first ";" $trimmed] != -1} continue ;# Skip forward declarations
            
            set func_name $funcName
            dict set ::gcl_doc::db functions $func_name name $func_name
            dict set ::gcl_doc::db functions $func_name module $module
            dict set ::gcl_doc::db functions $func_name return_type $returnType
            dict set ::gcl_doc::db functions $func_name args $argsList
            dict set ::gcl_doc::db functions $func_name desc "Backing C implementation function for Gtk4Tcl FFI."
            dict set ::gcl_doc::db functions $func_name params [dict create]
            dict set ::gcl_doc::db functions $func_name return "int standard Tcl return code."
            dict set ::gcl_doc::db functions $func_name tags [dict create]

            set in_func 1
            set brace_depth 0
            lappend func_body_lines $line
            set open_braces [regsub -all {\x7b} $trimmed "" tmp]
            set close_braces [regsub -all {\x7d} $trimmed "" tmp]
            incr brace_depth [expr {$open_braces - $close_braces}]
            if {$brace_depth <= 0 && [string first "\x7b" $trimmed] != -1} {
                dict set ::gcl_doc::db functions $func_name body $line
                set in_func 0
                set func_name ""
                set func_body_lines {}
            }
            continue
        }
    }
}

# @desc    Resolves both outgoing and incoming call linkages across all indexed modules.
proc ::gcl_doc::resolve_call_graph {} {
    set all_funcs [dict keys [dict get $::gcl_doc::db functions]]
    
    foreach f $all_funcs {
        if {![dict exists $::gcl_doc::db functions $f body]} continue
        set body [dict get $::gcl_doc::db functions $f body]
        
        # Strip code comments
        set clean_body ""
        foreach line [split $body "\n"] {
            set tl [string trim $line]
            if {[string index $tl 0] eq "#"} continue
            if {[string range $tl 0 1] eq "//"} continue
            append clean_body "$line\n"
        }
        regsub -all {/\*.*?\*/} $clean_body "" clean_body
        
        set calls {}
        foreach g $all_funcs {
            if {$f eq $g} continue
            
            # Escape namespace separator for regex
            set pattern [string map {:: {::}} $g]
            set pattern "\\y${pattern}\\y"
            
            if {[regexp $pattern $clean_body]} {
                lappend calls $g
            }
        }
        dict set ::gcl_doc::db functions $f calls $calls
    }

    # Compute Called By targets
    foreach f $all_funcs {
        dict set ::gcl_doc::db functions $f called_by {}
    }
    foreach f $all_funcs {
        if {![dict exists $::gcl_doc::db functions $f calls]} continue
        foreach callee [dict get $::gcl_doc::db functions $f calls] {
            set cb [dict get $::gcl_doc::db functions $callee called_by]
            if {[lsearch -exact $cb $f] == -1} {
                lappend cb $f
                dict set ::gcl_doc::db functions $callee called_by $cb
            }
        }
    }
}

# @desc    Compiles the HTML page template wrapper.
proc ::gcl_doc::get_html_header {title} {
    return "<!DOCTYPE html>
<html lang='en'>
<head>
    <meta charset='UTF-8'>
    <meta name='viewport' content='width=device-width, initial-scale=1.0'>
    <title>Gtk4Tcl API Reference: $title</title>
    <script src='https://cdn.tailwindcss.com'></script>
    <script type='module'>
        import mermaid from 'https://cdn.jsdelivr.net/npm/mermaid@10/dist/mermaid.esm.min.mjs';
        mermaid.initialize({ startOnLoad: true, theme: 'dark' });
    </script>
    <style>
        .token-comment { color: #6a9955; font-style: italic; }
        .token-proc { color: #dcdcaa; font-weight: bold; }
        .token-keyword { color: #c586c0; }
        .token-string { color: #ce9178; }
        pre { background: #1e1e1e; color: #d4d4d4; padding: 1.25rem; border-radius: 8px; overflow-x: auto; font-family: monospace; font-size: 0.875rem; }
    </style>
</head>
<body class='bg-slate-950 text-slate-100 min-h-screen font-sans'>
    <div class='flex flex-col md:flex-row min-h-screen'>"
}

# @desc    Generates the sidebar HTML navigation panel.
proc ::gcl_doc::get_sidebar {current_module} {
    set out "
        <!-- Sidebar Navigation -->
        <nav class='w-full md:w-72 bg-slate-900 border-r border-slate-800 p-6 flex flex-col'>
            <div class='mb-6 pb-4 border-b border-slate-800'>
                <a href='index.html' class='text-cyan-400 hover:text-cyan-300 font-medium flex items-center gap-2'>
                    <span>&larr;</span> Back to Portal Index
                </a>
            </div>
            <h2 class='text-lg font-bold text-white mb-2'>Modules</h2>
            <ul class='space-y-1 mb-8 overflow-y-auto max-h-60'>"
            
    foreach m [lsort [dict keys [dict get $::gcl_doc::db modules]]] {
        set active [expr {$m eq $current_module ? "bg-cyan-900/40 text-cyan-400 font-semibold" : "text-slate-400 hover:text-slate-200"}]
        append out "<li><a href='${m}.html' class='block px-3 py-1.5 rounded-lg text-sm transition $active'>$m</a></li>"
    }
    
    append out "</ul>
            <h2 class='text-lg font-bold text-white mb-2'>Procedures</h2>
            <ul class='space-y-1 overflow-y-auto flex-1 text-sm'>"
            
    set mod_funcs {}
    foreach f [dict keys [dict get $::gcl_doc::db functions]] {
        if {![dict exists $::gcl_doc::db functions $f module]} continue
        if {[dict get $::gcl_doc::db functions $f module] eq $current_module} {
            lappend mod_funcs $f
        }
    }
    
    foreach f [lsort $mod_funcs] {
        # Check if mapped to a public Tcl command
        set displayName $f
        if {[dict exists $::gcl_doc::db functions $f mapped_to]} {
            set displayName [dict get $::gcl_doc::db functions $f mapped_to]
        }
        append out "<li><a href='#$f' class='block text-slate-400 hover:text-cyan-400 px-3 py-1.5 rounded-lg transition truncate'>$displayName</a></li>"
    }
    
    append out "</ul></nav>"
    return $out
}

# @desc    Generates clean HTML page representations for a module.
proc ::gcl_doc::generate_module_page {moduleName outDir} {
    set html_fn [file join $outDir "${moduleName}.html"]
    set fout [open $html_fn w]
    
    puts $fout [get_html_header $moduleName]
    puts $fout [get_sidebar $moduleName]
    
    # Compile Main Body Content
    set body "<main class='flex-1 p-8 md:p-12 overflow-y-auto max-w-5xl'>"
    append body "<header class='mb-12'>"
    append body "  <div class='flex items-center gap-4 mb-2'>"
    set type [dict get $::gcl_doc::db modules $moduleName type]
    set badge_color [expr {$type eq "Tcl" ? "bg-cyan-500/10 text-cyan-400 border-cyan-500/20" : "bg-indigo-500/10 text-indigo-400 border-indigo-500/20"}]
    append body "    <span class='px-2.5 py-0.5 text-xs font-semibold rounded-full border $badge_color'>$type Source</span>"
    append body "  </div>"
    append body "  <h1 class='text-4xl font-extrabold text-white tracking-tight'>$moduleName</h1>"
    append body "</header>"
    
    set mod_funcs {}
    foreach f [dict keys [dict get $::gcl_doc::db functions]] {
        if {![dict exists $::gcl_doc::db functions $f module]} continue
        if {[dict get $::gcl_doc::db functions $f module] eq $moduleName} {
            lappend mod_funcs $f
        }
    }
    
    foreach f [lsort $mod_funcs] {
        set info [dict get $::gcl_doc::db functions $f]
        set displayName $f
        set mapped_tag ""
        if {[dict exists $info mapped_to]} {
            set mapped_tag " (FFI: [dict get $info mapped_to])"
            set displayName [dict get $info mapped_to]
        }
        
        append body "<section id='$f' class='bg-slate-900/50 border border-slate-800 rounded-2xl p-6 md:p-8 mb-12 scroll-mt-6 hover:border-slate-700 transition'>"
        append body "  <h2 class='text-2xl font-bold text-white mb-2 flex items-center gap-3 border-b border-slate-800 pb-3'>$displayName <span class='text-xs text-slate-500 font-mono'>$mapped_tag</span></h2>"
        
        # Description
        append body "  <p class='text-slate-300 leading-relaxed mb-6'>[dict get $info desc]</p>"
        
        # Signature/Usage
        append body "  <div class='mb-6'>"
        append body "    <h4 class='text-sm font-semibold text-slate-400 uppercase tracking-wider mb-2'>Syntax</h4>"
        append body "    <pre><code class='text-cyan-400 font-mono'>$displayName [dict get $info args]</code></pre>"
        append body "  </div>"
        
        # Parameters Table
        set params [dict get $info params]
        if {[dict size $params] > 0} {
            append body "  <div class='mb-6'>"
            append body "    <h4 class='text-sm font-semibold text-slate-400 uppercase tracking-wider mb-2'>Parameters</h4>"
            append body "    <table class='w-full border-collapse text-sm text-left text-slate-300'>"
            append body "      <thead>"
            append body "        <tr class='border-b border-slate-800 text-slate-400'>"
            append body "          <th class='py-2 font-semibold w-1/4'>Parameter</th>"
            append body "          <th class='py-2 font-semibold'>Description</th>"
            append body "        </tr>"
            append body "      </thead>"
            append body "      <tbody>"
            dict for {pName pDesc} $params {
                append body "        <tr class='border-b border-slate-800/40'>"
                append body "          <td class='py-2.5 font-mono text-cyan-400 font-semibold'>$pName</td>"
                append body "          <td class='py-2.5 text-slate-400'>$pDesc</td>"
                append body "        </tr>"
            }
            append body "      </tbody>"
            append body "    </table>"
            append body "  </div>"
        }
        
        # Return Value
        if {[dict get $info return] ne ""} {
            append body "  <div class='mb-6'>"
            append body "    <h4 class='text-sm font-semibold text-slate-400 uppercase tracking-wider mb-2'>Returns</h4>"
            append body "    <p class='text-slate-300 text-sm font-mono'>[dict get $info return]</p>"
            append body "  </div>"
        }
        
        # Mermaid Call Graph
        set calls {}
        if {[dict exists $info calls]} {
            set calls [dict get $info calls]
        }
        set called_by {}
        if {[dict exists $info called_by]} {
            set called_by [dict get $info called_by]
        }
        if {[llength $calls] > 0 || [llength $called_by] > 0} {
            append body "  <div class='mb-6'>"
            append body "    <h4 class='text-sm font-semibold text-slate-400 uppercase tracking-wider mb-2'>Call Relationships</h4>"
            append body "    <pre class='mermaid bg-slate-950/60 p-4 border border-slate-800/60 rounded-lg'>"
            append body "graph TD\n"
            
            set cleanF [string map {:: _ : _} $f]
            append body "    $cleanF\[$displayName\]\n"
            
            foreach c $calls {
                set cleanC [string map {:: _ : _} $c]
                set targetName $c
                if {[dict exists $::gcl_doc::db functions $c mapped_to]} {
                    set targetName [dict get $::gcl_doc::db functions $c mapped_to]
                }
                append body "    $cleanF --> $cleanC\[$targetName\]\n"
            }
            foreach cb $called_by {
                set cleanCB [string map {:: _ : _} $cb]
                set srcName $cb
                if {[dict exists $::gcl_doc::db functions $cb mapped_to]} {
                    set srcName [dict get $::gcl_doc::db functions $cb mapped_to]
                }
                append body "    $cleanCB\[$srcName\] --> $cleanF\n"
            }
            append body "    </pre>"
            append body "  </div>"
        }
        
        # Implementation Details Code block
        if {[dict exists $info body]} {
            append body "  <div>"
            append body "    <details class='group border border-slate-800 rounded-lg overflow-hidden bg-slate-950/40'>"
            append body "      <summary class='flex items-center justify-between px-4 py-3 bg-slate-900/60 text-sm font-medium text-slate-400 cursor-pointer select-none group-open:bg-slate-900 hover:text-white transition'>"
            append body "        <span>Source Code Implementation</span>"
            append body "        <span class='transition group-open:rotate-180'>&darr;</span>"
            append body "      </summary>"
            append body "      <div class='p-4 border-t border-slate-800 bg-slate-950'>"
            append body "        <pre><code>"
            
            # Escape HTML characters inside code blocks
            set clean_body [dict get $info body]
            set safe_body [string map {"<" "&lt;" ">" "&gt;"} $clean_body]
            
            # Basic syntactic highlights
            set highlighted [string map {
                "proc " "<span class='token-keyword'>proc </span>"
                "return " "<span class='token-keyword'>return </span>"
                "if " "<span class='token-keyword'>if </span>"
                "foreach " "<span class='token-keyword'>foreach </span>"
                "while " "<span class='token-keyword'>while </span>"
                "set " "<span class='token-keyword'>set </span>"
            } $safe_body]
            
            append body $highlighted
            append body "        </code></pre>"
            append body "      </div>"
            append body "    </details>"
            append body "  </div>"
        }
        
        append body "</section>"
    }
    
    append body "</main>"
    puts $fout $body
    puts $fout "</div></body></html>"
    close $fout
}

# @desc    Generates the master portal index dashboard file containing full module index cards and real-time live search.
proc ::gcl_doc::generate_portal_index {outDir} {
    set portal_fn [file join $outDir "index.html"]
    set fout [open $portal_fn w]
    
    puts $fout "<!DOCTYPE html>
<html lang='en'>
<head>
    <meta charset='UTF-8'>
    <title>Gtk4Tcl Master Portal</title>
    <script src='https://cdn.tailwindcss.com'></script>
    <script>
        function filterModules() {
            const query = document.getElementById('search').value.toLowerCase();
            document.querySelectorAll('.module-card').forEach(card => {
                const name = card.dataset.name.toLowerCase();
                const desc = card.dataset.desc.toLowerCase();
                card.style.display = (name.includes(query) || desc.includes(query)) ? 'block' : 'none';
            });
        }
    </script>
</head>
<body class='bg-slate-950 text-slate-100 min-h-screen p-8 md:p-16 font-sans'>
    <div class='max-w-5xl mx-auto'>
        <header class='mb-12 text-center'>
            <h1 class='text-4xl font-extrabold text-white tracking-tight mb-2'>Gtk4Tcl API Reference Portal</h1>
            <p class='text-slate-400 max-w-xl mx-auto mb-6 text-sm md:text-base'>Unified developer reference interface mapping native Ground Control (GCL) widgets and lower-level GTK FFI C libraries.</p>
            <input type='text' id='search' onkeyup='filterModules()' placeholder='Search modules (e.g. List, Theme, FFI)...' 
                class='w-full max-w-md bg-slate-900 border border-slate-800 rounded-full py-3 px-6 text-slate-100 placeholder-slate-500 focus:outline-none focus:border-cyan-500 transition'>
        </header>
        
        <div class='grid md:grid-cols-2 gap-6'>"
        
    foreach m [lsort [dict keys [dict get $::gcl_doc::db modules]]] {
        set type [dict get $::gcl_doc::db modules $m type]
        set badge_color [expr {$type eq "Tcl" ? "bg-cyan-500/10 text-cyan-400 border-cyan-500/20" : "bg-indigo-500/10 text-indigo-400 border-indigo-500/20"}]
        set desc [dict get $::gcl_doc::db modules $m description]
        if {$desc eq ""} {
            set desc "Interactive APIs and bindings exported from $m."
        }
        
        puts $fout "
        <a href='${m}.html' data-name='$m' data-desc='$desc' class='module-card block p-6 bg-slate-900/60 border border-slate-800 rounded-2xl hover:border-cyan-500 transition shadow-xl hover:shadow-cyan-950/20 hover:scale-\[1.01\] transform duration-200'>
            <div class='flex justify-between items-start mb-3'>
                <h3 class='text-xl font-bold text-white'>$m</h3>
                <span class='px-2.5 py-0.5 text-xs font-semibold rounded-full border $badge_color'>$type</span>
            </div>
            <p class='text-slate-400 text-sm leading-relaxed'>$desc</p>
        </a>"
    }
    
    puts $fout "</div></div></body></html>"
    close $fout
    puts "Portal Dashboard created: [file join $outDir index.html]"
}

# --- CLI INTERFACE ---

proc ::gcl_doc::show_usage {} {
    puts "Gtk4Tcl Documentation Builder (gcl-doc.tcl) v$::gcl_doc::version"
    puts "Usage: tclsh scripts/gcl-doc.tcl -all \[-path <dir>\] \[-recursive <yes/no>\] \[-output <dir>\]"
    puts "       tclsh scripts/gcl-doc.tcl -doc <filename> \[-output <dir>\]"
}

if {$argc == 0} {
    ::gcl_doc::show_usage
    exit 1
}

set cmd [lindex $argv 0]
switch -exact -- $cmd {
    "-doc" {
        set f [lindex $argv 1]
        set out_dir "./docs"
        if {$argc > 2} {
            for {set i 2} {$i < $argc} {incr i} {
                if {[lindex $argv $i] eq "-output"} {
                    set out_dir [lindex $argv [incr i]]
                }
            }
        }
        file mkdir $out_dir
        if {[file extension $f] eq ".tcl"} {
            ::gcl_doc::parse_tcl_file $f
        } elseif {[file extension $f] eq ".c"} {
            ::gcl_doc::parse_c_file $f
        }
        ::gcl_doc::resolve_call_graph
        set mod [file rootname [file tail $f]]
        ::gcl_doc::generate_module_page $mod $out_dir
        puts "Done: Documented $f to [file join $out_dir ${mod}.html]"
    }
    "-all" {
        set path "."
        set rec 1
        set out_dir "./docs"
        
        for {set i 1} {$i < $argc} {incr i} {
            set opt [lindex $argv $i]
            switch -exact -- $opt {
                "-path" { set path [lindex $argv [incr i]] }
                "-recursive" { 
                    set v [lindex $argv [incr i]]
                    if {$v eq "no" || $v eq "0"} { set rec 0 }
                }
                "-output" { set out_dir [lindex $argv [incr i]] }
            }
        }
        
        file mkdir $out_dir
        
        # Scan src directory
        set src_dir [file join $path "src"]
        if {!$rec} {
            set tcl_files [glob -nocomplain -directory $src_dir "*.tcl"]
            set c_files [glob -nocomplain -directory $src_dir "*.c"]
        } else {
            # Recursive helper
            proc doc_find_files {dir pattern} {
                set files {}
                foreach f [glob -nocomplain -directory $dir $pattern] {
                    if {[file isfile $f]} { lappend files $f }
                }
                foreach d [glob -nocomplain -directory $dir -types d *] {
                    set tail [file tail $d]
                    if {$tail eq "." || $tail eq ".."} continue
                    set files [concat $files [doc_find_files $d $pattern]]
                }
                return $files
            }
            set tcl_files [doc_find_files $src_dir "*.tcl"]
            set c_files [doc_find_files $src_dir "*.c"]
        }

        foreach f $tcl_files {
            set tail [file tail $f]
            if {[string match "*_stripped.tcl" $tail] || [string match "*~bak.tcl" $tail] || $tail eq "pkgIndex.tcl"} continue
            puts "Parsing Tcl: $tail"
            ::gcl_doc::parse_tcl_file $f
        }
        
        foreach f $c_files {
            set tail [file tail $f]
            puts "Parsing C: $tail"
            ::gcl_doc::parse_c_file $f
        }
        
        puts "Resolving call relationships..."
        ::gcl_doc::resolve_call_graph
        
        puts "Generating HTML files..."
        foreach mod [dict keys [dict get $::gcl_doc::db modules]] {
            ::gcl_doc::generate_module_page $mod $out_dir
        }
        ::gcl_doc::generate_portal_index $out_dir
        puts "Completed successfully!"
    }
    default {
        ::gcl_doc::show_usage
        exit 1
    }
}
