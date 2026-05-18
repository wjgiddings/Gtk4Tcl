#!/usr/bin/tclsh
# Gtk4Tcl Demo: aspectFrame (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "AspectFrame Styling Comparison" -width 600 -height 400]
set outer [gcl::box -orientation horizontal -spacing 30 \
    -style "box { padding: 30px; }"]
$win add $outer

# ── 1. Standard AspectFrame (1:1 Ratio) ─────────────────────────────────────
set col1 [gcl::box -orientation vertical -spacing 10]
$col1 add [gcl::label -text "<b>1:1 Aspect Ratio</b>" -useMarkup 1]
set asp1 [gcl::aspectFrame -ratio 1.0 -obeyChild 0]
set box1 [gcl::box -style "box { background-color: #dee2e6; }"]
$asp1 configure -child $box1
$col1 add $asp1 -expand 1 -fill 1
$outer add $col1 -expand 1 -fill 1

# ── 2. CSS Styled AspectFrame (16:9 Ratio) ──────────────────────────────────
set col2 [gcl::box -orientation vertical -spacing 10]
$col2 add [gcl::label -text "<b>16:9 Aspect Ratio (Styled)</b>" -useMarkup 1]
set asp2 [gcl::aspectFrame -ratio 1.77 -obeyChild 0 \
    -style "
    aspectframe {
        background-color: #212529;
        border: 2px solid #343a40;
        border-radius: 8px;
        padding: 10px;
    }"]

set box2 [gcl::box -orientation vertical -spacing 10 \
    -style "box { background-color: #000; border-radius: 4px; }"]
$box2 add [gcl::label -text "<span color='#00ff00' font='monospace'>Video Stream 1080p</span>" -useMarkup 1 -halign 3 -valign 3]

$asp2 configure -child $box2
$col2 add $asp2 -expand 1 -fill 1
$outer add $col2 -expand 1 -fill 1

$win show
gcl::mainLoop
