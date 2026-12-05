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

set render_vs {
#version 300 es
layout (location = 0) in vec4 position;
layout (location = 1) in vec4 color;

uniform mat4 model_matrix;
uniform mat4 projection_matrix;

out vec4 vs_color;

void main(void)
{
    gl_Position = projection_matrix * (model_matrix * position);
    vs_color = color;
}
}

set render_fs {
#version 300 es
precision mediump float;

in vec4 vs_color;
layout (location = 0) out vec4 color;

void main(void)
{
    color = vs_color;
}
}

set ::app_time 0

proc check_shader {shader type} {
    set status [gcl::malloc 4]
    gcl::glGetShaderiv $shader $::GL_COMPILE_STATUS $status
    if {[gcl::peek $status 0 int] == 0} {
        puts "Shader Compile Error ($type)"
        set lenPtr [gcl::malloc 4]
        gcl::glGetShaderiv $shader 0x8B84 $lenPtr
        set len [gcl::peek $lenPtr 0 int]
        gcl::free $lenPtr
        if {$len > 0} {
            set logPtr [gcl::malloc $len]
            gtk_ffi::call glGetShaderInfoLog void uint $shader int $len pointer 0 pointer $logPtr
            puts "Log: [gtk_ffi::call g_strdup string pointer $logPtr]"
            gcl::free $logPtr
        }
    }
    gcl::free $status
}

proc on_realize {area} {
    global render_vs render_fs
    $area make_current
    
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $render_vs
    gcl::glCompileShader $vs
    check_shader $vs "Vertex"
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $render_fs
    gcl::glCompileShader $fs
    check_shader $fs "Fragment"
    
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram $program
    
    set ::render_prog $program
    set ::render_model_matrix_loc [gcl::glGetUniformLocation $program "model_matrix"]
    set ::render_projection_matrix_loc [gcl::glGetUniformLocation $program "projection_matrix"]
    
    # 8 corners of a cube, side length 2, centered on origin
    set cube_positions {
        -1.0 -1.0 -1.0 1.0
        -1.0 -1.0  1.0 1.0
        -1.0  1.0 -1.0 1.0
        -1.0  1.0  1.0 1.0
         1.0 -1.0 -1.0 1.0
         1.0 -1.0  1.0 1.0
         1.0  1.0 -1.0 1.0
         1.0  1.0  1.0 1.0
    }
    
    set cube_colors {
        1.0 1.0 1.0 1.0
        1.0 1.0 0.0 1.0
        1.0 0.0 1.0 1.0
        1.0 0.0 0.0 1.0
        0.0 1.0 1.0 1.0
        0.0 1.0 0.0 1.0
        0.0 0.0 1.0 1.0
        0.5 0.5 0.5 1.0
    }
    
    # Restart index is 0xFFFF (65535)
    set cube_indices {
        0 1 2 3 6 7 4 5
        65535
        2 6 0 4 1 5 3 7
    }
    
    set ptr [gcl::malloc 4]
    
    gcl::glGenBuffers 1 $ptr
    set ::ebo [gcl::peek $ptr 0 int]
    gcl::glBindBuffer 0x8893 $::ebo ;# GL_ELEMENT_ARRAY_BUFFER
    
    set idxPtr [gcl::carray::short $cube_indices]
    gcl::glBufferData 0x8893 [expr {17 * 2}] $idxPtr 0x88E4 ;# GL_STATIC_DRAW
    gcl::carray::free $idxPtr
    
    set ::vao [gcl::malloc 4]
    gtk_ffi::call glGenVertexArrays void int 1 pointer $::vao
    gcl::glBindVertexArray [gcl::peek $::vao 0 int]
    
    gcl::glGenBuffers 1 $ptr
    set ::vbo [gcl::peek $ptr 0 int]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::vbo
    
    set posSize [expr {8 * 4 * 4}]
    set colSize [expr {8 * 4 * 4}]
    set totalSize [expr {$posSize + $colSize}]
    
    gcl::glBufferData $::GL_ARRAY_BUFFER $totalSize 0 0x88E4 ;# GL_STATIC_DRAW
    
    set posPtr [gcl::carray::float $cube_positions]
    gtk_ffi::call glBufferSubData void uint $::GL_ARRAY_BUFFER int 0 int $posSize pointer $posPtr
    gcl::carray::free $posPtr
    
    set colPtr [gcl::carray::float $cube_colors]
    gtk_ffi::call glBufferSubData void uint $::GL_ARRAY_BUFFER int $posSize int $colSize pointer $colPtr
    gcl::carray::free $colPtr
    
    gcl::glVertexAttribPointer 0 4 $::GL_FLOAT 0 0 0
    gcl::glVertexAttribPointer 1 4 $::GL_FLOAT 0 0 $posSize
    gcl::glEnableVertexAttribArray 0
    gcl::glEnableVertexAttribArray 1
    
    gcl::free $ptr
    
    gcl::glClearColor 0.0 0.0 0.0 1.0
}

