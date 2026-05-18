set auto_path [linsert $auto_path 0 [pwd]]
package require Gtk4Tcl
gcl::init
puts "TRYING gcl::sourceView..."
if {[catch {gcl::sourceView -showLineNumbers 1} err]} {
    puts "FAILED: $err"
} else {
    puts "SUCCESS: $err"
}
exit
