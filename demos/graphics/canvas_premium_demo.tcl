# canvas_premium_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Premium Canvas Demo" -width 900 -height 700 -onClose { exit }]
set canv [gcl::canvas -width 900 -height 700]
$win add $canv

# Background Gradient
set bg [$canv pattern create linear {0 0 0 700} -stops {
    0.0 "#1a1a2e"
    1.0 "#16213e"
}]
$canv create rect 0 0 900 700 -fill $bg

# 1. Drop Shadows
# -shadow {offset_x offset_y color alpha}
$canv create rounded_rect 100 100 400 300 -radius 20 -fill "#0f3460" -outline "#e94560" -width 2 -shadow {10 10 "black" 0.5}
$canv create text 120 130 -text "Drop Shadows" -font "Sans Bold 20" -outline "white"

# 2. Clipping
# Create a clipping path (circle) for an image
set img_path "docs/logo.png"
if {![file exists $img_path]} {
    set img_path [file join [file dirname [info script]] "../docs/logo.png"]
}

if {[file exists $img_path]} {
    set img [$canv image create file $img_path]
    # -clip {type coords}
    $canv create image 500 100 -image $img -clip {oval {500 100 800 400}}
    $canv create oval 500 100 800 400 -outline "#e94560" -width 3
    $canv create text 500 420 -text "Clipped Image (Circle Mask)" -font "Sans Bold 14" -outline "white"
}

# 3. Radial Gradients & Transparency
set grad [$canv pattern create radial {200 500 10 200 500 100} -stops {
    0.0 "yellow"
    0.5 "orange"
    1.0 "transparent"
}]
$canv create oval 100 400 300 600 -fill $grad

# 4. Complex Paths with Shadows
$canv create path {moveto 450 450 curveto 500 300 600 600 650 450} -outline "cyan" -width 8 -cap round -shadow {5 5 "black" 0.4}
$canv create text 450 620 -text "Path with Round Caps & Shadow" -font "Sans 12" -outline "cyan"

$win show
gcl::mainLoop
