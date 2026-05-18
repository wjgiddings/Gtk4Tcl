package require Gtk4Tcl
gcl::init

set btn [gcl::button -text "Test"]
puts "Testing valid command: [$btn type]"
puts "Testing invalid command..."
if {[catch {$btn undo} err]} {
    puts "Caught expected error: $err"
} else {
    puts "Error: invalid command 'undo' on button did not fail!"
}
exit
