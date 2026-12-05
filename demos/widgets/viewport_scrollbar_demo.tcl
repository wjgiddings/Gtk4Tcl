set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: GtkViewport & GtkScrollbar ---

set win [gcl::window -title "Viewport & Scrollbar Demo" -width 500 -height 400]

set main_box [gcl::box -orientation horizontal -spacing 5]

# Viewport containing a large grid/box
set vpt [gcl::viewport -scroll-to-focus 1]
set inner_box [gcl::box -orientation vertical -spacing 10 -margin 20]
for {set i 1} {$i <= 15} {incr i} {
    $inner_box add [gcl::button -text "List Item Button #$i" -cssClasses {flat}]
}
$vpt configure -child $inner_box

# Scrollbar bound to vertical adjustments of the viewport
set vadj [$vpt cget -vadjustment]
set scb [gcl::scrollbar -orientation vertical -adjustment $vadj]

$main_box add $vpt -expand 1 -fill 1
$main_box add $scb -expand 0 -fill 1

$win configure -child $main_box
$win show
gcl::mainLoop
