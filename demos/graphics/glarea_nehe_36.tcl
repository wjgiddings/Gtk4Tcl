#!/usr/bin/env tclsh
# ----------------------------------------------------------------------
# NeHe Lesson 36 - Radial Blur & Rendering To A Texture
# Converted to Gtk4Tcl Core Profile by Antigravity
# ----------------------------------------------------------------------
package require Gtk4Tcl
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_Source.tcl]
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_GL.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

# State Variables
set ::angle 0.0
set ::texBlur 0
set ::blurSize 512

set ::prog3D 0
set ::vao3D 0
set ::numVerts3D 0

set ::prog2D 0
set ::vao2D 0

# ----------------------------------------------------------------------
# Geometry Generators
# ----------------------------------------------------------------------
proc generate_spiral_geometry {} {
    set verts {}
    set radius 2.0
    set height_step 0.03
    set angle_step 0.15
    set num_steps 300
    
    set cur_y -4.5
    set cur_angle 0.0
    
    for {set i 0} {$i < $num_steps} {incr i} {
        set cx [expr {$radius * cos($cur_angle)}]
        set cz [expr {$radius * sin($cur_angle)}]
        set cy $cur_y
        
        # Color based on position (purple/blue vibe for radial blur)
        set r [expr {0.4 + 0.3 * sin($i * 0.1)}]
        set g [expr {0.2 + 0.2 * cos($i * 0.05)}]
        set b [expr {0.8 + 0.2 * sin($i * 0.2)}]
        
        set s 0.3
        
        # Quad (2 triangles)
        lappend verts [expr {$cx - $s}] [expr {$cy - $s}] $cz   $r $g $b
        lappend verts [expr {$cx + $s}] [expr {$cy - $s}] $cz   $r $g $b
        lappend verts [expr {$cx + $s}] [expr {$cy + $s}] $cz   $r $g $b
        
        lappend verts [expr {$cx - $s}] [expr {$cy - $s}] $cz   $r $g $b
        lappend verts [expr {$cx + $s}] [expr {$cy + $s}] $cz   $r $g $b
        lappend verts [expr {$cx - $s}] [expr {$cy + $s}] $cz   $r $g $b
        
        set cur_y [expr {$cur_y + $height_step}]
        set cur_angle [expr {$cur_angle + $angle_step}]
    }
    set ::numVerts3D [expr {$num_steps * 6}]
    return $verts
}

set ::quadVerts {
    -1.0 -1.0   0.0 0.0
     1.0 -1.0   1.0 0.0
     1.0  1.0   1.0 1.0
    -1.0 -1.0   0.0 0.0
     1.0  1.0   1.0 1.0
    -1.0  1.0   0.0 1.0
}

# ----------------------------------------------------------------------
# Shaders
# ----------------------------------------------------------------------
set ::vs_3d "
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec3 aColor;

out vec3 vertexColor;
uniform mat4 modelview;
uniform mat4 projection;

void main() {
    gl_Position = projection * modelview * vec4(aPos, 1.0);
    vertexColor = aColor;
}
"

set ::fs_3d "
out vec4 FragColor;
in vec3 vertexColor;

void main() {
    FragColor = vec4(vertexColor, 1.0);
}
"

set ::vs_2d "
layout (location = 0) in vec2 aPos;
layout (location = 1) in vec2 aTexCoord;

out vec2 TexCoord;
uniform float uTexScale;

void main() {
    gl_Position = vec4(aPos, 0.0, 1.0);
    // Scale texture coordinates from the center (0.5, 0.5)
    TexCoord = (aTexCoord - 0.5) * uTexScale + 0.5;
}
"

set ::fs_2d "
out vec4 FragColor;

in vec2 TexCoord;
uniform sampler2D texBlur;
uniform float uAlpha;

void main() {
    vec4 t = texture(texBlur, TexCoord);
    FragColor = vec4(t.rgb, uAlpha);
}
"

