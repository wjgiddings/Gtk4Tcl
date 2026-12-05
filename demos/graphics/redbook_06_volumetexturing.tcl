#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
source [file join [file dirname [info script]] vermilion.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

gcl::init

set shadow_vs {
#version 300 es
layout (location = 0) in vec2 in_position;
layout (location = 1) in vec2 in_tex_coord;

out vec3 tex_coord;

uniform mat4 tc_rotate;

void main(void)
{
    gl_Position = vec4(in_position, 0.0, 1.0);
    tex_coord = (vec4(in_tex_coord, 0.0, 1.0) * tc_rotate).xyz;
}
}

set shadow_fs {
#version 300 es
precision mediump float;
precision mediump sampler3D;

in vec3 tex_coord;
layout (location = 0) out vec4 color;

uniform sampler3D tex;

void main(void)
{
    float val = texture(tex, tex_coord).r;
    color = vec4(val, val, val, 1.0);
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
    
    # --- Generate Procedural 3D Texture ---
    gcl::glGenTextures 1 $ptr
    set ::tex [gcl::peek $ptr 0 int]
    # GL_TEXTURE_3D = 0x806F
    gcl::glBindTexture 0x806F $::tex
    
    set size 32
    set vol_data [list]
    for {set z 0} {$z < $size} {incr z} {
        for {set y 0} {$y < $size} {incr y} {
            for {set x 0} {$x < $size} {incr x} {
                set cx [expr {double($x - $size/2)}]
                set cy [expr {double($y - $size/2)}]
                set cz [expr {double($z - $size/2)}]
                set dist [expr {sqrt($cx*$cx + $cy*$cy + $cz*$cz)}]
                set val [expr {int(sin($dist * 0.5) * 127 + 128)}]
                lappend vol_data $val
            }
        }
    }
    set bin [binary format c* $vol_data]
    set tPtr [gcl::malloc [string length $bin]]
    gtk_ffi::put_data $tPtr $bin
    
    # glTexImage3D(GL_TEXTURE_3D, 0, GL_R8, size, size, size, 0, GL_RED, GL_UNSIGNED_BYTE, data)
    # GL_R8 = 0x8229, GL_RED = 0x1903, GL_UNSIGNED_BYTE = 0x1401
    gtk_ffi::call glTexImage3D void uint 0x806F int 0 int 0x8229 int $size int $size int $size int 0 uint 0x1903 uint 0x1401 pointer $tPtr
    
    set err [gtk_ffi::call glGetError uint]
    if {$err != 0} {
        puts "GL ERROR in glTexImage3D: $err"
    }
    
    gcl::free $tPtr
    
    gcl::glTexParameteri 0x806F $::GL_TEXTURE_MIN_FILTER 0x2601 ;# GL_LINEAR
    gcl::glTexParameteri 0x806F $::GL_TEXTURE_MAG_FILTER 0x2601 ;# GL_LINEAR
    
    set ::tc_rotate_loc [gtk_ffi::call glGetUniformLocation int uint $::base_prog string "tc_rotate"]
    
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
    
    # Rotate around X and Y
    set m1 [graphene3d::rotate [expr {$t * 20.0}] 1.0 0.0 0.0]
    set m2 [graphene3d::rotate [expr {$t * 30.0}] 0.0 1.0 0.0]
    set rot_matrix [graphene3d::multiply $m1 $m2]
    
    set m_ptr [graphene3d::to_float $rot_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $::tc_rotate_loc int 1 uint 0 pointer $m_ptr
    gcl::free $m_ptr
    
    gcl::glBindVertexArray $::vao
    gcl::glBindTexture 0x806F $::tex ;# GL_TEXTURE_3D
    
    # Clear any pending GL errors
    while {[gtk_ffi::call glGetError uint] != 0} {}
    
    gcl::glDrawArrays 5 0 4
    
    set err [gtk_ffi::call glGetError uint]
    if {$err != 0} {
        puts "GL ERROR in render: $err"
    }
    
    return 1
}

set win [gcl::window -title "Red Book - 06 Volume Texturing" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 06-VolumeTexturing - Sampling a 3D texture" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show

.gla tick { .gla queue_render }
gcl::mainLoop
