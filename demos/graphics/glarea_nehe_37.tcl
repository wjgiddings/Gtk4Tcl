#!/usr/bin/env tclsh
# ----------------------------------------------------------------------
# NeHe Lesson 37 - Cel-Shading
# Converted to Gtk4Tcl Core Profile by Antigravity
# ----------------------------------------------------------------------
package require Gtk4Tcl
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_Source.tcl]
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_GL.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

# State Variables
set ::modelAngle 0.0
set ::polyNum 0
set ::texShader 0
set ::vao 0

set ::progToon 0
set ::progOutline 0

# ----------------------------------------------------------------------
# Shaders
# ----------------------------------------------------------------------
set ::vs_toon "
layout (location = 0) in vec3 aNormal;
layout (location = 1) in vec3 aPos;

out float intensity;
uniform mat4 modelview;
uniform mat4 projection;
uniform vec3 lightDir;

void main() {
    gl_Position = projection * modelview * vec4(aPos, 1.0);
    // Transform normal to view space (assumes uniform scaling)
    vec3 n = normalize(mat3(modelview) * aNormal);
    intensity = max(0.0, dot(n, lightDir));
}
"

set ::fs_toon "
out vec4 FragColor;
in float intensity;
uniform sampler2D texShader;

void main() {
    vec4 toon = texture(texShader, vec2(intensity, 0.5));
    FragColor = vec4(toon.rgb, 1.0);
}
"

set ::vs_outline "
layout (location = 0) in vec3 aNormal;
layout (location = 1) in vec3 aPos;
uniform mat4 modelview;
uniform mat4 projection;

void main() {
    // Extrude the vertex along its normal to create a robust outline shell (hull method)
    vec3 extrudedPos = aPos + aNormal * 0.04;
    gl_Position = projection * modelview * vec4(extrudedPos, 1.0);
}
"

set ::fs_outline "
out vec4 FragColor;
void main() {
    FragColor = vec4(0.0, 0.0, 0.0, 1.0); // Black outline
}
"

# ----------------------------------------------------------------------
# GtkGLArea Callbacks
# ----------------------------------------------------------------------
proc load_model_data {} {
    set fp [open [file join [file dirname [info script]] Data Model.txt] r]
    fconfigure $fp -translation binary
    binary scan [read $fp 4] i ::polyNum
    set floatData [read $fp]
    close $fp
    
    binary scan $floatData f* floatList
    set vData [gcl::carray::float $floatList]
    
    set pPtr [gcl::malloc 4]
    gcl::glGenBuffers 1 $pPtr
    set vbo [gcl::peek $pPtr 0 int]
    gcl::free $pPtr
    
    gcl::glBindBuffer 0x8892 $vbo
    set dataSize [expr {$::polyNum * 3 * 6 * 4}]
    gcl::glBufferData 0x8892 $dataSize $vData 0x88E4
    gcl::carray::free $vData
    
    return $vbo
}

proc load_shader_texture {} {
    set fp [open [file join [file dirname [info script]] Data Shader.txt] r]
    set txt [read $fp]
    close $fp
    
    set shaderFloats {}
    foreach line [split $txt "\n"] {
        set line [string trim $line]
        if {$line ne ""} {
            lappend shaderFloats $line $line $line
        }
    }
    
    set sData [gcl::carray::float $shaderFloats]
    
    set pPtr [gcl::malloc 4]
    gcl::glGenTextures 1 $pPtr
    set tex [gcl::peek $pPtr 0 int]
    gcl::free $pPtr
    
    gcl::glBindTexture 0x0DE1 $tex
    gcl::glTexParameteri 0x0DE1 0x2801 0x2600 ;# MIN_FILTER = NEAREST
    gcl::glTexParameteri 0x0DE1 0x2800 0x2600 ;# MAG_FILTER = NEAREST
    
    # Clamp to edge to prevent wrapping interpolation artifacts on edges
    gcl::glTexParameteri 0x0DE1 0x2802 0x812F ;# GL_CLAMP_TO_EDGE
    gcl::glTexParameteri 0x0DE1 0x2803 0x812F ;# GL_CLAMP_TO_EDGE
    
    gcl::glTexImage2D 0x0DE1 0 0x1907 32 1 0 0x1907 0x1406 $sData
    gcl::carray::free $sData
    
    return $tex
}

