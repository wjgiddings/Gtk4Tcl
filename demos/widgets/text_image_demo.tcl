#!/usr/bin/tclsh
# Gtk4Tcl Demo: text (Image Insertion)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Text Image Insertion Demo" -width 600 -height 400 -visible 1]
set scr [gcl::scrolledWindow]
set txt [gcl::text -useMarkup 1 -wrapMode word]

$win add $scr
$scr add $txt

# Insert some text
$txt insertMarkup "<h1>Image Insertion in Text Widget</h1>\n"
$txt insertMarkup "This is an example of inserting an inline image into a GtkTextView.\n\n"

# Get the path to a demo image
set img_path [file normalize [file join [file dirname [info script]] .. assets vyrnwy_small.png]]
$txt lorem
# Insert the image
$txt insertImage end $img_path

$txt insertMarkup "\n\nAs you can see, the image is rendered seamlessly inline with the text.\n"
$txt lorem

gcl::mainLoop
