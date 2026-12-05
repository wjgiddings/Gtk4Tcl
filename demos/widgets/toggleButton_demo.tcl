#!/usr/bin/tclsh
# Gtk4Tcl Demo: toggleButton (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "ToggleButton Styling Comparison" -width 400 -height 400]
set box [gcl::box -orientation vertical -spacing 15 -halign center -valign center]
$win add $box

# 1. Standard Option Styling
set tb1 [gcl::toggleButton -text "Standard ToggleButton" \
    -active 0 \
    -tooltip "Styled using standard GTK properties"]

# 2. CSS Styling
set tb2 [gcl::toggleButton -text "Custom CSS ToggleButton" \
    -style "
    button.toggle { 
        padding: 12px 24px;
        background: #e2e8f0;
        color: #334155;
        border: 2px solid transparent;
        border-radius: 12px;
        font-family: 'Outfit', sans-serif;
        font-weight: 600;
        font-size: 16px;
    }
    button.toggle:hover {
        background: #cbd5e1;
    }
    button.toggle:checked {
        background: #3b82f6;
        color: white;
        border-color: #2563eb;
    }
    "]

# 3. With Icon (Dynamic)
set tb3 [gcl::toggleButton -text "Paused" \
    -iconName "media-playback-start-symbolic" \
    -onToggled {
        if {[%W cget -active]} {
            %W configure -iconName "media-playback-pause-symbolic" -text "Playing"
        } else {
            %W configure -iconName "media-playback-start-symbolic" -text "Paused"
        }
    }]

$box add [gcl::label -text "<span size='large' weight='bold'>Standard</span>" -useMarkup 1]
$box add $tb1
$box add [gcl::label -text " " -useMarkup 1]

$box add [gcl::label -text "<span size='large' weight='bold'>CSS Styled</span>" -useMarkup 1]
$box add $tb2
$box add [gcl::label -text " " -useMarkup 1]

$box add [gcl::label -text "<span size='large' weight='bold'>Dynamic State</span>" -useMarkup 1]
$box add $tb3

$win show
gcl::mainLoop
