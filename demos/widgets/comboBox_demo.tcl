#!/usr/bin/tclsh
# Gtk4Tcl Demo: comboBox (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "ComboBox Styling Comparison" -width 450 -height 220]
set box [gcl::box -orientation vertical -spacing 20 \
    -style "box { padding: 30px; }"]
$win add $box

# 1. Standard ComboBox
# Populated via the 'append' subcommand; -active selects initial item
set lbl1 [gcl::label -text "<b>Standard ComboBox</b>" -useMarkup 1]
set cb1 [gcl::comboBox -active 0]
$cb1 append "Red"
$cb1 append "Green"
$cb1 append "Blue"

# 2. CSS Styled ComboBox
# Custom border, font and background via the universal -style option
set lbl2 [gcl::label -text "<b>CSS Styled ComboBox</b>" -useMarkup 1]
set cb2 [gcl::comboBox -active 1 \
    -style "
    combobox button {
        background: #212529;
        color: #f8f9fa;
        border-radius: 8px;
        border: 1px solid #495057;
        padding: 6px 12px;
        font-family: 'Outfit', sans-serif;
        font-size: 14px;
    }
    combobox button:hover {
        border-color: #6c757d;
        background: #343a40;
    }"]
$cb2 append "Option Alpha"
$cb2 append "Option Beta"
$cb2 append "Option Gamma"

$box add $lbl1
$box add $cb1
$box add $lbl2
$box add $cb2

$win show
gcl::mainLoop
