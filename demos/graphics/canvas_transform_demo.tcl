# canvas_transform_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Cairo Transformations Demo" -width 800 -height 600 -onClose { exit }]
set canv [gcl::canvas -width 800 -height 600]
$win add $canv

$canv create rect 0 0 800 600 -fill "#2c3e50"

# 1. Rotation
# By translating first, we set the 'pivot point'. 
# Then rotating and drawing at (0,0) makes it rotate around that pivot.
foreach angle {0 45 90 135 180 225 270 315} {
    $canv create rect 0 -10 100 10 -fill "transparent" -outline "cyan" -width 2 \
        -translate {200 300} -rotate $angle
}
$canv create text 140 420 -text "Rotated Rects" -font "Sans 12" -outline "white"

# 2. Scaling
# Scaling also happens from the current origin.
$canv create oval -30 -30 30 30 -fill "orange" -outline "white" -translate {500 200}
$canv create oval -30 -30 30 30 -fill "transparent" -outline "yellow" -width 2 -translate {500 200} -scale 1.5
$canv create oval -30 -30 30 30 -fill "transparent" -outline "red" -width 2 -translate {500 200} -scale 2.0
$canv create text 450 300 -text "Scaled Ovals" -font "Sans 12" -outline "white"

# 3. Image Transformation
set img_path "docs/logo.png"
if {![file exists $img_path]} {
    set img_path [file join [file dirname [info script]] "../docs/logo.png"]
}
if {[file exists $img_path]} {
    set img [$canv image create file $img_path]
    # Move to center, rotate, scale down, and draw offset to center the image itself
    $canv create image -128 -128 -image $img -translate {500 450} -rotate -15 -scale 0.4
}

$canv create text 400 560 -text "Cairo Transformations: Translate, Rotate, Scale" -font "Sans Bold 16" -outline "white"

$win show
gcl::mainLoop
