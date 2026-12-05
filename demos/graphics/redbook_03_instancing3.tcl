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
#version 320 es
layout (location = 0) in vec4 position;
layout (location = 1) in vec3 normal;

uniform mat4 view_matrix;
uniform mat4 projection_matrix;

uniform highp samplerBuffer color_tbo;
uniform highp samplerBuffer model_matrix_tbo;

out vec3 vertex_normal;
out vec4 vertex_color;

void main(void)
{
    vec4 color = texelFetch(color_tbo, gl_InstanceID);
    
    vec4 col1 = texelFetch(model_matrix_tbo, gl_InstanceID * 4);
    vec4 col2 = texelFetch(model_matrix_tbo, gl_InstanceID * 4 + 1);
    vec4 col3 = texelFetch(model_matrix_tbo, gl_InstanceID * 4 + 2);
    vec4 col4 = texelFetch(model_matrix_tbo, gl_InstanceID * 4 + 3);
    
    mat4 model_matrix = mat4(col1, col2, col3, col4);
    
    mat4 model_view_matrix = view_matrix * model_matrix;
    gl_Position = projection_matrix * (model_view_matrix * position);
    vertex_normal = mat3(model_view_matrix) * normal;
    vertex_color = color;
}
}

set render_fs {
#version 320 es
precision mediump float;
layout (location = 0) out vec4 color;

in vec3 vertex_normal;
in vec4 vertex_color;

void main(void)
{
    color = vertex_color * (0.1 + abs(vertex_normal.z)) + vec4(0.8, 0.9, 0.7, 1.0) * pow(abs(vertex_normal.z), 40.0);
}
}

set ::INSTANCE_COUNT 100
set ::app_time 0

proc check_shader {shader type} {
    set status [gcl::malloc 4]
    gcl::glGetShaderiv $shader $::GL_COMPILE_STATUS $status
    if {[gcl::peek $status 0 int] == 0} {
        puts "Shader Compile Error ($type)"
        set lenPtr [gcl::malloc 4]
        gcl::glGetShaderiv $shader 0x8B84 $lenPtr ;# GL_INFO_LOG_LENGTH
        set len [gcl::peek $lenPtr 0 int]
        gcl::free $lenPtr
        if {$len > 0} {
            set logPtr [gcl::malloc $len]
            gtk_ffi::call glGetShaderInfoLog void uint $shader int $len pointer 0 pointer $logPtr
            set logStr [gtk_ffi::call g_strdup string pointer $logPtr]
            puts "Log: $logStr"
            gcl::free $logPtr
        }
    }
    gcl::free $status
}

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
    set ::render_view_matrix_loc [gcl::glGetUniformLocation $program "view_matrix"]
    set ::render_projection_matrix_loc [gcl::glGetUniformLocation $program "projection_matrix"]
    
    set ::color_tbo_loc [gcl::glGetUniformLocation $program "color_tbo"]
    set ::model_matrix_tbo_loc [gcl::glGetUniformLocation $program "model_matrix_tbo"]
    
    gcl::glUseProgram $program
    gcl::glUniform1i $::color_tbo_loc 0
    gcl::glUniform1i $::model_matrix_tbo_loc 1
    
    set ::vbm_object_0 [vermilion::load_vbm "/home/wjgiddings/Downloads/OGLPG-9th-Edition/OGLPG-9th-Edition/bin/media/armadillo_low.vbm" 0 1 -1]
    
    # Generate colors
    set colors [list]
    for {set n 0} {$n < $::INSTANCE_COUNT} {incr n} {
        set a [expr {double($n) / 4.0}]
        set b [expr {double($n) / 5.0}]
        set c [expr {double($n) / 6.0}]
        
        lappend colors [expr {0.5 + 0.25 * (sin($a + 1.0) + 1.0)}]
        lappend colors [expr {0.5 + 0.25 * (sin($b + 2.0) + 1.0)}]
        lappend colors [expr {0.5 + 0.25 * (sin($c + 3.0) + 1.0)}]
        lappend colors 1.0
    }
    
    # 0x8C2A = GL_TEXTURE_BUFFER
    # 0x8814 = GL_RGBA32F
    
    set ptr [gcl::malloc 4]
    
    # Color TBO setup
    gcl::glGenTextures 1 $ptr
    set ::color_tbo [gcl::peek $ptr 0 int]
    gcl::glBindTexture 0x8C2A $::color_tbo
    
    gcl::glGenBuffers 1 $ptr
    set ::color_buffer [gcl::peek $ptr 0 int]
    gcl::glBindBuffer 0x8C2A $::color_buffer
    
    set colPtr [gcl::carray::float $colors]
    set size [expr {$::INSTANCE_COUNT * 16}]
    gcl::glBufferData 0x8C2A $size $colPtr 0x88E4 ;# GL_STATIC_DRAW
    gcl::carray::free $colPtr
    
    gtk_ffi::call glTexBuffer void uint 0x8C2A uint 0x8814 uint $::color_buffer
    
    gcl::glActiveTexture 0x84C1 ;# GL_TEXTURE1
    gcl::glGenTextures 1 $ptr
    set ::model_matrix_tbo [gcl::peek $ptr 0 int]
    gcl::glBindTexture 0x8C2A $::model_matrix_tbo
    
    gcl::glGenBuffers 1 $ptr
    set ::model_matrix_buffer [gcl::peek $ptr 0 int]
    gcl::glBindBuffer 0x8C2A $::model_matrix_buffer
    gcl::glBufferData 0x8C2A [expr {$::INSTANCE_COUNT * 64}] 0 0x88E8 ;# GL_DYNAMIC_DRAW
    
    gtk_ffi::call glTexBuffer void uint 0x8C2A uint 0x8814 uint $::model_matrix_buffer
    gcl::glActiveTexture 0x84C0 ;# GL_TEXTURE0
    
    gcl::free $ptr
}

