#!/usr/bin/tclsh
# Test -child option for window

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set b [gcl::box -orientation vertical]
$b add [gcl::label -text "Hello from -child!"]

set win [gcl::window -title "Window Child Test" -child $b]
$win show
gcl::mainLoop
