#!/usr/bin/tclsh
# Gtk4Tcl Demo: expander (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Expander Styling Comparison" -width 500 -height 400]
set outer [gcl::box -orientation vertical -spacing 20 \
    -style "box { padding: 30px; }"]
$win add $outer

# ── 1. Standard Expander ────────────────────────────────────────────────────
$outer add [gcl::label -text "<b>Standard Expander</b>" -useMarkup 1]
set exp1 [gcl::expander -label "Click to expand details"]
set content1 [gcl::label -text "Here are the standard details that were hidden." -wrap 1]
$exp1 configure -child $content1
$outer add $exp1

# ── 2. CSS Styled Expander ──────────────────────────────────────────────────
$outer add [gcl::label -text "<b>CSS Styled Expander (Themed)</b>" -useMarkup 1]
set exp2 [gcl::expander -label "Advanced System Settings" \
    -style "
    expander > box > label {
        color: #007bff;
        font-weight: bold;
        font-size: 16px;
    }
    expander > box {
        padding: 5px;
    }
    "]

set content2 [gcl::box -orientation vertical -spacing 10 \
    -style "
    box {
        background-color: #f1f3f5;
        border: 1px solid #dee2e6;
        border-radius: 8px;
        padding: 15px;
        margin-top: 5px;
    }"]
$content2 add [gcl::checkButton -text "Enable Background Sync" -active 1]
$content2 add [gcl::checkButton -text "Automatic Updates"]
$content2 add [gcl::button -text "Reset to Defaults"]

$exp2 configure -child $content2
$outer add $exp2

$win show
gcl::mainLoop
