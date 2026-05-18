#!/usr/bin/tclsh
# Gtk4Tcl Demo: label (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Label Styling Comparison" -width 400 -height 300]
set box [gcl::box -orientation vertical -spacing 30]
$win add $box

# 1. Standard Pango Markup
# Inline styling using standard GTK markup tags
set lbl1 [gcl::label -text "<big><b>Pango Markup</b></big>\n<span foreground='#007bff'>Traditional inline styling</span>" -useMarkup 1]

# 2. CSS Styling
# Advanced container and text effects using the universal -style option
set lbl2 [gcl::label -text "Modern CSS Badge" \
    -style "
    label { 
        color: #ffffff; 
        font-size: 20px; 
        font-weight: bold; 
        font-family: 'Outfit', sans-serif;
        padding: 15px 30px;
        background: linear-gradient(135deg, #ff416c, #ff4b2b);
        border-radius: 50px;
        box-shadow: 0 4px 15px rgba(255, 75, 43, 0.4);
        margin: 10px;
    }
    "]

$box add $lbl1
$box add $lbl2

$win show
gcl::mainLoop
