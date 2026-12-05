#!/usr/bin/tclsh
# Gtk4Tcl Demo: Custom Widget Framework using TclOO
# Demonstrates defining a composite widget with custom options.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# 1. Define a "StatusCard" widget using TclOO Megawidgets
gcl::defineOOWidget StatusCard {
    -title "Default"
    -status "Unknown"
    -color "#2d3436"
} {
    # Constructor
    set root [gcl::box -orientation vertical -spacing 5]
    set lbl_title [gcl::label -style "label { font-size: 18px; font-weight: bold; }"]
    set lbl_status [gcl::label -style "label { opacity: 0.8; }"]
    
    $root add $lbl_title
    $root add $lbl_status
    
    my registerComponent title $lbl_title
    my registerComponent status $lbl_status
    
    return $root
}

oo::define ::gcl::oo::StatusCard {
    method setTitle {val} {
        [my component title] configure -text $val
    }
    method setStatus {val} {
        [my component status] configure -text $val
    }
    method setColor {val} {
        gcl::apply_css [self] "box { background-color: $val; border-radius: 12px; padding: 20px; border: 1px solid rgba(255,255,255,0.1); color: white; }"
    }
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
