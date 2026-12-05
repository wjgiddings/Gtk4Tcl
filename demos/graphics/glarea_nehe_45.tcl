#!/usr/bin/env tclsh
# ----------------------------------------------------------------------
# NeHe Lesson 45 - Vertex Buffer Objects (VBO Mesh)
# Converted to Gtk4Tcl Core Profile by Antigravity
# ----------------------------------------------------------------------
package require Gtk4Tcl
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_Source.tcl]
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_GL.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

# State Variables
set ::modelAngle 0.0
set ::vao 0
set ::texTerrain 0
set ::numTriangles 0
set ::progTerrain 0

# ----------------------------------------------------------------------
# Shaders
# ----------------------------------------------------------------------
set ::vs_terrain "
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec2 aTexCoord;

uniform mat4 modelview;
uniform mat4 projection;

out vec2 TexCoord;

void main() {
    gl_Position = projection * modelview * vec4(aPos, 1.0);
    TexCoord = aTexCoord;
}
"

set ::fs_terrain "
out vec4 FragColor;
in vec2 TexCoord;
uniform sampler2D texTerrain;

void main() {
    vec4 texColor = texture(texTerrain, TexCoord);
    FragColor = vec4(texColor.rgb, 1.0);
}
"

# ----------------------------------------------------------------------
# Mesh & Texture Generation
# ----------------------------------------------------------------------
proc generate_heightmap_mesh {filename} {
    set pbuf [gtk_ffi::call gdk_pixbuf_new_from_file pointer string $filename pointer 0]
    if {$pbuf == 0} {
        puts "Failed to load $filename"
        return [list 0 {} 0]
    }
    
    set width  [gtk_ffi::call gdk_pixbuf_get_width int pointer $pbuf]
    set height [gtk_ffi::call gdk_pixbuf_get_height int pointer $pbuf]
    set n_chan [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $pbuf]
    set rowstride [gtk_ffi::call gdk_pixbuf_get_rowstride int pointer $pbuf]
    set pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $pbuf]
    
    puts "WIDTH: $width HEIGHT: $height N_CHAN: $n_chan ROWSTRIDE: $rowstride PIXELS: '$pixels'"
    
    # Upload Texture
    set pPtr [gcl::malloc 4]
    gcl::glGenTextures 1 $pPtr
    set tex [gcl::peek $pPtr 0 int]
    gcl::free $pPtr
    
    gcl::glBindTexture 0x0DE1 $tex
    gcl::glTexParameteri 0x0DE1 0x2801 0x2601 ;# MIN_FILTER = LINEAR
    gcl::glTexParameteri 0x0DE1 0x2800 0x2601 ;# MAG_FILTER = LINEAR
    set format [expr {$n_chan == 4 ? 0x1908 : 0x1907}]
    gcl::glTexImage2D 0x0DE1 0 $format $width $height 0 $format 0x1401 $pixels
    
    # Generate Mesh Geometry (Step Size = 4)
    set step 4
    set triList {}
    set numTris 0
    
    set cx [expr {$width / 2.0}]
    set cz [expr {$height / 2.0}]
    
    for {set z 0} {$z < ($height - $step)} {incr z $step} {
        for {set x 0} {$x < ($width - $step)} {incr x $step} {
            set x0 $x
            set z0 $z
            set x1 [expr {$x + $step}]
            set z1 [expr {$z + $step}]
            
            # Read heights (0-255)
            set off00 [expr {$z0 * $rowstride + $x0 * $n_chan}]
            set h00 [expr {[gcl::peek $pixels $off00 int] & 0xFF}]
            
            set off10 [expr {$z0 * $rowstride + $x1 * $n_chan}]
            set h10 [expr {[gcl::peek $pixels $off10 int] & 0xFF}]
            
            set off11 [expr {$z1 * $rowstride + $x1 * $n_chan}]
            set h11 [expr {[gcl::peek $pixels $off11 int] & 0xFF}]
            
            set off01 [expr {$z1 * $rowstride + $x0 * $n_chan}]
            set h01 [expr {[gcl::peek $pixels $off01 int] & 0xFF}]
            
            # Texture coords
            set u0 [expr {double($x0) / $width}]
            set v0 [expr {1.0 - double($z0) / $height}]
            set u1 [expr {double($x1) / $width}]
            set v1 [expr {1.0 - double($z1) / $height}]
            
            # Centered spatial coords
            set px0 [expr {$x0 - $cx}]
            set pz0 [expr {$z0 - $cz}]
            set px1 [expr {$x1 - $cx}]
            set pz1 [expr {$z1 - $cz}]
            
            # Triangle 1
            lappend triList \
                $px0 $h00 $pz0 $u0 $v0 \
                $px0 $h01 $pz1 $u0 $v1 \
                $px1 $h11 $pz1 $u1 $v1
                
            # Triangle 2
            lappend triList \
                $px0 $h00 $pz0 $u0 $v0 \
                $px1 $h11 $pz1 $u1 $v1 \
                $px1 $h10 $pz0 $u1 $v0
                
            incr numTris 2
        }
    }
    
    gtk_ffi::call g_object_unref void pointer $pbuf
    
    return [list $tex $triList $numTris]
}

