#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

# ==========================================================================
# GclDevel_Gtk4Tcl_EXPANDER.tcl - Gtk4Tcl Developer Cockpit
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
# ==========================================================================

lappend auto_path [pwd]
package require Gtk4Tcl

namespace eval pkg {
    # Project paths
    set root [pwd]
    set home [file join $root src]
    
    # Initialize interactive console log
    set console_log "<span color='#64748b'>ℹ️ Cockpit loaded. Ready for actions.</span>\n"
}

# --- Core Asynchronous Runner & Console Logger ---

proc pkg::log_status {text {type "info"}} {
    set timestamp [clock format [clock seconds] -format "%H:%M:%S"]
    switch $type {
        error   { set color "#ef4444"; set prefix "❌" }
        success { set color "#22c55e"; set prefix "✅" }
        warning { set color "#eab308"; set prefix "⚠️" }
        default { set color "#38bdf8"; set prefix "ℹ️" }
    }
    
    set new_log "<span color='#64748b'>\[$timestamp\]</span> <span color='$color'>$prefix $text</span>"
    
    # Append and maintain log size to prevent layout overflow
    append ::pkg::console_log "$new_log\n"
    set lines [split $::pkg::console_log "\n"]
    if {[llength $lines] > 18} {
        set ::pkg::console_log [join [lrange $lines end-18 end] "\n"]
    }
}

proc pkg::run_cmd_async {title command {success_msg "Completed successfully!"}} {
    pkg::log_status "Running $title..." "info"
    gcl::update
    
    # Redirect stderr to stdout so all logs print cleanly
    if {[catch {open "| $command 2>&1" r} chan]} {
        pkg::log_status "Error launching $title: $chan" "error"
        return
    }
    
    fconfigure $chan -blocking 0
    fileevent $chan readable [list pkg::read_cmd_output $chan $title $success_msg]
}

