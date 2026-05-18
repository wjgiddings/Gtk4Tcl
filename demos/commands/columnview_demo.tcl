#!/usr/bin/tclsh
# Gtk4Tcl Demo: ColumnView (Multi-column list)
# Demonstrates advanced MVC binding for tables using GtkColumnView.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "GtkColumnView Demo" -width 500 -height 300]
set box [gcl::box -orientation vertical -spacing 10 -style "box { padding: 10px; }"]
$win add $box

# The Tcl Data Model: A list of dictionaries
set employees {
    { id 101 name "Alice Smith" role "Developer" active 1 }
    { id 102 name "Bob Jones" role "Designer" active 0 }
    { id 103 name "Charlie Brown" role "Manager" active 1 }
}

# Create a scrollable window to hold the column view
set sw [gcl::scrolledWindow -style "scrolledwindow { border: 1px solid #ccc; border-radius: 5px; min-height: 200px; }"]
$box add $sw

# Create the ColumnView and bind it to the Tcl variable
set cv [gcl::columnView -variable employees]
$sw configure -child $cv

# Column 1: ID
$cv addColumn "ID" \
    -setup { return [gcl::label -xalign 0 -style "label { font-family: monospace; opacity: 0.7; }"] } \
    -bind { %W configure -text [dict get %v id] }

# Column 2: Name
$cv addColumn "Name" \
    -setup { return [gcl::label -xalign 0 -style "label { font-weight: bold; }"] } \
    -bind { %W configure -text [dict get %v name] }

# Column 3: Role
$cv addColumn "Role" \
    -setup { return [gcl::label -xalign 0] } \
    -bind { %W configure -text [dict get %v role] }

# Control Buttons
set hbox [gcl::box -orientation horizontal -spacing 10]
$box add $hbox

set btn_add [gcl::button -text "Hire Dave"]
$btn_add configure -onClicked {
    lappend ::employees { id 104 name "Dave Miller" role "Intern" active 1 }
}
$hbox add $btn_add

set btn_del [gcl::button -text "Fire Last"]
$btn_del configure -onClicked {
    if {[llength $::employees] > 0} {
        set ::employees [lrange $::employees 0 end-1]
    }
}
$hbox add $btn_del

$win show
gcl::mainLoop
