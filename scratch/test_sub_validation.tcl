package require Gtk4Tcl
gcl::init

set txt [gcl::text]
puts "Testing valid sub-command: $txt tag create myTag"
$txt tag create myTag -background red

puts "Testing invalid sub-command: $txt tag invalidSub"
if {[catch {$txt tag invalidSub} err]} {
    puts "Caught expected error: $err"
} else {
    puts "Error: invalid sub-command did not fail!"
}
exit
