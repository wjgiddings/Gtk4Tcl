#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]

proc frustum {left right bottom top zNear zFar} {
    set mat [graphene3d::alloc_matrix]
    gtk_ffi::call graphene_matrix_init_frustum void pointer $mat float $left float $right float $bottom float $top float $zNear float $zFar
    return $mat
}

set vertexShaderSource {
#version 300 es
uniform mat4 model_matrix;
uniform mat4 projection_matrix;

layout (location = 0) in vec4 position;
layout (location = 1) in vec4 color;

out vec4 vs_fs_color;

void main(void)
{
    vs_fs_color = color;
    gl_Position = projection_matrix * (model_matrix * position);
}
}

set fragmentShaderSource {
#version 300 es
precision mediump float;
in vec4 vs_fs_color;
layout (location = 0) out vec4 color;
void main(void)
{
    color = vs_fs_color;
}
}

set vertex_positions {
    -1.0 -1.0  0.0 1.0
     1.0 -1.0  0.0 1.0
    -1.0  1.0  0.0 1.0
    -1.0 -1.0  0.0 1.0
}

set vertex_colors {
    1.0 1.0 1.0 1.0
    1.0 1.0 0.0 1.0
    1.0 0.0 1.0 1.0
    0.0 1.0 1.0 1.0
}

set vertex_indices {
    0 1 2
}

proc check_shader {shader type} {
    set status [gcl::malloc 4]
    gcl::glGetShaderiv $shader $::GL_COMPILE_STATUS $status
    if {[gcl::peek $status 0 int] == 0} {
        puts "Shader Compile Error ($type)"
    }
    gcl::free $status
}

proc on_realize {area} {
    global vertexShaderSource fragmentShaderSource vertex_positions vertex_colors vertex_indices
    $area make_current
    
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $vertexShaderSource
    gcl::glCompileShader $vs
    check_shader $vs "Vertex"
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $fragmentShaderSource
    gcl::glCompileShader $fs
    check_shader $fs "Fragment"
    
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram $program
    
    set ::render_prog $program
    
    gcl::glDeleteShader $vs
    gcl::glDeleteShader $fs
    
    set ::render_model_matrix_loc [gcl::glGetUniformLocation $program "model_matrix"]
    set ::render_projection_matrix_loc [gcl::glGetUniformLocation $program "projection_matrix"]

    set ptr [gcl::malloc 4]
    
    # VAO
    gcl::glGenVertexArrays 1 $ptr
    set ::VAO [gcl::peek $ptr 0 int]
    
    # VBO
    gcl::glGenBuffers 1 $ptr
    set ::VBO [gcl::peek $ptr 0 int]
    
    # EBO
    gcl::glGenBuffers 1 $ptr
    set ::EBO [gcl::peek $ptr 0 int]
    
    gcl::free $ptr
    
    gcl::glBindVertexArray $::VAO
    
    # EBO Setup
    gcl::glBindBuffer $::GL_ELEMENT_ARRAY_BUFFER $::EBO
    set idxPtr [gcl::carray::short $vertex_indices]
    set idxSize [expr {[llength $vertex_indices] * 2}]
    gcl::glBufferData $::GL_ELEMENT_ARRAY_BUFFER $idxSize $idxPtr $::GL_STATIC_DRAW
    gcl::carray::free $idxPtr
    
    # VBO Setup
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO
    set posSize [expr {[llength $vertex_positions] * 4}]
    set colSize [expr {[llength $vertex_colors] * 4}]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {$posSize + $colSize}] 0 $::GL_STATIC_DRAW
    
    set posPtr [gcl::carray::float $vertex_positions]
    gtk_ffi::call glBufferSubData void uint $::GL_ARRAY_BUFFER long 0 long $posSize pointer $posPtr
    gcl::carray::free $posPtr
    
    set colPtr [gcl::carray::float $vertex_colors]
    gtk_ffi::call glBufferSubData void uint $::GL_ARRAY_BUFFER long $posSize long $colSize pointer $colPtr
    gcl::carray::free $colPtr
    
    gcl::glVertexAttribPointer 0 4 $::GL_FLOAT false 0 0
    gcl::glVertexAttribPointer 1 4 $::GL_FLOAT false 0 $posSize
    gcl::glEnableVertexAttribArray 0
    gcl::glEnableVertexAttribArray 1
}

