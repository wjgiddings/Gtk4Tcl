package require Gtk4Tcl
gcl::init

set win [gcl::window -data HIDEHI -title "Geometry Test" -geometry {10 20 500 400}]
$win show

# Check geometry after show (should be around 500x400)
after 500 {
    set geo [$win cget -geometry]
    puts "Window geometry: $geo"
    
    puts "Reconfiguring geometry to 300x200..."
    $win configure -geometry {0 0 300 200}
    
    after 500 {
        set geo2 [$win cget -geometry]
        puts "Updated geometry: $geo2"
        puts [$win cget -data]
        #exit
    }
}

gcl::mainLoop
