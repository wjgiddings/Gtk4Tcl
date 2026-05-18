#!/usr/bin/tclsh
# Gtk4Tcl Demo: image (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Image Styling Comparison" -width 500 -height 260]
set box [gcl::box -orientation horizontal -spacing 20 \
    -style "box { padding: 30px; }"]
$win add $box

# 1. Standard Option Styling
# System icon at default size
set col1 [gcl::box -orientation vertical -spacing 10]
$col1 add [gcl::label -text "<b>Standard Icon Image</b>" -useMarkup 1]
set img1 [gcl::image -iconName "system-search" -pixelSize 64]
$col1 add $img1

# 2. CSS Styling
# Icon inside a styled card with background tint and drop-shadow frame
set col2 [gcl::box -orientation vertical -spacing 10]
$col2 add [gcl::label -text "<b>CSS Styled Image</b>" -useMarkup 1]
set frame [gcl::box -orientation vertical \
    -style "
    box {
        background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
        border-radius: 20px;
        padding: 20px;
        box-shadow: 0 8px 20px rgba(0,0,0,0.3);
    }"]
set img2 [gcl::image -iconName "applications-graphics" -pixelSize 64 \
    -style "image { color: white; }"]
$frame add $img2
$col2 add $frame

$box add $col1 -expand 1 -fill 1
$box add $col2 -expand 1 -fill 1

$win show
gcl::mainLoop
