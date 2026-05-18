package require Gtk4Tcl
gcl::init
set btn [gcl::button]
puts "Node: [gcl::css node $btn]"
puts "Blueprint:\n[gcl::css blueprint aspectFrame]"
exit
