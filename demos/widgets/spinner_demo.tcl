#!/usr/bin/tclsh
# Gtk4Tcl Demo: spinner (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Spinner Styling Comparison" -width 400 -height 200]
set box [gcl::box -orientation horizontal -spacing 40 \
    -style "box { padding: 40px; }"]
$win add $box

# 1. Standard Option Styling
# Default GTK4 spinner
set col1 [gcl::box -orientation vertical -spacing 10]
$col1 add [gcl::label -text "<b>Standard</b>" -useMarkup 1]
set sp1 [gcl::spinner -active 1]
$col1 add $sp1

# 2. CSS Styling
# Large tinted spinner in a card
set col2 [gcl::box -orientation vertical -spacing 10 \
    -style "
    box {
        background-color: #0f172a;
        border-radius: 16px;
        padding: 20px;
        border: 1px solid #1e293b;
    }"]
$col2 add [gcl::label -text "<span color='#94a3b8'><b>CSS Styled</b></span>" -useMarkup 1]
set sp2 [gcl::spinner -active 1 \
    -style "
    spinner {
        color: #38bdf8;
        -gtk-icon-size: 48px;
        opacity: 0.9;
    }"]
$col2 add $sp2

$box add $col1 -expand 1 -fill 1
$box add $col2 -expand 1 -fill 1

$win show
gcl::mainLoop
