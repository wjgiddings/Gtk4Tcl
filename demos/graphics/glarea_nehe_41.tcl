#!/usr/bin/env tclsh
# ----------------------------------------------------------------------
# NeHe Lesson 41 - Volumetric Fog
# Converted to Gtk4Tcl Core Profile by Antigravity
# ----------------------------------------------------------------------
package require Gtk4Tcl
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_Source.tcl]
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_GL.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

# State Variables
set ::camz -19.0
set ::vao 0
set ::progFog 0
set ::texMain 0

set ::numTriangles 0

# ----------------------------------------------------------------------
# Shaders
# ----------------------------------------------------------------------
set ::vs_fog "
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec2 aTexCoord;
layout (location = 2) in float aFogCoord;

uniform mat4 modelview;
uniform mat4 projection;

out vec2 TexCoord;
out float FogCoord;

void main() {
    gl_Position = projection * modelview * vec4(aPos, 1.0);
    TexCoord = aTexCoord;
    FogCoord = aFogCoord;
}
"

set ::fs_fog "
out vec4 FragColor;
in vec2 TexCoord;
in float FogCoord;

uniform sampler2D texMain;
uniform vec3 fogColor;

void main() {
    vec4 texColor = texture(texMain, TexCoord);
    // Mix the texture with the fog color based on the fog coordinate (0 to 1)
    vec3 mixed = mix(texColor.rgb, fogColor, FogCoord);
    FragColor = vec4(mixed, texColor.a);
}
"

# ----------------------------------------------------------------------
# Texture Loader
# ----------------------------------------------------------------------
proc load_texture {filename} {
    set pixbuf [gtk_ffi::call gdk_pixbuf_new_from_file pointer string $filename pointer 0]
    if {$pixbuf == 0} {
        puts "Failed to load $filename"
        return 0
    }
    
    set width  [gtk_ffi::call gdk_pixbuf_get_width int pointer $pixbuf]
    set height [gtk_ffi::call gdk_pixbuf_get_height int pointer $pixbuf]
    set n_chan [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $pixbuf]
    set pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $pixbuf]
    
    set pPtr [gcl::malloc 4]
    gcl::glGenTextures 1 $pPtr
    set tex [gcl::peek $pPtr 0 int]
    gcl::free $pPtr
    
    gcl::glBindTexture 0x0DE1 $tex
    gcl::glTexParameteri 0x0DE1 0x2801 0x2601 ;# MIN_FILTER = LINEAR
    gcl::glTexParameteri 0x0DE1 0x2800 0x2601 ;# MAG_FILTER = LINEAR
    
    set format [expr {$n_chan == 4 ? 0x1908 : 0x1907}] ;# GL_RGBA : GL_RGB
    
    gcl::glTexImage2D 0x0DE1 0 $format $width $height 0 $format 0x1401 $pixels
    
    gtk_ffi::call g_object_unref void pointer $pixbuf
    
    return $tex
}

