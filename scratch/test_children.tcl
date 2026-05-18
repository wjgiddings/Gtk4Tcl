lappend auto_path [pwd]
package require Gtk4Tcl
gcl::init

set box [gcl::box]
set b1 [gcl::button -text "B1"]
set b2 [gcl::button -text "B2"]
$box add $b1
$box add $b2

set ptr [$box pointer]
set child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
while {$child != 0} {
    puts "Child pointer: $child ([gtk_ffi::get_type_name $child])"
    set child [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $child]
}

exit
