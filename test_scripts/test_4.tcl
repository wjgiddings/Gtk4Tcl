#!/usr/bin/tclsh


set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

#puts [gcl::common]
#puts [gcl::textTag]
#puts [gcl::textMark]
