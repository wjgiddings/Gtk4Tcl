#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
source [file join [file dirname [info script]] vermilion.tcl]

gcl::init

set shadow_vs {
#version 300 es
layout (location = 0) in vec2 in_position;
layout (location = 1) in vec2 in_tex_coord;

out vec2 tex_coord;

void main(void)
{
    gl_Position = vec4(in_position, 0.5, 1.0);
    tex_coord = in_tex_coord;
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
    
    set ::base_prog [gcl::glCreateProgram]
    gcl::glAttachShader $::base_prog $vs
    gcl::glAttachShader $::base_prog $fs
    gcl::glLinkProgram $::base_prog
    
    set ptr [gcl::malloc 4]
    
    # --- Quad VAO ---
    gtk_ffi::call glGenVertexArrays void int 1 pointer $ptr
    set ::vao [gcl::peek $ptr 0 int]
    gcl::glBindVertexArray $::vao
    
    gcl::glGenBuffers 1 $ptr
    set ::quad_vbo [gcl::peek $ptr 0 int]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::quad_vbo
    
    # 2D pos + 2D tex coords
    set quad_data [list \
         1.0 -1.0 \
        -1.0 -1.0 \
        -1.0  1.0 \
         1.0  1.0 \
         0.0  0.0 \
         1.0  0.0 \
         1.0  1.0 \
         0.0  1.0]
         
    set vPtr [gcl::carray::float $quad_data]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {16 * 4}] 0 $::GL_STATIC_DRAW
    gtk_ffi::call glBufferSubData void uint $::GL_ARRAY_BUFFER int 0 int [expr {16 * 4}] pointer $vPtr
    gcl::carray::free $vPtr
    
    gcl::glVertexAttribPointer 0 2 $::GL_FLOAT 0 0 0
    # Offset of 8 floats (32 bytes) for tex coords
    gcl::glVertexAttribPointer 1 2 $::GL_FLOAT 0 0 32
    gcl::glEnableVertexAttribArray 0
    gcl::glEnableVertexAttribArray 1
    
    # --- Load Texture ---
    # vglLoadTexture(filename, texture_id, image_data_struct)
    set ::tex [vermilion::load_texture "/home/wjgiddings/Downloads/OGLPG-9th-Edition/OGLPG-9th-Edition/bin/media/test.dds" 0]
    
    gcl::glBindTexture $::GL_TEXTURE_2D $::tex
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER 0x2703
    
    gcl::free $ptr
}

proc on_render {area context} {
    $area make_current
    
    gtk_ffi::call glClearColor void float 0.0 float 1.0 float 0.0 float 1.0
    gtk_ffi::call glClearDepthf void float 1.0
    gcl::glClear [expr {$::GL_DEPTH_BUFFER_BIT | $::GL_COLOR_BUFFER_BIT}]
    
    gtk_ffi::call glDisable void uint 0x0B44 ;# GL_CULL_FACE
    
    gcl::glUseProgram $::base_prog
    
    gcl::glBindVertexArray $::vao
    
    # GL_TRIANGLE_FAN = 0x0006
    gtk_ffi::call glDrawArrays void uint 0x0006 int 0 int 4
    
    if {![info exists ::dumped] && $::app_time > 10} {
        set ::dumped 1
        set w 800; set h 600
        set buf [gcl::malloc [expr {$w*$h*4}]]
        gtk_ffi::call glReadPixels void int 0 int 0 int $w int $h uint 0x1908 uint 0x1401 pointer $buf
        set fh [open /tmp/fb.txt w]
        puts $fh "$w $h"
        for {set i 0} {$i < $w*$h} {incr i} { puts $fh [expr {[gcl::peek $buf [expr {$i*4}] int] & 0xFFFFFF}] }
        close $fh
        gcl::free $buf
        exit
    }
    incr ::app_time
    return 1
}

set win [gcl::window -title "Red Book - 06 Load Texture" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 06-LoadTexture - Simple Texture Loading (.dds)" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show
.gla tick { .gla queue_render }
gcl::mainLoop
