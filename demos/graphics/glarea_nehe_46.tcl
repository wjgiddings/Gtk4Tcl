#!/usr/bin/env tclsh
# ----------------------------------------------------------------------
# NeHe Lesson 46 - Full Scene Anti-Aliasing (FSAA)
# Converted to Gtk4Tcl Core Profile by Antigravity
# ----------------------------------------------------------------------
package require Gtk4Tcl
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_Source.tcl]
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_GL.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

# State Variables
set ::doMulti 1
set ::modelAngle 0.0
set ::vao 0
set ::numTriangles 0
set ::progFsaa 0

# FBO State
set ::msaaFBO 0
set ::msaaColorBuf 0
set ::msaaDepthBuf 0
set ::winWidth 640
set ::winHeight 480

# ----------------------------------------------------------------------
# Shaders
# ----------------------------------------------------------------------
set ::vs_fsaa "
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec3 aOffset;
layout (location = 2) in vec3 aColor;

uniform mat4 modelview;
uniform mat4 projection;
uniform float angle; // in radians

out vec3 Color;

void main() {
    mat4 rotZ = mat4(
        cos(angle), -sin(angle), 0.0, 0.0,
        sin(angle),  cos(angle), 0.0, 0.0,
        0.0,         0.0,        1.0, 0.0,
        0.0,         0.0,        0.0, 1.0
    );
    
    vec4 localRotated = rotZ * vec4(aPos, 1.0);
    vec4 worldPos = vec4(aOffset, 0.0) + localRotated;
    
    gl_Position = projection * modelview * worldPos;
    Color = aColor;
}
"

set ::fs_fsaa "
out vec4 FragColor;
in vec3 Color;

void main() {
    FragColor = vec4(Color, 1.0);
}
"

# ----------------------------------------------------------------------
# FBO Management
# ----------------------------------------------------------------------
proc setup_msaa_fbo {width height} {
    # Clean up old FBO
    if {$::msaaFBO != 0} {
        set pPtr [gcl::malloc 4]
        
        gcl::poke $pPtr 0 int $::msaaFBO
        gcl::glDeleteFramebuffers 1 $pPtr
        
        gcl::poke $pPtr 0 int $::msaaColorBuf
        gcl::glDeleteRenderbuffers 1 $pPtr
        
        gcl::poke $pPtr 0 int $::msaaDepthBuf
        gcl::glDeleteRenderbuffers 1 $pPtr
        
        gcl::free $pPtr
    }
    
    set pPtr [gcl::malloc 4]
    
    # Generate FBO
    gcl::glGenFramebuffers 1 $pPtr
    set ::msaaFBO [gcl::peek $pPtr 0 int]
    
    # Generate Color Renderbuffer
    gcl::glGenRenderbuffers 1 $pPtr
    set ::msaaColorBuf [gcl::peek $pPtr 0 int]
    
    # Generate Depth Renderbuffer
    gcl::glGenRenderbuffers 1 $pPtr
    set ::msaaDepthBuf [gcl::peek $pPtr 0 int]
    
    gcl::free $pPtr
    
    set samples 4
    
    # Setup Color Buffer
    gcl::glBindRenderbuffer 0x8D41 $::msaaColorBuf ;# GL_RENDERBUFFER
    gcl::glRenderbufferStorageMultisample 0x8D41 $samples 0x8058 $width $height ;# GL_RGBA8
    
    # Setup Depth Buffer
    gcl::glBindRenderbuffer 0x8D41 $::msaaDepthBuf
    gcl::glRenderbufferStorageMultisample 0x8D41 $samples 0x81A6 $width $height ;# GL_DEPTH_COMPONENT24
    
    # Attach to FBO
    gcl::glBindFramebuffer 0x8D40 $::msaaFBO ;# GL_FRAMEBUFFER
    gcl::glFramebufferRenderbuffer 0x8D40 0x8CE0 0x8D41 $::msaaColorBuf ;# GL_COLOR_ATTACHMENT0
    gcl::glFramebufferRenderbuffer 0x8D40 0x8D00 0x8D41 $::msaaDepthBuf ;# GL_DEPTH_ATTACHMENT
    
    set status [gcl::glCheckFramebufferStatus 0x8D40]
    if {$status != 0x8CD5} { ;# GL_FRAMEBUFFER_COMPLETE
        puts "ERROR: MSAA FBO is not complete (status: [format %x $status])!"
    }
}

