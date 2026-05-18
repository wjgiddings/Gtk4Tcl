#!/usr/bin/tclsh
# Gtk4Tcl Demo: Entry & Level Widgets

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Modern Entries & LevelBar" -width 450 -height 400]
set box [gcl::box -orientation vertical -spacing 15 -style "box { padding: 25px; }"]
$win add $box

# 1. Search Entry
$box add [gcl::label -text "Search Entry" -style "label { font-weight: bold; }"]
set search [gcl::searchEntry]
$box add $search
$search configure -onSearchChanged { puts "Searching for: [%W get]" }

# 2. Password Entry
$box add [gcl::label -text "Password Entry" -style "label { font-weight: bold; }"]
set pass [gcl::passwordEntry -showPeekIcon 1]
$box add $pass
$pass configure -onActivate { puts "Password entered (hidden)" }

# 3. Level Bar (Status Indicators)
$box add [gcl::separator]
$box add [gcl::label -text "Level Bar (Battery / Strength)" -style "label { font-weight: bold; }"]

set lvl [gcl::levelBar -minValue 0 -maxValue 100 -value 75]
$box add $lvl

# Animate the level bar
set val 0
proc update_level {lvl} {
    global val
    set val [expr {($val + 5) % 105}]
    $lvl configure -value $val
    after 100 [list update_level $lvl]
}
update_level $lvl

$win show
gcl::mainLoop
