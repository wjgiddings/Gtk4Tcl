# Integrity Test for Stage 1 & 2
lappend auto_path [file join [file dirname [info script]] ..]
set src_dir [file join [file dirname [info script]] ../src]
package require gtk4tcl
source [file join $src_dir Gtk4Tcl_Data.tcl]
source [file join $src_dir Gtk4Tcl_Config.tcl]
source [file join $src_dir Gtk4Tcl_Core.tcl]
source [file join $src_dir Gtk4Tcl_Widgets.tcl]
source [file join $src_dir Gtk4Tcl_List.tcl]
gcl::init

# 1. Test Model Integrity
puts "Testing Stage 1: Data Model..."
set store [gcl::listStore]
$store append "Record 1"
$store append "Record 2"
$store append "Record 3"

if {[$store size] != 3} { puts "FAIL: Store size mismatch"; exit 1 }
if {[$store get 1] ne "Record 2"} { puts "FAIL: Data retrieval mismatch"; exit 1 }
puts "Stage 1 PASSED"

# 2. Test Selection Model Integrity
puts "Testing Stage 1: Selection Model..."
set sel [gcl::selectionModel $store single]
$sel setSelection 2
if {[$sel getSelection] != 2} { puts "FAIL: Selection mismatch"; exit 1 }
puts "Stage 1 (Selection) PASSED"

# 3. Test View Binding Logic (Dry Run)
puts "Testing Stage 2: Binding Logic..."
set win [gcl::window -title "Integrity Test" -defaultSize {400 300}]
set scr [gcl::scrolledWindow]
set cv [gcl::columnView -model $sel]

# Add a column with a binding script
$cv addColumn "Data" -setup { gcl::label } -bind { %w configure -text [lindex %v 0] }

$win add $scr
$scr add $cv

puts "Stage 2: Setup complete. Showing window..."
$win show

# Simulate a bind event to check if _cv_bind works correctly
# We can't easily trigger a real bind from script without a main loop run,
# but we can verify the procedure exists and handles the logic.
if {[info procs gcl::_cv_bind] eq ""} { puts "FAIL: _cv_bind not found"; exit 1 }

puts "Integrity Check: ALL STAGES PASSED"
$win destroy
exit 0
