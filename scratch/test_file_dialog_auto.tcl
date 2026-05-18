#!/usr/bin/tclsh
# Gtk4Tcl Demo: Auto-test fileDialog

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Auto-Test File Dialog" -width 400 -height 250]
$win show

after 2000 {
    puts "AUTO-START: Opening fileDialog..."
    set res [gcl::fileDialog \
        -parent $win \
        -title "Auto-Test Open" \
        -initialFolder [pwd]]
    puts "AUTO-RESULT: $res"
    exit
}

gcl::mainLoop
