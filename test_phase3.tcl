#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize .]]
package require Gtk4Tcl
gcl::init

puts "--- Version Info ---"
puts [gcl::version]

puts "\n--- Constants Check ---"
puts "GL_COLOR_BUFFER_BIT: $::GL_COLOR_BUFFER_BIT"
puts "GTK_ORIENTATION_VERTICAL: $::GTK_ORIENTATION_VERTICAL"
puts "gcl::const::TRIANGLES: $::gcl::const::TRIANGLES"

puts "\n--- Diagnostic Toggles ---"
puts "Signal Trace: [gcl::signalTrace]"
puts "Error Monitor: [gcl::errorMonitor]"

puts "\n--- FFI Bridge Check ---"
puts "FFI Version: [gtk_ffi::version]"

exit
