set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .]]]
package require Gtk4Tcl
gcl::init
set f [open "test.svg" w]
puts $f {<svg width="100" height="100"><circle cx="50" cy="50" r="40" stroke="green" stroke-width="4" fill="yellow" /></svg>}
close $f
set p [gtk_ffi::call gdk_pixbuf_new_from_file pointer string "test.svg" pointer 0]
puts "PIXBUF_PTR: $p"
file delete "test.svg"
exit
