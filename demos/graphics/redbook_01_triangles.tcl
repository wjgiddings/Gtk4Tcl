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
    
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear $::GL_COLOR_BUFFER_BIT
    
    gcl::glUseProgram $::shaderProgram
    gcl::glBindVertexArray $::VAO
    gcl::glDrawArrays $::GL_TRIANGLES 0 6
    
    return 1
}

set win [gcl::window -title "Red Book - 01 Triangles" -width 800 -height 600]
set box [gcl::box -orientation vertical]

set infoBar [gcl::label -text "<b>Info:</b> 01-Triangles - Basic OpenGL Rendering (No User Input)" \
    -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W"]
rename $gla .gla

$box add $infoBar
$box add .gla -expand 1 -fill 1

$win add $box
$win show

.gla queue_render
gcl::mainLoop
