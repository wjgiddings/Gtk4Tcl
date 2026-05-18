package require Gtk4Tcl
puts "Creating window..."
set win [gcl::window -title "CSS Test"]
puts "Applying CSS..."
gcl::apply_css $win "window { background-color: red; }"
puts "CSS Applied. Showing window..."
$win show
puts "Window shown. Waiting..."
after 500 { puts "SUCCESS"; exit }
gcl::mainLoop
