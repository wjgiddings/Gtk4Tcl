#!/usr/bin/env tclsh
# Gtk4Tcl Demo: switch (Premium Colourful)
# Demonstrates aligned, non-stretched switches with modern styling

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic ---
set css {
    window { background: linear-gradient(135deg, #6a5acd 0%, #483d8b 100%); }
    .card { background: white; border-radius: 20px; padding: 25px; box-shadow: 0 10px 25px rgba(0,0,0,0.15); }
    .row { border-bottom: 1px solid #f1f5f9; padding: 12px 0; }
    .header { font-size: 20px; font-weight: 800; color: #f8fafc; margin-bottom: 10px; }
    
    /* Premium Switch Styling */
    .premium-sw switch { 
        border-radius: 20px; 
        background-color: #e2e8f0; 
        transition: all 0.3s; 
    }
    .premium-sw switch:checked { background-color: #8b5cf6; }
    .premium-sw switch slider { 
        background-color: white; 
        border-radius: 50%; 
        margin: 2px; 
        min-width: 24px; min-height: 24px; 
    }
}

set win [gcl::window -title "Modern Toggles" -defaultSize {450 400}]
gcl::css set $win -data $css

set main [gcl::box -orientation vertical -spacing 20 -margin 30]
$win add $main

$main add [gcl::label -text "Preference Settings" -classes "header" -halign start]

set card [gcl::box -orientation vertical -spacing 5 -classes "card"]
$main add $card

set settings {
    { "Enable Push Notifications" "system-messages-symbolic" 1 }
    { "Dark Mode Interface" "display-brightness-symbolic" 0 }
    { "Background Synchronization" "system-run-symbolic" 1 }
    { "Hardware Acceleration" "video-display-symbolic" 0 }
}

foreach item $settings {
    lassign $item title icon state
    set row [gcl::box -orientation horizontal -spacing 15 -classes "row"]
    $row add [gcl::image -iconName $icon -style "image { opacity: 0.6; }"]
    $row add [gcl::label -text $title -hexpand 1 -halign start]
    
    # Use -halign end to prevent stretching
    set sw [gcl::switch -active $state -halign end -classes "premium-sw"]
    $row add $sw
    
    $card add $row
}

$win show
gcl::mainLoop