proc on_render {area context} {
    $area make_current
    
    set t [expr {double(int($::app_time) & 0x3FFF) / double(0x3FFF)}]
    
    set floatArray [gcl::malloc [expr {$::INSTANCE_COUNT * 64}]]
    
    for {set n 0} {$n < $::INSTANCE_COUNT} {incr n} {
        set a [expr {50.0 * $n / 4.0}]
        set b [expr {50.0 * $n / 5.0}]
        set c [expr {50.0 * $n / 6.0}]
        
        # translate * rotateZ * rotateY * rotateX
        set mD [graphene3d::translate [expr {10.0 + $a}] [expr {40.0 + $b}] [expr {50.0 + $c}]]
        set mC [graphene3d::rotate [expr {$c + $t * 360.0}] 0.0 0.0 1.0]
        set mB [graphene3d::rotate [expr {$b + $t * 360.0}] 0.0 1.0 0.0]
        set mA [graphene3d::rotate [expr {$a + $t * 360.0}] 1.0 0.0 0.0]
        
        set t1 [graphene3d::multiply $mD $mC]
        set t2 [graphene3d::multiply $t1 $mB]
        set final_mat [graphene3d::multiply $t2 $mA]
        
        set off [expr {$n * 64}]
        set srcPtr [gcl::malloc 64]
        gtk_ffi::call graphene_matrix_to_float void pointer $final_mat pointer $srcPtr
        
        for {set i 0} {$i < 64} {incr i 4} {
            set val [gcl::peek $srcPtr $i float]
            gcl::poke $floatArray [expr {$off + $i}] float $val
        }
        
        gcl::free $srcPtr
        graphene3d::free_matrix $mD
        graphene3d::free_matrix $mC
        graphene3d::free_matrix $mB
        graphene3d::free_matrix $mA
        graphene3d::free_matrix $t1
        graphene3d::free_matrix $t2
        graphene3d::free_matrix $final_mat
    }
    
    gcl::glBindBuffer 0x8C2A $::model_matrix_buffer
    gtk_ffi::call glBufferSubData void uint 0x8C2A int 0 int [expr {$::INSTANCE_COUNT * 64}] pointer $floatArray
    gcl::free $floatArray
    
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    gcl::glEnable $::GL_CULL_FACE
    gcl::glEnable $::GL_DEPTH_TEST
    
    gcl::glUseProgram $::render_prog
    
    # View Matrix
    set v1 [graphene3d::rotate [expr {$t * 360.0 * 2.0}] 0.0 1.0 0.0]
    set v2 [graphene3d::translate 0.0 0.0 -1500.0]
    set view_mat [graphene3d::multiply $v1 $v2]
    
    set view_f [graphene3d::to_float $view_mat]
    gtk_ffi::call glUniformMatrix4fv void int $::render_view_matrix_loc int 1 uint 0 pointer $view_f
    graphene3d::free_matrix $v1
    graphene3d::free_matrix $v2
    graphene3d::free_matrix $view_mat
    gcl::free $view_f
    
    # Projection Matrix
    set width [gtk_ffi::call gtk_widget_get_width int pointer [$area pointer]]
    set height [gtk_ffi::call gtk_widget_get_height int pointer [$area pointer]]
    if {$width == 0} { set width 1 }
    set aspect [expr {double($height) / double($width)}]
    
    set proj_mat [frustum -1.0 1.0 [expr {-1.0 * $aspect}] $aspect 1.0 5000.0]
    set proj_f [graphene3d::to_float $proj_mat]
    gtk_ffi::call glUniformMatrix4fv void int $::render_projection_matrix_loc int 1 uint 0 pointer $proj_f
    graphene3d::free_matrix $proj_mat
    gcl::free $proj_f
    
    vermilion::render $::vbm_object_0 0 $::INSTANCE_COUNT
    
    set ::app_time [expr {$::app_time + 16}]
    
    return 1
}

set win [gcl::window -title "Red Book - 03 Instancing 3" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 03-Instancing3 - Rendering 100 instanced armadillos using Texture Buffer Objects (TBO)" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show
.gla tick { .gla queue_render }
gcl::mainLoop
