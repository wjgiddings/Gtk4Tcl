#!/usr/bin/tclsh
# Gtk4Tcl Demo: checkButton (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "CheckButton Styling Comparison" -width 400 -height 300]
set box [gcl::box -orientation vertical -spacing 20]
$win add $box

# 1. Standard Option Styling
# Using widget-specific properties for basic appearance
set cb1 [gcl::checkButton -text "Standard CheckButton" \
    -active 1 \
    -tooltip "Styled using standard GTK properties"]

# 2. CSS Styling
# Using the universal -style option to target specific sub-nodes (check)
set cb2 [gcl::checkButton -text "Custom CSS CheckButton" \
    -style "
    checkbutton { 
        padding: 10px;
        background:#3985D1;
        border: 1px solid #dee2e6;
        border-radius: 8px;
        font-family: 'Outfit', sans-serif;
    }
    checkbutton:hover {
        background: #800080;
    }
    /* Targeting the internal check node */
    checkbutton check {
        min-width: 20px;
        min-height: 20px;
        background-color: #A52A2A;
        border: 2px solid #007bff;
        border-radius: 4px;
    }
    checkbutton check:checked {
        background-color: #007bff;
        background-image: none; /* Clear default checkmark icon if needed */
    }
    "]

$box add $cb1
$box add $cb2

$win show
gcl::mainLoop
