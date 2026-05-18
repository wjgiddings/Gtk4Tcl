#!/usr/bin/tclsh
# test_baseline.tcl
lappend auto_path [file normalize [file join [file dirname [info script]] .. src]]
source [file join [file dirname [info script]] .. src Gtk4Tcl.tcl]

set win [gcl::window -title "Baseline Test"]
set b [gcl::box -orientation horizontal -spacing 10]

# Set baseline to center
$b baseline center
puts "Current baseline: [$b baseline]"

# Add widgets with different sizes to see baseline effect
$b add [gcl::label -text "Large"]
$b add [gcl::label -text "Small"]

$win configure -child $b
$win show

after 2000 {
    puts "Changing baseline to bottom..."
    $b baseline bottom
    puts "Current baseline: [$b baseline]"
}

after 4000 { exit }
gcl::mainLoop
