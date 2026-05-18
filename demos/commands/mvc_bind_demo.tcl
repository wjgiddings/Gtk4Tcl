#!/usr/bin/tclsh
# Gtk4Tcl Demo: MVC Data Binding (gcl::bind)
# Demonstrates automatic UI updates when Tcl variables change.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "MVC Binding Demo" -width 400 -height 500]
set box [gcl::box -orientation vertical -spacing 15 -style "box { padding: 20px; }"]
$win add $box

$box add [gcl::label -text "<b>Dynamic Item List</b>" -useMarkup 1]

# 1. The Data Model
set myItems { "Initialize System" "Calibrate Sensors" "Link Comms" }

# 2. The View (ListBox)
set lsb [gcl::listBox -showSeparators 1 -selectionMode 1]
$box add [gcl::scrolledWindow -child $lsb -heightRequest 250] -expand 1 -fill 1

# 3. Establish the Binding
# We use a custom lambda to style each row
gcl::bind myItems $lsb { item {
    set b [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 5px; }"]
    $b add [gcl::image -iconName "system-run-symbolic"]
    $b add [gcl::label -text $item -xalign 0]
    return $b
}}

# 4. Controls to mutate the data
set btn_box [gcl::box -orientation horizontal -spacing 10 -halign 3]
$btn_box add [gcl::button -text "Add Random Task" -onClicked {
    lappend myItems "Task [expr {int(rand()*1000)}]"
}]
$btn_box add [gcl::button -text "Clear All" -onClicked {
    set myItems {}
}]
$box add $btn_box

$win show
gcl::mainLoop
