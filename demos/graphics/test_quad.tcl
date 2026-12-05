#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
source [file join [file dirname [info script]] vermilion.tcl]
gcl::init

set shadow_vs {
#version 300 es
layout (location = 0) in vec2 in_position;
void main(void) {
    gl_Position = vec4(in_position, 0.5, 1.0);
}
}
set shadow_fs {
#version 300 es
precision mediump float;
layout (location = 0) out vec4 color;
void main(void) {
    color = vec4(1.0, 0.0, 0.0, 1.0); // RED
}
}
proc on_realize {area} {
    $area make_current
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $::shadow_vs
    gcl::glCompileShader $vs
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $::shadow_fs
    gcl::glCompileShader $fs
    set ::base_prog [gcl::glCreateProgram]
    gcl::glAttachShader $::base_prog $vs
    gcl::glAttachShader $::base_prog $fs
    gcl::glLinkProgram $::base_prog
    
    set ptr [gcl::malloc 4]
    gtk_ffi::call glGenVertexArrays void int 1 pointer $ptr
    set ::vao [gcl::peek $ptr 0 int]
    gcl::glBindVertexArray $::vao
    
    gcl::glGenBuffers 1 $ptr
    set ::quad_vbo [gcl::peek $ptr 0 int]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::quad_vbo
    set quad_data [list -1.0 -1.0  1.0 -1.0  -1.0 1.0  1.0 1.0]
    set vPtr [gcl::carray::float $quad_data]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {8 * 4}] 0 $::GL_STATIC_DRAW
    gtk_ffi::call glBufferSubData void uint $::GL_ARRAY_BUFFER int 0 int [expr {8 * 4}] pointer $vPtr
    gcl::carray::free $vPtr
    gcl::glVertexAttribPointer 0 2 $::GL_FLOAT 0 8 0
    gcl::glEnableVertexAttribArray 0
    gcl::free $ptr
}

set ::frame_count 0
proc on_render {area context} {
    $area make_current
    gtk_ffi::call glClearColor void float 0.0 float 1.0 float 0.0 float 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT}]
    gcl::glUseProgram $::base_prog
    gcl::glBindVertexArray $::vao
    gtk_ffi::call glDrawArrays void uint 0x0005 int 0 int 4
    
    set w [$area get_allocated_width]
    set h [$area get_allocated_height]
    set buf [gcl::malloc [expr {$w*$h*4}]]
    gtk_ffi::call glReadPixels void int 0 int 0 int $w int $h uint 0x1908 uint 0x1401 pointer $buf
    set bin [gtk_ffi::get_data_block $buf [expr {$w*$h*4}]]
    gcl::free $buf
    
    set fd [open /tmp/fb.txt w]
    puts $fd "$w $h"
    binary scan $bin c* bytes
    puts $fd $bytes
    close $fd
    
    puts "Rendered! Exiting."
    exit
    return 1
}

set win [gcl::window -width 800 -height 600]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W"]
$win add $gla
$win show
gcl::mainLoop
