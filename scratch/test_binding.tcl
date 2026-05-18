
package require Gtk4Tcl
gcl::init

set cv [gcl::columnView]
set factory [gtk_ffi::call gtk_signal_list_item_factory_new pointer]

# Mock data_store
set lbl [gcl::label]
set ptr [gcl::get_ptr $lbl]
set ::gcl::data_store($ptr) [list $lbl {}]

# Mock v
set ::gcl::v { "Test Value" }

set script "%W configure -text \[lindex \$::gcl::v 0\]"

puts "Testing binding..."
# We need to mock a GtkListItem pointer. 
# Actually, we can't easily mock a pointer that GTK will accept in gtk_list_item_get_item.
# But we can test the logic in _cv_bind by calling it with a dummy pointer if we mock the FFI calls.

# Alternatively, just test the string map logic which is the suspect.
set child_cmd $lbl
set cv_cmd $cv
set list_item_ptr 0x1234
set tree_row 0
set item_obj 0x5678
set components {}

set map [list %W $child_cmd %c $cv_cmd %i $list_item_ptr %I [expr {$tree_row ? $tree_row : $item_obj}] %k [list $components]]
set final_script [string map $map $script]

puts "Generated script: $final_script"

if {[catch {uplevel #0 $final_script} err]} {
    puts "Error: $err"
} else {
    puts "Success!"
    puts "Label text: [$lbl cget -text]"
}
exit
