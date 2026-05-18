#!/usr/bin/tclsh
# Gtk4Tcl Demo: frame (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Frame Styling Comparison" -width 500 -height 400]
set box [gcl::box -orientation vertical -spacing 30 \
    -style "box { padding: 40px; }"]
$win add $box

# ── 1. Standard Frame ───────────────────────────────────────────────────────
set frm1 [gcl::frame -label "User Details"]
set inner1 [gcl::box -orientation vertical -spacing 10 \
    -style "box { padding: 15px; }"]
$inner1 add [gcl::label -text "Name: John Doe" -xalign 0]
$inner1 add [gcl::label -text "Email: john@example.com" -xalign 0]
$frm1 configure -child $inner1
$box add $frm1

# ── 2. CSS Styled Frame ─────────────────────────────────────────────────────
set frm2 [gcl::frame -label "Security Settings" \
    -style "
    frame {
        border: 2px solid #007bff;
        border-radius: 12px;
        background-color: #f8f9fa;
        padding: 5px;
    }
    frame > box > label {
        color: #007bff;
        font-weight: bold;
        padding: 0 10px;
    }
    "]

set inner2 [gcl::box -orientation vertical -spacing 10 \
    -style "box { padding: 15px; }"]
$inner2 add [gcl::checkButton -text "Enable Two-Factor Authentication" -active 1]
$inner2 add [gcl::checkButton -text "Remember this device"]
$frm2 configure -child $inner2
$box add $frm2

$win show
gcl::mainLoop
