# canvas_image_pattern_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Cairo Image Patterns & Clipping" -width 800 -height 600 -onClose { exit }]
set canv [gcl::canvas -width 800 -height 600]
$win add $canv

# Background
$canv create rect 0 0 800 600 -fill "#1a1a2e"

# 1. Image Pattern (Tiling)
set img_path "docs/logo.png"
if {![file exists $img_path]} {
    set img_path [file join [file dirname [info script]] "../docs/logo.png"]
}

if {[file exists $img_path]} {
    set img [$canv image create file $img_path]
    
    # Create a tiling pattern from the image
    set pat [$canv pattern create surface $img -extend repeat]
    # Scale the pattern down so it tiles many times
    $canv pattern configure $pat -scale {0.2 0.2}
    
    # Fill a complex shape (rounded_rect) with the tiled pattern
    $canv create rounded_rect 50 50 400 300 -radius 30 -fill $pat -outline "white" -width 2
    $canv create text 150 320 -text "Tiled Image Pattern" -font "Sans Bold 14" -outline "white"
}

# 2. Clipping
# We want to draw a large radial gradient, but clip it to a star-like path.
set clip_star {
    moveto 600 50
    lineto 630 150
    lineto 730 150
    lineto 650 210
    lineto 680 310
    lineto 600 250
    lineto 520 310
    lineto 550 210
    lineto 470 150
    lineto 570 150
    closepath
}

# Create a radial gradient for the star fill
set star_grad [$canv pattern create radial {600 180 10 600 180 150} -stops {
    0.0 "yellow"
    1.0 "red"
}]

# Create a rectangle that covers the whole star area, but clip it to the star path.
# This effectively fills the star with the gradient.
$canv create rect 450 30 750 330 -fill $star_grad -clip [list path $clip_star]

# Draw the outline of the star separately
$canv create path $clip_star -outline "white" -width 3

$canv create text 520 350 -text "Gradient Clipped to Star Path" -font "Sans Bold 14" -outline "white"

$win show
gcl::mainLoop
