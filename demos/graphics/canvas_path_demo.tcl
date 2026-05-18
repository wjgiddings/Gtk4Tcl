# canvas_path_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Canvas Path Demo" -defaultSize {800 600}]
set canv [gcl::canvas -background "#1e1e2e"]
$win add $canv

# Create a complex path (Star/Logo shape)
set path_coords {
    moveto 400 100
    lineto 450 250
    lineto 600 250
    lineto 480 350
    lineto 530 500
    lineto 400 400
    lineto 270 500
    lineto 320 350
    lineto 200 250
    lineto 350 250
    closepath
}

set p1 [$canv create path $path_coords -fill "#89b4fa" -outline "#cdd6f4" -width 4 -alpha 0.8]

# Add a curved path
set curved_coords {
    moveto 100 400
    curveto 150 200 250 600 300 400
    curveto 350 200 450 600 500 400
}
set p2 [$canv create path $curved_coords -outline "#f38ba8" -width 8 -cap round -join round]

# Bind hover events to test hit-testing
$canv bind $p1 <Enter> [list $canv itemconfigure $p1 -fill "#fab387"]
$canv bind $p1 <Leave> [list $canv itemconfigure $p1 -fill "#89b4fa"]

$canv bind $p2 <Enter> [list $canv itemconfigure $p2 -outline "#a6e3a1"]
$canv bind $p2 <Leave> [list $canv itemconfigure $p2 -outline "#f38ba8"]

# Add text
$canv create text {400 50} -text "Complex Path Geometry & Hit-Testing" -font "Sans Bold 24" -fill "white" -anchor center

$win present
gcl::mainLoop
