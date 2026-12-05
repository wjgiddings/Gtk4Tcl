set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: GtkStackSidebar ---

set win [gcl::window -title "Stack Sidebar Demo" -width 600 -height 400]
set main_pane [gcl::paned -orientation horizontal]

# 1. Create the Stack containing different pages
set st [gcl::stack -transitionType slide-left-right -transitionDuration 300]

set page1 [gcl::box -orientation vertical -spacing 10 -margin 20]
$page1 add [gcl::label -text "Welcome to the Home Page" -cssClasses {title-1}]
$page1 add [gcl::label -text "Use the sidebar on the left to navigate." -cssClasses {body}]
$st add $page1 -name "home" -title "Home Page"

set page2 [gcl::box -orientation vertical -spacing 10 -margin 20]
$page2 add [gcl::label -text "Settings Page" -cssClasses {title-1}]
$page2 add [gcl::checkButton -text "Enable Sound Notifications"]
$page2 add [gcl::checkButton -text "Dark Theme Mode"]
$st add $page2 -name "settings" -title "Preferences"

set page3 [gcl::box -orientation vertical -spacing 10 -margin 20]
$page3 add [gcl::label -text "About Gtk4Tcl" -cssClasses {title-1}]
$page3 add [gcl::label -text "Version 1.2.4\nCopyright (C) 2026" -cssClasses {body}]
$st add $page3 -name "about" -title "System Info"

# 2. Create the StackSidebar and link it to the Stack
set ssb [gcl::stackSidebar -stack $st]

$main_pane add $ssb
$main_pane add $st

$win configure -child $main_pane
$win show
gcl::mainLoop
