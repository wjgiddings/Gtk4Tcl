#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

# Create a window to host the print dialog
set win [gcl::window -title "Canvas Print Demo" -width 700 -height 600]
set box [gcl::box -orientation vertical -spacing 10 -margin 20]
$win add $box

set lbl [gcl::label -text "The diagram below is a retained-mode Gtk4Tcl Canvas."]
$box add $lbl

# 1. Create a Canvas and build a diagram
set canv [gcl::canvas -width 600 -height 400 -margin 10]
$box add $canv

# Add vector shapes
$canv create rect {50 50 300 200} -fill "#f0f0ff" -outline "#0000bb" -width 2
$canv create oval {350 100 550 300} -fill "#fff0f0" -outline "#bb0000" -width 4
$canv create polygon {100 350 200 250 300 350} -fill "#f0fff0" -outline "#00bb00" -width 2
$canv create line {50 10 550 10} -outline "#cccccc" -width 1

# Add some text
$canv create text {70 80} -text "Native Vector Printing" -font "Serif Bold 24" -outline "black"
$canv create text {70 120} -text "This diagram is rendered using Cairo on the screen" -font "Sans 12" -outline "#555555"
$canv create text {70 140} -text "and replayed exactly the same way to the printer." -font "Sans 12" -outline "#555555"

set btn [gcl::button -text "Print Diagram (Preview)"]
$box add $btn

$btn signal_connect clicked {} {
    global win canv
    
    # Create the print operation
    set op [gcl::print_operation -nPages 1 -jobName "Gtk4Tcl Canvas Export"]
    
    # 2. Tell the canvas to print itself to this operation
    # This automatically connects the 'draw-page' signal to the canvas renderer.
    $canv print $op
    
    # Launch the print dialog
    # From here, the user can choose to Print, Save to PDF, or Preview.
    $op run print_dialog $win
}

$win show
gcl::mainLoop
