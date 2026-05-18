#!/usr/bin/tclsh
# Gtk4Tcl Demo: Simple Overlay
# A background image with transparent (glass) buttons above it

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set bg_path [gcl::assets pictures simple_bg_1778235218039.png]

# Define glass style once for reuse
set glass_style "
    button {
        background-color: rgba(255, 255, 255, 0.2);
        color: #00f3ff;
        border: 1px solid rgba(255, 255, 255, 0.4);
        border-radius: 12px;
        padding: 12px 24px;
        font-weight: bold;
        box-shadow: 0 4px 6px rgba(0, 0, 0, 0.1);
    }
    button:hover {
        background-color: rgba(255, 255, 255, 0.4);
        border-color: rgba(255, 255, 255, 0.6);
    }
"

set win [gcl::window -title "Simple Overlay Demo" -width 600 -height 600]

set ovl [gcl::overlay]
$win add $ovl

# Background layer
if {[file exists $bg_path]} {
    $ovl add [gcl::image -file $bg_path]
} else {
    $ovl add [gcl::box -style "box { background-color: #f0f2f5; }"]
}

# Transparent buttons layer
set btn_box [gcl::box -orientation vertical -spacing 20]
set b1 [gcl::button -text "Explore Peaks (50% Opacity)" -style "$glass_style button { opacity: 0.5; }" -onClicked { puts "Explore Peaks Clicked!" }]
set b2 [gcl::button -text "System Settings (Full Opacity)" -style $glass_style -onClicked { puts "Settings Clicked!" }]
set b3 [gcl::button -text "Exit Interface" -style $glass_style -onClicked { exit }]

$btn_box add $b1
$btn_box add $b2
$btn_box add $b3

$ovl addOverlay $btn_box
$btn_box configure -halign 3 -valign 3 ;# Centered

$win show
gcl::mainLoop
