package require Gtk4Tcl
puts "CREATING WINDOW..."
set win [gcl::window -title "Test Window"]
puts "WINDOW CREATED."
$win show
puts "DONE"
exit
