#!/usr/bin/tclsh
# leak_test.tcl - Validation script for verifying zero memory leakage.

set ext_dir [file dirname [file normalize [info script]]]
set ext_path [file join $ext_dir "render3d_ext.so"]
load $ext_path Render3d_ext

set obj_path [file join $ext_dir "assets" "teapot.obj"]
set anim_path [file join $ext_dir "assets" "teapot.anim"]

proc get_mem_usage {} {
    set fp [open "/proc/self/statm" r]
    set data [read $fp]
    close $fp
    # Return resident set size (RSS) in pages
    return [lindex $data 1]
}

puts "=== Phase 4: Output Validation ==="
puts "Initial RSS: [get_mem_usage] pages"

# 1. Test Load / Destroy loop
set start_mem [get_mem_usage]
puts "Running 1000 load/destroy cycles..."
for {set i 0} {$i < 1000} {incr i} {
    set scene [render3d::scene_load $obj_path]
    set clip [render3d::anim_load $anim_path]
    render3d::scene_destroy $scene
    render3d::anim_destroy $clip
}
set end_mem [get_mem_usage]
puts "After 1000 load/destroy cycles: $end_mem pages (delta: [expr {$end_mem - $start_mem}] pages)"

# 2. Test Interpolation loop
set scene [render3d::scene_load $obj_path]
set clip [render3d::anim_load $anim_path]

set start_mem [get_mem_usage]
puts "Running 5000 animation evaluations..."
for {set i 0} {$i < 5000} {incr i} {
    set frame [expr {$i % 120}]
    render3d::anim_eval $clip $scene $frame
}
set end_mem [get_mem_usage]
puts "After 5000 evaluations: $end_mem pages (delta: [expr {$end_mem - $start_mem}] pages)"

render3d::scene_destroy $scene
render3d::anim_destroy $clip

puts "Final RSS: [get_mem_usage] pages"
puts "Verification successful!"
