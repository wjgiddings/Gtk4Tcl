#!/usr/bin/tclsh
# Gtk4Tcl Demo: spinButton (Modern UI)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Modern SpinButtons" -width 450 -height 380]
set box [gcl::box -orientation vertical -spacing 24 -margin 40 \
    -style "
    box {
        background-color: #0f172a;
        padding: 24px;
        border-radius: 16px;
    }
    label {
        color: #f8fafc;
        font-family: 'Outfit', 'Inter', sans-serif;
    }
    "]
$win add $box

# 1. Standard Spin
$box add [gcl::label -text "<b>Standard Quantity Picker</b>" -useMarkup 1 -halign start]
set spn1 [gcl::spinButton -value 10 -digits 0 -halign start -style "
    spinbutton {
        background-color: rgba(255, 255, 255, 0.05);
        border: 1px solid rgba(255, 255, 255, 0.1);
        border-radius: 8px;
        color: #ffffff;
        padding: 6px;
    }
"]
$box add $spn1

# 2. Modern Styled Spin (iOS/Web style)
$box add [gcl::label -text "<b>Premium Value Input</b>" -useMarkup 1 -halign start -marginTop 15]
set spn2 [gcl::spinButton -value 75.5 -digits 1 -halign start \
    -style "
    spinbutton {
        background-color: rgba(255, 255, 255, 0.08);
        border: 1px solid rgba(255, 255, 255, 0.15);
        border-radius: 14px;
        padding: 10px 14px;
        transition: all 0.25s ease;
    }
    spinbutton:focus-within {
        border-color: #38bdf8;
        background-color: rgba(255, 255, 255, 0.12);
        box-shadow: 0 0 0 3px rgba(56, 189, 248, 0.2);
    }
    spinbutton entry {
        color: #ffffff;
        font-weight: 700;
        font-size: 1.1em;
        background: transparent;
        border: none;
    }
    spinbutton button {
        background-color: rgba(255, 255, 255, 0.15);
        border: 1px solid rgba(255, 255, 255, 0.1);
        border-radius: 8px;
        color: #ffffff;
        margin-left: 6px;
        padding: 4px 8px;
    }
    spinbutton button:hover {
        background-color: #38bdf8;
        color: #0f172a;
    }
    "]
$box add $spn2

# Display value sync
set val_lbl [gcl::label -text "Current Value: 75.5" -style "label { color: #38bdf8; font-weight: bold; }"]
$box add $val_lbl -marginTop 5

$spn2 configure -onChanged {
    set v [%W cget -value]
    $val_lbl configure -text "Current Value: $v"
}

$win show
gcl::mainLoop
