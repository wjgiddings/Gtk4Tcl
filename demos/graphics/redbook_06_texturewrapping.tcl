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
    gl_Position = vec4(in_position, 0.0, 1.0);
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

proc check_program {prog} {
    set status [gcl::malloc 4]
    gtk_ffi::call glGetProgramiv void uint $prog uint 0x8B82 pointer $status
    if {[gcl::peek $status 0 int] == 0} {
        puts "Program Link Error"
        set lenPtr [gcl::malloc 4]
        gtk_ffi::call glGetProgramiv void uint $prog uint 0x8B84 pointer $lenPtr
        set len [gcl::peek $lenPtr 0 int]
        gcl::free $lenPtr
        if {$len > 0} {
            set logPtr [gcl::malloc $len]
            gtk_ffi::call glGetProgramInfoLog void uint $prog int $len pointer 0 pointer $logPtr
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
    check_program $::base_prog
    
    set ptr [gcl::malloc 4]
    
    # --- VAO ---
    gtk_ffi::call glGenVertexArrays void int 1 pointer $ptr
    set ::vao [gcl::peek $ptr 0 int]
    gcl::glBindVertexArray $::vao
    
    gcl::glGenBuffers 1 $ptr
    set ::quad_vbo [gcl::peek $ptr 0 int]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::quad_vbo
    
    # x, y, u, v
    set quad_data [list \
        -0.75 -0.75   0.0 0.0 \
         0.75 -0.75   4.0 0.0 \
        -0.75  0.75   0.0 4.0 \
         0.75  0.75   4.0 4.0]
         
    set vPtr [gcl::carray::float $quad_data]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {16 * 4}] 0 $::GL_STATIC_DRAW
    gtk_ffi::call glBufferSubData void uint $::GL_ARRAY_BUFFER int 0 int [expr {16 * 4}] pointer $vPtr
    gcl::carray::free $vPtr
    
    # Stride is 4 floats (16 bytes)
    gcl::glVertexAttribPointer 0 2 $::GL_FLOAT 0 16 0
    gcl::glVertexAttribPointer 1 2 $::GL_FLOAT 0 16 8
    gcl::glEnableVertexAttribArray 0
    gcl::glEnableVertexAttribArray 1
    
    # --- Generate Procedural Texture ---
    gcl::glGenTextures 1 $ptr
    set ::tex [gcl::peek $ptr 0 int]
    gcl::glBindTexture $::GL_TEXTURE_2D $::tex
    
    set size 256
    set face_data [list]
    for {set y 0} {$y < $size} {incr y} {
        for {set x 0} {$x < $size} {incr x} {
            set cx [expr {($x >> 4) & 1}]
            set cy [expr {($y >> 4) & 1}]
            set c [expr {($cx ^ $cy) ? 255 : 60}]
            lappend face_data $c $c $c 255
        }
    }
    set bin [binary format c* $face_data]
    set tPtr [gcl::malloc [string length $bin]]
    gtk_ffi::put_data $tPtr $bin
    
    # GL_RGBA8 = 0x8058, GL_RGBA = 0x1908, GL_UNSIGNED_BYTE = 0x1401
    gtk_ffi::call glTexImage2D void uint $::GL_TEXTURE_2D int 0 int 0x8058 int $size int $size int 0 uint 0x1908 uint 0x1401 pointer $tPtr
    
    set err [gtk_ffi::call glGetError uint]
    if {$err != 0} {
        puts "GL ERROR in glTexImage2D: $err"
    }
    
    gcl::free $tPtr
    
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER 0x2601 ;# GL_LINEAR
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MAG_FILTER 0x2601 ;# GL_LINEAR
    
    gcl::free $ptr
}

set ::start_time [clock milliseconds]

proc on_render {area context} {
    set current_time [clock milliseconds]
    set t [expr {fmod(double($current_time - $::start_time) / 1000.0, 3.0)}]
    $area make_current
    
    gtk_ffi::call glClearColor void float 0.3 float 0.3 float 0.3 float 1.0
    gtk_ffi::call glClearDepthf void float 1.0
    gcl::glClear [expr {$::GL_DEPTH_BUFFER_BIT | $::GL_COLOR_BUFFER_BIT}]
    
    gtk_ffi::call glDisable void uint 0x0B44 ;# GL_CULL_FACE
    gtk_ffi::call glDisable void uint 0x0BE2 ;# GL_BLEND
    
    gcl::glUseProgram $::base_prog
    
    gcl::glBindVertexArray $::vao
    gcl::glBindTexture $::GL_TEXTURE_2D $::tex
    
    set ::label_text ""
    if {$t < 1.0} {
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_WRAP_S 0x812F ;# GL_CLAMP_TO_EDGE
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_WRAP_T 0x812F
        set ::label_text "<b>Wrap:</b> GL_CLAMP_TO_EDGE"
    } elseif {$t < 2.0} {
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_WRAP_S 0x2901 ;# GL_REPEAT
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_WRAP_T 0x2901
        set ::label_text "<b>Wrap:</b> GL_REPEAT"
    } else {
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_WRAP_S 0x8370 ;# GL_MIRRORED_REPEAT
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_WRAP_T 0x8370
        set ::label_text "<b>Wrap:</b> GL_MIRRORED_REPEAT"
    }
    
    $::infoBar configure -text $::label_text
    
    # Clear any pending GL errors
    while {[gtk_ffi::call glGetError uint] != 0} {}
    
    gcl::glDrawArrays 5 0 4
    
    set err [gtk_ffi::call glGetError uint]
    if {$err != 0} {
        puts "GL ERROR in render: $err"
    }
    
    return 1
}

set win [gcl::window -title "Red Book - 06 Texture Wrapping" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Wrap:</b> GL_CLAMP_TO_EDGE" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show

.gla tick { .gla queue_render }
gcl::mainLoop
