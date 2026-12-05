#!/usr/bin/env tclsh
# ----------------------------------------------------------------------
# NeHe Lesson 35 - Playing Video on Textures
# Converted to Gtk4Tcl by Antigravity
# ----------------------------------------------------------------------
package require Gtk4Tcl
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_Source.tcl]
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_GL.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

# State Variables
set ::spin 0.0
set ::movieFile [file join [file dirname [info script]] Data Face2.avi]
set ::frameBuffer ""
set ::frameWidth 160
set ::frameHeight 120
set ::frameSize [expr {$::frameWidth * $::frameHeight * 3}]
set ::texID 0
set ::moviePipe ""
set ::texPtr 0
set ::frameReady 0
set ::prog 0
set ::vao 0
set ::vbo 0
set ::loc_modelview 0
set ::loc_projection 0

# Cube Geometry (36 vertices for 6 faces: x, y, z, u, v)
set ::cubeVerts {
    -1.0 -1.0  1.0   0.0 1.0
     1.0 -1.0  1.0   1.0 1.0
     1.0  1.0  1.0   1.0 0.0
    -1.0 -1.0  1.0   0.0 1.0
     1.0  1.0  1.0   1.0 0.0
    -1.0  1.0  1.0   0.0 0.0

     1.0 -1.0 -1.0   0.0 1.0
    -1.0 -1.0 -1.0   1.0 1.0
    -1.0  1.0 -1.0   1.0 0.0
     1.0 -1.0 -1.0   0.0 1.0
    -1.0  1.0 -1.0   1.0 0.0
     1.0  1.0 -1.0   0.0 0.0

    -1.0  1.0  1.0   0.0 1.0
     1.0  1.0  1.0   1.0 1.0
     1.0  1.0 -1.0   1.0 0.0
    -1.0  1.0  1.0   0.0 1.0
     1.0  1.0 -1.0   1.0 0.0
    -1.0  1.0 -1.0   0.0 0.0

    -1.0 -1.0 -1.0   0.0 1.0
     1.0 -1.0 -1.0   1.0 1.0
     1.0 -1.0  1.0   1.0 0.0
    -1.0 -1.0 -1.0   0.0 1.0
     1.0 -1.0  1.0   1.0 0.0
    -1.0 -1.0  1.0   0.0 0.0

     1.0 -1.0  1.0   0.0 1.0
     1.0 -1.0 -1.0   1.0 1.0
     1.0  1.0 -1.0   1.0 0.0
     1.0 -1.0  1.0   0.0 1.0
     1.0  1.0 -1.0   1.0 0.0
     1.0  1.0  1.0   0.0 0.0

    -1.0 -1.0 -1.0   0.0 1.0
    -1.0 -1.0  1.0   1.0 1.0
    -1.0  1.0  1.0   1.0 0.0
    -1.0 -1.0 -1.0   0.0 1.0
    -1.0  1.0  1.0   1.0 0.0
    -1.0  1.0 -1.0   0.0 0.0
}

# Shaders
set ::vertex_shader_source "
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec2 aTexCoord;

out vec2 TexCoord;
uniform mat4 modelview;
uniform mat4 projection;

void main() {
    gl_Position = projection * modelview * vec4(aPos, 1.0);
    TexCoord = vec2(aTexCoord.x, 1.0 - aTexCoord.y); // Flip Y for image2pipe raw video
}
"

set ::fragment_shader_source "
out vec4 FragColor;

in vec2 TexCoord;
uniform sampler2D texture1;

void main() {
    FragColor = texture(texture1, TexCoord);
}
"

# ----------------------------------------------------------------------
# Video Streaming Logic
# ----------------------------------------------------------------------
proc start_video {} {
    if {![file exists $::movieFile]} {
        puts "Video file not found: $::movieFile"
        return
    }
    
    set cmd [list ffmpeg -re -i $::movieFile -f image2pipe -vcodec rawvideo -pix_fmt rgb24 -]
    if {[catch {open |$cmd rb} pipe]} {
        puts "Failed to spawn ffmpeg: $pipe"
        return
    }
    
    set ::moviePipe $pipe
    fconfigure $::moviePipe -blocking 0 -translation binary -buffersize $::frameSize
    fileevent $::moviePipe readable read_frame_chunk
}

