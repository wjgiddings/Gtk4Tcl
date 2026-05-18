lappend auto_path [pwd]
package require Gtk4Tcl
gcl::init

set b [gcl::button]
set ptr [$b pointer]
puts "Widget: $b"
puts "Pointer: $ptr"
puts "Type: [$b type]"
puts "Class: [gtk_ffi::get_type_name $ptr]"

exit
