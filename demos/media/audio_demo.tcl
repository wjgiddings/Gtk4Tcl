#!/usr/bin/tclsh
# Gtk4Tcl Demo: Audio Player Widget

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "GtkAudio Demo" -width 400 -height 200]
set box [gcl::box -orientation vertical -spacing 10 -style "box { padding: 20px; }"]
$win add $box

$box add [gcl::label -text "GtkAudio Widget" -style "label { font-size: 24px; font-weight: bold; }"]

# Create an audio widget (which is effectively a GtkVideo without display in GTK4)
set aud [gcl::audio -autoplay 1 -loop 1]
$box add $aud -expand 1 -fill 1

# Controls
set ctrl_box [gcl::box -orientation horizontal -spacing 10 -align center]
$ctrl_box add [gcl::button -text "Load Audio..." -onClicked {
    set res [gcl::fileDialog -parent $win -title "Select Audio File"]
    if {$res ne ""} {
        $aud configure -filename $res
    }
}]

$ctrl_box add [gcl::button -text "Play" -onClicked "$aud play"]
$ctrl_box add [gcl::button -text "Pause" -onClicked "$aud pause"]
$ctrl_box add [gcl::button -text "Stop" -onClicked "$aud stop"]

$box add $ctrl_box -expand 0 -fill 0 -align center

$win show
gcl::mainLoop
