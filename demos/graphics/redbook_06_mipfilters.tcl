#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
source [file join [file dirname [info script]] vermilion.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

gcl::init

set shadow_vs {
#version 300 es
layout (location = 0) in vec3 in_position;
layout (location = 1) in vec2 in_texcoord;

out vec2 tex_coord;

uniform mat4 tc_rotate;

void main(void)
{
    gl_Position = tc_rotate * vec4(in_position, 1.0);
    tex_coord = in_texcoord;
}
}

set shadow_fs {
#version 300 es
precision mediump float;
in vec2 tex_coord;

layout (location = 0) out vec4 color;

uniform sampler2D tex;

void main(void)
{
    // Optionally we could add a bias here: texture(tex, tex_coord, 4.5)
    color = texture(tex, tex_coord);
}
}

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
    if {[catch {
        _on_realize $area
    } err]} {
        puts "ERROR IN ON_REALIZE: $err\n$::errorInfo"
        exit
    }
}
proc _on_realize {area} {
    global shadow_vs shadow_fs
    $area make_current
    vermilion::init
    
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $shadow_vs
    gcl::glCompileShader $vs
    check_shader $vs "Vertex"
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $shadow_fs
    gcl::glCompileShader $fs
    check_shader $fs "Fragment"
    
    set ::mipmap_prog [gcl::glCreateProgram]
    gcl::glAttachShader $::mipmap_prog $vs
    gcl::glAttachShader $::mipmap_prog $fs
    gcl::glLinkProgram $::mipmap_prog
    
    set ::skybox_rotate_loc [gcl::glGetUniformLocation $::mipmap_prog "tc_rotate"]
    
    set ptr [gcl::malloc 4]
    
    # --- VAO ---
    gtk_ffi::call glGenVertexArrays void int 1 pointer $ptr
    set ::vao [gcl::peek $ptr 0 int]
    gcl::glBindVertexArray $::vao
    
    gcl::glGenBuffers 1 $ptr
    set ::cube_vbo [gcl::peek $ptr 0 int]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::cube_vbo
    
    set plane_data [list \
        -20.0 0.0 -50.0   0.0 0.0 \
        -20.0 0.0  50.0   0.0 1.0 \
         20.0 0.0 -50.0   1.0 0.0 \
         20.0 0.0  50.0   1.0 1.0]
         
    set vPtr [gcl::carray::float $plane_data]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {20 * 4}] 0 $::GL_STATIC_DRAW
    gtk_ffi::call glBufferSubData void uint $::GL_ARRAY_BUFFER int 0 int [expr {20 * 4}] pointer $vPtr
    gcl::carray::free $vPtr
    
    # Stride is 5 floats (20 bytes)
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 20 0
    gcl::glVertexAttribPointer 1 2 $::GL_FLOAT 0 20 12
    gcl::glEnableVertexAttribArray 0
    gcl::glEnableVertexAttribArray 1
    
    # --- Generate Mipmap Texture ---
    gcl::glGenTextures 1 $ptr
    set ::tex [gcl::peek $ptr 0 int]
    gcl::glBindTexture $::GL_TEXTURE_2D $::tex
    
    for {set i 0} {$i < 7} {incr i} {
        set size [expr {64 >> $i}]
        set texture_data [list]
        for {set j 0} {$j < $size} {incr j} {
            for {set k 0} {$k < $size} {incr k} {
                set val [expr {($k ^ (64 - $j)) * 4}]
                # Clamp val to 0-255 just in case, though the math in C++ relies on byte truncation implicitly if it goes over.
                set val [expr {$val & 255}]
                lappend texture_data $val $val $val 255
            }
        }
        set bin [binary format c* $texture_data]
        set tPtr [gcl::malloc [string length $bin]]
        gtk_ffi::put_data $tPtr $bin
        
        gtk_ffi::call glTexImage2D void uint $::GL_TEXTURE_2D int $i int 0x8058 int $size int $size int 0 uint 0x1908 uint 0x1401 pointer $tPtr
        gcl::free $tPtr
    }
    
    # GL_NEAREST_MIPMAP_LINEAR = 0x2702, GL_NEAREST = 0x2600
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER 0x2702
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MAG_FILTER 0x2600
    
    gcl::free $ptr
}

set ::start_time [clock milliseconds]

proc on_render {area context} {
    set current_time [clock milliseconds]
    set t [expr {fmod(double($current_time - $::start_time) / 1000.0, 4.0)}]
    $area make_current
    
    gtk_ffi::call glClearColor void float 0.0 float 0.25 float 0.3 float 1.0
    gtk_ffi::call glClearDepthf void float 1.0
    gcl::glClear [expr {$::GL_DEPTH_BUFFER_BIT | $::GL_COLOR_BUFFER_BIT}]
    
    # GL_DEPTH_TEST = 0x0B71
    gtk_ffi::call glEnable void uint 0x0B71
    # GL_ALWAYS = 0x0207
    gtk_ffi::call glDepthFunc void uint 0x0207
    # GL_CULL_FACE = 0x0B44
    gtk_ffi::call glDisable void uint 0x0B44
    
    gcl::glUseProgram $::mipmap_prog
    
    set aspect [expr {800.0 / 600.0}]
    set m_rot [graphene3d::rotate [expr {80.0 * 3.0 * 0.03}] 1.0 0.0 0.0]
    set m_trans [graphene3d::translate 0.0 0.0 -60.0]
    set tc_matrix [graphene3d::multiply $m_rot $m_trans]
    set m_persp [graphene3d::perspective 35.0 [expr {1.0 / $aspect}] 0.1 700.0]
    set tc_matrix [graphene3d::multiply $tc_matrix $m_persp]
    
    set tc_ptr [graphene3d::to_float $tc_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $::skybox_rotate_loc int 1 uint 0 pointer $tc_ptr
    gcl::free $tc_ptr
    
    gcl::glBindVertexArray $::vao
    gcl::glBindTexture $::GL_TEXTURE_2D $::tex
    
    set ::label_text ""
    if {$t < 1.0} {
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER 0x2700 ;# GL_NEAREST_MIPMAP_NEAREST
        set ::label_text "<b>Filter:</b> GL_NEAREST_MIPMAP_NEAREST"
    } elseif {$t < 2.0} {
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER 0x2701 ;# GL_LINEAR_MIPMAP_NEAREST
        set ::label_text "<b>Filter:</b> GL_LINEAR_MIPMAP_NEAREST"
    } elseif {$t < 3.0} {
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER 0x2702 ;# GL_NEAREST_MIPMAP_LINEAR
        set ::label_text "<b>Filter:</b> GL_NEAREST_MIPMAP_LINEAR"
    } else {
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER 0x2703 ;# GL_LINEAR_MIPMAP_LINEAR
        set ::label_text "<b>Filter:</b> GL_LINEAR_MIPMAP_LINEAR"
    }
    
    $::infoBar configure -text $::label_text
    
    # Draw plane
    # GL_TRIANGLE_STRIP = 0x0005
    gtk_ffi::call glDrawArrays void uint 0x0005 int 0 int 4
    
    return 1
}

set win [gcl::window -title "Red Book - 06 Mip Filters" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Filter:</b> GL_NEAREST_MIPMAP_NEAREST" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show
.gla tick { .gla queue_render }
gcl::mainLoop
