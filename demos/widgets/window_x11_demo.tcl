#!/usr/bin/tclsh
# Gtk4Tcl Demo: X11 Support (Direct Positioning)
# Demonstrates direct window positioning on X11 backends.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

set win [gcl::window -title "X11 Positioning Demo" -width 400 -height 300]
set box [gcl::box -orientation vertical -spacing 20 -margin 30]
$win add $box

$box add [gcl::label -text "<b>X11 Native Control</b>" -useMarkup 1]
$box add [gcl::label -text "GTK4 normally prevents manual window positioning. This demo uses the Gtk4Tcl X11 backdoor to bypass this on X11 desktops." -wrap 1]

# Display Backend Info
set backend [gcl::version]
set type [dict get $backend backend]
$box add [gcl::label -text "Current Backend: <span color='blue'>$type</span>" -useMarkup 1]

set btn_center [gcl::button -text "Center Window (X11)"]
$btn_center configure -onClicked {
    # Manual centering logic using screen size
    # In a real app, you'd query the monitor geometry
    # Here we just move to a fixed 'center-ish' position
    gcl::x11_move [$win pointer] 500 400
}

set btn_corner [gcl::button -text "Move to Top-Left (0,0)"]
$btn_corner configure -onClicked {
    gcl::x11_move [$win pointer] 0 0
}

if {$type ne "x11"} {
    $btn_center configure -sensitive 0
    $btn_corner configure -sensitive 0
    $box add [gcl::label -text "<span color='red'>X11 move commands disabled on $type backend.</span>" -useMarkup 1]
}

$box add $btn_center
$box add $btn_corner

$win show
gcl::mainLoop
