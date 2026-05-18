#!/usr/bin/tclsh
# Gtk4Tcl Demo: StackSwitcher and Stack

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Stack Switcher Demo" -width 500 -height 400]
set main_box [gcl::box -orientation vertical]
$win add $main_box

# Create the Stack
set stack [gcl::stack -transitionType slide_left_right]

# Create the Switcher and link it to the stack
set switcher [gcl::stackSwitcher -stack $stack -style "stackswitcher { padding: 5px; background: #f3f4f6; }"]
$main_box add $switcher -expand 0 -fill 1

$main_box add $stack -expand 1 -fill 1

# Add pages to the stack
# Page 1
set page1 [gcl::box -orientation vertical -spacing 10 -style "box { padding: 40px; background: #fff1f2; }"]
$page1 add [gcl::label -text "Home Page" -style "label { font-size: 24px; }"]
$page1 add [gcl::label -text "This is the first page of the stack."]
$stack add $page1 -name "home" -title "Home"

# Page 2
set page2 [gcl::box -orientation vertical -spacing 10 -style "box { padding: 40px; background: #f0fdf4; }"]
$page2 add [gcl::label -text "Settings" -style "label { font-size: 24px; }"]
$page2 add [gcl::button -text "Change Nothing" -onClicked { puts "Settings saved!" }]
$stack add $page2 -name "settings" -title "Settings"

# Page 3
set page3 [gcl::box -orientation vertical -spacing 10 -style "box { padding: 40px; background: #eff6ff; }"]
$page3 add [gcl::label -text "Profile" -style "label { font-size: 24px; }"]
$page3 add [gcl::image -iconName "avatar-default" -pixelSize 64]
$stack add $page3 -name "profile" -title "User Profile"

$win show
gcl::mainLoop
