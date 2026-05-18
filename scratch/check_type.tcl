package require Gtk4Tcl
set type_id [gtk_ffi::call webkit_web_view_get_type long]
puts "EXPECTED TYPE ID: $type_id"
set ptr [gtk_ffi::call webkit_web_view_new pointer]
puts "INSTANCE PTR: $ptr"
# In GObject, the first member of an instance is a pointer to the class
# And the first member of a class is the GType.
# But actually, there is a macro G_TYPE_FROM_INSTANCE
# Since I can peek memory:
set class_ptr [gtk_ffi::peek $ptr 0 pointer]
set actual_type_id [gtk_ffi::peek $class_ptr 0 pointer]
puts "ACTUAL TYPE ID: $actual_type_id"
if {$type_id == $actual_type_id} {
    puts "SUCCESS: Type IDs match!"
} else {
    puts "FAILURE: Type IDs mismatch!"
}
