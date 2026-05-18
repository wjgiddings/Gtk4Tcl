# canvas_primitives_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Cairo Primitives Demo" -width 800 -height 600 -onClose { exit }]

set vbox [gcl::box -orientation vertical]
$win add $vbox

set canv [gcl::canvas -width 800 -height 550]
$vbox add $canv -expand 1 -fill 1

set btn_box [gcl::box -orientation horizontal -spacing 10 -margin 10]
$vbox add $btn_box

set btn_exit [gcl::button -text "Exit Application" -onClicked { exit }]
$btn_box add $btn_exit -expand 1 -fill 0

# Current support
$canv create rect 10 10 110 110 -fill "red" -outline "black" -width 2
$canv create oval 130 10 230 110 -fill "blue" -outline "black" -width 2
$canv create line 250 10 350 110 250 110 350 10 -outline "green" -width 3
$canv create polygon 370 10 470 10 420 110 -fill "yellow" -outline "orange" -width 2
$canv create text 490 50 -text "Hello Cairo!" -font "Sans 20" -outline "purple"

# Testing NEW features
# 1. Arcs
$canv create arc 10 150 110 250 -start 0 -extent 90 -outline "red" -width 5
$canv create arc 130 150 230 250 -start 45 -extent 180 -fill "cyan" -outline "black"

# 2. Bezier Curves
$canv create curve 250 150 300 100 350 250 400 150 -outline "brown" -width 3

# 3. Rounded Rects
$canv create rounded_rect 450 150 550 250 -radius 20 -fill "magenta" -outline "white"

# 4. Line properties (cap, join, dash)
$canv create line 10 300 200 300 -width 10 -cap "round" -outline "blue"
$canv create line 220 300 410 300 -width 10 -cap "square" -outline "blue"
$canv create line 10 330 410 330 -width 2 -dash {2 5 2 5} -outline "red"

# 5. Generic Path
$canv create path {moveto 10 400 lineto 50 400 curveto 70 350 100 450 120 400 lineto 120 450 closepath} -fill "lightgreen" -outline "darkgreen" -width 2

# 6. Arcto in Path
$canv create path {moveto 200 400 arcto 250 400 50 0 180 closepath} -fill "orange" -outline "black"

$win show
gcl::mainLoop
