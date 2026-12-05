#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

set vertexShaderSource {
#version 300 es
layout( location = 0 ) in vec4 vPosition;
void main() {
    gl_Position = vPosition;
}
}

set fragmentShaderSource {
#version 300 es
precision mediump float;
out vec4 fColor;
void main() {
    fColor = vec4(0.5, 0.4, 0.8, 1.0);
}
}

set vertices {
    -0.90 -0.90
     0.85 -0.90
    -0.90  0.85
     0.90 -0.85
     0.90  0.90
    -0.85  0.90
}

proc check_shader {shader type} {
    set status [gcl::malloc 4]
    gcl::glGetShaderiv $shader $::GL_COMPILE_STATUS $status
    if {[gcl::peek $status 0 int] == 0} {
        puts "Shader Compile Error ($type)"
        set lenPtr [gcl::malloc 4]
        gcl::glGetShaderiv $shader 0x8B84 $lenPtr ;# GL_INFO_LOG_LENGTH
        set len [gcl::peek $lenPtr 0 int]
        gcl::free $lenPtr
        if {$len > 0} {
            set logPtr [gcl::malloc $len]
            gtk_ffi::call glGetShaderInfoLog void uint $shader int $len pointer 0 pointer $logPtr
            set logStr [gtk_ffi::call g_strdup string pointer $logPtr]
            puts "Log: $logStr"
            gcl::free $logPtr
        }
    }
    gcl::free $status
}

proc on_realize {area} {
    global vertexShaderSource fragmentShaderSource vertices
    $area make_current
    
    # Compile Shaders
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $vertexShaderSource
    gcl::glCompileShader $vs
    check_shader $vs "Vertex"
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $fragmentShaderSource
    gcl::glCompileShader $fs
    check_shader $fs "Fragment"
    
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram $program
    
    set ::shaderProgram $program
    
    gcl::glDeleteShader $vs
    gcl::glDeleteShader $fs
    
    # Generate VAO and VBO
    set ptr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $ptr
    set ::VAO [gcl::peek $ptr 0 int]
    
    gcl::glGenBuffers 1 $ptr
    set ::VBO [gcl::peek $ptr 0 int]
    gcl::free $ptr
    
    gcl::glBindVertexArray $::VAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO
    
    set dataPtr [gcl::carray::float $vertices]
    set dataSize [expr {[llength $vertices] * 4}]
    gcl::glBufferData $::GL_ARRAY_BUFFER $dataSize $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr
    
    gcl::glVertexAttribPointer 0 2 $::GL_FLOAT false 0 0
    gcl::glEnableVertexAttribArray 0
    
    gcl::glBindBuffer $::GL_ARRAY_BUFFER 0
    gcl::glBindVertexArray 0
}

proc on_render {area context} {
    $area make_current
    
    if {![info exists ::primitiveMode]} {
        set ::primitiveMode 0x0004 ;# GL_TRIANGLES
    }
    
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear $::GL_COLOR_BUFFER_BIT
    
    gcl::glUseProgram $::shaderProgram
    gcl::glBindVertexArray $::VAO
    
    if {$::primitiveMode == 0x0004} {
        # GL_TRIANGLES draws all 6 vertices as two distinct triangles
        gcl::glDrawArrays $::primitiveMode 0 6
    } else {
        # GL_LINE_LOOP must be called per-triangle to avoid connecting them
        gcl::glDrawArrays $::primitiveMode 0 3
        gcl::glDrawArrays $::primitiveMode 3 3
    }
    
    return 1
}

set win [gcl::window -title "Red Book - 01 KeyPress" -width 800 -height 600]
set box [gcl::box -orientation vertical]

set infoBar [gcl::label -text "<b>Info:</b> Press 'M' to toggle primitive mode (Triangles / Lines)" \
    -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W"]
rename $gla .gla

$box add $infoBar
$box add .gla -expand 1 -fill 1

$win add $box
$win show

# Key handler
proc _key_handler {controller keyval keycode state} {
    # 109 is lowercase 'm', 77 is uppercase 'M'
    if {$keyval == 109 || $keyval == 77} {
        if {$::primitiveMode == 0x0004} { ;# GL_TRIANGLES
            set ::primitiveMode 0x0002 ;# GL_LINE_LOOP
        } else {
            set ::primitiveMode 0x0004 ;# GL_TRIANGLES
        }
        .gla queue_render
    }
}

set _win_ptr [$win pointer]
set _key_ctrl [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_event_controller_set_propagation_phase void pointer $_key_ctrl int 1
gtk_ffi::call gtk_widget_add_controller void pointer $_win_ptr pointer $_key_ctrl
gtk_ffi::signal_connect $_key_ctrl "key-pressed" {pointer uint uint uint} [list _key_handler]

.gla queue_render
gcl::mainLoop
