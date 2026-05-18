# test_kf.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] src]]]
package require Gtk4Tcl
gcl::init
set kf [gtk_ffi::call g_key_file_new pointer]
puts "KF: $kf"
if {$kf != 0} {
    gtk_ffi::call g_key_file_unref void pointer $kf
}
