#!/usr/bin/tclsh
# Gtk4Tcl Demo: flowBox (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "FlowBox Styling Comparison" -width 600 -height 450]
set outer [gcl::box -orientation vertical -spacing 20 \
    -style "box { padding: 30px; }"]
$win add $outer

# ── 1. Standard FlowBox ─────────────────────────────────────────────────────
$outer add [gcl::label -text "<b>Standard FlowBox</b>" -useMarkup 1]
set flb1 [gcl::flowBox -columnSpacing 10 -rowSpacing 10 -minChildrenPerLine 3]
foreach i {1 2 3 4 5 6} {
    $flb1 add [gcl::button -text "Item $i"]
}
$outer add $flb1

# ── 2. CSS Styled FlowBox ───────────────────────────────────────────────────
$outer add [gcl::label -text "<b>CSS Styled FlowBox (Photo Grid)</b>" -useMarkup 1]
set flb2 [gcl::flowBox -columnSpacing 15 -rowSpacing 15 -minChildrenPerLine 3 \
    -style "
    flowbox {
        background-color: #f1f3f5;
        padding: 20px;
        border-radius: 16px;
        border: 1px dashed #ced4da;
    }
    flowboxchild {
        padding: 0;
        border-radius: 12px;
        transition: transform 0.2s;
    }
    flowboxchild:hover {
        transform: scale(1.05);
    }
    "]

foreach i {1 2 3 4 5 6} {
    set box [gcl::box -orientation vertical \
        -style "box { background: #3498db; min-width: 80px; min-height: 80px; border-radius: 12px; border: 2px solid white; box-shadow: 0 4px 8px rgba(0,0,0,0.1); }"]
    $box add [gcl::label -text "<span color='white'><b>$i</b></span>" -useMarkup 1 -halign 3 -valign 3]
    $flb2 add $box
}
$outer add $flb2

$win show
gcl::mainLoop
