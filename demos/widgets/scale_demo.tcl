#!/usr/bin/tclsh
# Gtk4Tcl Demo: scale (Ticks and Values)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Modern Scales" -width 450 -height 400]
set box [gcl::box -orientation vertical -spacing 30 -margin 40]
$win add $box

# 1. Scale with Ticks (Marks)
$box add [gcl::label -text "<b>Scale with Marks</b>" -useMarkup 1 -halign start]
set sc1 [gcl::scale -orientation 0 -from 0 -to 100 -value 50 -drawValue 1]
$sc1 addMark 0 bottom "Min"
$sc1 addMark 50 bottom "Mid"
$sc1 addMark 100 bottom "Max"
$box add $sc1

# 2. Premium Styled Scale
$box add [gcl::label -text "<b>Premium Styled Scale</b>" -useMarkup 1 -halign start -marginTop 20]
set sc2 [gcl::scale -orientation 0 -from 0 -to 10 -value 7.5 -roundDigits 1 -drawValue 1 \
    -style "
    scale trough {
        background-color: #f1f3f5;
        min-height: 12px;
        border-radius: 6px;
    }
    scale trough highlight {
        background: linear-gradient(to right, #007bff, #6610f2);
        border-radius: 6px;
    }
    scale slider {
        background-color: #ffffff;
        border: 2px solid #007bff;
        border-radius: 50%;
        min-width: 24px;
        min-height: 24px;
        box-shadow: 0 4px 10px rgba(0,0,0,0.1);
    }
    scale value {
        color: #6610f2;
        font-weight: bold;
        font-family: 'Outfit', sans-serif;
    }
    "]
$box add $sc2

$win show
gcl::mainLoop
