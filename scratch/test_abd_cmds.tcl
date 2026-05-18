package require Gtk4Tcl
gcl::init
set abd [gcl::aboutDialog]
puts "Commands: [$abd commands]"
$abd destroy
exit
