#!/usr/bin/tclsh
# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# KeyFile Demo - Demonstrates GLib KeyFile config reading/writing and GUI integration.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ../../src]]]
package require Gtk4Tcl
gcl::init

set sample_file [file normalize [file join [file dirname [info script]] "../assets/app_settings.ini"]]

# 1. Create a sample configuration if not present
if {![file exists $sample_file]} {
    set kf [gcl::keyFile new]
    $kf set comment -value "Gtk4Tcl Automatically Generated Settings"
    $kf set string -group "Window" -key "title" -value "Interactive KeyFile Demo"
    $kf set integer -group "Window" -key "width" -value 500
    $kf set integer -group "Window" -key "height" -value 350
    $kf set boolean -group "Display" -key "maximized" -value "false"
    $kf set double -group "Display" -key "opacity" -value 0.98
    $kf set string -group "Localization" -key "welcome" -value "Welcome to Gtk4Tcl!"
    $kf set string -group "Localization" -key "welcome" -locale "fr" -value "Bienvenue sur Gtk4Tcl !"
    $kf save $sample_file
    $kf destroy
    puts "Created missing sample file: $sample_file"
}

# 2. Load the keyFile config (optional, to verify it works)
set kf [gcl::keyFile load $sample_file]

# 3. Create the GUI Window
set win [gcl::window -title "Gtk4Tcl KeyFile Demo" -width 550 -height 400]
set box [gcl::box -orientation vertical -spacing 10 -margin 12]
$win configure -child $box

set desc_text "A KeyFile provides a standard way to parse and store INI-like configuration data.\nIt organizes settings into groups and key-value pairs, which is perfect for application preferences."
set desc_lbl [gcl::label -text $desc_text -justify left -wrap 1 -useMarkup 0]
$box add $desc_lbl

set sw [gcl::scrolledWindow -vexpand 1 -hexpand 1]
$box add $sw

# 4. Create SourceView to show the file contents
set sv [gcl::sourceView -editable 0 -monospace 1 -language "ini" -scheme "classic"]
$sw configure -child $sv

# Load the raw data from the KeyFile object
set raw_data [$kf get]
$sv set $raw_data

# Destructor clean up
$win configure -onDestroy {
    global kf
    $kf destroy
    exit
}

$win show
gcl::mainLoop
