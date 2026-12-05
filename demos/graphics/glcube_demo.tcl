#!/usr/bin/tclsh
# glcube_demo.tcl - 3D OpenGL Cube Demonstration for Gtk4Tcl
# Refactored for stability, modularity, and resource management.

set project_root [file normalize [file join [file dirname [info script]] .. ..]]
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Application State ---
set angle 0.0
set speed 1.0
set zoom -5.0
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

# --- Shader Sources ---
set v_shader_src {
    #version 300 es
    precision mediump float;
    layout(location = 0) in vec3 position;
    layout(location = 1) in vec3 color;
    uniform mat4 mvp;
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

# --- Initialization Logic ---
proc init_gl {area_ptr} {
    global program vbo vao v_shader_src f_shader_src
    
    # Compile vertex shader
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $v_shader_src
    gcl::glCompileShader $vs
    
    # Compile fragment shader
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $f_shader_src
    gcl::glCompileShader $fs
    
    # Link program
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram $program
    
    # Create Vertex Array Object (VAO)
    set vao_ptr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vao_ptr
    set vao [gcl::peek $vao_ptr 0 int]
    gcl::free $vao_ptr
    gcl::glBindVertexArray $vao
    
    # Cube Vertex Data (Position + Color)
    set data_list {
        -1.0 -1.0  1.0   1.0 0.0 0.0   1.0 -1.0  1.0   1.0 0.0 0.0   1.0  1.0  1.0   1.0 0.0 0.0
        -1.0 -1.0  1.0   1.0 0.0 0.0   1.0  1.0  1.0   1.0 0.0 0.0  -1.0  1.0  1.0   1.0 0.0 0.0
        -1.0 -1.0 -1.0   0.0 1.0 0.0  -1.0  1.0 -1.0   0.0 1.0 0.0   1.0  1.0 -1.0   0.0 1.0 0.0
        -1.0 -1.0 -1.0   0.0 1.0 0.0   1.0  1.0 -1.0   0.0 1.0 0.0   1.0 -1.0 -1.0   0.0 1.0 0.0
        -1.0  1.0 -1.0   0.0 0.0 1.0  -1.0  1.0  1.0   0.0 0.0 1.0   1.0  1.0  1.0   0.0 0.0 1.0
        -1.0  1.0 -1.0   0.0 0.0 1.0   1.0  1.0  1.0   0.0 0.0 1.0   1.0  1.0 -1.0   0.0 0.0 1.0
        -1.0 -1.0 -1.0   1.0 1.0 0.0   1.0 -1.0 -1.0   1.0 1.0 0.0   1.0 -1.0  1.0   1.0 1.0 0.0
        -1.0 -1.0 -1.0   1.0 1.0 0.0   1.0 -1.0  1.0   1.0 1.0 0.0  -1.0 -1.0  1.0   1.0 1.0 0.0
         1.0 -1.0 -1.0   1.0 0.0 1.0   1.0  1.0 -1.0   1.0 0.0 1.0   1.0  1.0  1.0   1.0 0.0 1.0
         1.0 -1.0 -1.0   1.0 0.0 1.0   1.0  1.0  1.0   1.0 0.0 1.0   1.0 -1.0  1.0   1.0 0.0 1.0
        -1.0 -1.0 -1.0   0.0 1.0 1.0  -1.0 -1.0  1.0   0.0 1.0 1.0  -1.0  1.0  1.0   0.0 1.0 1.0
        -1.0 -1.0 -1.0   0.0 1.0 1.0  -1.0  1.0  1.0   0.0 1.0 1.0  -1.0  1.0 -1.0   0.0 1.0 1.0
    }
    
    set data [gcl::floatArray $data_list]
    
    # Create Vertex Buffer Object (VBO)
    set vbo_ptr [gcl::malloc 4]
    gcl::glGenBuffers 1 $vbo_ptr
    set vbo [gcl::peek $vbo_ptr 0 int]
    gcl::free $vbo_ptr
    
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $data_list] * 4}] $data $::GL_STATIC_DRAW
    gcl::free $data
    
    gcl::glEnable $::GL_DEPTH_TEST
    gcl::glEnable $::GL_CULL_FACE
}

# --- Signal Handlers ---
proc on_realize {area} {
    set ptr [$area pointer]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    init_gl $ptr
}

