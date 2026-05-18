package require Gtk4Tcl
gcl::init

set btn [gcl::button -text "Help Me"]
puts "Widget: [$btn type]"
puts "Description: [$btn description]"
puts "Options: [$btn options]"
puts "Commands: [$btn commands]"

set txt [gcl::text]
puts "\nWidget: [$txt type]"
puts "Description: [$txt description]"
puts "Commands: [$txt commands]"

exit
