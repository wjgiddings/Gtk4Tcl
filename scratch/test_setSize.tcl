package require Gtk4Tcl
gcl::init

puts "Creating window with -setSize 0.5 (Half Screen)..."
set win [gcl::window -setSize 0.5]
$win show

after 1000 {
    set geo [$win cget -geometry]
    puts "Window geometry after -setSize 0.5: $geo"
    
    puts "Display: [$win cget -screen]"
    exit
}

gcl::mainLoop
