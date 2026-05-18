package require Gtk4Tcl
set p [gtk_ffi::call gtk_window_new pointer]
puts "RETURNED: '$p'"
exit
