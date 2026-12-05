#!/usr/bin/tclsh
# canvas_svg_demo.tcl
# Simple Cairo SVG rendering demo displaying Lord_Buddha.svg fit to width.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# Create a simple window and canvas
set win [gcl::window -title "Cairo SVG Support - Lord Buddha (Fit to Width)" -width 600 -height 600 -onClose { exit }]
set canv [gcl::canvas -width 600 -height 600 -style "background: #1e1e24;"]
$win add $canv

# Load the SVG file
set svg_path [file normalize [file join [file dirname [info script]] Lord_Buddha.svg]]
set svg_img [$canv image create svg $svg_path]

# Retrieve dimensions of the loaded SVG
set img_surf [dict get $::gcl::canvas_images $svg_img]
set img_w [gtk_ffi::call cairo_image_surface_get_width int pointer $img_surf]
set img_h [gtk_ffi::call cairo_image_surface_get_height int pointer $img_surf]

# Calculate scale factor to fit exactly to the canvas width (600px)
set scale_factor [expr {600.0 / $img_w}]
set scaled_h [expr {$img_h * $scale_factor}]

# Center the scaled SVG vertically
set y [expr {(600.0 - $scaled_h) / 2.0}]

# Draw the image using the scale factor and vertical offset translation
set img_item [$canv create image 0 0 -image $svg_img]
$canv itemconfigure $img_item -scale $scale_factor -translate [list 0.0 $y]

$win show
gcl::mainLoop
