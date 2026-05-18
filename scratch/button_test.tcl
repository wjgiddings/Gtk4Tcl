#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. src]]]
package require Gtk4Tcl 0.9.0
gcl::init

set win [gcl::window -title "Button Test"]
set btn [gcl::button -label "Click Me" -onClicked { 
    puts "SUCCESS: Callback is running!"
    %W configure -label "I was clicked!" 
    %w configure -title "Button was clicked!"
}]
$win add $btn
$win show
gcl::mainLoop
