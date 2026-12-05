# NeHe Lesson 33 - Loading Compressed and Uncompressed TGA Images
# Ported to Gtk4Tcl Core 3.3 (Modern OpenGL)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] texture3d.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_GL.tcl]

# ----------------------------------------------------------------------
# 1. Shaders & Geometry (Modern Core Profile)
# ----------------------------------------------------------------------

set vertex_shader_source "
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec2 aTexCoord;

out vec2 TexCoord;

uniform mat4 modelview;
uniform mat4 projection;

void main() {
    gl_Position = projection * modelview * vec4(aPos, 1.0);
    TexCoord = aTexCoord;
}
"

set fragment_shader_source "
out vec4 FragColor;

in vec2 TexCoord;
uniform sampler2D texture1;

void main() {
    FragColor = texture(texture1, TexCoord);
}
"

# Vertices for a single Quad (-1 to 1) with UV mapping.
# IMPORTANT: GdkPixbuf loads TGAs top-down. We invert the V coordinates
# (0.0 at the top visually, which is 0.0 in the inverted V) to map correctly.
set quadVerts {
    -1.0  1.0  0.0     0.0  0.0 
     1.0  1.0  0.0     1.0  0.0 
     1.0 -1.0  0.0     1.0  1.0 
    -1.0 -1.0  0.0     0.0  1.0 
}

# ----------------------------------------------------------------------
# 2. GL Callbacks & Animation State
# ----------------------------------------------------------------------

set ::prog 0
set ::vao 0
set ::vbo 0
set ::loc_modelview -1
set ::loc_projection -1
array set ::texID {}

set ::spin 0.0

proc send_matrix_uniform {location matrix_ptr} {
    set pFloat [gcl::malloc 64]
    gtk_ffi::call graphene_matrix_to_float void pointer $matrix_ptr pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $location int 1 uint 0 pointer $pFloat
    gcl::free $pFloat
}

