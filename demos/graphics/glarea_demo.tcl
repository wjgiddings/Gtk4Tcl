#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

# --- Demo: GLArea Modern OpenGL Hello Triangle ---

set vertexShaderSource {
    layout (location = 0) in vec3 aPos;
    layout (location = 1) in vec3 aColor;
    out vec3 ourColor;
    void main() {
        gl_Position = vec4(aPos, 1.0);
        ourColor = aColor;
    }
}

set fragmentShaderSource {
    out vec4 FragColor;
    in vec3 ourColor;
    void main() {
        FragColor = vec4(ourColor, 1.0);
    }
}

set vertices {
     0.5 -0.5 0.0   1.0 0.0 0.0
    -0.5 -0.5 0.0   0.0 1.0 0.0
     0.0  0.5 0.0   0.0 0.0 1.0
}

proc on_realize {area} {
    global vertexShaderSource fragmentShaderSource vertices
    puts "GLArea Realized. Pointer: [$area pointer]"
    
    # Ensure context is current
    $area make_current
    
    set ptr [gtk_ffi::call glGetString pointer uint 7938]
    set glver ""
    if {$ptr != 0} { set glver [gtk_ffi::call g_strdup string pointer $ptr] }
    if {[string match "*ES*" $glver]} {
        set prefix "#version 300 es\nprecision mediump float;\n"
    } else {
        set prefix "#version 330 core\n"
    }
    
    # Compile Shaders
    set vertexShader [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vertexShader "$prefix$vertexShaderSource"
    gcl::glCompileShader $vertexShader
    
    set fragmentShader [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fragmentShader "$prefix$fragmentShaderSource"
    gcl::glCompileShader $fragmentShader
    
    # Link Program
    set shaderProgram [gcl::glCreateProgram]
    gcl::glAttachShader $shaderProgram $vertexShader
    gcl::glAttachShader $shaderProgram $fragmentShader
    gcl::glLinkProgram $shaderProgram
    
    # Store shader program for render callback
    set ::shaderProgram $shaderProgram
    
    gcl::glDeleteShader $vertexShader
    gcl::glDeleteShader $fragmentShader
    
    # Setup Buffers
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers 1 $vboPtr
    
    set ::VAO [gcl::peek $vaoPtr 0 int]
    set ::VBO [gcl::peek $vboPtr 0 int]
    
    gcl::free $vaoPtr
    gcl::free $vboPtr
    
    gcl::glBindVertexArray $::VAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO
    
    # Fast memory upload via gcl::carray
    set dataPtr [gcl::carray::float $vertices]
    set dataSize [expr {[llength $vertices] * 4}]
    gcl::glBufferData $::GL_ARRAY_BUFFER $dataSize $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr
    
    # Position attribute
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT false 24 0
    gcl::glEnableVertexAttribArray 0
    
    # Color attribute
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT false 24 12
    gcl::glEnableVertexAttribArray 1
    
    gcl::glBindBuffer $::GL_ARRAY_BUFFER 0 
    gcl::glBindVertexArray 0 
}

proc on_render {area context} {
    # Ensure context is current
    $area make_current
    
    gcl::glClearColor 0.2 0.3 0.3 1.0
    gcl::glClear $::GL_COLOR_BUFFER_BIT
    
    gcl::glUseProgram $::shaderProgram
    gcl::glBindVertexArray $::VAO
    gcl::glDrawArrays $::GL_TRIANGLES 0 3
    
    return 1 ;# Handled
}

set win [gcl::window -title "Gtk4Tcl - Hello Triangle" -width 600 -height 400]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -widthRequest 400 -heightRequest 400]
rename $gla .gla
$win configure -child .gla
$win show

.gla queue_render

puts "OpenGL Hello Triangle demo running..."
gcl::mainLoop
