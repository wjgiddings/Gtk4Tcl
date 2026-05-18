#!/usr/bin/tclsh
# Gtk4Tcl Demo: progressBar (Animated with % display)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Animated ProgressBar" -width 450 -height 200]
set box [gcl::box -orientation vertical -spacing 30 -margin 40]
$win add $box

# 1. Animated Progress Bar
set pb [gcl::progressBar -fraction 0.0 -text "Initializing..."]
$box add $pb

# CSS for a modern look
$pb configure -style "
    progressbar trough {
        background-color: #e9ecef;
        border-radius: 10px;
        min-height: 20px;
    }
    progressbar progress {
        background: linear-gradient(to right, #00c6ff, #0072ff);
        border-radius: 10px;
    }
    progressbar text {
        font-weight: bold;
        color: #495057;
    }
"

# Animation Loop
proc update_progress {pb val} {
    if {$val > 1.0} {
        $pb configure -text "Task Complete!" -fraction 1.0
        return
    }
    
    set pct [expr {int($val * 100)}]
    $pb configure -fraction $val -text "Processing... $pct%"
    
    # Schedule next update
    after 50 [list update_progress $pb [expr {$val + 0.01}]]
}

# Start button
set btn [gcl::button -label "Start Task" -halign center]
$btn configure -onClicked "update_progress $pb 0.0"
$box add $btn

$win show
gcl::mainLoop
