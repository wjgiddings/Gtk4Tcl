#!/usr/bin/tclsh
# Gtk4Tcl Demo: calendar (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Calendar Styling Comparison" -width 700 -height 400]
set outer [gcl::box -orientation horizontal -spacing 30 \
    -style "box { padding: 30px; background-color: #f0f2f5; }"]
$win add $outer

# ── 1. Standard Calendar ────────────────────────────────────────────────────
set col1 [gcl::box -orientation vertical -spacing 10]
$col1 add [gcl::label -text "<b>Standard Calendar</b>" -useMarkup 1]
set cal1 [gcl::calendar -showHeading 1 -showDayNames 1]
$col1 add $cal1
$outer add $col1

# ── 2. CSS Styled Calendar ──────────────────────────────────────────────────
set col2 [gcl::box -orientation vertical -spacing 10]
$col2 add [gcl::label -text "<b>CSS Styled Calendar (Dark)</b>" -useMarkup 1]
set cal2 [gcl::calendar -showHeading 1 -showDayNames 1 \
    -style "
    calendar {
        background-color: #1e1e2e;
        color: #cdd6f4;
        border-radius: 12px;
        padding: 10px;
        border: 1px solid #313244;
    }
    calendar header {
        background-color: #313244;
        color: #f5c2e7;
    }
    calendar button {
        color: #f5c2e7;
    }
    calendar view {
        background-color: #1e1e2e;
    }
    calendar view:selected {
        background-color: #f5c2e7;
        color: #1e1e2e;
        border-radius: 50%;
    }
    calendar .day-name {
        color: #94e2d5;
        font-weight: bold;
    }
    "]
$col2 add $cal2
$outer add $col2

$win show
gcl::mainLoop
