#!/usr/bin/tclsh
# Gtk4Tcl Demo: StackSwitcher and Stack

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set css {
    window { background: #0f172a; color: #cbd5e1; }
    stackswitcher { padding: 8px; background: #1e293b; border-bottom: 1px solid #334155; }
    stackswitcher button { background: transparent; color: #94a3b8; border-radius: 6px; padding: 6px 12px; margin: 0 4px; border: none; box-shadow: none; font-weight: bold; }
    stackswitcher button:checked { background: #3b82f6; color: white; }
    stackswitcher button:hover { background: #334155; color: #f8fafc; }
    button { background: #3b82f6; color: white; border-radius: 6px; padding: 8px 16px; border: none; font-weight: bold; }
    button:hover { background: #2563eb; }
    .page-box { padding: 40px; background: #0f172a; }
    .title-label { font-size: 24px; font-weight: bold; color: #f8fafc; }
    .desc-label { color: #94a3b8; font-size: 14px; }
}

set win [gcl::window -title "Stack Switcher Demo" -width 500 -height 400]
gcl::css set $win -data $css

set main_box [gcl::box -orientation vertical]
$win add $main_box

# Create the Stack
set stack [gcl::stack -transitionType slide_left_right]

# Create the Switcher and link it to the stack
set switcher [gcl::stackSwitcher -stack $stack]
$main_box add $switcher -expand 0 -fill 1

$main_box add $stack -expand 1 -fill 1

# Add pages to the stack
# Page 1
set page1 [gcl::box -orientation vertical -spacing 10 -classes {page-box}]
$page1 add [gcl::label -text "Home Page" -classes {title-label}]
$page1 add [gcl::label -text "This is the first page of the stack." -classes {desc-label}]
$stack add $page1 -name "home" -title "Home"

# Page 2
set page2 [gcl::box -orientation vertical -spacing 10 -classes {page-box}]
$page2 add [gcl::label -text "Settings" -classes {title-label}]
$page2 add [gcl::button -text "Change Nothing" -onClicked { puts "Settings saved!" }]
$stack add $page2 -name "settings" -title "Settings"

# Page 3
set page3 [gcl::box -orientation vertical -spacing 10 -classes {page-box}]
$page3 add [gcl::label -text "Profile" -classes {title-label}]
$page3 add [gcl::image -iconName "avatar-default-symbolic" -pixelSize 64]
$stack add $page3 -name "profile" -title "User Profile"

$win show
gcl::mainLoop
