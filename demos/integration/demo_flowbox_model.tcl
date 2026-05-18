#!/usr/bin/tclsh
set dir [file dirname [info script]]
set auto_path [linsert $auto_path 0 [file normalize [file join $dir ..]]]
package require Gtk4Tcl

# Create a data model
set store [gcl::listStore]
for {set i 1} {$i <= 50} {incr i} {
    $store append [list id $i name "Item $i" color [format "#%02x%02x%02x" [expr {int(rand()*255)}] [expr {int(rand()*255)}] [expr {int(rand()*255)}]]]
}

set win [gcl::window -title "FlowBox Model Binding Demo" -defaultSize {600 400}]

set scr [gcl::scrolledWindow]
$win configure -child $scr

# The FlowBox
set flow [gcl::flowBox -spacing 10 -homogeneous 1 -minChildrenPerLine 4]
$scr configure -child $flow

# Binding script
# %0 is the item pointer
set bind_script {
    set item %0
    # Retrieve data from the item using the internal helper
    set data [gcl::_cv_get_data $item]
    puts "Binding item: $item -> $data"
    array set d $data
    
    set b [gcl::button -text $d(name) -widthRequest 100 -heightRequest 100]
    $b configure -style "button { background-color: $d(color); color: white; border-radius: 8px; }"
    $b configure -onClicked [list puts "Clicked $d(name) (ID: $d(id))"]
    
    return [$b pointer]
}

# Apply binding
$flow configure -bind $bind_script -model $store

$win show
gcl::mainLoop
