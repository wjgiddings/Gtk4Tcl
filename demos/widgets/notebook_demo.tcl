#!/usr/bin/tclsh
# Gtk4Tcl Demo: notebook (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Notebook Styling Comparison" -width 600 -height 320]
set outer [gcl::box -orientation horizontal -spacing 20 \
    -style "box { padding: 20px; }"]
$win add $outer

# 1. Standard Notebook
# Uses -showTabs and -scrollable options
set nb1 [gcl::notebook -showTabs 1 -scrollable 1]
$nb1 add [gcl::label -text "Welcome to Page One" -wrap 1] -label "Home"
$nb1 add [gcl::label -text "Settings content would go here." -wrap 1] -label "Settings"
$nb1 add [gcl::label -text "About this application." -wrap 1] -label "About"

# 2. CSS Styled Notebook
# Dark theme with coloured active tab indicator
set nb2 [gcl::notebook -showTabs 1 \
    -style "
    notebook {
        background-color: #1a1a2e;
    }
    notebook > header {
        background-color: #16213e;
        border-bottom: 2px solid #0f3460;
        padding: 4px;
    }
    notebook > header tabs tab {
        color: #a8b2d8;
        padding: 8px 20px;
        border-radius: 6px 6px 0 0;
        font-weight: 600;
    }
    notebook > header tabs tab:checked {
        background-color: #0f3460;
        color: #e94560;
        border-bottom: 3px solid #e94560;
    }
    notebook > stack {
        background-color: #1a1a2e;
        color: #a8b2d8;
        padding: 20px;
    }"]
$nb2 add [gcl::label -text "<span color='#a8b2d8'>Welcome to the dark theme!</span>" -useMarkup 1 -wrap 1] -label "Home"
$nb2 add [gcl::label -text "<span color='#a8b2d8'>Dark settings panel.</span>" -useMarkup 1 -wrap 1] -label "Settings"
$nb2 add [gcl::label -text "<span color='#a8b2d8'>About this app.</span>" -useMarkup 1 -wrap 1] -label "About"

$outer add $nb1 -expand 1 -fill 1
$outer add $nb2 -expand 1 -fill 1

$win show
gcl::mainLoop
