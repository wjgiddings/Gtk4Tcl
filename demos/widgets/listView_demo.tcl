#!/usr/bin/tclsh
# demos/listView_demo.tcl

# Add the project root to auto_path to find the Gtk4Tcl package
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- 1. Define a Custom Row Widget ---
proc planetRow {args} {
    set box [gcl::box -orientation horizontal -spacing 12 -hexpand 1 -style "box { padding: 10px; }"]
    set img [gcl::image -pixelSize 32]
    
    set vBox [gcl::box -orientation vertical -spacing 2]
    set lbl [gcl::label -xalign 0 -style "label { font-weight: bold; font-size: 1.1em; color: #2c3e50; }"]
    set desc [gcl::label -xalign 0 -style "label { color: #555555; opacity: 0.8; font-size: 0.9em; }"]
    
    $vBox add $lbl
    $vBox add $desc
    
    $box add $img
    $box add $vBox -expand 1 -fill 1
    
    # Return [root components] list for enhanced binding
    return [list $box [dict create icon $img title $lbl desc $desc]]
}

# --- 2. Build the UI ---
set win [gcl::window -title "Gtk4Tcl | ListView Explorer" -width 480 -height 650]
$win configure -onClose { exit }

# Main container
set mainBox [gcl::box -orientation vertical -spacing 0]
$win add $mainBox

# Premium Header
set header [gcl::box -orientation horizontal -spacing 15 -style "box { background: linear-gradient(135deg, #3498db, #2980b9); padding: 25px; color: white; }"]
set titleLbl [gcl::label -text "<b>Solar System Explorer</b>" -useMarkup 1 -style "label { font-size: 1.6em; color: white; }"]
$header add $titleLbl
$mainBox add $header

# Scrollable View
set scroll [gcl::scrolledWindow -hPolicy never -vPolicy automatic -vexpand 1 -style "scrolledwindow { border-top: 2px solid #2980b9; }"]
$mainBox add $scroll

# --- 3. Setup Data Store ---
set store [gcl::listStore]
# Data format: {Name Description Icon}
set planets {
    {Mercury "The smallest planet and closest to the Sun." "weather-clear-symbolic"}
    {Venus "Second planet from the Sun and the hottest." "weather-few-clouds-symbolic"}
    {Earth "Our home planet, the only one with known life." "weather-showers-scattered-symbolic"}
    {Mars "The Red Planet, home to Olympus Mons." "weather-storm-symbolic"}
    {Jupiter "The largest planet, with a Great Red Spot." "weather-overcast-symbolic"}
    {Saturn "Famous for its stunning ring system." "weather-snow-symbolic"}
    {Uranus "An ice giant that tilts on its side." "weather-fog-symbolic"}
    {Neptune "The most distant major planet from the Sun." "weather-windy-symbolic"}
}
foreach p $planets { $store append $p }

# --- 4. Bind ListView ---
set sel [gcl::selectionModel $store single]
set lv [gcl::listView -model $sel -hexpand 1 -vexpand 1 -style "
    listview { background: #ffffff; padding: 5px; } 
    listview listitem { border-bottom: 1px solid #f0f0f0; margin: 2px; border-radius: 4px; }
    listview listitem:hover { background: #f8f9fa; }
    listview listitem:selected { background: #e3f2fd; color: #1976d2; }
"]
$scroll add $lv

# Configure the factory
$lv setFactory -setup {
    planetRow
} -bind {
    lassign {%v} name desc icon
    set comps %k
    [dict get $comps title] configure -text $name
    [dict get $comps desc] configure -text $desc
    [dict get $comps icon] configure -iconName $icon
}

$win show
gcl::mainLoop
