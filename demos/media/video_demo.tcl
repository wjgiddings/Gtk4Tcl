#!/usr/bin/tclsh
# Gtk4Tcl Demo: Video Widget

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "GtkVideo Demo" -width 600 -height 500]
set box [gcl::box -orientation vertical -spacing 10 -style "box { padding: 20px; }"]
$win add $box

$box add [gcl::label -text "GtkVideo Widget" -style "label { font-size: 24px; font-weight: bold; }"]

# Create a video widget
set vid [gcl::video -autoplay 1 -loop 1 -style "video { background: black; }"]
$box add $vid -expand 1 -fill 1

# Controls
set ctrl_box [gcl::box -orientation horizontal -spacing 10]
$ctrl_box add [gcl::button -text "Load Video..." -onClicked {
    set res [gcl::fileDialog -parent $win -title "Select Video"]
    if {$res ne ""} {
        $vid configure -filename $res
    }
}]

$ctrl_box add [gcl::button -text "Play" -onClicked "$vid play"]
$ctrl_box add [gcl::button -text "Pause" -onClicked "$vid pause"]
$ctrl_box add [gcl::button -text "Stop" -onClicked "$vid stop"]

$box add $ctrl_box -expand 0 -fill 0 -align center

$win show
gcl::mainLoop
