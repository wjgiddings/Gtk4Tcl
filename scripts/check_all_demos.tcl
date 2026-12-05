#!/usr/bin/tclsh
# scripts/check_all_demos.tcl - Recursively check syntax/compatibility of all demos under Tcl 9

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

puts "============================================================"
puts " Gtk4Tcl Demo Compatibility Checker (Tcl 9)"
puts "============================================================"

# Recursive file glob
proc find_tcl_files {dir} {
    set files {}
    foreach item [glob -nocomplain -directory $dir *] {
        if {[file isdirectory $item]} {
            # Skip asset or build directories
            if {[file tail $item] in {assets build devdocs docs deb_build}} continue
            lappend files {*}[find_tcl_files $item]
        } elseif {[file extension $item] eq ".tcl"} {
            lappend files $item
        }
    }
    return $files
}

set demo_dir [file normalize [file join [file dirname [info script]] .. demos]]
set tcl_files [find_tcl_files $demo_dir]

puts "Found [llength $tcl_files] demo scripts to check."
puts "------------------------------------------------------------"

set passed 0
set failed 0

foreach f $tcl_files {
    set rel_path [file join "demos" [file tail [file dirname $f]] [file tail $f]]
    
    # Create interpreter to load the script and check syntax
    set si [interp create]
    
    # Pass auto_path and set info script
    $si eval [list set auto_path $::auto_path]
    $si eval [list info script $f]
    
    # Load Gtk4Tcl in the child interpreter
    if {[catch {$si eval { package require Gtk4Tcl }} err]} {
        puts "\[FAIL\] $rel_path: Failed to load Gtk4Tcl: $err"
        incr failed
        interp delete $si
        continue
    }
    
    # Stub out mainLoop and exit to prevent event blocking and process termination
    $si eval {
        proc gcl::mainLoop {args} {}
        proc exit {{code 0}} { error "exit_$code" }
    }
    
    # Read the file content and evaluate it
    set fp [open $f r]
    set content [read $fp]
    close $fp
    
    if {[catch {$si eval $content} err]} {
        if {$err eq "exit_0"} {
            puts "\[OK\]   $rel_path"
            incr passed
        } else {
            puts "\[FAIL\] $rel_path: $err"
            incr failed
        }
    } else {
        puts "\[OK\]   $rel_path"
        incr passed
    }
    interp delete $si
}

puts "------------------------------------------------------------"
puts "Summary: $passed passed, $failed failed."
if {$failed > 0} {
    exit 1
} else {
    exit 0
}
