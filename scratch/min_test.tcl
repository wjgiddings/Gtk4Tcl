package require Gtk4Tcl
puts "CREATING WEBVIEW..."
set ptr [gtk_ffi::call webkit_web_view_new pointer]
puts "PTR: $ptr"
exit
