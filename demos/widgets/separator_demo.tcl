#!/usr/bin/tclsh
# Gtk4Tcl Demo: separator (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Separator Styling Comparison" -width 400 -height 300]
set box [gcl::box -orientation vertical -spacing 20 \
    -style "box { padding: 40px; }"]
$win add $box

# ── 1. Standard Separator ───────────────────────────────────────────────────
$box add [gcl::label -text "<b>Standard Separator</b>" -useMarkup 1]
$box add [gcl::separator -orientation 0] ;# 0 = horizontal

# ── 2. CSS Styled Separator ─────────────────────────────────────────────────
$box add [gcl::label -text "<b>CSS Styled (Thick &amp; Coloured)</b>" -useMarkup 1]
set sep1 [gcl::separator -orientation 0 \
    -style "
    separator {
        background-color: #007bff;
        min-height: 4px;
        margin: 10px 0;
        border-radius: 2px;
    }
    "]
$box add $sep1

# ── 3. CSS Styled (Gradient) ────────────────────────────────────────────────
$box add [gcl::label -text "<b>CSS Styled (Gradient)</b>" -useMarkup 1]
set sep2 [gcl::separator -orientation 0 \
    -style "
    separator {
        background: linear-gradient(to right, transparent, #6f42c1, transparent);
        min-height: 2px;
        margin: 10px 0;
    }
    "]
$box add $sep2

$win show
gcl::mainLoop
