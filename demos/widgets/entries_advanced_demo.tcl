#!/usr/bin/tclsh
# Gtk4Tcl Demo: Advanced Entries and LevelBar

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Advanced Input Demo" -width 450 -height 400]
set box [gcl::box -orientation vertical -spacing 20 -style "box { padding: 30px; }"]
$win add $box

# --- Search Entry ---
$box add [gcl::label -text "Search Entry" -style "label { font-weight: bold; }"]
set search [gcl::searchEntry -onSearchChanged {
    puts "Searching for: %v"
}]
$box add $search

# --- Password Entry ---
$box add [gcl::label -text "Password Entry with Strength Meter" -style "label { font-weight: bold; }"]
set strength [gcl::levelBar -minValue 0 -maxValue 10 -value 0 -mode 1] ;# discrete mode

set pass [gcl::passwordEntry -showPeekIcon 1 -onActivate {
    puts "Password entered!"
} -onChanged {
    set len [string length %v]
    set val [expr {$len > 10 ? 10 : $len}]
    $strength configure -value $val
}]

$box add $pass
$box add $strength

# --- Toggle Button ---
$box add [gcl::label -text "Toggle Button State" -style "label { font-weight: bold; }"]
set toggle [gcl::toggleButton -text "Power OFF" -onToggled {
    if {%v} {
        %W configure -text "Power ON" -style "button { background: #dcfce7; color: #166534; }"
    } else {
        %W configure -text "Power OFF" -style "button { background: #fee2e2; color: #991b1b; }"
    }
}]
$box add $toggle -expand 0 -fill 0 -align center

$win show
gcl::mainLoop
