package require Gtk4Tcl
gcl::init
set txt [gcl::text]
gcl::css set $txt -data "textview { color: blue; }"
puts "CSS applied successfully."
exit
