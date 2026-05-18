#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file join [file dirname [info script]] ..]]
package require Gtk4Tcl
puts "Gtk4Tcl version: [package present Gtk4Tcl]"
puts "Gtk4Tcl path: [info script]"
# Wait, 'info script' shows the current script. 
# I want the path of the package.
puts "Gtk4Tcl file: [lindex [package ifneeded Gtk4Tcl [package present Gtk4Tcl]] 1]"
puts "gcl procs: [lsort [info procs gcl::*]]"
exit
