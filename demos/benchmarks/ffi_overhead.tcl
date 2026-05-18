#!/usr/bin/tclsh
# Gtk4Tcl Performance Benchmark: FFI Overhead
# This script measures the cost of Tcl <-> C transitions.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

puts "===================================================="
puts " Gtk4Tcl FFI Performance Audit"
puts "===================================================="
puts "System: [exec uname -a]"
puts "Tcl Version: [info patchlevel]"
puts "Gtk4Tcl Version: 0.9.0"
puts "===================================================="

set win [gcl::window -title "Benchmark"]
set ptr [$win pointer]
set count 100000

# 1. Raw FFI Call (C-FFI Layer)
puts "\n[format "%-40s" "1. Raw FFI Call (gtk_widget_get_visible):"]"
set start [clock microseconds]
for {set i 0} {$i < $count} {incr i} {
    gtk_ffi::call gtk_widget_get_visible bool pointer $ptr
}
set end [clock microseconds]
set total [expr {$end - $start}]
puts [format "   Total: %8.2f ms | Per Call: %6.2f µs" [expr {$total/1000.0}] [expr {double($total)/$count}]]

# 2. Command Dispatch (Tcl Layer -> C-FFI)
puts "\n[format "%-40s" "2. Command Dispatch (\$win pointer):"]"
set start [clock microseconds]
for {set i 0} {$i < $count} {incr i} {
    $win pointer
}
set end [clock microseconds]
set total [expr {$end - $start}]
puts [format "   Total: %8.2f ms | Per Call: %6.2f µs" [expr {$total/1000.0}] [expr {double($total)/$count}]]

# 3. Property Cget (Tcl Logic -> FFI)
puts "\n[format "%-40s" "3. Property Access (\$win cget -title):"]"
set start [clock microseconds]
for {set i 0} {$i < $count} {incr i} {
    $win cget -title
}
set end [clock microseconds]
set total [expr {$end - $start}]
puts [format "   Total: %8.2f ms | Per Call: %6.2f µs" [expr {$total/1000.0}] [expr {double($total)/$count}]]

# 4. Signal Callback Overhead (C -> Tcl -> C)
puts "\n[format "%-40s" "4. Signal Callback Overhead (Adjustment value-changed):"]"
set adj [gtk_ffi::call gtk_adjustment_new pointer double 0.0 double 0.0 double 1000000.0 double 1.0 double 10.0 double 0.0]
set ::callback_hits 0
# Use a simple proc to avoid apply overhead if possible
proc ::test_cb {args} { incr ::callback_hits }
gtk_ffi::signal_connect $adj "value-changed" {} ::test_cb

set callback_count 10000
set start [clock microseconds]
for {set i 0} {$i < $callback_count} {incr i} {
    gtk_ffi::call gtk_adjustment_set_value void pointer $adj double [expr {double($i + 1)}]
}
set end [clock microseconds]
set total [expr {$end - $start}]
puts [format "   Total: %8.2f ms | Per Call: %6.2f µs (Hits: %s)" [expr {$total/1000.0}] [expr {double($total)/$callback_count}] $::callback_hits]

# 5. Summary of Raw Performance
puts "\n===================================================="
puts " Signal Handling Potential: [format "%.2f signals/sec" [expr {1000000.0 / (double($total)/$callback_count)}]]"
puts "===================================================="

$win destroy
exit
