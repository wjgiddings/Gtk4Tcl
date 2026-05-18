#!/usr/bin/tclsh
# glwalkingman_demo.tcl - Animated "Walking Man" using hierarchical OpenGL modeling.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Application State ---
set angle 0.0
set phase 0.0
set speed 1.0
set zoom -12.0
set program 0
set vbo 0
set vao 0
set gla ""

# --- OpenGL Constants ---
set ::GL_VERTEX_SHADER 0x8B31
set ::GL_FRAGMENT_SHADER 0x8B30
set ::GL_ARRAY_BUFFER 0x8892
set ::GL_STATIC_DRAW 0x88E4
set ::GL_COLOR_BUFFER_BIT 0x00004000
set ::GL_DEPTH_BUFFER_BIT 0x00000100
set ::GL_DEPTH_TEST 0x0B71
set ::GL_CULL_FACE 0x0B44
set ::GL_TRIANGLES 0x0004
set ::GL_FLOAT 0x1406

# --- Shaders ---
set v_shader_src {
    #version 300 es
    precision mediump float;
    layout(location = 0) in vec3 position;
    uniform mat4 mvp;
    uniform vec3 color;
    out vec3 vColor;
    void main() {
        gl_Position = mvp * vec4(position, 1.0);
        vColor = color;
    }
}

set f_shader_src {
    #version 300 es
    precision mediump float;
    in vec3 vColor;
    out vec4 fragColor;
    void main() {
        fragColor = vec4(vColor, 1.0);
    }
}

# --- Initialization ---
proc init_gl {area_ptr} {
    global program vbo vao v_shader_src f_shader_src
    
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $v_shader_src
    gcl::glCompileShader $vs
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $f_shader_src
    gcl::glCompileShader $fs
    
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram $program
    
    # Create a unit cube (from -0.5 to 0.5)
    set vao_ptr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vao_ptr
    set vao [gcl::peek $vao_ptr 0 int]
    gcl::free $vao_ptr
    gcl::glBindVertexArray $vao
    
    set data_list {
        -0.5 -0.5  0.5   0.5 -0.5  0.5   0.5  0.5  0.5
        -0.5 -0.5  0.5   0.5  0.5  0.5  -0.5  0.5  0.5
        -0.5 -0.5 -0.5  -0.5  0.5 -0.5   0.5  0.5 -0.5
        -0.5 -0.5 -0.5   0.5  0.5 -0.5   0.5 -0.5 -0.5
        -0.5  0.5 -0.5  -0.5  0.5  0.5   0.5  0.5  0.5
        -0.5  0.5 -0.5   0.5  0.5  0.5   0.5  0.5 -0.5
        -0.5 -0.5 -0.5   0.5 -0.5 -0.5   0.5 -0.5  0.5
        -0.5 -0.5 -0.5   0.5 -0.5  0.5  -0.5 -0.5  0.5
         0.5 -0.5 -0.5   0.5  0.5 -0.5   0.5  0.5  0.5
         0.5 -0.5 -0.5   0.5  0.5  0.5   0.5 -0.5  0.5
        -0.5 -0.5 -0.5  -0.5 -0.5  0.5  -0.5  0.5  0.5
        -0.5 -0.5 -0.5  -0.5  0.5  0.5  -0.5  0.5 -0.5
    }
    
    set data [gcl::floatArray $data_list]
    set vbo_ptr [gcl::malloc 4]
    gcl::glGenBuffers 1 $vbo_ptr
    set vbo [gcl::peek $vbo_ptr 0 int]
    gcl::free $vbo_ptr
    
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $data_list] * 4}] $data $::GL_STATIC_DRAW
    gcl::free $data
    
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 0 0
    
    gcl::glEnable $::GL_DEPTH_TEST
    gcl::glEnable $::GL_CULL_FACE
}

# --- Rendering ---
proc draw_limb {proj view base_model color offset_y scale_vec rot_angle} {
    global program
    # model = base * translation(joint) * rotation * translation(offset) * scale
    set m $base_model
    set m [gcl::math::translate $m 0.0 $offset_y 0.0] ;# Move to joint
    set m [gcl::math::rotate $m $rot_angle 1 0 0]    ;# Swing
    set m [gcl::math::translate $m 0.0 [expr {-0.5 * [lindex $scale_vec 1]}] 0.0] ;# Offset so joint is at top
    set m [gcl::math::scale $m {*}$scale_vec]
    
    set mvp [gcl::math::multiply $proj [gcl::math::multiply $view $m]]
    
    set loc_mvp [gcl::glGetUniformLocation $program "mvp"]
    set loc_col [gcl::glGetUniformLocation $program "color"]
    
    gcl::glUniformMatrix4fv $loc_mvp 1 0 $mvp
    gcl::glUniform3f $loc_col {*}$color
    gcl::glDrawArrays $::GL_TRIANGLES 0 36
}

