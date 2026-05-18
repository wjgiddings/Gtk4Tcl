#!/usr/bin/tclsh
set project_root [file normalize [file join [file dirname [info script]] ..]]
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl
gcl::init

# 1. Build a complex live widget tree
set win [gcl::window -title "Serialization Test" -width 400 -height 300]
set grid [gcl::grid -margin 10 -rowSpacing 5 -columnSpacing 5]
$win configure -child $grid

set btn1 [gcl::button -label "Button 1" -onClicked {puts "Clicked 1"}]
set btn2 [gcl::button -label "Button 2" -onClicked {puts "Clicked 2"} -style "button { color: red; font-weight: bold; }"]
set lbl [gcl::label -text "Status: Ready" -halign start]

$grid attach $btn1 0 0 1 1
$grid attach $btn2 1 0 1 1
$grid attach $lbl 0 1 2 1

# 2. Export to XML
puts "--- Exporting to XML ---"
set xml [gcl::export_xml $win]
puts $xml

# 3. Save to file
set f [open "test_export.ui" w]
puts $f $xml
close $f

# 4. Clean up original window
$win destroy

# 5. Re-import using builder
puts "--- Re-importing from XML ---"
set widgets [gcl::builder -file "test_export.ui" -connect]

# 6. Verify and Show
if {[dict exists $widgets SerializationTest]} {
    set new_win [dict get $widgets SerializationTest]
    $new_win show
} else {
    # Fallback to the first object found if ID changed
    set new_win [lindex [dict values $widgets] 0]
    $new_win show
}

gcl::mainLoop
