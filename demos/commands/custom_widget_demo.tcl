#!/usr/bin/tclsh
# Gtk4Tcl Demo: Custom Widget Framework
# Demonstrates defining a composite widget with custom options.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# 1. Define a "StatusCard" widget
# The spec maps options to scripts: { val ptr { ... } }
gcl::defineWidget StatusCard {
    -title { {val ptr} { 
        set widgets [gcl::cget_widget $ptr box -data]
        [dict get $widgets title] configure -text $val 
    }}
    -status { {val ptr} {
        set widgets [gcl::cget_widget $ptr box -data]
        [dict get $widgets status] configure -text $val
    }}
    -color { {val ptr} {
        gcl::apply_css $ptr "box { background-color: $val; border-radius: 12px; padding: 20px; border: 1px solid rgba(255,255,255,0.1); color: white; }"
    }}
} {
    # Constructor
    set root [gcl::box -orientation vertical -spacing 5]
    set lbl_title [gcl::label -style "label { font-size: 18px; font-weight: bold; }"]
    set lbl_status [gcl::label -style "label { opacity: 0.8; }"]
    
    $root add $lbl_title
    $root add $lbl_status
    
    # Store internal widgets in the data field of the root
    $root configure -data [list title $lbl_title status $lbl_status]
    
    return $root
}

# 2. Use the new widget!
set win [gcl::window -title "Custom Widget Demo" -width 400 -height 400]
set box [gcl::box -orientation vertical -spacing 20 -style "box { padding: 30px; }"]
$win add $box

# Instantiate the custom widget with its custom options
set card1 [gcl::StatusCard -title "Processor" -status "Optimal" -color "#2d3436"]
set card2 [gcl::StatusCard -title "Memory" -status "85% Loaded" -color "#636e72"]

$box add $card1
$box add $card2

# 3. Dynamically update custom options
set btn [gcl::button -text "Overload System" -style "button { margin-top: 20px; padding: 10px; }"]
$btn configure -onClicked {
    $card1 configure -status "OVERHEAT!" -color "#d63031"
    $card2 configure -status "CRITICAL!" -color "#e17055"
}
$box add $btn

$win show
gcl::mainLoop
