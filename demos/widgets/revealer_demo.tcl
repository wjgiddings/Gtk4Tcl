#!/usr/bin/env tclsh
# Gtk4Tcl Demo: GtkRevealer
# Premium Refactor: Elegant transitions and modern UI design

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

set css {
    window { background: linear-gradient(to bottom right, #667eea, #764ba2); }
    .card { background: rgba(255, 255, 255, 0.9); border-radius: 20px; box-shadow: 0 10px 30px rgba(0,0,0,0.2); }
    .header { font-size: 26px; font-weight: 900; color: #ffffff; text-shadow: 0 2px 4px rgba(0,0,0,0.3); }
    .body { font-size: 15px; color: #4a5568; line-height: 1.6; }
    
    button.toggle-btn { 
        background: linear-gradient(135deg, #f093fb, #f5576c); 
        color: white; border-radius: 50px; 
        font-weight: bold; padding: 14px 30px; 
        border: none;
        box-shadow: 0 4px 15px rgba(245, 87, 108, 0.4);
    }
    button.toggle-btn:hover { background: linear-gradient(135deg, #f6adff, #ff7182); }
    
    .reveal-box { 
        background: #ffffff; 
        border-radius: 16px; 
        border-left: 6px solid #f093fb;
        box-shadow: 0 4px 6px rgba(0,0,0,0.05);
    }
}

set win [gcl::window -title "Premium Revealer" -defaultSize {500 600}]
gcl::css set $win -data $css

set main [gcl::box -orientation vertical -spacing 30 -margin 40]
$win add $main

$main add [gcl::label -text "Progressive Disclosure" -classes "header" -halign center]

set toggle [gcl::button -text "Show Advanced Settings" -classes "toggle-btn" -halign center]
$main add $toggle

# The Revealer
set rev [gcl::revealer -transitionType "slide-down" -transitionDuration 1000]
$main add $rev

set settings [gcl::box -orientation vertical -spacing 15 -classes "reveal-box" -margin 10]
$settings add [gcl::label -text "<b>Advanced Configuration</b>" -useMarkup 1 -halign start]
$settings add [gcl::checkButton -label "Enable hardware acceleration" -active 1]
$settings add [gcl::checkButton -label "Deep packet inspection"]
$settings add [gcl::checkButton -label "Biometric authentication"]

set sub_rev [gcl::revealer -transitionType "crossfade" -transitionDuration 1500]
$settings add $sub_rev
$sub_rev configure -child [gcl::label -text "<i>Additional sub-options revealed...</i>" -useMarkup 1 -halign start]

$rev configure -child $settings

# Logic
$toggle configure -onClicked {
    set active [$rev cget -revealChild]
    $rev configure -revealChild [expr {!$active}]
    $toggle configure -text [expr {$active ? "Show Advanced Settings" : "Hide Advanced Settings"}]
    if {!$active} { after 500 { $sub_rev configure -revealChild 1 } } else { $sub_rev configure -revealChild 0 }
}

$win show
gcl::mainLoop