proc on_render {area context} {
    $area make_current
    
    set t [expr {double(int($::app_time) & 0x1FFF) / double(0x1FFF)}]
    
    gcl::glEnable $::GL_CULL_FACE
    gcl::glDisable $::GL_DEPTH_TEST
    
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    gcl::glUseProgram $::render_prog
    
    set mC [graphene3d::rotate [expr {$t * 720.0}] 0.0 0.0 1.0]
    set mB [graphene3d::rotate [expr {$t * 360.0}] 0.0 1.0 0.0]
    set mA [graphene3d::translate 0.0 0.0 -5.0]
    set t1 [graphene3d::multiply $mC $mB]
    set model_matrix [graphene3d::multiply $t1 $mA]
    
    set mod_f [graphene3d::to_float $model_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $::render_model_matrix_loc int 1 uint 0 pointer $mod_f
    
    set width [gtk_ffi::call gtk_widget_get_width int pointer [$area pointer]]
    set height [gtk_ffi::call gtk_widget_get_height int pointer [$area pointer]]
    if {$width == 0} { set width 1 }
    set aspect [expr {double($height) / double($width)}]
    
    set proj_mat [frustum -1.0 1.0 [expr {-1.0 * $aspect}] $aspect 1.0 500.0]
    set proj_f [graphene3d::to_float $proj_mat]
    gtk_ffi::call glUniformMatrix4fv void int $::render_projection_matrix_loc int 1 uint 0 pointer $proj_f
    
    graphene3d::free_matrix $mA
    graphene3d::free_matrix $mB
    graphene3d::free_matrix $mC
    graphene3d::free_matrix $t1
    graphene3d::free_matrix $model_matrix
    graphene3d::free_matrix $proj_mat
    gcl::free $mod_f
    gcl::free $proj_f
    
    gcl::glBindVertexArray [gcl::peek $::vao 0 int]
    gcl::glBindBuffer 0x8893 $::ebo ;# GL_ELEMENT_ARRAY_BUFFER
    
    # 0x8D69 = GL_PRIMITIVE_RESTART_FIXED_INDEX (GLES 3.0)
    # The max index value for GL_UNSIGNED_SHORT is 0xFFFF, which is exactly what we used.
    gcl::glEnable 0x8D69
    
    gtk_ffi::call glDrawElements void uint 0x0005 int 17 uint 0x1403 pointer 0 ;# GL_TRIANGLE_STRIP, 17, GL_UNSIGNED_SHORT
    
    gcl::glDisable 0x8D69
    
    set ::app_time [expr {$::app_time + 16}]
    
    return 1
}

set win [gcl::window -title "Red Book - 03 Primitive Restart" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 03-PrimitiveRestart - Drawing two disjoint triangle strips with a single draw call via index 0xFFFF" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show
.gla tick { .gla queue_render }
gcl::mainLoop
