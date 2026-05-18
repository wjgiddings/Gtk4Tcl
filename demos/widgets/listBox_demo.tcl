#!/usr/bin/tclsh
# Gtk4Tcl Demo: listBox (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "ListBox Styling Comparison" -width 600 -height 400]
set outer [gcl::box -orientation horizontal -spacing 20 \
    -style "box { padding: 30px; }"]
$win add $outer

# ── 1. Standard ListBox ─────────────────────────────────────────────────────
set col1 [gcl::box -orientation vertical -spacing 10]
$col1 add [gcl::label -text "<b>Standard ListBox</b>" -useMarkup 1]
set lsb1 [gcl::listBox -selectionMode 1 -showSeparators 1] ;# 1 = single
foreach item {"Apple" "Banana" "Cherry" "Date" "Elderberry"} {
    $lsb1 add [gcl::label -text $item -xalign 0]
}
$col1 add $lsb1 -expand 1 -fill 1
$outer add $col1 -expand 1 -fill 1

# ── 2. CSS Styled ListBox ───────────────────────────────────────────────────
set col2 [gcl::box -orientation vertical -spacing 10]
$col2 add [gcl::label -text "<b>CSS Styled ListBox (Dark)</b>" -useMarkup 1]
set lsb2 [gcl::listBox -selectionMode 1 \
    -style "
    list {
        background-color: #1e1e2e;
        border-radius: 12px;
        border: 1px solid #313244;
        padding: 5px;
    }
    list row {
        color: #cdd6f4;
        padding: 10px 15px;
        margin: 2px 0;
        border-radius: 8px;
    }
    list row:hover {
        background-color: #313244;
    }
    list row:selected {
        background-color: #b4befe;
        color: #1e1e2e;
    }
    "]

foreach item {"Setting Alpha" "Setting Beta" "Setting Gamma" "Setting Delta"} {
    $lsb2 add [gcl::label -text $item -xalign 0]
}
$col2 add $lsb2 -expand 1 -fill 1
$outer add $col2 -expand 1 -fill 1

$win show
gcl::mainLoop
