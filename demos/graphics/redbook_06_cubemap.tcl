#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
source [file join [file dirname [info script]] vermilion.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

gcl::init

set skybox_vs {
#version 300 es
layout (location = 0) in vec3 in_position;
out vec3 tex_coord;
uniform mat4 tc_rotate;

void main(void)
{
    gl_Position = tc_rotate * vec4(in_position, 1.0);
    tex_coord = in_position;
}
}

set skybox_fs {
#version 300 es
precision mediump float;
in vec3 tex_coord;
layout (location = 0) out vec4 color;
uniform samplerCube tex;

void main(void)
{
    color = texture(tex, tex_coord);
}
}

set object_vs {
#version 300 es
layout (location = 0) in vec4 in_position;
layout (location = 1) in vec3 in_normal;

out vec3 vs_fs_normal;
out vec3 vs_fs_position;

uniform mat4 mat_mvp;
uniform mat4 mat_mv;

void main(void)
{
    gl_Position = mat_mvp * in_position;
    vs_fs_normal = mat3(mat_mv) * in_normal;
    vs_fs_position = (mat_mv * in_position).xyz;
}
}

set object_fs {
#version 300 es
precision mediump float;
in vec3 vs_fs_normal;
in vec3 vs_fs_position;

layout (location = 0) out vec4 color;
uniform samplerCube tex;

void main(void)
{
    vec3 tc = reflect(vs_fs_position, normalize(vs_fs_normal));
    color = vec4(0.3, 0.2, 0.1, 1.0) + vec4(0.97, 0.83, 0.79, 0.0) * texture(tex, tc);
}
}

proc create_cubemap {} {
    set ptr [gcl::malloc 4]
    gcl::glGenTextures 1 $ptr
    set tex [gcl::peek $ptr 0 int]
    gcl::free $ptr
    
    gcl::glBindTexture 0x8513 $tex ;# GL_TEXTURE_CUBE_MAP
    
    set size 128
    for {set face 0} {$face < 6} {incr face} {
        set face_data [list]
        for {set y 0} {$y < $size} {incr y} {
            for {set x 0} {$x < $size} {incr x} {
                set cx [expr {($x >> 4) & 1}]
                set cy [expr {($y >> 4) & 1}]
                set c [expr {($cx ^ $cy) ? 255 : 60}]
                
                set r $c; set g $c; set b $c; set a 255
                if {$face == 0} { set r 255 } 
                if {$face == 1} { set g 255; set b 255 } 
                if {$face == 2} { set g 255 } 
                if {$face == 3} { set r 255; set b 255 } 
                if {$face == 4} { set b 255 } 
                if {$face == 5} { set r 255; set g 255 } 
                
                lappend face_data $r $g $b $a
            }
        }
        set bin [binary format c* $face_data]
        set tPtr [gcl::malloc [string length $bin]]
        gtk_ffi::put_data $tPtr $bin
        
        # GL_TEXTURE_CUBE_MAP_POSITIVE_X = 0x8515
        # GL_RGBA8 = 0x8058, GL_RGBA = 0x1908, GL_UNSIGNED_BYTE = 0x1401
        gtk_ffi::call glTexImage2D void uint [expr {0x8515 + $face}] int 0 int 0x8058 int $size int $size int 0 uint 0x1908 uint 0x1401 pointer $tPtr
        gcl::free $tPtr
    }
    
    # GL_TEXTURE_MIN_FILTER = 0x2801, GL_LINEAR = 0x2601
    gcl::glTexParameteri 0x8513 0x2801 0x2601
    gcl::glTexParameteri 0x8513 0x2800 0x2601
    # GL_TEXTURE_WRAP_S, T, R = GL_CLAMP_TO_EDGE (0x812F)
    gcl::glTexParameteri 0x8513 0x2802 0x812F
    gcl::glTexParameteri 0x8513 0x2803 0x812F
    gcl::glTexParameteri 0x8513 0x8072 0x812F
    
    return $tex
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
    global skybox_vs skybox_fs object_vs object_fs
    $area make_current
    vermilion::init
    
    # --- Skybox Prog ---
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $skybox_vs
    gcl::glCompileShader $vs
    check_shader $vs "Skybox Vertex"
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $skybox_fs
    gcl::glCompileShader $fs
    check_shader $fs "Skybox Fragment"
    
    set ::skybox_prog [gcl::glCreateProgram]
    gcl::glAttachShader $::skybox_prog $vs
    gcl::glAttachShader $::skybox_prog $fs
    gcl::glLinkProgram $::skybox_prog
    
    # --- Object Prog ---
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $object_vs
    gcl::glCompileShader $vs
    check_shader $vs "Object Vertex"
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $object_fs
    gcl::glCompileShader $fs
    check_shader $fs "Object Fragment"
    
    set ::object_prog [gcl::glCreateProgram]
    gcl::glAttachShader $::object_prog $vs
    gcl::glAttachShader $::object_prog $fs
    gcl::glLinkProgram $::object_prog
    
    set ::skybox_rotate_loc [gcl::glGetUniformLocation $::skybox_prog "tc_rotate"]
    set ::object_mat_mvp_loc [gcl::glGetUniformLocation $::object_prog "mat_mvp"]
    set ::object_mat_mv_loc [gcl::glGetUniformLocation $::object_prog "mat_mv"]
    
    set ptr [gcl::malloc 4]
    
    # --- Skybox VAO ---
    gtk_ffi::call glGenVertexArrays void int 1 pointer $ptr
    set ::vao [gcl::peek $ptr 0 int]
    gcl::glBindVertexArray $::vao
    
    gcl::glGenBuffers 1 $ptr
    set ::cube_vbo [gcl::peek $ptr 0 int]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::cube_vbo
    
    set cube_vertices [list \
        -1.0 -1.0 -1.0 \
        -1.0 -1.0  1.0 \
        -1.0  1.0 -1.0 \
        -1.0  1.0  1.0 \
         1.0 -1.0 -1.0 \
         1.0 -1.0  1.0 \
         1.0  1.0 -1.0 \
         1.0  1.0  1.0]
         
    set vPtr [gcl::carray::float $cube_vertices]
    gtk_ffi::call glBufferData void uint $::GL_ARRAY_BUFFER int [expr {24 * 4}] pointer $vPtr uint $::GL_STATIC_DRAW
    gcl::carray::free $vPtr
    
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 0 0
    gcl::glEnableVertexAttribArray 0
    
    gcl::glGenBuffers 1 $ptr
    set ::cube_element_buffer [gcl::peek $ptr 0 int]
    gcl::glBindBuffer $::GL_ELEMENT_ARRAY_BUFFER $::cube_element_buffer
    
    set cube_indices [list \
        0 1 2 3 6 7 4 5 \
        2 6 0 4 1 5 3 7]
    set iPtr [gcl::carray::short $cube_indices]
    gtk_ffi::call glBufferData void uint $::GL_ELEMENT_ARRAY_BUFFER int [expr {16 * 2}] pointer $iPtr uint $::GL_STATIC_DRAW
    gcl::carray::free $iPtr
    
    # --- Texture ---
    set ::tex [create_cubemap]
    
    # Bind Cubemap Texture
    # GL_TEXTURE_CUBE_MAP = 0x8513
    gcl::glBindTexture 0x8513 $::tex
    
    # --- VBObject ---
    set ::object [vermilion::load_vbm "/home/wjgiddings/Downloads/OGLPG-9th-Edition/OGLPG-9th-Edition/bin/media/torus.vbm" 0 1 2]
    
    gcl::free $ptr
    set ::start_time [clock milliseconds]
}

proc on_render {area context} {
    $area make_current
    
    set current_time [clock milliseconds]
    set ticks [expr {$current_time - $::start_time}]
    set t [expr {($ticks & 0x3FFF) / 16383.0}]
    
    gtk_ffi::call glClearColor void float 0.0 float 0.25 float 0.3 float 1.0
    gtk_ffi::call glClearDepthf void float 1.0
    gcl::glClear [expr {$::GL_DEPTH_BUFFER_BIT | $::GL_COLOR_BUFFER_BIT}]
    
    gtk_ffi::call glEnable void uint 0x0B71 ;# GL_DEPTH_TEST
    gtk_ffi::call glDepthFunc void uint 0x0203 ;# GL_LEQUAL
    gtk_ffi::call glDisable void uint 0x0B44 ;# GL_CULL_FACE
    
    # (GL_TEXTURE_CUBE_MAP_SEAMLESS not supported in GLES 3.0)
    
    # Bind Cubemap Texture
    # GL_TEXTURE_CUBE_MAP = 0x8513
    gcl::glBindTexture 0x8513 $::tex
    
    set aspect [expr {800.0 / 600.0}]
    
    # --- Render Skybox ---
    gcl::glUseProgram $::skybox_prog
    
    set tc_matrix [graphene3d::perspective 35.0 [expr {1.0 / $aspect}] 0.1 500.0]
    set tc_ptr [graphene3d::to_float $tc_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $::skybox_rotate_loc int 1 uint 0 pointer $tc_ptr
    gcl::free $tc_ptr
    
    gcl::glBindVertexArray $::vao
    gcl::glBindBuffer $::GL_ELEMENT_ARRAY_BUFFER $::cube_element_buffer
    
    # GL_TRIANGLE_STRIP = 0x0005, GL_UNSIGNED_SHORT = 0x1403
    gtk_ffi::call glDrawElements void uint 0x0005 int 8 uint 0x1403 pointer 0
    gtk_ffi::call glDrawElements void uint 0x0005 int 8 uint 0x1403 pointer 16 ;# 8 shorts = 16 bytes offset
    
    # --- Render Object ---
    gcl::glUseProgram $::object_prog
    
    set m_trans [graphene3d::translate 0.0 0.0 -120.0]
    set m_rot_y [graphene3d::rotate [expr {80.0 * 3.0 * $t}] 0.0 1.0 0.0]
    set m_rot_z [graphene3d::rotate [expr {70.0 * 3.0 * $t}] 0.0 0.0 1.0]
    
    set mat_mv [graphene3d::multiply $m_rot_z $m_rot_y]
    set mat_mv [graphene3d::multiply $mat_mv $m_trans]
    
    set tc_ptr [graphene3d::to_float $mat_mv]
    gtk_ffi::call glUniformMatrix4fv void int $::object_mat_mv_loc int 1 uint 0 pointer $tc_ptr
    gcl::free $tc_ptr
    
    set mat_mvp [graphene3d::multiply $mat_mv $tc_matrix] ;# tc_matrix is the projection matrix
    set tc_ptr [graphene3d::to_float $mat_mvp]
    gtk_ffi::call glUniformMatrix4fv void int $::object_mat_mvp_loc int 1 uint 0 pointer $tc_ptr
    gcl::free $tc_ptr
    
    gcl::glClear $::GL_DEPTH_BUFFER_BIT
    
    vermilion::render $::object 0 1
    
    return 1
}

set win [gcl::window -title "Red Book - 06 Cubemap" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 06-Cubemap - Skybox and Environment Mapping" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show
.gla tick { .gla queue_render }
gcl::mainLoop
