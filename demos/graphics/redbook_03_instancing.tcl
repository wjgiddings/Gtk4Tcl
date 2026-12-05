#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
source [file join [file dirname [info script]] vermilion.tcl]
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]

proc frustum {left right bottom top zNear zFar} {
    set mat [graphene3d::alloc_matrix]
    gtk_ffi::call graphene_matrix_init_frustum void pointer $mat float $left float $right float $bottom float $top float $zNear float $zFar
    return $mat
}

set ::vbm_object_0 0

set render_vs {
#version 300 es
uniform mat4 model_matrix[4];
uniform mat4 projection_matrix;

layout (location = 0) in vec4 position;
layout (location = 1) in vec3 normal;

layout (location = 3) in vec4 instance_weights;
layout (location = 4) in vec4 instance_color;

out vec3 vs_fs_normal;
out vec4 vs_fs_color;

void main(void)
{
    int n;
    mat4 m = mat4(0.0);
    vec4 pos = position;
    vec4 weights = normalize(instance_weights);
    for (n = 0; n < 4; n++)
    {
        m += (model_matrix[n] * weights[n]);
    }
    vs_fs_normal = normalize((m * vec4(normal, 0.0)).xyz);
    vs_fs_color = instance_color;
    gl_Position = projection_matrix * (m * pos);
}
}

set render_fs {
#version 300 es
precision mediump float;
layout (location = 0) out vec4 color;
in vec3 vs_fs_normal;
in vec4 vs_fs_color;

void main(void)
{
    color = vs_fs_color * (0.1 + abs(vs_fs_normal.z)) + vec4(0.8, 0.9, 0.7, 1.0) * pow(abs(vs_fs_normal.z), 40.0);
}
}

proc check_shader {shader type} {
    set status [gcl::malloc 4]
    gcl::glGetShaderiv $shader $::GL_COMPILE_STATUS $status
    if {[gcl::peek $status 0 int] == 0} {
        puts "Shader Compile Error ($type)"
        set log [gcl::malloc 1024]
        gcl::glGetShaderInfoLog $shader 1024 0 $log
        puts "Log: [gcl::peek $log 0 string]"
        gcl::free $log
    }
    gcl::free $status
}

set ::INSTANCE_COUNT 200

proc on_realize {area} {
    global render_vs render_fs
    $area make_current
    vermilion::init
    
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
    set ::render_model_matrix_loc [gcl::glGetUniformLocation $program {model_matrix[0]}]
    set ::render_projection_matrix_loc [gcl::glGetUniformLocation $program "projection_matrix"]
    
    set ptr [gcl::malloc 4]
    
    set ::vbm_object_0 [vermilion::load_vbm "/home/wjgiddings/Downloads/OGLPG-9th-Edition/OGLPG-9th-Edition/bin/media/armadillo_low.vbm" 0 1 2]
    vermilion::bind_vao $::vbm_object_0
    
    set colors [list]
    for {set n 0} {$n < $::INSTANCE_COUNT} {incr n} {
        set a [expr {double($n) / 4.0}]
        set b [expr {double($n) / 5.0}]
        set c [expr {double($n) / 6.0}]
        
        lappend colors [expr {0.5 * (sin($a + 1.0) + 1.0)}]
        lappend colors [expr {0.5 * (sin($b + 2.0) + 1.0)}]
        lappend colors [expr {0.5 * (sin($c + 3.0) + 1.0)}]
        lappend colors 1.0
    }
    
    set ptr [gcl::malloc 4]
    gcl::glGenBuffers 1 $ptr
    set ::weight_vbo [gcl::peek $ptr 0 int]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::weight_vbo
    set colPtr [gcl::carray::float $colors]
    set size [expr {$::INSTANCE_COUNT * 16}]
    gcl::glBufferData $::GL_ARRAY_BUFFER $size $colPtr 0x88E8 ;# GL_DYNAMIC_DRAW
    
    gtk_ffi::call glVertexAttribDivisor void uint 3 uint 1
    gcl::glVertexAttribPointer 3 4 $::GL_FLOAT false 0 0
    gcl::glEnableVertexAttribArray 3
    
    gcl::glGenBuffers 1 $ptr
    set ::color_vbo [gcl::peek $ptr 0 int]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::color_vbo
    gcl::glBufferData $::GL_ARRAY_BUFFER $size $colPtr 0x88E4 ;# GL_STATIC_DRAW
    
    gtk_ffi::call glVertexAttribDivisor void uint 4 uint 1
    gcl::glVertexAttribPointer 4 4 $::GL_FLOAT false 0 0
    gcl::glEnableVertexAttribArray 4
    
    gcl::carray::free $colPtr
    gcl::free $ptr
    
    gcl::glBindVertexArray 0
}

set ::app_time 0