# ----------------------------------------------------------------------
# GtkGLArea Callbacks
# ----------------------------------------------------------------------
proc on_realize {area} {
    .gla make_current

    set version [gcl::glGetString 0x1F02]
    set glsl_prefix [expr {[string match "*ES*" $version] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Compile Shader
    set vs [gcl::glCreateShader 0x8B31]
    gcl::glShaderSource $vs "${glsl_prefix}${::vs_fsaa}"
    gcl::glCompileShader $vs

    set fs [gcl::glCreateShader 0x8B30]
    gcl::glShaderSource $fs "${glsl_prefix}${::fs_fsaa}"
    gcl::glCompileShader $fs

    set ::progFsaa [gcl::glCreateProgram]
    gcl::glAttachShader $::progFsaa $vs
    gcl::glAttachShader $::progFsaa $fs
    gcl::glLinkProgram $::progFsaa

    # Generate Geometry
    set triList {}
    for {set i -10} {$i < 10} {incr i} {
        for {set j -10} {$j < 10} {incr j} {
            set tx [expr {$i * 2.0}]
            set ty [expr {$j * 2.0}]
            set tz -5.0
            
            set x0 $i
            set y0 $j
            set x1 [expr {$i + 2.0}]
            set y1 [expr {$j + 2.0}]
            
            # Colors: (Red, Green, Blue, White)
            # v0: Red
            set r0 1.0; set g0 0.0; set b0 0.0
            # v1: Green
            set r1 0.0; set g1 1.0; set b1 0.0
            # v2: Blue
            set r2 0.0; set g2 0.0; set b2 1.0
            # v3: White
            set r3 1.0; set g3 1.0; set b3 1.0
            
            # Triangle 1 (v0, v1, v2)
            lappend triList \
                $x0 $y0 0.0  $tx $ty $tz  $r0 $g0 $b0 \
                $x1 $y0 0.0  $tx $ty $tz  $r1 $g1 $b1 \
                $x1 $y1 0.0  $tx $ty $tz  $r2 $g2 $b2
                
            # Triangle 2 (v0, v2, v3)
            lappend triList \
                $x0 $y0 0.0  $tx $ty $tz  $r0 $g0 $b0 \
                $x1 $y1 0.0  $tx $ty $tz  $r2 $g2 $b2 \
                $x0 $y1 0.0  $tx $ty $tz  $r3 $g3 $b3
                
            incr ::numTriangles 2
        }
    }
    
    set vData [gcl::carray::float $triList]
    set dataSize [expr {$::numTriangles * 3 * 9 * 4}] ;# 9 floats per vertex
    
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
    
    # Location 0: Pos (size 3, stride 36, offset 0)
    gcl::glVertexAttribPointer 0 3 0x1406 0 36 0
    gcl::glEnableVertexAttribArray 0
    # Location 1: Offset (size 3, stride 36, offset 12)
    gcl::glVertexAttribPointer 1 3 0x1406 0 36 12
    gcl::glEnableVertexAttribArray 1
    # Location 2: Color (size 3, stride 36, offset 24)
    gcl::glVertexAttribPointer 2 3 0x1406 0 36 24
    gcl::glEnableVertexAttribArray 2
}

proc on_resize {area width height} {
    .gla make_current
    set ::winWidth [expr {$width > 0 ? $width : 1}]
    set ::winHeight [expr {$height > 0 ? $height : 1}]
    
    if {[info exists ::projMat]} { graphene3d::free_matrix $::projMat }
    set aspect [expr {double($::winWidth) / double($::winHeight)}]
    set ::projMat [graphene3d::perspective 50.0 $aspect 5.0 2000.0]
    
    setup_msaa_fbo $::winWidth $::winHeight
}

proc draw_scene {} {
    gcl::glClearColor 0.0 0.0 0.0 0.5
    gcl::glClear [expr {0x4000 | 0x0100}] ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT
    gcl::glEnable 0x0B71 ;# GL_DEPTH_TEST
    
    set mMv [graphene3d::translate 0.0 0.0 0.0]
    set pFloat [gcl::malloc 64]
    
    gcl::glUseProgram $::progFsaa
    
    set loc_proj [gcl::glGetUniformLocation $::progFsaa "projection"]
    gtk_ffi::call graphene_matrix_to_float void pointer $::projMat pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_proj int 1 uint 0 pointer $pFloat
    
    set loc_mv [gcl::glGetUniformLocation $::progFsaa "modelview"]
    gtk_ffi::call graphene_matrix_to_float void pointer $mMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    
    set loc_angle [gcl::glGetUniformLocation $::progFsaa "angle"]
    # Convert degrees to radians for GLSL
    set rad [expr {$::modelAngle * 3.14159 / 180.0}]
    gcl::glUniform1f $loc_angle $rad
    
    gcl::glBindVertexArray $::vao
    gcl::glDrawArrays 0x0004 0 [expr {$::numTriangles * 3}] ;# GL_TRIANGLES
    
    graphene3d::free_matrix $mMv
    gcl::free $pFloat
}

proc on_render {area context} {
    if {$::doMulti} {
        # Find the default FBO that GTK expects us to draw into
        set pInt [gcl::malloc 4]
        gcl::glGetIntegerv 0x8CA6 $pInt ;# GL_DRAW_FRAMEBUFFER_BINDING
        set gtkFBO [gcl::peek $pInt 0 int]
        gcl::free $pInt
        
        # 1. Bind our MSAA FBO and draw the scene
        gcl::glBindFramebuffer 0x8D40 $::msaaFBO
        draw_scene
        
        # 2. Bind MSAA FBO for reading, and GTK FBO for writing
        gcl::glBindFramebuffer 0x8CA8 $::msaaFBO ;# GL_READ_FRAMEBUFFER
        gcl::glBindFramebuffer 0x8CA9 $gtkFBO    ;# GL_DRAW_FRAMEBUFFER
        
        # 3. Blit (Resolve) MSAA FBO into GTK FBO
        gcl::glBlitFramebuffer 0 0 $::winWidth $::winHeight 0 0 $::winWidth $::winHeight 0x4000 0x2600 ;# GL_COLOR_BUFFER_BIT, GL_NEAREST
        
        # 4. Restore the GTK FBO binding so GTK can read the result
        gcl::glBindFramebuffer 0x8D40 $gtkFBO
    } else {
        # Draw directly to the GTK FBO
        draw_scene
    }
    
    return 1
}

proc on_tick {} {
    set ::modelAngle [expr {$::modelAngle + 0.1 * 10.0}] ;# Sped up slightly for effect
    .gla queue_render
    return 1
}

# ----------------------------------------------------------------------
# Keyboard Input
# ----------------------------------------------------------------------
proc on_key_pressed {controller keyval keycode state} {
    set GDK_KEY_m 0x6d
    
    if {$keyval == $GDK_KEY_m} {
        set ::doMulti [expr {!$::doMulti}]
        puts "FSAA Multisampling: [expr {$::doMulti ? {ON} : {OFF}}]"
        .gla queue_render
    }
}

# ----------------------------------------------------------------------
# Application Setup
# ----------------------------------------------------------------------
set win [gcl::window -title "NeHe Lesson 46 - Full Scene Anti-Aliasing" -width 640 -height 480]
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

after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $win_ptr]

$win configure -child .gla
$win show
$win tick "on_tick"

vwait forever
