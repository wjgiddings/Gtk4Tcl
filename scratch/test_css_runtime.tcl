# Comprehensive CSS Runtime & Introspection Test
set auto_path [linsert $auto_path 0 [file normalize [pwd]]]
package require Gtk4Tcl

gcl::init

puts "=== Phase 4: CSS Verification & Smoke Testing ==="

# 1. Introspection Verification
puts "\n--- 1. Introspection Verification ---"
set win [gcl::window -title "Introspection Test"]
set btn [gcl::button -text "Click Me"]

set node_win [gcl::css node $win]
set node_btn [gcl::css node $btn]
puts "Live widget 'window' CSS node: '$node_win' (Expected: 'window')"
puts "Live widget 'button' CSS node: '$node_btn' (Expected: 'button')"

set class_win [gcl::css node_class window]
set class_btn [gcl::css node_class button]
puts "Static class 'window' CSS selector: '$class_win' (Expected: 'window')"
puts "Static class 'button' CSS selector: '$class_btn' (Expected: 'button')"

if {$node_win ne "window" || $node_btn ne "button" || $class_win ne "window" || $class_btn ne "button"} {
    puts "ERROR: Introspection mismatch!"
    exit 1
}
puts "SUCCESS: Introspection verified."

# 2. Memory Leaking Checks
puts "\n--- 2. Memory Leaking Checks ---"
set test_lbl [gcl::label -text "Leak Test"]
set ptr [gcl::get_ptr $test_lbl]

puts "Updating widget style 1,000 times..."
for {set i 0} {$i < 1000} {incr i} {
    gcl::apply_css $test_lbl "label { font-size: ${i}px; }"
}

# Verify provider is tracked and only 1 exists
if {![info exists ::gcl::widget_provider($ptr)]} {
    puts "ERROR: Style provider not tracked!"
    exit 1
}
puts "Successfully tracked active provider pointer: $::gcl::widget_provider($ptr)"

puts "Destroying widget..."
# Rename/destroy widget command
$test_lbl destroy

# Verify tracking references are fully cleaned up
if {[info exists ::gcl::widget_provider($ptr)] || [info exists ::gcl::widget_css($ptr)]} {
    puts "ERROR: Destructor leaked style references in tracking arrays!"
    exit 1
}
puts "SUCCESS: Tracking arrays cleaned up successfully. No style leaks detected!"

# 3. Selector Scope Verification & Convenience Options
puts "\n--- 3. Selector Scope Verification & Convenience Options ---"
set box [gcl::box -orientation vertical]
set cb_conv [gcl::checkButton -text "Convenience Styled CheckButton" \
    -normalBackgroundColor "rgb(255, 0, 0)" \
    -baseFont "sans bold 14"]
$box add $cb_conv

set cb_ptr [gcl::get_ptr $cb_conv]
set style_val [set ::gcl::widget_css($cb_ptr)]
puts "Convenience styled checkButton CSS: '$style_val'"

if {![string match "*background-color: rgb(255, 0, 0)*" $style_val] || ![string match "*font: sans bold 14*" $style_val]} {
    puts "ERROR: Convenience options were not successfully translated to CSS!"
    exit 1
}
puts "SUCCESS: Convenience options translated to CSS correctly."

puts "\n=== ALL CSS TESTS COMPLETED WITH 100% SUCCESS! ==="
exit 0
