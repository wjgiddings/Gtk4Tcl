#!/usr/bin/tclsh

# GtkBuilder Export Demo
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

# 1. Create a complex UI in Tcl
set win [gcl::window -title "Exporter Demo" -width 400 -height 300]
set grid [gcl::grid -columnSpacing 10 -rowSpacing 10 -style "padding: 20px;"]
$win add $grid

# Add CSS classes
$grid add_css_class "main-grid"

# Add widgets with Grid layout
set btn1 [gcl::button -text "Top Left (0,0)"]
set btn2 [gcl::button -text "Wide Bottom (0,1) Span 2"]
set lbl1 [gcl::label -text "Right (1,0)"]

$grid add $btn1 -column 0 -row 0
$grid add $btn2 -column 0 -row 1 -columnSpan 2
$grid add $lbl1 -column 1 -row 0

# Add a signal
$btn1 signal_connect clicked {} { puts "EXPORTED BUTTON CLICKED" }

# 2. Export to XML
puts "--- GENERATING XML ---"
set xml [$win export]
puts $xml

# 3. Save to file for verification
set f [open "exported_ui.ui" w]
puts $f $xml
close $f

# 4. Try to re-load the exported XML using GtkBuilder
puts "\n--- TESTING RELOAD ---"
if {[catch {
    set objects [gcl::builder -xml $xml -expose]
    set new_win [dict get $objects $win] ;# The ID is preserved
    $new_win configure -title "RELOADED UI"
    $new_win show
} err]} {
    puts "Reload failed: $err"
}

gcl::mainLoop
