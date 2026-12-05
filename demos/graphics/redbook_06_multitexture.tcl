#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
source [file join [file dirname [info script]] vermilion.tcl]

gcl::init

set shadow_vs {
#version 300 es
layout (location = 0) in vec2 in_position;
layout (location = 1) in vec2 in_tex_coord;

out vec2 tex_coord0;
out vec2 tex_coord1;

uniform float time;

void main(void)
{
    mat2 m = mat2( vec2(cos(time), sin(time)),
                   vec2(-sin(time), cos(time)) );
    gl_Position = vec4(in_position, 0.0, 1.0);
    tex_coord0 = in_tex_coord * m;
    // transpose(m)
    mat2 mt = mat2( vec2(m[0][0], m[1][0]),
                    vec2(m[0][1], m[1][1]) );
    tex_coord1 = in_tex_coord * mt;
}
}

set shadow_fs {
#version 300 es
precision mediump float;
in vec2 tex_coord0;
in vec2 tex_coord1;
layout (location = 0) out vec4 color;

uniform sampler2D tex1;
uniform sampler2D tex2;

void main(void)
{
    color = texture(tex1, tex_coord0) + texture(tex2, tex_coord1);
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
        -1.0 -1.0   0.0 0.0 \
         1.0 -1.0   1.0 0.0 \
        -1.0  1.0   0.0 1.0 \
         1.0  1.0   1.0 1.0]
         
    set vPtr [gcl::carray::float $quad_data]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {16 * 4}] 0 $::GL_STATIC_DRAW
    gtk_ffi::call glBufferSubData void uint $::GL_ARRAY_BUFFER int 0 int [expr {16 * 4}] pointer $vPtr
    gcl::carray::free $vPtr
    
    # Stride is 4 floats (16 bytes)
    gcl::glVertexAttribPointer 0 2 $::GL_FLOAT 0 16 0
    gcl::glVertexAttribPointer 1 2 $::GL_FLOAT 0 16 8
    gcl::glEnableVertexAttribArray 0
    gcl::glEnableVertexAttribArray 1
    
    # --- Generate Procedural Textures ---
    set ptr [gcl::malloc 8]
    gcl::glGenTextures 2 $ptr
    set ::tex1 [gcl::peek $ptr 0 int]
    set ::tex2 [gcl::peek $ptr 4 int]
    
    set size 256
    
    # Texture 1: Checkerboard
    gcl::glBindTexture $::GL_TEXTURE_2D $::tex1
    set face_data [list]
    for {set y 0} {$y < $size} {incr y} {
        for {set x 0} {$x < $size} {incr x} {
            set cx [expr {($x >> 4) & 1}]
            set cy [expr {($y >> 4) & 1}]
            set c [expr {($cx ^ $cy) ? 255 : 60}]
            lappend face_data $c 0 0 255
        }
    }
    set bin [binary format c* $face_data]
    set tPtr [gcl::malloc [string length $bin]]
    gtk_ffi::put_data $tPtr $bin
    gtk_ffi::call glTexImage2D void uint $::GL_TEXTURE_2D int 0 int 0x8058 int $size int $size int 0 uint 0x1908 uint 0x1401 pointer $tPtr
    gcl::free $tPtr
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER 0x2601 ;# GL_LINEAR
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MAG_FILTER 0x2601 ;# GL_LINEAR
    
    # Texture 2: Stripes
    gcl::glBindTexture $::GL_TEXTURE_2D $::tex2
    set face_data [list]
    for {set y 0} {$y < $size} {incr y} {
        for {set x 0} {$x < $size} {incr x} {
            set c [expr {(($x + $y) >> 4) & 1 ? 255 : 60}]
            lappend face_data 0 $c $c 255
        }
    }
    set bin [binary format c* $face_data]
    set tPtr [gcl::malloc [string length $bin]]
    gtk_ffi::put_data $tPtr $bin
    gtk_ffi::call glTexImage2D void uint $::GL_TEXTURE_2D int 0 int 0x8058 int $size int $size int 0 uint 0x1908 uint 0x1401 pointer $tPtr
    gcl::free $tPtr
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER 0x2601 ;# GL_LINEAR
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MAG_FILTER 0x2601 ;# GL_LINEAR
    
    set ::time_loc [gtk_ffi::call glGetUniformLocation int uint $::base_prog string "time"]
    set ::tex1_loc [gtk_ffi::call glGetUniformLocation int uint $::base_prog string "tex1"]
    set ::tex2_loc [gtk_ffi::call glGetUniformLocation int uint $::base_prog string "tex2"]
    
    gcl::glUseProgram $::base_prog
    gtk_ffi::call glUniform1i void int $::tex1_loc int 0
    gtk_ffi::call glUniform1i void int $::tex2_loc int 1
    
    gcl::free $ptr
}

set ::start_time [clock milliseconds]

proc on_render {area context} {
    set current_time [clock milliseconds]
    set t [expr {fmod(double($current_time - $::start_time) / 1000.0, 100000.0)}]
    
    $area make_current
    
    gtk_ffi::call glClearColor void float 0.0 float 0.0 float 0.0 float 1.0
    gtk_ffi::call glClearDepthf void float 1.0
    gcl::glClear [expr {$::GL_DEPTH_BUFFER_BIT | $::GL_COLOR_BUFFER_BIT}]
    
    gtk_ffi::call glDisable void uint 0x0B44 ;# GL_CULL_FACE
    gtk_ffi::call glDisable void uint 0x0BE2 ;# GL_BLEND
    
    gcl::glUseProgram $::base_prog
    
    gtk_ffi::call glUniform1f void int $::time_loc float $t
    
    gtk_ffi::call glActiveTexture void uint 0x84C0 ;# GL_TEXTURE0
    gcl::glBindTexture $::GL_TEXTURE_2D $::tex1
    gtk_ffi::call glActiveTexture void uint 0x84C1 ;# GL_TEXTURE1
    gcl::glBindTexture $::GL_TEXTURE_2D $::tex2
    
    gcl::glBindVertexArray $::vao
    
    # Clear any pending GL errors
    while {[gtk_ffi::call glGetError uint] != 0} {}
    
    gcl::glDrawArrays 5 0 4
    
    set err [gtk_ffi::call glGetError uint]
    if {$err != 0} {
        puts "GL ERROR in render: $err"
    }
    
    return 1
}

set win [gcl::window -title "Red Book - 06 Multi Texture" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 06-MultiTexture - Blending multiple textures" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show

.gla tick { .gla queue_render }
gcl::mainLoop
