#!/usr/bin/tclsh
# demos/shuttle_demo.tcl

# Add the project root to auto_path to find the Gtk4Tcl package
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Build UI ---
set win [gcl::window -title "Gtk4Tcl | Shuttle Widget Demo" -width 600 -height 400]
$win configure -onClose { exit }

# Header
set vbox [gcl::box -orientation vertical -spacing 0]
set header [gcl::box -orientation horizontal -style "box { background: #34495e; padding: 20px; color: white; }"]
set titleLbl [gcl::label -text "<b>Manage Group Members</b>" -useMarkup 1 -style "label { font-size: 1.4em; color: white; }"]
$header add $titleLbl
$vbox add $header

# Instantiate the Shuttle
set available {
    "Alice Green" "Bob Miller" "Catherine Hill" "David Wilson" 
    "Ella Davis" "Frank Garcia" "Grace Lee" "Harry Wright" 
    "Isla Adams" "Jack Bennett" "Karen Lewis"
}

set accepted {
    "Michael Brown" "Sarah Chen"
}

# The shuttle command returns a list: { rootBox get_accepted_cmd }
set res [gcl::shuttle -available $available -accepted $accepted]
set shuttle_ui [lindex $res 0]
set get_accepted_cmd [lindex $res 1]

$vbox add $shuttle_ui

# Footer Controls
set footer [gcl::box -orientation horizontal -spacing 10 -halign end -style "box { padding: 10px; }"]
set btnPrint [gcl::button -label "Print Accepted to Console"]
$btnPrint configure -onClicked [list apply {{get_cmd} {
    set current [$get_cmd]
    puts "--- Current Accepted Items ---"
    foreach item $current {
        puts "  * $item"
    }
    puts "------------------------------"
}} $get_accepted_cmd]

$footer add $btnPrint
$vbox add $footer

$win add $vbox
$win show

gcl::mainLoop
