set auto_path [linsert $auto_path 0 [file normalize [pwd]]]
package require Gtk4Tcl
gcl::init
set s [gcl::shortcutsWindow]
puts "swin pointer: [$s pointer]"
puts "calling present..."
$s present
puts "done present."
exit 0
