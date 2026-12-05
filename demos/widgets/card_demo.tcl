#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] demos ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Card Widget Demo" -width 400 -height 500]
set box [gcl::box -orientation vertical -halign center -valign center -spacing 20 \
    -style "box { background-color: #1e1e2e; padding: 30px; }"]
$win add $box

set card [gcl::card \
    -title "Breakout" \
    -description "Brick-breaking arcade game with high-speed collision." \
    -iconName "applications-games-symbolic" \
    -iconSize 56 \
    -iconColor "#3b82f6" \
    -buttonLabel "Launch Demo" \
    -buttonBackground "#15803d" \
    -buttonColor "#ffffff" \
    -cardBackground "#ffffff" \
    -titleColor "#0f172a" \
    -descriptionColor "#64748b" \
    -onClicked { puts "Breakout demo launched!" }]

$box add $card

$win show
gcl::mainLoop
