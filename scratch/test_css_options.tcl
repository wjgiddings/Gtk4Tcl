package require Gtk4Tcl
gcl::init
puts "Button CSS Options: [gcl::css checkButton]"
set btn [gcl::button]
puts "Instance CSS Options: [gcl::css $btn]"
exit
