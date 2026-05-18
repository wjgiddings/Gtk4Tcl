package require Gtk4Tcl; set win [gcl::window]; puts "Setting visible..."; gtk_ffi::call gtk_widget_set_visible void pointer $win bool 1; puts "SUCCESS"
