set auto_path [list [pwd] {*}$auto_path]
package require Gtk4Tcl
gcl::init

set win [gcl::window -title "Export Test" -width 400 -height 300]
set box [gcl::box -orientation vertical -spacing 10]
$win add $box

set btn [gcl::button -text "Click Me"]
$btn signal_connect clicked {} { puts "Clicked!" }
$box add $btn

set entry [gcl::entry -text "Hello"]
$box add $entry

puts "Generating XML..."
set xml [gcl::export_xml $win]
puts "--- XML START ---"
puts $xml
puts "--- XML END ---"

exit
