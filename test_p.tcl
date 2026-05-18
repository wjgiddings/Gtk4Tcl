package require Gtk4Tcl; puts "Creating provider..."; set p [gtk_ffi::call gtk_css_provider_new pointer]; puts "Provider: $p"; gtk_ffi::call g_object_unref void pointer $p; puts "SUCCESS"
