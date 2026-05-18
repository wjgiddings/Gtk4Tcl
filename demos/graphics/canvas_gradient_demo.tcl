# canvas_gradient_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Cairo Gradients Demo" -width 800 -height 600 -onClose { exit }]

set canv [gcl::canvas -width 800 -height 600]
$win add $canv

# 1. Create a Linear Gradient
set lin [$canv gradient create linear {0 0 400 0} -stops {
    0.0 "red"
    0.5 "yellow"
    1.0 "green"
}]

# 2. Create a Radial Gradient
set rad [$canv gradient create radial {600 300 10 600 300 150} -stops {
    0.0 "white"
    0.3 "cyan"
    1.0 "blue"
}]

# 3. Create a Vertical Linear Gradient for Background-like effect
set bg_grad [$canv gradient create linear {0 0 0 600} -stops {
    0.0 "#222222"
    1.0 "#444444"
}]

# Use the background gradient
$canv create rect 0 0 800 600 -fill $bg_grad

# Use Linear Gradient
$canv create rect 50 50 350 250 -fill $lin -outline "white" -width 2
$canv create text 200 270 -text "Linear Gradient" -font "Sans Bold 16" -outline "white"

# Use Radial Gradient
$canv create oval 500 100 600 200 -fill $rad -outline "white" -width 2
$canv create text 600 470 -text "Radial Gradient" -font "Sans Bold 16" -outline "white"

# Gradient on complex path
set path_grad [$canv gradient create linear {50 350 350 550} -stops {
    0.0 "magenta"
    1.0 "transparent"
}]
$canv create path {moveto 50 350 lineto 350 350 lineto 200 550 closepath} -fill $path_grad -outline "white"

$win show
gcl::mainLoop
