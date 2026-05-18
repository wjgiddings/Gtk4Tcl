package require Gtk4Tcl; set win [gcl::window]; puts "Getting display..."; set disp [gtk_ffi::call gtk_widget_get_display pointer pointer $win]; puts "Display: $disp"; puts "SUCCESS"
