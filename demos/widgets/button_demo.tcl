#!/usr/bin/tclsh
# Gtk4Tcl Demo: button (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Button Styling Comparison" -width 300 -height 200]
set box [gcl::box -orientation vertical -spacing 20]
$win add $box

# 1. Standard Option Styling
# Using built-in properties
set btn1 [gcl::button -text "Standard Option Button" -sensitive 1 -tooltip "Styled via standard options"]

# 2. CSS Styling
# Using the universal -style option for rich aesthetics
set btn2 [gcl::button -text "CSS Styled Button" \
    -style "button { 
        background: linear-gradient(to bottom, #6200EE, #3700B3); 
        color: white; 
        border-radius: 12px; 
        padding: 12px; 
        font-family: 'Outfit', sans-serif;
        font-weight: 600;
        box-shadow: 0 4px 6px rgba(0,0,0,0.2);
    } 
    button:hover { 
        background: #7C4DFF; 
        box-shadow: 0 6px 12px rgba(0,0,0,0.3);
    }
    button:active {
        background: #3700B3;
        box-shadow: inset 0 2px 4px rgba(0,0,0,0.5);
    }"]

$box add $btn1
$box add $btn2

$win show
gcl::mainLoop