proc read_frame_chunk {} {
    if {[eof $::moviePipe]} {
        close $::moviePipe
        set ::moviePipe ""
        start_video
        return
    }
    
    set chunk [read $::moviePipe]
    append ::frameBuffer $chunk
    
    while {[string length $::frameBuffer] >= $::frameSize} {
        set frameData [string range $::frameBuffer 0 [expr {$::frameSize - 1}]]
        set ::frameBuffer [string range $::frameBuffer $::frameSize end]
        
        # Poke bytes to C memory directly for fast OpenGL upload
        gtk_ffi::put_data $::texPtr $frameData
        set ::frameReady 1
    }
}

# ----------------------------------------------------------------------
# Helper: Send Graphene matrix to OpenGL Uniform
# ----------------------------------------------------------------------
proc send_matrix_uniform {location matrix_ptr} {
    set pFloat [gcl::malloc 64]
    gtk_ffi::call graphene_matrix_to_float void pointer $matrix_ptr pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $location int 1 uint 0 pointer $pFloat
    gcl::free $pFloat
}

# ----------------------------------------------------------------------
# GtkGLArea Callbacks
# ----------------------------------------------------------------------
proc on_realize {area} {
    .gla make_current

    gcl::glEnable 0x0B71 ;# GL_DEPTH_TEST
    gcl::glEnable 0x0DE1 ;# GL_TEXTURE_2D
    
    # Version detection for shaders
    set version [gcl::glGetString 0x1F02]
    set glsl_prefix [expr {[string match "*ES*" $version] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Compile Shaders
    set vs [gcl::glCreateShader 0x8B31] ;# GL_VERTEX_SHADER
    gcl::glShaderSource $vs "${glsl_prefix}${::vertex_shader_source}"
    gcl::glCompileShader $vs

    set fs [gcl::glCreateShader 0x8B30] ;# GL_FRAGMENT_SHADER
    gcl::glShaderSource $fs "${glsl_prefix}${::fragment_shader_source}"
    gcl::glCompileShader $fs

    set ::prog [gcl::glCreateProgram]
    gcl::glAttachShader $::prog $vs
    gcl::glAttachShader $::prog $fs
    gcl::glLinkProgram $::prog
    
    set ::loc_modelview  [gcl::glGetUniformLocation $::prog "modelview"]
    set ::loc_projection [gcl::glGetUniformLocation $::prog "projection"]

    # Geometry
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers 1 $vboPtr
    set ::vao [gcl::peek $vaoPtr 0 int]
    set ::vbo [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr
    gcl::free $vboPtr

    gcl::glBindVertexArray $::vao
    gcl::glBindBuffer 0x8892 $::vbo ;# GL_ARRAY_BUFFER

    set vData [gcl::carray::float $::cubeVerts]
    gcl::glBufferData 0x8892 [expr {36 * 5 * 4}] $vData 0x88E4 ;# GL_STATIC_DRAW
    gcl::carray::free $vData

    gcl::glVertexAttribPointer 0 3 0x1406 0 [expr {5 * 4}] 0
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 2 0x1406 0 [expr {5 * 4}] [expr {3 * 4}]
    gcl::glEnableVertexAttribArray 1
    gcl::glBindBuffer 0x8892 0
    
    # Texture Setup
    set texPtr [gcl::malloc 4]
    gcl::glGenTextures 1 $texPtr
    set ::texID [gcl::peek $texPtr 0 int]
    gcl::free $texPtr
    
    gcl::glActiveTexture 0x84C0 ;# GL_TEXTURE0
    gcl::glBindTexture 0x0DE1 $::texID ;# GL_TEXTURE_2D
    gcl::glTexParameteri 0x0DE1 0x2801 0x2601 ;# GL_TEXTURE_MIN_FILTER = GL_LINEAR
    gcl::glTexParameteri 0x0DE1 0x2800 0x2601 ;# GL_TEXTURE_MAG_FILTER = GL_LINEAR
    
    # Allocate C memory for frames
    set ::texPtr [gcl::malloc $::frameSize]
    
    # Create empty initial texture
    gcl::glTexImage2D 0x0DE1 0 0x1907 $::frameWidth $::frameHeight 0 0x1907 0x1401 $::texPtr
    
    # Start FFmpeg pipeline
    start_video
}

proc on_resize {area width height} {
    .gla make_current
    gcl::glViewport 0 0 $width $height
    
    if {[info exists ::projMat]} { graphene3d::free_matrix $::projMat }
    set aspect [expr {double($width) / double($height > 0 ? $height : 1)}]
    set ::projMat [graphene3d::perspective 45.0 $aspect 0.1 100.0]
}

proc on_render {area context} {
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear [expr {0x4000 | 0x0100}] ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT
    
    gcl::glUseProgram $::prog
    send_matrix_uniform $::loc_projection $::projMat
    
    gcl::glActiveTexture 0x84C0
    gcl::glBindTexture 0x0DE1 $::texID
    
    # If a new frame arrived from FFmpeg, upload it
    if {$::frameReady} {
        gcl::glTexSubImage2D 0x0DE1 0 0 0 $::frameWidth $::frameHeight 0x1907 0x1401 $::texPtr
        set ::frameReady 0
    }
    
    gcl::glUniform1i [gcl::glGetUniformLocation $::prog "texture1"] 0
    
    set mCubeZ [graphene3d::rotate [expr {$::spin * 1.2}] 0 0 1]
    set mCubeY [graphene3d::rotate [expr {$::spin * 1.1}] 0 1 0]
    set mCubeX [graphene3d::rotate [expr {$::spin * 1.3}] 1 0 0]
    set mTransLocal [graphene3d::translate 0.0 0.0 2.0]
    set mRevY [graphene3d::rotate [expr {$::spin * 1.8}] 0 1 0]
    set mRevX [graphene3d::rotate [expr {$::spin * 2.3}] 1 0 0]
    set mBase [graphene3d::translate 0.0 0.0 -10.0]
    
    set tmp1 [graphene3d::multiply $mCubeZ $mCubeY]
    set tmp2 [graphene3d::multiply $tmp1 $mCubeX]
    set tmp3 [graphene3d::multiply $tmp2 $mTransLocal]
    set tmp4 [graphene3d::multiply $tmp3 $mRevY]
    set tmp5 [graphene3d::multiply $tmp4 $mRevX]
    set mMv  [graphene3d::multiply $tmp5 $mBase]
    
    send_matrix_uniform $::loc_modelview $mMv
    
    gcl::glBindVertexArray $::vao
    gcl::glDrawArrays 0x0004 0 36 ;# GL_TRIANGLES
    gcl::glBindVertexArray 0
    
    graphene3d::free_matrix $mCubeZ
    graphene3d::free_matrix $mCubeY
    graphene3d::free_matrix $mCubeX
    graphene3d::free_matrix $mTransLocal
    graphene3d::free_matrix $mRevY
    graphene3d::free_matrix $mRevX
    graphene3d::free_matrix $mBase
    graphene3d::free_matrix $tmp1
    graphene3d::free_matrix $tmp2
    graphene3d::free_matrix $tmp3
    graphene3d::free_matrix $tmp4
    graphene3d::free_matrix $tmp5
    
    return 1
}

proc on_tick {} {
    set ::spin [expr {$::spin + (20.0 / 60.0)}]
    .gla queue_render
    return 1
}

set win [gcl::window -title "NeHe Lesson 35 - Video Textures (FFmpeg)" -width 800 -height 600]
set gla [gcl::glArea]
rename $gla .gla

.gla configure -onRealize "on_realize %W"
.gla configure -onResize  "on_resize %W %1 %2"
.gla configure -onRender  "on_render %W %0"
.gla configure -hasDepthBuffer 1

$win configure -child .gla
$win show

$win tick "on_tick"

vwait forever
