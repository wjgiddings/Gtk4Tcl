#!/usr/bin/tclsh
# Gtk4Tcl Demo: Bare-bones fileDialog test

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Bare-Bones Test"]
$win show

after 1000 {
    puts "BARE-TEST: Creating dialog..."
    set ptr [gtk_ffi::call gtk_file_dialog_new pointer]
    set cb_ptr [gtk_ffi::get_async_cb]
    set data_ptr [gtk_ffi::new_async_data {puts "BARE-CALLBACK"; set ::done 1}]
    
    puts "BARE-TEST: Opening dialog..."
    gtk_ffi::call gtk_file_dialog_open void pointer $ptr pointer [$win pointer] pointer 0 pointer $cb_ptr pointer $data_ptr
}

vwait done
puts "BARE-DONE"
exit