# ----------------------------------------------------------------------
# GtkGLArea Callbacks
# ----------------------------------------------------------------------
proc on_realize {area} {
    .gla make_current

    set version [gcl::glGetString 0x1F02]
    set glsl_prefix [expr {[string match "*ES*" $version] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Compile 3D Shader
    set vs3 [gcl::glCreateShader 0x8B31]
    gcl::glShaderSource $vs3 "${glsl_prefix}${::vs_3d}"
    gcl::glCompileShader $vs3

    set fs3 [gcl::glCreateShader 0x8B30]
    gcl::glShaderSource $fs3 "${glsl_prefix}${::fs_3d}"
    gcl::glCompileShader $fs3

    set ::prog3D [gcl::glCreateProgram]
    gcl::glAttachShader $::prog3D $vs3
    gcl::glAttachShader $::prog3D $fs3
    gcl::glLinkProgram $::prog3D

    # Compile 2D Shader
    set vs2 [gcl::glCreateShader 0x8B31]
    gcl::glShaderSource $vs2 "${glsl_prefix}${::vs_2d}"
    gcl::glCompileShader $vs2

    set fs2 [gcl::glCreateShader 0x8B30]
    gcl::glShaderSource $fs2 "${glsl_prefix}${::fs_2d}"
    gcl::glCompileShader $fs2

    set ::prog2D [gcl::glCreateProgram]
    gcl::glAttachShader $::prog2D $vs2
    gcl::glAttachShader $::prog2D $fs2
    gcl::glLinkProgram $::prog2D

    # -------------------------------------
    # 3D VAO Setup
    # -------------------------------------
    set pPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $pPtr
    set ::vao3D [gcl::peek $pPtr 0 int]
    gcl::glGenBuffers 1 $pPtr
    set vbo3D [gcl::peek $pPtr 0 int]

    gcl::glBindVertexArray $::vao3D
    gcl::glBindBuffer 0x8892 $vbo3D
    
    set verts3D [generate_spiral_geometry]
    set vData [gcl::carray::float $verts3D]
    gcl::glBufferData 0x8892 [expr {$::numVerts3D * 6 * 4}] $vData 0x88E4
    gcl::carray::free $vData
    
    gcl::glVertexAttribPointer 0 3 0x1406 0 [expr {6 * 4}] 0
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 0x1406 0 [expr {6 * 4}] [expr {3 * 4}]
    gcl::glEnableVertexAttribArray 1

    # -------------------------------------
    # 2D VAO Setup
    # -------------------------------------
    gcl::glGenVertexArrays 1 $pPtr
    set ::vao2D [gcl::peek $pPtr 0 int]
    gcl::glGenBuffers 1 $pPtr
    set vbo2D [gcl::peek $pPtr 0 int]

    gcl::glBindVertexArray $::vao2D
    gcl::glBindBuffer 0x8892 $vbo2D
    
    set vData2 [gcl::carray::float $::quadVerts]
    gcl::glBufferData 0x8892 [expr {6 * 4 * 4}] $vData2 0x88E4
    gcl::carray::free $vData2
    
    gcl::glVertexAttribPointer 0 2 0x1406 0 [expr {4 * 4}] 0
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 2 0x1406 0 [expr {4 * 4}] [expr {2 * 4}]
    gcl::glEnableVertexAttribArray 1
    
    # -------------------------------------
    # Blur Texture Setup
    # -------------------------------------
    gcl::glGenTextures 1 $pPtr
    set ::texBlur [gcl::peek $pPtr 0 int]
    gcl::free $pPtr
    
    gcl::glActiveTexture 0x84C0
    gcl::glBindTexture 0x0DE1 $::texBlur
    # Allocate empty texture memory for copying
    gcl::glTexImage2D 0x0DE1 0 0x1907 $::blurSize $::blurSize 0 0x1907 0x1401 0
    gcl::glTexParameteri 0x0DE1 0x2801 0x2601 ;# LINEAR
    gcl::glTexParameteri 0x0DE1 0x2800 0x2601 ;# LINEAR
}

proc on_resize {area width height} {
    .gla make_current
    set ::winW $width
    set ::winH $height
    
    if {[info exists ::projMat]} { graphene3d::free_matrix $::projMat }
    set aspect [expr {double($width) / double($height > 0 ? $height : 1)}]
    set ::projMat [graphene3d::perspective 50.0 $aspect 0.1 100.0]
}

proc draw_spiral {} {
    gcl::glUseProgram $::prog3D
    
    set loc_proj [gcl::glGetUniformLocation $::prog3D "projection"]
    set loc_mv   [gcl::glGetUniformLocation $::prog3D "modelview"]
    
    set pFloat [gcl::malloc 64]
    gtk_ffi::call graphene_matrix_to_float void pointer $::projMat pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_proj int 1 uint 0 pointer $pFloat
    
    set mBase [graphene3d::translate 0.0 0.0 -20.0]
    set mRotX [graphene3d::rotate [expr {$::angle / 2.0}] 1 0 0]
    set mRotY [graphene3d::rotate [expr {$::angle / 3.0}] 0 1 0]
    
    set tmp1 [graphene3d::multiply $mRotX $mRotY]
    set mMv  [graphene3d::multiply $tmp1 $mBase]
    
    gtk_ffi::call graphene_matrix_to_float void pointer $mMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    gcl::free $pFloat
    
    graphene3d::free_matrix $mBase
    graphene3d::free_matrix $mRotX
    graphene3d::free_matrix $mRotY
    graphene3d::free_matrix $tmp1
    
    gcl::glBindVertexArray $::vao3D
    gcl::glDrawArrays 0x0004 0 $::numVerts3D ;# GL_TRIANGLES
}

proc draw_radial_blur {} {
    gcl::glUseProgram $::prog2D
    
    set loc_texScale [gcl::glGetUniformLocation $::prog2D "uTexScale"]
    set loc_alpha    [gcl::glGetUniformLocation $::prog2D "uAlpha"]
    
    gcl::glUniform1i [gcl::glGetUniformLocation $::prog2D "texBlur"] 0
    
    gcl::glActiveTexture 0x84C0
    gcl::glBindTexture 0x0DE1 $::texBlur
    
    gcl::glDisable 0x0B71 ;# GL_DEPTH_TEST
    gcl::glEnable 0x0BE2  ;# GL_BLEND
    gcl::glBlendFunc 0x0302 0x0303 ;# GL_SRC_ALPHA, GL_ONE
    
    gcl::glBindVertexArray $::vao2D
    
    # Draw 25 blended scaling passes
    for {set num 0} {$num < 25} {incr num} {
        set alpha [expr {0.2 - ($num * (0.2 / 25.0))}]
        set scale [expr {1.0 - ($num * 0.02)}]
        
        gcl::glUniform1f $loc_alpha $alpha
        gcl::glUniform1f $loc_texScale $scale
        
        gcl::glDrawArrays 0x0004 0 6 ;# GL_TRIANGLES
    }
    
    gcl::glDisable 0x0BE2
    gcl::glEnable 0x0B71
}

proc on_render {area context} {
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glEnable 0x0B71 ;# GL_DEPTH_TEST

    # 1. Render to back buffer
    gcl::glViewport 0 0 $::blurSize $::blurSize
    gcl::glClear [expr {0x4000 | 0x0100}] ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT
    
    draw_spiral

    # 2. Capture viewport to texture
    gcl::glBindTexture 0x0DE1 $::texBlur
    # glCopyTexImage2D(target, level, internalformat, x, y, width, height, border)
    gcl::glCopyTexImage2D 0x0DE1 0 0x1907 0 0 $::blurSize $::blurSize 0
    
    # 3. Clear screen and restore full viewport
    gcl::glViewport 0 0 $::winW $::winH
    gcl::glClear [expr {0x4000 | 0x0100}]
    
    # 4. Render the sharp 3D spiral again
    draw_spiral
    
    # 5. Render the Radial Blur overlay
    draw_radial_blur
    
    return 1
}

proc on_tick {} {
    set ::angle [expr {$::angle + 1.5}]
    .gla queue_render
    return 1
}

# ----------------------------------------------------------------------
# Application Setup
# ----------------------------------------------------------------------
set win [gcl::window -title "NeHe Lesson 36 - Radial Blur (Gtk4Tcl)" -width 640 -height 480]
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
