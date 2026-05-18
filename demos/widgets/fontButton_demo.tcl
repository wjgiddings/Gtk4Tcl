#!/usr/bin/tclsh
# Gtk4Tcl Demo: fontButton (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "FontButton Styling Comparison" -width 450 -height 300]
set box [gcl::box -orientation vertical -spacing 30 \
    -style "box { padding: 40px; }"]
$win add $box

# ── 1. Standard FontButton ──────────────────────────────────────────────────
$box add [gcl::label -text "<b>Standard FontButton</b>" -useMarkup 1]
set fob1 [gcl::fontButton -title "Select a font"]
$box add $fob1

# ── 2. CSS Styled FontButton ────────────────────────────────────────────────
$box add [gcl::label -text "<b>CSS Styled FontButton</b>" -useMarkup 1]
set fob2 [gcl::fontButton -title "Pick your typography" \
    -style "
    fontbutton button {
        background: #f8f9fa;
        border: 1px solid #ced4da;
        border-radius: 8px;
        padding: 8px 15px;
        font-family: 'Outfit', sans-serif;
        color: #495057;
        box-shadow: 0 2px 5px rgba(0,0,0,0.05);
    }
    fontbutton button:hover {
        background-color: #e9ecef;
        border-color: #adb5bd;
    }
    "]
$box add $fob2

$win show
gcl::mainLoop