set ::app_time 0

proc on_render {area context} {
    $area make_current
    
    gcl::glEnable $::GL_CULL_FACE
    gcl::glDisable $::GL_DEPTH_TEST
    
    gcl::glClearColor 0.0 0.0 0.0 0.0
    gcl::glClear $::GL_COLOR_BUFFER_BIT
    
    gcl::glUseProgram $::render_prog
    
    set width [gtk_ffi::call gtk_widget_get_width int pointer [$area pointer]]
    set height [gtk_ffi::call gtk_widget_get_height int pointer [$area pointer]]
    if {$width == 0} { set width 1 }
    set aspect [expr {double($height) / double($width)}]
    
    set proj_mat [frustum -1.0 1.0 [expr {-1.0 * $aspect}] $aspect 1.0 500.0]
    set proj_f [graphene3d::to_float $proj_mat]
    gtk_ffi::call glUniformMatrix4fv void int $::render_projection_matrix_loc int 1 uint 0 pointer $proj_f
    
    gcl::glBindVertexArray $::VAO
    gcl::glBindBuffer $::GL_ELEMENT_ARRAY_BUFFER $::EBO
    
    # DrawArrays
    set model_mat [graphene3d::translate -3.0 0.0 -5.0]
    set model_f [graphene3d::to_float $model_mat]
    gtk_ffi::call glUniformMatrix4fv void int $::render_model_matrix_loc int 1 uint 0 pointer $model_f
    gcl::glDrawArrays $::GL_TRIANGLES 0 3
    
    graphene3d::free_matrix $model_mat
    gcl::free $model_f
    
    # DrawElements
    set model_mat [graphene3d::translate -1.0 0.0 -5.0]
    set model_f [graphene3d::to_float $model_mat]
    gtk_ffi::call glUniformMatrix4fv void int $::render_model_matrix_loc int 1 uint 0 pointer $model_f
    gcl::glDrawElements $::GL_TRIANGLES 3 $::GL_UNSIGNED_SHORT 0
    
    graphene3d::free_matrix $model_mat
    gcl::free $model_f
    
    # DrawElementsBaseVertex
    set model_mat [graphene3d::translate 1.0 0.0 -5.0]
    set model_f [graphene3d::to_float $model_mat]
    gtk_ffi::call glUniformMatrix4fv void int $::render_model_matrix_loc int 1 uint 0 pointer $model_f
    gtk_ffi::call glDrawElementsBaseVertex void uint $::GL_TRIANGLES int 3 uint $::GL_UNSIGNED_SHORT pointer 0 int 1
    
    graphene3d::free_matrix $model_mat
    gcl::free $model_f
    
    # DrawArraysInstanced
    set model_mat [graphene3d::translate 3.0 0.0 -5.0]
    set model_f [graphene3d::to_float $model_mat]
    gtk_ffi::call glUniformMatrix4fv void int $::render_model_matrix_loc int 1 uint 0 pointer $model_f
    gtk_ffi::call glDrawArraysInstanced void uint $::GL_TRIANGLES int 0 int 3 int 1
    
    graphene3d::free_matrix $model_mat
    gcl::free $model_f
    
    graphene3d::free_matrix $proj_mat
    gcl::free $proj_f
    
    incr ::app_time
    return 1
}

set win [gcl::window -title "Red Book - 03 DrawCommands" -width 800 -height 600]
set box [gcl::box -orientation vertical]

set infoBar [gcl::label -text "<b>Info:</b> 03-DrawCommands - Demonstrates multiple OpenGL draw calls (No User Input)" \
    -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W"]
rename $gla .gla

$box add $infoBar
$box add .gla -expand 1 -fill 1

$win add $box
$win show

.gla tick {
    .gla queue_render
}

gcl::mainLoop