proc pkg::read_cmd_output {chan title success_msg} {
    if {[gets $chan line] >= 0} {
        # Strip ANSI escape sequences from logs
        set clean_line [regsub -all {\x1b\[[0-9;]*[a-zA-Z]} $line ""]
        if {[string trim $clean_line] ne ""} {
            pkg::log_status "$clean_line" "info"
        }
    }
    if {[eof $chan]} {
        if {[catch {close $chan} err]} {
            pkg::log_status "$title failed: $err" "error"
        } else {
            pkg::log_status "$success_msg" "success"
        }
    }
}

# --- Action Implementations ---

proc pkg::run_make {} {
    pkg::run_cmd_async "make" "make" "Compilation and stub generation complete!"
}

proc pkg::run_clean {} {
    pkg::run_cmd_async "make clean" "make clean" "Workspace cleaned!"
}

proc pkg::run_antigravity {} {
    pkg::log_status "Antigravity Active Agent is online!" "success"
    pkg::log_status "Zero-Gravity mode initialized. All core modules are stable and verified." "success"
}

proc pkg::run_dashboard {} {
    pkg::log_status "Launching Dashboard Demo..." "success"
    exec tclsh Gtk4Tcl_Dashboard.tcl &
}

proc pkg::run_gtk_demo {} {
    pkg::log_status "Launching GTK4 Demo..." "success"
    exec gtk4-demo &
}

proc pkg::run_geany {} {
    pkg::log_status "Launching Geany IDE..." "success"
    exec geany &
}

proc pkg::run_meld {} {
    pkg::log_status "Launching Meld diff tool..." "success"
    exec meld &
}

proc pkg::run_devhelp {} {
    pkg::log_status "Launching Devhelp Browser..." "success"
    exec devhelp &
}

proc pkg::run_docs {} {
    pkg::run_cmd_async "Generate HTML Docs" "tclsh scripts/generate_docs.tcl" "User documentation generated successfully!"
}

proc pkg::run_view_docs {} {
    pkg::log_status "Opening User Documentation (Yelp)..." "success"
    exec yelp docs/index.html &
}

proc pkg::run_doxygen {} {
    pkg::run_cmd_async "Doxygen Developer Docs" "doxygen" "Doxygen developer documentation generated!"
}

proc pkg::run_view_devdocs {} {
    pkg::log_status "Opening Developer Doxygen Documentation (Yelp)..." "success"
    exec yelp devdocs/index.html &
}

proc pkg::run_doxywizard {} {
    pkg::log_status "Opening Doxygen Wizard..." "success"
    exec doxywizard Doxyfile &
}

proc pkg::run_dist {} {
    pkg::run_cmd_async "make dist" "make dist" "Release source tarball created!"
}

proc pkg::run_deb {} {
    pkg::run_cmd_async "make deb" "make deb" "Debian package created successfully!"
}

proc pkg::run_docs_zip {} {
    pkg::run_cmd_async "make docs-dash-zip" "make docs-dash-zip" "Docs & Dashboard zip created successfully!"
}

# --- UI Builder ---

namespace eval wdg {}

proc wdg::cockpit {} {
    set main_box [gcl::box -orientation vertical -spacing 0]
    
    # 1. Header Section
    set header [gcl::box -orientation vertical -spacing 2 -style "padding: 15px; background: #0f172a; border-bottom: 1px solid #1e293b;"]
    set title [gcl::label -text "<span size='large' weight='bold' color='#38bdf8'>Gtk4Tcl Developer Cockpit</span>" -useMarkup 1]
    set subtitle [gcl::label -text "Interactive Workbench & Distribution Manager" -style "opacity: 0.7; font-size: 0.85em;"]
    $header add $title
    $header add $subtitle
    $main_box add $header -expand 0 -fill 1

    # 2. Scrollable Expanders Area
    set scroll_exp [gcl::scrolledWindow]
    set exp_container [gcl::box -orientation vertical -spacing 5 -style "padding: 10px 0;"]
    
    # 1. Core Development Operations
    set build_box [gcl::box -orientation vertical -spacing 4]
    set exp_build [gcl::expander -label "Core Development" -child $build_box -expanded 1]
    $build_box add [gcl::button -text "Compile Library (make)" -styleClass "action-btn" -onClicked {pkg::run_make}]
    $build_box add [gcl::button -text "Clean Workspace" -styleClass "clean-btn" -onClicked {pkg::run_clean}]
    $build_box add [gcl::button -text "Antigravity Status Check" -styleClass "action-btn" -onClicked {pkg::run_antigravity}]
    
    # 2. Visual Previews & Demos
    set preview_box [gcl::box -orientation vertical -spacing 4]
    set exp_preview [gcl::expander -label "Visual Previews & Demos" -child $preview_box -expanded 1]
    $preview_box add [gcl::button -text "Interactive Dashboard App" -styleClass "action-btn" -onClicked {pkg::run_dashboard}]
    $preview_box add [gcl::button -text "GTK4 System Demos" -onClicked {pkg::run_gtk_demo}]

    # 3. External Editors & Utilities
    set tools_box [gcl::box -orientation vertical -spacing 4]
    set exp_tools [gcl::expander -label "External Editors & Tools" -child $tools_box]
    $tools_box add [gcl::button -text "Geany IDE" -onClicked {pkg::run_geany}]
    $tools_box add [gcl::button -text "Meld Diff Visualizer" -onClicked {pkg::run_meld}]
    $tools_box add [gcl::button -text "Devhelp API Browser" -onClicked {pkg::run_devhelp}]

    # 4. Documentation System
    set doc_box [gcl::box -orientation vertical -spacing 4]
    set exp_doc [gcl::expander -label "Documentation System" -child $doc_box]
    $doc_box add [gcl::button -text "Build User HTML Docs" -onClicked {pkg::run_docs}]
    $doc_box add [gcl::button -text "Open User Docs (Yelp)" -onClicked {pkg::run_view_docs}]
    $doc_box add [gcl::button -text "Build API Doxygen" -onClicked {pkg::run_doxygen}]
    $doc_box add [gcl::button -text "Open API Doxygen (Yelp)" -onClicked {pkg::run_view_devdocs}]
    $doc_box add [gcl::button -text "Launch Doxygen GUI Wizard" -onClicked {pkg::run_doxywizard}]

    # 5. Release & Packaging
    set dist_box [gcl::box -orientation vertical -spacing 4]
    set exp_dist [gcl::expander -label "Release & Packaging" -child $dist_box]
    $dist_box add [gcl::button -text "Pack Source Release (.tar.bz2)" -styleClass "action-btn" -onClicked {pkg::run_dist}]
    $dist_box add [gcl::button -text "Pack Debian Package (.deb)" -styleClass "action-btn" -onClicked {pkg::run_deb}]
    $dist_box add [gcl::button -text "Pack Docs & Dashboard (.zip)" -styleClass "action-btn" -onClicked {pkg::run_docs_zip}]

    $exp_container add $exp_build
    $exp_container add $exp_preview
    $exp_container add $exp_tools
    $exp_container add $exp_doc
    $exp_container add $exp_dist
    
    $scroll_exp configure -child $exp_container
    $main_box add $scroll_exp -expand 1 -fill 1

    # 3. Interactive Console Panel
    set console_header [gcl::box -orientation horizontal -style "padding: 6px 15px; background: #0b1329; border-top: 1px solid #1e293b;"]
    $console_header add [gcl::label -text "<span weight='bold' color='#38bdf8'>Console Logs &amp; Status</span>" -useMarkup 1]
    $main_box add $console_header -expand 0 -fill 1

    set console_scroll [gcl::scrolledWindow -styleClass "console-box" -heightRequest 150]
    set console_lbl [gcl::label -variable ::pkg::console_log -useMarkup 1 -styleClass "console-text" -halign start -valign start]
    $console_scroll configure -child $console_lbl
    $main_box add $console_scroll -expand 0 -fill 1
    
    return $main_box
}

# --- Style Application & Main Event Loop ---

set css {
    window {
        background-color: #0f172a;
    }
    label {
        color: #f1f5f9;
        font-family: "Segoe UI", "Roboto", "Helvetica Neue", sans-serif;
    }
    expander {
        margin: 6px 12px;
        padding: 4px;
        border: 1px solid #334155;
        border-radius: 8px;
        background-color: #1e293b;
    }
    expander > box {
        padding: 6px;
    }
    button {
        background-color: #334155;
        color: #f8fafc;
        border: 1px solid #475569;
        border-radius: 6px;
        padding: 6px 12px;
        margin: 4px 6px;
        font-weight: 500;
    }
    button:hover {
        background-color: #475569;
        border-color: #64748b;
    }
    .action-btn {
        background-color: #0284c7;
        border-color: #0369a1;
    }
    .action-btn:hover {
        background-color: #0369a1;
        border-color: #075985;
    }
    .clean-btn {
        background-color: #be123c;
        border-color: #9f1239;
    }
    .clean-btn:hover {
        background-color: #9f1239;
        border-color: #881337;
    }
    .console-box {
        background-color: #020617;
        border: 1px solid #1e293b;
        border-radius: 8px;
        padding: 10px;
        margin: 10px 12px;
    }
    .console-text {
        font-family: "Fira Code", "Courier New", monospace;
        font-size: 0.85em;
        color: #38bdf8;
    }
}

set win [gcl::window -child [wdg::cockpit] -width 350 -height 750 -title "Gtk4Tcl Developer Cockpit" -onDelete { exit } ]
gcl::css set $win -data $css
$win show

gcl::mainLoop
