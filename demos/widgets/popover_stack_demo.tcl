#!/usr/bin/tclsh
# Gtk4Tcl Demo: Popovers and Stack Switchers

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Popovers & Stack Navigation" -width 500 -height 400]
set box [gcl::box -orientation vertical -spacing 10]
$win add $box

# 1. Popover Demo
set top_bar [gcl::box -orientation horizontal -spacing 10 -style "box { background-color: #1e293b; padding: 10px; border-bottom: 1px solid #334155; }"]
set btn_pop [gcl::button -text "Click for Popover"]
$top_bar add $btn_pop
$box add $top_bar

# Create the popover
set pop [gcl::popover -autohide 1]
$pop configure -child [gcl::label -text "This is a native GTK4 Popover!\nIt automatically points to its parent." -style "label { padding: 10px; }"]
# In GTK4, popover must be a child of the widget it points to or its parent
# We'll attach it to the button
gtk_ffi::call gtk_widget_set_parent void pointer [$pop pointer] pointer [$btn_pop pointer]

$btn_pop configure -onClicked "$pop popup"

# 2. Stack and StackSwitcher
set stack [gcl::stack -transitionType 1] ;# Slide Left/Right

# Page 1
set page1 [gcl::box -orientation vertical -spacing 10 -style "box { padding: 40px; }"]
$page1 add [gcl::label -text "Home Page" -style "label { font-size: 24px; }"]
$stack add $page1 -name "home" -title "Home"

# Page 2
set page2 [gcl::box -orientation vertical -spacing 10 -style "box { padding: 40px; }"]
$page2 add [gcl::label -text "Settings Page" -style "label { font-size: 24px; }"]
$stack add $page2 -name "settings" -title "Settings"

# Switcher
set switcher [gcl::stackSwitcher -stack [$stack pointer]]
set switch_box [gcl::box -orientation horizontal -style "box { padding: 10px; }"]
$switch_box add $switcher -expand 1 -fill 0 -align center
$box add $switch_box
$box add $stack -expand 1 -fill 1

$win show
gcl::mainLoop
