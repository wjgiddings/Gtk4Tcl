#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl
gcl::init
puts "GTK Version: [gtk_ffi::call gtk_get_major_version uint].[gtk_ffi::call gtk_get_minor_version uint].[gtk_ffi::call gtk_get_micro_version uint]"
