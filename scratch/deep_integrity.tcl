#!/usr/bin/tclsh
# deep_integrity_check.tcl

set auto_path [linsert $auto_path 0 [pwd]]
package require Gtk4Tcl

gcl::init

puts "--- Deep Integrity Check: List & Tree Binding ---"

# 1. Store Test
set store [gcl::listStore]
$store append "Record 1"
$store append "Record 2"
set count [$store count]
puts "Store Count: $count [expr {$count == 2 ? "OK" : "FAIL"}]"

# 2. Data Retrieval Test
# We need to get a pointer to one of the items.
# In gcl::listStore, items are GtkStringObjects.
set ptr [$store pointer]
set item [gtk_ffi::call g_list_model_get_item pointer pointer $ptr int 0]

if {$item == 0} {
    puts "ERROR: Failed to get item from store"
} else {
    puts "Item Pointer: $item"
    set data [gcl::_cv_get_data $item]
    puts "Retrieved Data: '$data' [expr {$data eq "Record 1" ? "OK" : "FAIL"}]"
}

# 3. Model Transformation Test (Filter)
proc filter_cb {item} {
    set d [gcl::_cv_get_data $item]
    return [string match "*2*" $d]
}
set filter [gcl::customFilter filter_cb]
set filterModel [gcl::filterListModel $store $filter]
set f_count [gtk_ffi::call g_list_model_get_n_items int pointer [$filterModel pointer]]
puts "Filtered Count (should be 1): $f_count [expr {$f_count == 1 ? "OK" : "FAIL"}]"

if {$f_count > 0} {
    set f_item [gtk_ffi::call g_list_model_get_item pointer pointer [$filterModel pointer] int 0]
    set f_data [gcl::_cv_get_data $f_item]
    puts "Filtered Data: '$f_data' [expr {$f_data eq "Record 2" ? "OK" : "FAIL"}]"
}

# 4. Tree Model Test
set root [gcl::listStore]
$root append "Root"
proc tree_cb {item} {
    set d [gcl::_cv_get_data $item]
    if {$d eq "Root"} {
        set child [gcl::listStore]
        $child append "Child 1"
        return [$child pointer]
    }
    return 0
}
set treeModel [gcl::treeListModel $root tree_cb]
set t_count [gtk_ffi::call g_list_model_get_n_items int pointer [$treeModel pointer]]
puts "Tree Model Count: $t_count"

if {$t_count > 0} {
    set t_item [gtk_ffi::call g_list_model_get_item pointer pointer [$treeModel pointer] int 0]
    set t_data [gcl::_cv_get_data $t_item]
    puts "Tree Root Data: '$t_data' [expr {$t_data eq "Root" ? "OK" : "FAIL"}]"
}

puts "--- Deep Integrity Check Complete ---"
exit 0
