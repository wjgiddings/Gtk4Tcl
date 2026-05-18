#!/usr/bin/tclsh
# demos/stress_test_serialization.tcl
# Validates GtkBuilder export for deeply nested GtkStack and GtkNotebook configurations.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

puts "--- Phase 1: Building Complex Live UI ---"
set win [gcl::window -title "Serialization Stress Test" -width 600 -height 500]
rename $win ::win
set win ::win

set notebook [gcl::notebook]
rename $notebook ::notebook
set notebook ::notebook
$win add $notebook

# Page 1: Simple content
set p1 [gcl::box -orientation vertical -spacing 10 -style "box { padding: 20px; }"]
$p1 add [gcl::label -text "Welcome to Page 1"]
$p1 add [gcl::button -text "Click Me" -onClicked { puts "Live button clicked!" }]
$notebook add $p1 -label "Standard"

# Page 2: Nested Stack
set p2 [gcl::box -orientation vertical -spacing 10]
set stack [gcl::stack -transitionType slide-up-down]
rename $stack ::stack
set stack ::stack
set switcher [gcl::stackSwitcher -stack $stack]
$p2 add $switcher
$p2 add $stack -expand 1

# Stack Sub-Page A
set subA [gcl::box -orientation vertical -style "box { background: #2c3e50; padding: 20px; }"]
$subA add [gcl::label -text "<span color='white'>Sub-Page A</span>" -useMarkup 1]
$stack add $subA -name "pageA" -title "Sub-A"

# Stack Sub-Page B (with Grid)
set subB [gcl::grid -columnSpacing 10 -rowSpacing 10 -style "grid { padding: 20px; }"]
$subB add [gcl::label -text "Grid (0,0)"] -column 0 -row 0
$subB add [gcl::entry -text "Grid (1,1) Content"] -column 1 -row 1
$stack add $subB -name "pageB" -title "Sub-B"

$notebook add $p2 -label "Nested Stack"

# Page 3: Complex Notebook Tab
set p3 [gcl::label -text "This page has a complex tab widget"]
set tab_widget [gcl::box -orientation horizontal -spacing 5]
$tab_widget add [gcl::image -iconName "face-smile-symbolic"]
$tab_widget add [gcl::label -text "Custom Tab"]
$notebook add $p3 -label "Tab Test"

puts "--- Phase 2: Exporting to XML ---"
set xml [gcl::export_xml $win]
set fp [open "stress_test_output.ui" w]
puts $fp $xml
close $fp
puts "XML exported to stress_test_output.ui"

puts "--- Phase 3: Destroying Live UI ---"
$win destroy
puts "Live UI destroyed."

puts "--- Phase 4: Reconstructing from XML ---"
gcl::builder -file "stress_test_output.ui" -expose -connect
if {[info commands win] ne ""} {
    puts "SUCCESS: Window 'win' reconstructed."
}

puts "--- Phase 5: Verification ---"
# Check if nested components exist
if {[info commands stack] ne ""} {
    puts "SUCCESS: Nested 'stack' reconstructed."
    # Try to use it
    if {[catch {stack configure -visibleChild "pageB"} err]} {
        puts "ERROR using stack: $err"
    } else {
        puts "Stack successfully manipulated."
    }
} else {
    puts "FAILURE: 'stack' not found."
}

if {[info commands notebook] ne ""} {
    puts "SUCCESS: 'notebook' reconstructed."
}

puts "Stress test verification complete. UI will stay open for 3 seconds."
after 3000 set done 1
vwait done
exit
gcl::mainLoop
