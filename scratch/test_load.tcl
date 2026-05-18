set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]] [file normalize [file join [file dirname [info script]] ../src]]]
package require Gtk4Tcl
puts "Loaded Gtk4Tcl"
puts "gcl::webView exists: [info commands gcl::webView]"
puts "gcl::video exists: [info commands gcl::video]"
exit
