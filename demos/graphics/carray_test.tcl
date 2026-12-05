#!/usr/bin/env tclsh
set ::dir [file normalize [file join [file dirname [info script]] "../../"]]
source [file join $::dir src Gtk4Tcl.tcl]

puts "Testing gcl::carray memory bridge..."

set myFloats {1.0 2.5 3.14159 -4.0}
puts "Original Tcl List: $myFloats"

# Allocate and copy
set ptr [gcl::carray::float $myFloats]
puts "Allocated pointer: $ptr"

# Read back to verify
set readFloats {}
for {set i 0} {$i < 4} {incr i} {
    set val [gtk_ffi::peek $ptr [expr {$i * 4}] float]
    # format to avoid minor floating point diffs in output
    lappend readFloats [format "%.5f" $val]
}
puts "Read back from C memory: $readFloats"

gcl::carray::free $ptr
puts "Freed pointer."

if {[lindex $readFloats 2] eq "3.14159"} {
    puts "SUCCESS: Memory bridge is working correctly."
} else {
    puts "FAILURE: Memory bridge verification failed."
}
