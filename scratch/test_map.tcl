set root_dir [file normalize [file join [file dirname [info script]] ..]]
set auto_path [linsert $auto_path 0 $root_dir]
source [file join $root_dir src Gtk4Tcl.tcl]
gcl::init

set win [gcl::window -title "Map Test" -width 800 -height 600]
set box [gcl::box -orientation "horizontal"]
set src [gcl::sourceView -showLineNumbers 1 -hexpand 1]
$src insert 0 "Line 1\nLine 2\nLine 3\nLine 4\nLine 5"

set map [gcl::sourceMap -view $src -hexpand 0]

$box append $src
$box append $map
$win configure -child $box
puts "Map view is: [$map cget -view]"
