set auto_path [list [pwd] {*}$auto_path]
puts "Auto path: $auto_path"
puts "Package Gtk4Tcl ifneeded: [package ifneeded Gtk4Tcl 1.0.0]"
package require Gtk4Tcl
gcl::init

set src [gcl::sourceView]
if {[catch {$src configure -scheme "oblivion"} err]} {
    puts "Error setting scheme: $err"
} else {
    puts "Scheme set successfully"
}

exit