proc on_realize {area} {
    .gla make_current

    set version [gcl::glGetString 0x1F02]
    set glsl_prefix [expr {[string match "*ES*" $version] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Compile Toon Shader
    set vs1 [gcl::glCreateShader 0x8B31]
    gcl::glShaderSource $vs1 "${glsl_prefix}${::vs_toon}"
    gcl::glCompileShader $vs1

    set fs1 [gcl::glCreateShader 0x8B30]
    gcl::glShaderSource $fs1 "${glsl_prefix}${::fs_toon}"
    gcl::glCompileShader $fs1

    set ::progToon [gcl::glCreateProgram]
    gcl::glAttachShader $::progToon $vs1
    gcl::glAttachShader $::progToon $fs1
    gcl::glLinkProgram $::progToon

    # Compile Outline Shader
    set vs2 [gcl::glCreateShader 0x8B31]
    gcl::glShaderSource $vs2 "${glsl_prefix}${::vs_outline}"
    gcl::glCompileShader $vs2

    set fs2 [gcl::glCreateShader 0x8B30]
    gcl::glShaderSource $fs2 "${glsl_prefix}${::fs_outline}"
    gcl::glCompileShader $fs2

    set ::progOutline [gcl::glCreateProgram]
    gcl::glAttachShader $::progOutline $vs2
    gcl::glAttachShader $::progOutline $fs2
    gcl::glLinkProgram $::progOutline

    # VAO Setup
    set pPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $pPtr
    set ::vao [gcl::peek $pPtr 0 int]
    gcl::free $pPtr

    gcl::glBindVertexArray $::vao
    
    set vbo [load_model_data]
    gcl::glBindBuffer 0x8892 $vbo
    
    # Location 0: Normal (size 3, stride 24, offset 0)
    gcl::glVertexAttribPointer 0 3 0x1406 0 24 0
    gcl::glEnableVertexAttribArray 0
    # Location 1: Pos (size 3, stride 24, offset 12)
    gcl::glVertexAttribPointer 1 3 0x1406 0 24 12
    gcl::glEnableVertexAttribArray 1
    
    # Texture Setup
    set ::texShader [load_shader_texture]
}

proc on_resize {area width height} {
    .gla make_current
    if {[info exists ::projMat]} { graphene3d::free_matrix $::projMat }
    set aspect [expr {double($width) / double($height > 0 ? $height : 1)}]
    set ::projMat [graphene3d::perspective 45.0 $aspect 1.0 100.0]
}

proc on_render {area context} {
    gcl::glClearColor 0.7 0.7 0.7 1.0
    gcl::glClear [expr {0x4000 | 0x0100}] ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT
    
    gcl::glEnable 0x0B71 ;# GL_DEPTH_TEST
    gcl::glEnable 0x0B44 ;# GL_CULL_FACE
    
    # Calculate Matrices
    set mBase [graphene3d::translate 0.0 0.0 -2.0]
    set mRotY [graphene3d::rotate $::modelAngle 0 1 0]
    set mMv  [graphene3d::multiply $mRotY $mBase] ;# Apply RotY, then Base
    
    set pFloat [gcl::malloc 64]
    gtk_ffi::call graphene_matrix_to_float void pointer $::projMat pointer $pFloat
    
    # Pass 1: Outline
    gcl::glUseProgram $::progOutline
    set loc_proj [gcl::glGetUniformLocation $::progOutline "projection"]
    set loc_mv   [gcl::glGetUniformLocation $::progOutline "modelview"]
    
    gtk_ffi::call glUniformMatrix4fv void int $loc_proj int 1 uint 0 pointer $pFloat
    
    gtk_ffi::call graphene_matrix_to_float void pointer $mMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    
    gcl::glCullFace 0x0404 ;# GL_FRONT
    gcl::glPolygonMode 0x0408 0x1B02 ;# GL_FRONT_AND_BACK, GL_FILL
    gcl::glLineWidth 1.0
    
    gcl::glBindVertexArray $::vao
    gcl::glDrawArrays 0x0004 0 [expr {$::polyNum * 3}] ;# GL_TRIANGLES
    
    # Pass 2: Cel-Shading
    gcl::glUseProgram $::progToon
    set loc_proj [gcl::glGetUniformLocation $::progToon "projection"]
    set loc_mv   [gcl::glGetUniformLocation $::progToon "modelview"]
    set loc_light [gcl::glGetUniformLocation $::progToon "lightDir"]
    
    gtk_ffi::call graphene_matrix_to_float void pointer $::projMat pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_proj int 1 uint 0 pointer $pFloat
    
    gtk_ffi::call graphene_matrix_to_float void pointer $mMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    
    # lightDir is {0, 0, 1}
    gcl::glUniform3f $loc_light 0.0 0.0 1.0
    
    gcl::glCullFace 0x0405 ;# GL_BACK
    gcl::glPolygonMode 0x0408 0x1B02 ;# GL_FRONT_AND_BACK, GL_FILL
    gcl::glLineWidth 1.0
    
    gcl::glActiveTexture 0x84C0 ;# GL_TEXTURE0
    gcl::glBindTexture 0x0DE1 $::texShader
    gcl::glUniform1i [gcl::glGetUniformLocation $::progToon "texShader"] 0
    
    gcl::glDrawArrays 0x0004 0 [expr {$::polyNum * 3}] ;# GL_TRIANGLES
    
    graphene3d::free_matrix $mBase
    graphene3d::free_matrix $mRotY
    graphene3d::free_matrix $mMv
    gcl::free $pFloat
    
    return 1
}

proc on_tick {} {
    set ::modelAngle [expr {$::modelAngle + 1.0}]
    .gla queue_render
    return 1
}

# ----------------------------------------------------------------------
# Application Setup
# ----------------------------------------------------------------------
set win [gcl::window -title "NeHe Lesson 37 - Cel-Shading (Gtk4Tcl)" -width 640 -height 480]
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