proc on_render {area context} {
    global program vbo vao angle phase zoom
    set ptr [$area pointer]
    
    set w [gtk_ffi::call gtk_widget_get_allocated_width int pointer $ptr]
    set h [gtk_ffi::call gtk_widget_get_allocated_height int pointer $ptr]
    if {$h == 0} { set h 1 }
    
    gcl::glViewport 0 0 $w $h
    gcl::glClearColor 0.1 0.1 0.15 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    if {$program == 0} { return 1 }
    gcl::glUseProgram $program
    gcl::glBindVertexArray $vao
    
    set aspect [expr {double($w)/$h}]
    set p [gcl::math::perspective 45.0 $aspect 1.0 100.0]
    set v [gcl::math::identity]
    set v [gcl::math::translate $v 0.0 0.0 $zoom]
    set v [gcl::math::rotate $v 10.0 1 0 0]
    set v [gcl::math::rotate $v $angle 0 1 0]
    
    # Swing dynamics
    set arm_swing [expr {30.0 * sin($phase)}]
    set leg_swing [expr {25.0 * cos($phase)}]
    set head_bob  [expr {0.1 * sin($phase * 2.0)}]
    
    # GROUND
    set m_ground [gcl::math::identity]
    set m_ground [gcl::math::translate $m_ground 0.0 -3.4 0.0]
    set m_ground [gcl::math::scale $m_ground 20.0 0.1 20.0]
    set mvp [gcl::math::multiply $p [gcl::math::multiply $v $m_ground]]
    gcl::glUniformMatrix4fv [gcl::glGetUniformLocation $program "mvp"] 1 0 $mvp
    gcl::glUniform3f [gcl::glGetUniformLocation $program "color"] 0.15 0.2 0.15
    gcl::glDrawArrays $::GL_TRIANGLES 0 36
    
    # TORSO
    set m_torso [gcl::math::identity]
    set m_torso [gcl::math::translate $m_torso 0.0 $head_bob 0.0]
    set m_draw [gcl::math::scale $m_torso 1.5 2.5 0.8]
    set mvp [gcl::math::multiply $p [gcl::math::multiply $v $m_draw]]
    gcl::glUniformMatrix4fv [gcl::glGetUniformLocation $program "mvp"] 1 0 $mvp
    gcl::glUniform3f [gcl::glGetUniformLocation $program "color"] 0.2 0.4 0.8
    gcl::glDrawArrays $::GL_TRIANGLES 0 36
    
    # HEAD
    set m_head [gcl::math::translate $m_torso 0.0 1.8 0.0]
    set m_draw [gcl::math::scale $m_head 0.8 0.8 0.8]
    set mvp [gcl::math::multiply $p [gcl::math::multiply $v $m_draw]]
    gcl::glUniformMatrix4fv [gcl::glGetUniformLocation $program "mvp"] 1 0 $mvp
    gcl::glUniform3f [gcl::glGetUniformLocation $program "color"] 0.9 0.7 0.6
    gcl::glDrawArrays $::GL_TRIANGLES 0 36
    
    # Position arms left/right
    
    # LEFT ARM
    set m [gcl::math::translate $m_torso -1.0 1.0 0.0]
    draw_limb $p $v $m {0.3 0.5 0.9} 0.0 {0.4 1.8 0.4} $arm_swing
    
    # RIGHT ARM
    set m [gcl::math::translate $m_torso 1.0 1.0 0.0]
    draw_limb $p $v $m {0.3 0.5 0.9} 0.0 {0.4 1.8 0.4} [expr {-$arm_swing}]
    
    # LEFT LEG
    set m [gcl::math::translate $m_torso -0.4 -1.2 0.0]
    draw_limb $p $v $m {0.1 0.2 0.4} 0.0 {0.5 2.2 0.5} [expr {-$leg_swing}]
    
    # RIGHT LEG
    set m [gcl::math::translate $m_torso 0.4 -1.2 0.0]
    draw_limb $p $v $m {0.1 0.2 0.4} 0.0 {0.5 2.2 0.5} $leg_swing
    
    return 1
}

proc on_realize {area} {
    set ptr [$area pointer]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    init_gl $ptr
}

proc cleanup_gl {} {
    global program vbo vao
    if {$program != 0} { gcl::glDeleteProgram $program; set program 0 }
    if {$vbo != 0} { set p [gcl::malloc 4]; gcl::poke $p 0 int $vbo; gcl::glDeleteBuffers 1 $p; gcl::free $p; set vbo 0 }
    if {$vao != 0} { set p [gcl::malloc 4]; gcl::poke $p 0 int $vao; gcl::glDeleteVertexArrays 1 $p; gcl::free $p; set vao 0 }
}

# --- UI ---
set win [gcl::window -width 800 -height 600 -useHeaderBar 0]
set hb [gcl::headerBar -title "OpenGL Walking Man"]
$win configure -titlebar $hb

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
$win configure -child $gla

$win configure -onDestroy { cleanup_gl; exit }
$win show

$gla tick {
    global angle phase speed gla
    if {$gla eq ""} return
    set angle [expr {$angle + 0.5}]
    set phase [expr {$phase + 0.1 * $speed}]
    $gla queue_render
}

# Controls
set win2 [gcl::window -title CONTROLS]
set box [gcl::box -orientation vertical -spacing 10 -style "padding: 20px; background: #1e293b;"]
$win2 configure -child $box

$box add [gcl::label -text "WALKING SPEED" -style "color: #94a3b8; font-weight: bold;"]
$box add [gcl::scale -orientation horizontal -from 0.0 -to 10.0 -value $speed -variable speed]

$box add [gcl::label -text "VIEW DISTANCE" -style "color: #94a3b8; font-weight: bold; margin-top: 20px;"]
$box add [gcl::scale -orientation horizontal -from -30.0 -to -5.0 -value $zoom -variable zoom]

$win2 show

gcl::mainLoop
