package require Gtk4Tcl; set win [gcl::window]; puts "Getting context..."; set ctx [gtk_ffi::call gtk_widget_get_style_context pointer pointer $win]; puts "Context: $ctx"; puts "SUCCESS"
