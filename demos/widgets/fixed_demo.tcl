set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: GtkFixed (Absolute Layout) ---

set win [gcl::window -title "GtkFixed Layout Demo" -width 600 -height 400]
set fxd [gcl::fixed]

set btn1 [gcl::button -text "Button at (50, 80)"]
set btn2 [gcl::button -text "Button at (300, 200)"]
set btn_rand [gcl::button -text "Move Me Randomly!"]

$fxd put $btn1 50.0 80.0
$fxd put $btn2 300.0 200.0
$fxd put $btn_rand 150.0 120.0

$btn_rand configure -onClicked [list apply {{fxd btn} {
    set rx [expr {rand() * 400}]
    set ry [expr {rand() * 280}]
    puts "Moving button to ($rx, $ry)"
    $fxd move $btn $rx $ry
}} $fxd $btn_rand]

$win configure -child $fxd
$win show
gcl::mainLoop
