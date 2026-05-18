#!/usr/bin/tclsh
set project_root [file normalize [file join [file dirname [info script]] .. ..]]
set auto_path [linsert $auto_path 0 $project_root]
package require Gtk4Tcl
puts "Package loaded."
gcl::init
puts "Init complete."
gcl::mainLoop