proc on_realize {area} {
    .gla make_current

    gcl::glEnable $::GL_DEPTH_TEST
    gcl::glEnable $::GL_TEXTURE_2D
    gcl::glEnable $::GL_BLEND
    gcl::glBlendFunc $::GL_SRC_ALPHA $::GL_ONE_MINUS_SRC_ALPHA

    # Compile Shaders
    set version [gcl::glGetString 0x1F02]
    set glsl_prefix [expr {[string match "*ES*" $version] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs "${glsl_prefix}${::vertex_shader_source}"
    gcl::glCompileShader $vs

    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs "${glsl_prefix}${::fragment_shader_source}"
    gcl::glCompileShader $fs

    set ::prog [gcl::glCreateProgram]
    gcl::glAttachShader $::prog $vs
    gcl::glAttachShader $::prog $fs
    gcl::glLinkProgram $::prog

    gcl::glDeleteShader $vs
    gcl::glDeleteShader $fs

    set ::loc_modelview  [gcl::glGetUniformLocation $::prog "modelview"]
    set ::loc_projection [gcl::glGetUniformLocation $::prog "projection"]

    # Build Geometry
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers 1 $vboPtr
    set ::vao [gcl::peek $vaoPtr 0 int]
    set ::vbo [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr
    gcl::free $vboPtr

    gcl::glBindVertexArray $::vao
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::vbo

    set vData [gcl::carray::float $::quadVerts]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {20 * 4}] $vData $::GL_STATIC_DRAW
    gcl::carray::free $vData

    # Pos (vec3)
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 [expr {5 * 4}] 0
    gcl::glEnableVertexAttribArray 0
    # UV (vec2)
    gcl::glVertexAttribPointer 1 2 $::GL_FLOAT 0 [expr {5 * 4}] [expr {3 * 4}]
    gcl::glEnableVertexAttribArray 1

    gcl::glBindBuffer $::GL_ARRAY_BUFFER 0
    gcl::glBindVertexArray 0

    # Load Textures using GdkPixbuf
    # We must construct the path dynamically as Tcl3D did or relative.
    set tex1 [file join [file dirname [info script]] Data Uncompressed.tga]
    set tex2 [file join [file dirname [info script]] Data Compressed.tga]
    set ::texID(0) [texture3d::load_texture $tex1]
    set ::texID(1) [texture3d::load_texture $tex2]
}

proc on_resize {area width height} {
    .gla make_current
    gcl::glViewport 0 0 $width $height

    if {[info exists ::projMat]} { graphene3d::free_matrix $::projMat }
    set aspect [expr {double($width) / double($height > 0 ? $height : 1)}]
    set ::projMat [graphene3d::perspective 45.0 $aspect 0.1 100.0]
}

proc draw_quad {texId mProj mMv} {
    gcl::glUseProgram $::prog
    send_matrix_uniform $::loc_projection $mProj
    send_matrix_uniform $::loc_modelview  $mMv

    gcl::glActiveTexture 0x84C0
    gcl::glBindTexture $::GL_TEXTURE_2D $texId
    gcl::glUniform1i [gcl::glGetUniformLocation $::prog "texture1"] 0

    gcl::glBindVertexArray $::vao
    gcl::glDrawArrays $::GL_TRIANGLE_FAN 0 4
    gcl::glBindVertexArray 0
}

proc on_render {area context} {
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]

    # Base translation: Z = -10.0
    set mBaseTrans [graphene3d::translate 0.0 0.0 -10.0]

    for {set loop 0} {$loop < 20} {incr loop} {
        
        # --- Quad 1 (Uncompressed TGA) ---
        # Translate(0, 0, -10) -> RotateX(spin + loop*18) -> Translate(-2, 2, 0)
        set rotX_val [expr {$::spin + ($loop * 18.0)}]
        set mRotX    [graphene3d::rotate $rotX_val 1 0 0]
        set mTrans1  [graphene3d::translate -2.0 2.0 0.0]
        
        # M = mBaseTrans * mRotX * mTrans1
        set mTmp1    [graphene3d::multiply $mRotX $mTrans1]
        set mMv1     [graphene3d::multiply $mBaseTrans $mTmp1]
        
        draw_quad $::texID(0) $::projMat $mMv1
        graphene3d::free_matrix $mRotX
        graphene3d::free_matrix $mTrans1
        graphene3d::free_matrix $mTmp1
        graphene3d::free_matrix $mMv1

        # --- Quad 2 (Compressed TGA) ---
        # Translate(0, 0, -10) -> Translate(2, 0, 0) -> RotateY(spin + loop*36) -> Translate(1, 0, 0)
        set rotY_val [expr {$::spin + ($loop * 36.0)}]
        set mTrans2A [graphene3d::translate 2.0 0.0 0.0]
        set mRotY    [graphene3d::rotate $rotY_val 0 1 0]
        set mTrans2B [graphene3d::translate 1.0 0.0 0.0]

        # M = mBaseTrans * mTrans2A * mRotY * mTrans2B
        set mTmp2    [graphene3d::multiply $mRotY $mTrans2B]
        set mTmp3    [graphene3d::multiply $mTrans2A $mTmp2]
        set mMv2     [graphene3d::multiply $mBaseTrans $mTmp3]

        draw_quad $::texID(1) $::projMat $mMv2
        graphene3d::free_matrix $mTrans2A
        graphene3d::free_matrix $mRotY
        graphene3d::free_matrix $mTrans2B
        graphene3d::free_matrix $mTmp2
        graphene3d::free_matrix $mTmp3
        graphene3d::free_matrix $mMv2
    }

    graphene3d::free_matrix $mBaseTrans
    return 1
}

proc on_tick {} {
    set ::spin [expr {$::spin + 0.5}] ;# Increased speed slightly to make it visible
    .gla queue_render
    return 1
}

# ----------------------------------------------------------------------
# 3. Main Application Window
# ----------------------------------------------------------------------

set win [gcl::window -title "NeHe Lesson 33 - TGA Loading (Gtk4Tcl)" -width 640 -height 480]
set gla [gcl::glArea]
rename $gla .gla

.gla configure -onRealize "on_realize %W"
.gla configure -onResize  "on_resize %W %1 %2"
.gla configure -onRender  "on_render %W %0"
.gla configure -hasDepthBuffer 1

$win configure -child .gla
$win tick "on_tick"

$win show
vwait forever
