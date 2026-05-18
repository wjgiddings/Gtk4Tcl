# Final Integrity Check for Gtk4Tcl List/Tree Modernization
set src_dir [file join [file dirname [info script]] ../src]
set auto_path [linsert $auto_path 0 [file join [file dirname [info script]] ..]]

puts "--- Gtk4Tcl Final Integrity Check ---"

# 1. Load Package
if {[catch {package require Gtk4Tcl} msg]} {
    puts "FAIL: Package load error: $msg"
    exit 1
}
puts "Package Gtk4Tcl [package present Gtk4Tcl] loaded successfully."

# 2. Check FFI Commands
set ffi_cmds {gtk_ffi::get_tree_cb gtk_ffi::new_async_data gtk_ffi::get_async_cb}
foreach cmd $ffi_cmds {
    if {[info commands $cmd] eq ""} {
        puts "FAIL: Required FFI command '$cmd' missing."
        exit 1
    }
}
puts "FFI commands verified."

# 3. Check GCL Models
set gcl_cmds {gcl::listStore gcl::selectionModel gcl::treeListModel gcl::stringSorter}
foreach cmd $gcl_cmds {
    if {[info commands $cmd] eq ""} {
        puts "FAIL: Required GCL command '$cmd' missing (Check Gtk4Tcl_List.tcl loading)."
        exit 1
    }
}
puts "GCL data models verified."

# 4. Functional Test: listStore
set lst [gcl::listStore]
$lst append "Test Record"
if {[$lst count] != 1 || [$lst get 0] ne "Test Record"} {
    puts "FAIL: listStore functional failure."
    exit 1
}
$lst destroy
puts "Functional test (listStore) PASSED."

# 5. Functional Test: columnView configure
set win [gcl::window -title "Test"]
set cv [gcl::columnView -model [gcl::selectionModel [gcl::listStore] single]]
if {[catch {$cv addColumn "Test" -resizable 1 -expand 1} msg]} {
    puts "FAIL: columnView addColumn failure: $msg"
    exit 1
}
$win destroy
puts "Functional test (columnView) PASSED."

puts "--- ALL INTEGRITY CHECKS PASSED ---"
exit 0
