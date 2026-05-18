# canvas_svg_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Cairo SVG Support" -width 600 -height 400 -onClose { exit }]
set canv [gcl::canvas -width 600 -height 400]
$win add $canv

# Background
$canv create rect 0 0 600 400 -fill "#2c3e50"

# 1. Load SVG from file
set svg_file "docs/logo.png" ;# Wait, I need a real SVG.
# I'll use svg_data to be safe and self-contained.

# 2. SVG Data (Embedded)
set svg_xml {
<svg width="200" height="200" viewBox="0 0 200 200">
  <defs>
    <linearGradient id="grad1" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" style="stop-color:rgb(255,255,0);stop-opacity:1" />
      <stop offset="100%" style="stop-color:rgb(255,0,0);stop-opacity:1" />
    </linearGradient>
  </defs>
  <circle cx="100" cy="100" r="80" fill="url(#grad1)" stroke="white" stroke-width="5" />
  <text x="50%" y="50%" text-anchor="middle" fill="white" font-size="30" font-family="Arial" dy=".3em">SVG</text>
</svg>
}

# Create SVG image from data
set svg_img [$canv image create svg_data $svg_xml]

# Draw the SVG image at several positions and scales
# Note: canvas images are drawn via 'create image'
$canv create image 50 50 -image $svg_img -tags "svg1"
$canv create image 300 150 -image $svg_img -scale 1.5 -rotate 15 -tags "svg2"
$canv create image 100 250 -image $svg_img -scale 0.5 -rotate -10 -tags "svg3"

$canv create text 300 50 -text "Native SVG Rendering" -font "Sans Bold 18" -fill "white"

$win show
gcl::mainLoop
