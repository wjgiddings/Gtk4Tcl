#!/usr/bin/tclsh
# Gtk4Tcl Demo: paned (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Paned Styling Comparison" -width 700 -height 320]
set outer [gcl::box -orientation vertical -spacing 10 \
    -style "box { padding: 15px; }"]
$win add $outer

$outer add [gcl::label -text "<b>Standard Paned (horizontal, -position 200):</b>" -useMarkup 1]

# 1. Standard Paned
# A horizontal split pane with initial divider position
set pan1 [gcl::paned -orientation 0 -position 0.3]
set left_box [gcl::box -orientation vertical -spacing 5 \
    -style "box { padding: 10px; }"]
$left_box add [gcl::label -text "<b>Left Panel</b>" -useMarkup 1]
$left_box add [gcl::button -text "Action 1"]
$left_box add [gcl::button -text "Action 2"]
set right_box [gcl::box -orientation vertical -spacing 5 \
    -style "box { padding: 10px; }"]
$right_box add [gcl::label -text "<b>Right Panel</b>" -useMarkup 1]
$right_box add [gcl::label -text "Detail content appears here." -wrap 1]
$pan1 add $left_box
$pan1 add $right_box

$outer add $pan1 -expand 1 -fill 1

$outer add [gcl::label -text "<b>CSS Styled Paned (dark sidebar):</b>" -useMarkup 1]

# 2. CSS Styled Paned
# Dark sidebar + light content area
set pan2 [gcl::paned -orientation 0 -position 0.25 \
    -style "
    paned {
        background-color: #f8f9fa;
    }
    paned separator {
        background-color: #dee2e6;
        min-width: 4px;
    }
    paned separator:hover {
        background-color: #007bff;
    }"]
set sidebar [gcl::box -orientation vertical -spacing 8 \
    -style "box { background-color: #212529; padding: 16px; }"]
$sidebar add [gcl::label -text "<span color='white'><b>Sidebar</b></span>" -useMarkup 1]
$sidebar add [gcl::button -text "Dashboard" \
    -style "button label { text-align: left; } button { background: transparent; color: #adb5bd; border: none; }"]
$sidebar add [gcl::button -text "Projects" \
    -style "button label { text-align: left; } button { background: transparent; color: #adb5bd; border: none; }"]
$sidebar add [gcl::button -text "Reports" \
    -style "button label { text-align: left; } button { background: transparent; color: #adb5bd; border: none; }"]
set content [gcl::box -orientation vertical -spacing 8 \
    -style "box { background-color: #ffffff; padding: 20px; }"]
$content add [gcl::label -text "<b>Main Content Area</b>" -useMarkup 1]
$content add [gcl::label -text "Select an item from the sidebar to get started." -wrap 1]
$pan2 add $sidebar
$pan2 add $content

$outer add $pan2 -expand 1 -fill 1

$win show
gcl::mainLoop
