#!/usr/bin/tclsh
# Gtk4Tcl Demo: box (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Box Layout Comparison" -width 550 -height 300]
set outer [gcl::box -orientation horizontal -spacing 20 \
    -style "box { padding: 20px; }"]
$win add $outer

# 1. Standard Option Styling
# Using -spacing and -homogeneous for uniform layout
set col1 [gcl::box -orientation vertical -spacing 5 -homogeneous 1]
$col1 add [gcl::label -text "<b>Standard Box</b>" -useMarkup 1]
$col1 add [gcl::button -text "Alpha"]
$col1 add [gcl::button -text "Beta"]
$col1 add [gcl::button -text "Gamma"]

# 2. CSS Styling
# Card-style panel with background, border and rounded corners
set col2 [gcl::box -orientation vertical -spacing 8 \
    -style "
    box {
        background-color: #1e1e2e;
        border-radius: 12px;
        border: 1px solid #313244;
        padding: 16px;
    }"]
$col2 add [gcl::label -text "<span color='#cdd6f4'><b>CSS Styled Box</b></span>" -useMarkup 1]
$col2 add [gcl::button -text "Lavender" \
    -style "button { background: #b4befe; color: #1e1e2e; border-radius: 8px; font-weight: bold; }"]
$col2 add [gcl::button -text "Mauve" \
    -style "button { background: #cba6f7; color: #1e1e2e; border-radius: 8px; font-weight: bold; }"]
$col2 add [gcl::button -text "Sapphire" \
    -style "button { background: #74c7ec; color: #1e1e2e; border-radius: 8px; font-weight: bold; }"]

$outer add $col1 -expand 1 -fill 1
$outer add $col2 -expand 1 -fill 1

$win show
gcl::mainLoop
