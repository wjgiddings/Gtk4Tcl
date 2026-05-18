#!/usr/bin/tclsh
# Gtk4Tcl Demo: label -variable

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Label Variable Sync" -width 400 -height 200]
set box [gcl::box -orientation vertical -spacing 20 -style "box { padding: 30px; }"]
$win add $box

# Define a Tcl variable
set myVar "Initial value"

# Create an entry linked to the variable
$box add [gcl::label -text "Type here to update the label below:"]
set ent [gcl::entry -variable myVar]
$box add $ent

# Create a label linked to the same variable
$box add [gcl::separator]
set lbl [gcl::label -variable myVar -style "label { font-size: 24px; color: #6366f1; font-weight: bold; }"]
$box add $lbl

# Add a button to reset the variable programmatically
$box add [gcl::button -text "Reset Variable" -onClicked {
    set myVar "Variable Reset!"
}]

$win show
gcl::mainLoop
