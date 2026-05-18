#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [pwd]]
package require Gtk4Tcl
gcl::init

set cb [gcl::colorButton]
set ptr [$cb pointer]
puts "CSS Name: [gtk_ffi::call gtk_widget_get_css_name string pointer $ptr]"

# Check children
set child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
while {$child != 0} {
    puts "  Child CSS Name: [gtk_ffi::call gtk_widget_get_css_name string pointer $child]"
    set child [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $child]
}
exit
