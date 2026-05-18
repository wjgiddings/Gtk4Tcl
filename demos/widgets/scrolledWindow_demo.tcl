#!/usr/bin/tclsh
# Gtk4Tcl Demo: scrolledWindow (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "ScrolledWindow Styling Comparison" -width 600 -height 400]
set box [gcl::box -orientation horizontal -spacing 20 -homogeneous 1 \
    -style "box { padding: 20px; }"]
$win add $box

# ── 1. Standard ScrolledWindow ──────────────────────────────────────────────
set col1 [gcl::box -orientation vertical -spacing 10]
$col1 add [gcl::label -text "<b>Standard ScrolledWindow</b>" -useMarkup 1]
set scr1 [gcl::scrolledWindow -scrollbar automatic]
set lbl1 [gcl::label -text [string repeat "This is a lot of text to force scrollbars to appear. " 50] -wrap 1]
$scr1 configure -child $lbl1
$col1 add $scr1 -expand 1 -fill 1
$box add $col1

# ── 2. CSS Styled ScrolledWindow ────────────────────────────────────────────
set col2 [gcl::box -orientation vertical -spacing 10]
$col2 add [gcl::label -text "<b>CSS Styled (Dark Theme)</b>" -useMarkup 1]
set scr2 [gcl::scrolledWindow -scrollbar automatic \
    -style "
    scrolledwindow {
        background-color: #1e1e2e;
        border: 2px solid #313244;
        border-radius: 12px;
    }
    /* Styling the viewport */
    viewport {
        background-color: #1e1e2e;
    }
    /* Styling the scrollbars */
    scrollbar.vertical slider {
        background-color: #b4befe;
        min-width: 8px;
        border-radius: 4px;
    }
    scrollbar.vertical trough {
        background-color: #313244;
        border-radius: 4px;
    }
    "]

set lbl2 [gcl::label -text [string repeat "<span color='#cdd6f4'>Modern scrollable area with custom themed bars. </span>" 50] -useMarkup 1 -wrap 1]
$scr2 configure -child $lbl2
$col2 add $scr2 -expand 1 -fill 1
$box add $col2

$win show
gcl::mainLoop
