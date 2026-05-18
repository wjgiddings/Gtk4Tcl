package require Gtk4Tcl
gcl::init

set win [gcl::window -title "Entry %v Test"]
set ent [gcl::entry -onActivate { puts "Activated with value: %v" }]
$win add $ent
$win show

puts "Type something in the entry and press Enter..."
gcl::mainLoop
