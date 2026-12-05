#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]

puts "Testing Graphene matrix output..."
set mat [graphene3d::perspective 45.0 1.33 0.1 100.0]
set floatArray [graphene3d::to_float $mat]

puts "Perspective Matrix Floats:"
for {set i 0} {$i < 16} {incr i} {
    set val [gcl::peek $floatArray [expr {$i * 4}] float]
    puts "$i: $val"
}

gcl::free $floatArray
graphene3d::free_matrix $mat

set tMat [graphene3d::translate -1.5 0.0 -6.0]
set tFloat [graphene3d::to_float $tMat]
puts "\nTranslation Matrix Floats:"
for {set i 0} {$i < 16} {incr i} {
    set val [gcl::peek $tFloat [expr {$i * 4}] float]
    puts "$i: $val"
}

gcl::free $tFloat
graphene3d::free_matrix $tMat

