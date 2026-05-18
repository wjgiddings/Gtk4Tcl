package require Gtk4Tcl
puts "Package version: [package present Gtk4Tcl]"
set gtype [gtk_ffi::call g_type_from_name long string "GObject"]
puts "GObject GType: $gtype"
if {$gtype == 0} {
    puts "Trying g_object_get_type..."
    puts "GObject GType: [gtk_ffi::call g_object_get_type long]"
}
set store [gcl::listStore]
puts "Store command created: $store"
$store append "Test"
puts "Store count: [$store count]"