# ----------------------------------------------------------------------
# GtkGLArea Callbacks
# ----------------------------------------------------------------------
proc on_realize {area} {
    .gla make_current

    set version [gcl::glGetString 0x1F02]
    set glsl_prefix [expr {[string match "*ES*" $version] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Compile Terrain Shader
    set vs [gcl::glCreateShader 0x8B31]
    gcl::glShaderSource $vs "${glsl_prefix}${::vs_terrain}"
    gcl::glCompileShader $vs

    set fs [gcl::glCreateShader 0x8B30]
    gcl::glShaderSource $fs "${glsl_prefix}${::fs_terrain}"
    gcl::glCompileShader $fs

    set ::progTerrain [gcl::glCreateProgram]
    gcl::glAttachShader $::progTerrain $vs
    gcl::glAttachShader $::progTerrain $fs
    gcl::glLinkProgram $::progTerrain

    # Load Terrain Data
    set imgPath [file join [file dirname [info script]] Data Terrain.bmp]
    set meshData [generate_heightmap_mesh $imgPath]
    
    set ::texTerrain [lindex $meshData 0]
    set triList [lindex $meshData 1]
    set ::numTriangles [lindex $meshData 2]
    
    # Upload to VBO
    set vData [gcl::carray::float $triList]
    set dataSize [expr {$::numTriangles * 3 * 5 * 4}] ;# 5 floats per vertex
    
    set pPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $pPtr
    set ::vao [gcl::peek $pPtr 0 int]
    
    gcl::glGenBuffers 1 $pPtr
    set vbo [gcl::peek $pPtr 0 int]
    gcl::free $pPtr

    gcl::glBindVertexArray $::vao
    gcl::glBindBuffer 0x8892 $vbo
    gcl::glBufferData 0x8892 $dataSize $vData 0x88E4 ;# GL_STATIC_DRAW
    gcl::carray::free $vData
    
    # Location 0: Pos (size 3, stride 20, offset 0)
    gcl::glVertexAttribPointer 0 3 0x1406 0 20 0
    gcl::glEnableVertexAttribArray 0
    # Location 1: TexCoord (size 2, stride 20, offset 12)
    gcl::glVertexAttribPointer 1 2 0x1406 0 20 12
    gcl::glEnableVertexAttribArray 1
}

proc on_resize {area width height} {
    .gla make_current
    if {[info exists ::projMat]} { graphene3d::free_matrix $::projMat }
    set aspect [expr {double($width) / double($height > 0 ? $height : 1)}]
    set ::projMat [graphene3d::perspective 45.0 $aspect 1.0 1000.0]
}

proc on_render {area context} {
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear [expr {0x4000 | 0x0100}] ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT
    
    gcl::glEnable 0x0B71 ;# GL_DEPTH_TEST
    gcl::glEnable 0x0B44 ;# GL_CULL_FACE
    gcl::glCullFace 0x0405 ;# GL_BACK
    
    # Camera: Move up/back, look down, and rotate
    set mBase [graphene3d::translate 0.0 -220.0 -400.0]
    set mPitch [graphene3d::rotate 30.0 1 0 0] ;# Look down
    set mYaw [graphene3d::rotate $::modelAngle 0 1 0]
    
    set t1 [graphene3d::multiply $mPitch $mBase]
    set mMv [graphene3d::multiply $mYaw $t1]
    
    set pFloat [gcl::malloc 64]
    
    gcl::glUseProgram $::progTerrain
    
    set loc_proj [gcl::glGetUniformLocation $::progTerrain "projection"]
    gtk_ffi::call graphene_matrix_to_float void pointer $::projMat pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_proj int 1 uint 0 pointer $pFloat
    
    set loc_mv [gcl::glGetUniformLocation $::progTerrain "modelview"]
    gtk_ffi::call graphene_matrix_to_float void pointer $mMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    
    # Texture Uniform
    gcl::glActiveTexture 0x84C0
    gcl::glBindTexture 0x0DE1 $::texTerrain
    gcl::glUniform1i [gcl::glGetUniformLocation $::progTerrain "texTerrain"] 0
    
    gcl::glBindVertexArray $::vao
    gcl::glDrawArrays 0x0004 0 [expr {$::numTriangles * 3}] ;# GL_TRIANGLES
    
    graphene3d::free_matrix $mBase
    graphene3d::free_matrix $mPitch
    graphene3d::free_matrix $mYaw
    graphene3d::free_matrix $t1
    graphene3d::free_matrix $mMv
    gcl::free $pFloat
    
    return 1
}

proc on_tick {} {
    set ::modelAngle [expr {$::modelAngle + 0.5}]
    .gla queue_render
    return 1
}

# ----------------------------------------------------------------------
# Application Setup
# ----------------------------------------------------------------------
set win [gcl::window -title "NeHe Lesson 45 - Vertex Buffer Objects" -width 640 -height 480]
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
