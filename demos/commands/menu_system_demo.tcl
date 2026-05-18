#!/usr/bin/tclsh
# Gtk4Tcl Demo: Menu System (MenuBar, Menu, MenuItem, MenuButton)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Menu System Demo" -width 600 -height 400]
set main_box [gcl::box -orientation vertical]
$win add $main_box

# --- Actions ---
# Modern GTK menus rely on GAction.
gcl::registerAction $win "new" { puts "Action: New File" }
gcl::registerAction $win "open" { puts "Action: Open File" }
gcl::registerAction $win "quit" { exit }
gcl::registerAction $win "copy" { puts "Action: Copy" }

# --- Menu Model ---
set main_menu [gcl::menu]

# File Submenu
set file_menu [gcl::menu -label "File"]
$file_menu add [gcl::menuItem -label "New" -action "win.new"]
$file_menu add [gcl::menuItem -label "Open..." -action "win.open"]
$file_menu add [gcl::menuItem -label "Quit" -action "win.quit"]
$main_menu add $file_menu

# Edit Submenu
set edit_menu [gcl::menu -label "Edit"]
$edit_menu add [gcl::menuItem -label "Copy" -action "win.copy"]
$main_menu add $edit_menu

# --- MenuBar ---
set menu_bar [gcl::menuBar -model $main_menu]
$main_box add $menu_bar -expand 0 -fill 1

# --- Content Area ---
set content [gcl::box -orientation vertical -spacing 20 -style "box { padding: 40px; }"]
$main_box add $content -expand 1 -fill 1

$content add [gcl::label -text "Modern Menu Button" -style "label { font-weight: bold; }"]

# --- MenuButton ---
# This displays a popover when clicked.
set pop [gcl::popover]
set pop_box [gcl::box -orientation vertical -spacing 5 -style "box { padding: 10px; }"]
$pop add $pop_box
$pop_box add [gcl::button -text "Action A" -onClicked { puts "Popover: A" }]
$pop_box add [gcl::button -text "Action B" -onClicked { puts "Popover: B" }]

set menu_btn [gcl::menuButton -label "Click for Popover" -popover $pop]
$content add $menu_btn -expand 0 -fill 0 -align center

$win show
gcl::mainLoop
