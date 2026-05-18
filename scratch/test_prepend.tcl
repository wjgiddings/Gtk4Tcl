#!/usr/bin/tclsh
# test_prepend.tcl
lappend auto_path [file normalize [file join [file dirname [info script]] .. src]]
# Force load local version
source [file join [file dirname [info script]] .. src Gtk4Tcl.tcl]

set win [gcl::window -title "Prepend Test" -defaultSize {300 200}]
set b [gcl::box -orientation vertical -spacing 10]

$b add [gcl::label -text "Second (Added)"]
$b prepend [gcl::label -text "First (Prepended)"]
$b add [gcl::label -text "Third (Added)"]

$win configure -child $b
$win show

# After 2 seconds, prepend another one
after 2000 {
    $b prepend [gcl::label -text "Zero (Prepended Later)"]
}

after 4000 { exit }
gcl::mainLoop