proc on_render {area context} {
    global program vbo vao angle zoom
    set ptr [$area pointer]
    
    set w [gtk_ffi::call gtk_widget_get_allocated_width int pointer $ptr]
    set h [gtk_ffi::call gtk_widget_get_allocated_height int pointer $ptr]
    if {$h == 0} { set h 1 }
    
    # Update GL viewport to match widget dimensions
    gcl::glViewport 0 0 $w $h
    
    # Clear screen with a sleek deep-blue background
    gcl::glClearColor 0.05 0.08 0.15 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    if {$program == 0} { return 1 }
    
    gcl::glUseProgram $program
    gcl::glBindVertexArray $vao
    
    # Calculate Matrices
    set aspect [expr {double($w)/$h}]
    set p [gcl::math::perspective 45.0 $aspect 1.0 100.0]
    set v [gcl::math::identity]
    set v [gcl::math::translate $v 0.0 0.0 $zoom]
    set v [gcl::math::rotate $v 20.0 1 0 0]
    set v [gcl::math::rotate $v $angle 0 1 0]
    set mvp [gcl::math::multiply $p $v]
    
    # Upload MVP matrix
    set loc_mvp [gcl::glGetUniformLocation $program "mvp"]
    gcl::glUniformMatrix4fv $loc_mvp 1 0 $mvp
    
    # Define attribute layout
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glEnableVertexAttribArray 0 ;# Position
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 [expr {6 * 4}] 0
    gcl::glEnableVertexAttribArray 1 ;# Color
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 [expr {6 * 4}] [expr {3 * 4}]
    
    # Draw the cube
    gcl::glDrawArrays $::GL_TRIANGLES 0 36
    return 1
}

proc cleanup_gl_resources {} {
    global program vbo vao
    if {$program != 0} {
        gcl::glDeleteProgram $program
        set program 0
    }
    if {$vbo != 0} {
        set ptr [gcl::malloc 4]
        gcl::poke $ptr 0 int $vbo
        gcl::glDeleteBuffers 1 $ptr
        gcl::free $ptr
        set vbo 0
    }
    if {$vao != 0} {
        set ptr [gcl::malloc 4]
        gcl::poke $ptr 0 int $vao
        gcl::glDeleteVertexArrays 1 $ptr
        gcl::free $ptr
        set vao 0
    }
}

# --- UI Construction ---
proc create_main_window {} {
    global gla
    set win [gcl::window -width 800 -height 600 -useHeaderBar 0]
    set hb [gcl::headerBar -title "Gtk4Tcl 3D Cube Engine"]
    $win configure -titlebar $hb
    
    set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
    
    set overlay [gcl::overlay]
    $overlay configure -child $gla
    $win configure -child $overlay
    
    # Register cleanup
    $win configure -onDestroy { cleanup_gl_resources; exit }
    $win show
    
    # Setup frame timer
    $gla tick {
        global angle speed gla
        if {$gla eq ""} return
        set angle [expr {$angle + $speed}]
        $gla queue_render
    }
    return $win
}

proc create_controls {} {
    global speed zoom angle
    set win2 [gcl::window -title "Cube Controls"]
    set controls [gcl::box -orientation vertical -spacing 10 -style "padding: 24px; background: #0f172a; min-width: 220px; border-radius: 12px;"]
    $win2 configure -child $controls
    
    $controls add [gcl::label -text "ROTATION DYNAMICS" -style "color: #38bdf8; font-weight: bold; margin-bottom: 8px;"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 10.0 -value $speed -variable speed -roundDigits 1]
    
    $controls add [gcl::label -text "PERSPECTIVE DEPTH" -style "color: #38bdf8; font-weight: bold; margin-top: 24px; margin-bottom: 8px;"]
    $controls add [gcl::scale -orientation horizontal -from -30.0 -to -2.0 -value $zoom -variable zoom -roundDigits 1]
    
    $controls add [gcl::button -text "RESET SIMULATION" -onClicked { set speed 1.0; set zoom -5.0; set angle 0.0 } -style "margin-top: 32px; background: #334155; color: white; padding: 8px; font-weight: bold;"]
    
    $win2 show
    return $win2
}

# --- Entry Point ---
create_main_window
create_controls

gcl::mainLoop
