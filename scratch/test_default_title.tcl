package require Gtk4Tcl
gcl::init

# Create window WITHOUT -title
set win [gcl::window]
set title [$win cget -title]
puts "Default window title: '$title'"

$win show
after 1000 { exit }
gcl::mainLoop
