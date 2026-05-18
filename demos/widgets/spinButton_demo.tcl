#!/usr/bin/tclsh
# Gtk4Tcl Demo: spinButton (Modern UI)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Modern SpinButtons" -width 450 -height 350]
set box [gcl::box -orientation vertical -spacing 30 -margin 40 \
    -style "
    box {
        background-color: slateblue;
    }
    label {
        color: #f8fafc;
        font-family: 'Outfit', 'Inter', sans-serif;
    }
    "]
$win add $box

# 1. Standard Spin
$box add [gcl::label -text "<b>Standard Quantity Picker</b>" -useMarkup 1 -halign start]
set spn1 [gcl::spinButton -value 10 -digits 0 -halign start]
$box add $spn1

# 2. Modern Styled Spin (iOS/Web style)
$box add [gcl::label -text "<b>Premium Value Input</b>" -useMarkup 1 -halign start -marginTop 20]
set spn2 [gcl::spinButton -value 75.5 -digits 1 -halign start \
    -style "
    spinbutton {
        background-color: #f1f3f5;
        border: 1px solid #ced4da;
        border-radius: 12px;
        padding: 8px 12px;
        transition: all 0.2s ease;
    }
    spinbutton:focus-within {
        border-color: #38bdf8;
        box-shadow: 0 0 0 3px rgba(56, 189, 248, 0.25);
    }
    spinbutton entry {
        color: #212529;
        font-weight: 600;
        background: transparent;
        border: none;
    }
    spinbutton button {
        background-color: #ffffff;
        border: 1px solid #dee2e6;
        border-radius: 6px;
        color: #495057;
        margin-left: 4px;
    }
    spinbutton button:hover {
        background-color: #e9ecef;
    }
    "]
$box add $spn2

# Display value sync
set val_lbl [gcl::label -text "Current Value: 75.5" -style "label { color: #38bdf8; font-weight: bold; }"]
$box add $val_lbl -marginTop 10

$spn2 configure -onChanged {
    set v [%W cget -value]
    $val_lbl configure -text "Current Value: $v"
}

$win show
gcl::mainLoop