proc on_render {area context} {
    $area make_current
    
    set t [expr {double(int($::app_time) & 0x3FFFF) / double(0x3FFFF)}]
    
    set weights [list]
    for {set n 0} {$n < $::INSTANCE_COUNT} {incr n} {
        set a [expr {double($n) / 4.0}]
        set b [expr {double($n) / 5.0}]
        set c [expr {double($n) / 6.0}]
        
        lappend weights [expr {0.5 * (sin($t * 6.28318531 * 8.0 + $a) + 1.0)}]
        lappend weights [expr {0.5 * (sin($t * 6.28318531 * 26.0 + $b) + 1.0)}]
        lappend weights [expr {0.5 * (sin($t * 6.28318531 * 21.0 + $c) + 1.0)}]
        lappend weights [expr {0.5 * (sin($t * 6.28318531 * 13.0 + $a + $b) + 1.0)}]
    }
    
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::weight_vbo
    set weightPtr [gcl::carray::float $weights]
    set size [expr {$::INSTANCE_COUNT * 16}]
    gcl::glBufferData $::GL_ARRAY_BUFFER $size $weightPtr 0x88E8 ;# GL_DYNAMIC_DRAW
    gcl::carray::free $weightPtr
    
    gcl::glClearColor 0.0 0.0 0.0 0.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    gcl::glEnable $::GL_CULL_FACE
    gcl::glEnable $::GL_DEPTH_TEST
    gcl::glDepthFunc 0x0203 ;# GL_LEQUAL
    
    gcl::glUseProgram $::render_prog
    
    set floatArray [gcl::malloc 256] ;# 4 matrices * 16 floats * 4 bytes = 256 bytes
    for {set n 0} {$n < 4} {incr n} {
        set m1 [graphene3d::scale 5.0 5.0 5.0]
        set m2 [graphene3d::rotate [expr {$t * 360.0 * 40.0 + ($n + 1) * 29.0}] 0.0 1.0 0.0]
        set m3 [graphene3d::rotate [expr {$t * 360.0 * 20.0 + ($n + 1) * 35.0}] 0.0 0.0 1.0]
        set m4 [graphene3d::rotate [expr {$t * 360.0 * 30.0 + ($n + 1) * 67.0}] 0.0 1.0 0.0]
        set m5 [graphene3d::translate [expr {$n * 10.0 - 15.0}] 0.0 0.0]
        set m6 [graphene3d::scale 0.01 0.01 0.01]
        
        set t1 [graphene3d::multiply $m6 $m5]
        set t2 [graphene3d::multiply $t1 $m4]
        set t3 [graphene3d::multiply $t2 $m3]
        set t4 [graphene3d::multiply $t3 $m2]
        set final_mat [graphene3d::multiply $t4 $m1]
        
        set off [expr {$n * 64}]
        set srcPtr [gcl::malloc 64]
        gtk_ffi::call graphene_matrix_to_float void pointer $final_mat pointer $srcPtr
        
        for {set i 0} {$i < 64} {incr i 4} {
            set val [gcl::peek $srcPtr $i float]
            gcl::poke $floatArray [expr {$off + $i}] float $val
        }
        
        gcl::free $srcPtr
        graphene3d::free_matrix $m1
        graphene3d::free_matrix $m2
        graphene3d::free_matrix $m3
        graphene3d::free_matrix $m4
        graphene3d::free_matrix $m5
        graphene3d::free_matrix $m6
        graphene3d::free_matrix $t1
        graphene3d::free_matrix $t2
        graphene3d::free_matrix $t3
        graphene3d::free_matrix $t4
        graphene3d::free_matrix $final_mat
    }
    
    gtk_ffi::call glUniformMatrix4fv void int $::render_model_matrix_loc int 4 uint 0 pointer $floatArray
    gcl::free $floatArray
    
    set width [gtk_ffi::call gtk_widget_get_width int pointer [$area pointer]]
    set height [gtk_ffi::call gtk_widget_get_height int pointer [$area pointer]]
    if {$width == 0} { set width 1 }
    set aspect [expr {double($height) / double($width)}]
    
    set p1 [frustum -1.0 1.0 [expr {-1.0 * $aspect}] $aspect 1.0 5000.0]
    set p2 [graphene3d::translate 0.0 0.0 -100.0]
    set proj_mat [graphene3d::multiply $p2 $p1]
    
    set proj_f [graphene3d::to_float $proj_mat]
    gtk_ffi::call glUniformMatrix4fv void int $::render_projection_matrix_loc int 1 uint 0 pointer $proj_f
    
    vermilion::render $::vbm_object_0 0 $::INSTANCE_COUNT
    
    graphene3d::free_matrix $p1
    graphene3d::free_matrix $p2
    graphene3d::free_matrix $proj_mat
    gcl::free $proj_f
    
    set ::app_time [expr {$::app_time + 16}]
    return 1
}

set win [gcl::window -title "Red Book - 03 Instancing" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 03-Instancing - Renders 200 Armadillos using glDrawElementsInstanced" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -hasDepthBuffer 1 -onRender "on_render %W %0" -onRealize "on_realize %W"]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show
.gla tick { .gla queue_render }
gcl::mainLoop