# ----------------------------------------------------------------------
# GtkGLArea Callbacks
# ----------------------------------------------------------------------
proc on_realize {area} {
    .gla make_current

    set version [gcl::glGetString 0x1F02]
    set glsl_prefix [expr {[string match "*ES*" $version] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Compile Fog Shader
    set vs [gcl::glCreateShader 0x8B31]
    gcl::glShaderSource $vs "${glsl_prefix}${::vs_fog}"
    gcl::glCompileShader $vs

    set fs [gcl::glCreateShader 0x8B30]
    gcl::glShaderSource $fs "${glsl_prefix}${::fs_fog}"
    gcl::glCompileShader $fs

    set ::progFog [gcl::glCreateProgram]
    gcl::glAttachShader $::progFog $vs
    gcl::glAttachShader $::progFog $fs
    gcl::glLinkProgram $::progFog

    # Load Texture
    set imgPath [file join [file dirname [info script]] Data Wall.bmp]
    set ::texMain [load_texture $imgPath]

    # Generate Geometry
    set rawQuads {
        -2.5 -2.5 -15.0  0.0 0.0  1.0
         2.5 -2.5 -15.0  1.0 0.0  1.0
         2.5  2.5 -15.0  1.0 1.0  1.0
        -2.5  2.5 -15.0  0.0 1.0  1.0

        -2.5 -2.5 -15.0  0.0 0.0  1.0
         2.5 -2.5 -15.0  1.0 0.0  1.0
         2.5 -2.5  15.0  1.0 1.0  0.0
        -2.5 -2.5  15.0  0.0 1.0  0.0

        -2.5  2.5 -15.0  0.0 0.0  1.0
         2.5  2.5 -15.0  1.0 0.0  1.0
         2.5  2.5  15.0  1.0 1.0  0.0
        -2.5  2.5  15.0  0.0 1.0  0.0

         2.5 -2.5  15.0  0.0 0.0  0.0
         2.5  2.5  15.0  0.0 1.0  0.0
         2.5  2.5 -15.0  1.0 1.0  1.0
         2.5 -2.5 -15.0  1.0 0.0  1.0

        -2.5 -2.5  15.0  0.0 0.0  0.0
        -2.5  2.5  15.0  0.0 1.0  0.0
        -2.5  2.5 -15.0  1.0 1.0  1.0
        -2.5 -2.5 -15.0  1.0 0.0  1.0
    }

    set triList {}
    for {set i 0} {$i < [llength $rawQuads]} {incr i 24} {
        set v0 [lrange $rawQuads $i [expr {$i+5}]]
        set v1 [lrange $rawQuads [expr {$i+6}] [expr {$i+11}]]
        set v2 [lrange $rawQuads [expr {$i+12}] [expr {$i+17}]]
        set v3 [lrange $rawQuads [expr {$i+18}] [expr {$i+23}]]
        # Triangle 1
        lappend triList {*}$v0 {*}$v1 {*}$v2
        # Triangle 2
        lappend triList {*}$v0 {*}$v2 {*}$v3
        incr ::numTriangles 2
    }
    
    set vData [gcl::carray::float $triList]
    set dataSize [expr {$::numTriangles * 3 * 6 * 4}]

    set pPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $pPtr
    set ::vao [gcl::peek $pPtr 0 int]
    
    gcl::glGenBuffers 1 $pPtr
    set vbo [gcl::peek $pPtr 0 int]
    gcl::free $pPtr

    gcl::glBindVertexArray $::vao
    gcl::glBindBuffer 0x8892 $vbo
    gcl::glBufferData 0x8892 $dataSize $vData 0x88E4
    gcl::carray::free $vData
    
    # Location 0: Pos (size 3, stride 24, offset 0)
    gcl::glVertexAttribPointer 0 3 0x1406 0 24 0
    gcl::glEnableVertexAttribArray 0
    # Location 1: TexCoord (size 2, stride 24, offset 12)
    gcl::glVertexAttribPointer 1 2 0x1406 0 24 12
    gcl::glEnableVertexAttribArray 1
    # Location 2: FogCoord (size 1, stride 24, offset 20)
    gcl::glVertexAttribPointer 2 1 0x1406 0 24 20
    gcl::glEnableVertexAttribArray 2
}

proc on_resize {area width height} {
    .gla make_current
    if {[info exists ::projMat]} { graphene3d::free_matrix $::projMat }
    set aspect [expr {double($width) / double($height > 0 ? $height : 1)}]
    set ::projMat [graphene3d::perspective 45.0 $aspect 0.1 100.0]
}

proc on_render {area context} {
    # Dark Orange/Brown background for fog
    gcl::glClearColor 0.6 0.3 0.0 1.0
    gcl::glClear [expr {0x4000 | 0x0100}] ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT
    
    gcl::glEnable 0x0B71 ;# GL_DEPTH_TEST
    
    set mMv [graphene3d::translate 0.0 0.0 $::camz]
    
    set pFloat [gcl::malloc 64]
    
    gcl::glUseProgram $::progFog
    
    set loc_proj [gcl::glGetUniformLocation $::progFog "projection"]
    gtk_ffi::call graphene_matrix_to_float void pointer $::projMat pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_proj int 1 uint 0 pointer $pFloat
    
    set loc_mv [gcl::glGetUniformLocation $::progFog "modelview"]
    gtk_ffi::call graphene_matrix_to_float void pointer $mMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    
    # Fog Color Uniform {0.6, 0.3, 0.0}
    set loc_fog [gcl::glGetUniformLocation $::progFog "fogColor"]
    gcl::glUniform3f $loc_fog 0.6 0.3 0.0
    
    # Texture Uniform
    gcl::glActiveTexture 0x84C0
    gcl::glBindTexture 0x0DE1 $::texMain
    gcl::glUniform1i [gcl::glGetUniformLocation $::progFog "texMain"] 0
    
    gcl::glBindVertexArray $::vao
    gcl::glDrawArrays 0x0004 0 [expr {$::numTriangles * 3}] ;# GL_TRIANGLES
    
    graphene3d::free_matrix $mMv
    gcl::free $pFloat
    
    return 1
}

# ----------------------------------------------------------------------
# Keyboard Input
# ----------------------------------------------------------------------
proc on_key_pressed {controller keyval keycode state} {
    set GDK_KEY_Up 0xff52
    set GDK_KEY_Down 0xff54

    if {$keyval == $GDK_KEY_Up} {
        set ::camz [expr {$::camz + 0.25}]
        if {$::camz > 14.0} { set ::camz 14.0 }
        .gla queue_render
    } elseif {$keyval == $GDK_KEY_Down} {
        set ::camz [expr {$::camz - 0.25}]
        if {$::camz < -19.0} { set ::camz -19.0 }
        .gla queue_render
    }
}

# ----------------------------------------------------------------------
# Application Setup
# ----------------------------------------------------------------------
set win [gcl::window -title "NeHe Lesson 41 - Volumetric Fog" -width 640 -height 480]
set gla [gcl::glArea]
rename $gla .gla

.gla configure -onRealize "on_realize %W"
.gla configure -onResize  "on_resize %W %1 %2"
.gla configure -onRender  "on_render %W %0"
.gla configure -hasDepthBuffer 1

# Setup keyboard event controller
proc _key_handler {ctrl keyval keycode state} { on_key_pressed $ctrl $keyval $keycode $state; return 1 }

set gla_ptr [gcl::get_ptr .gla]
set win_ptr [gcl::get_ptr $win]
gtk_ffi::call gtk_widget_set_focusable void pointer $gla_ptr bool true

set key_controller [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer $gla_ptr pointer $key_controller
gtk_ffi::signal_connect $key_controller "key-pressed" {pointer uint uint uint} [list _key_handler]

# Delay grab_focus until after the event loop has processed the window map
after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $win_ptr]

$win configure -child .gla
$win show

vwait forever
