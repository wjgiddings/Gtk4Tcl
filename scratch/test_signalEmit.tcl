package require Gtk4Tcl
gcl::init
set win [gcl::window -title "signalEmit Test"]
set btn [gcl::button -text "Click Me" -onClicked { puts "SIGNAL RECEIVED!" }]
$win add $btn
$win show
after 1000 {
    puts "Emitting 'clicked' signal..."
    gcl::signalEmit $btn "clicked"
}
after 2000 { exit }
gcl::mainLoop
