#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

# --- Modernized Red Book "hello" demo ---

set vertexShaderSource {
    layout (location = 0) in vec3 aPos;
    uniform mat4 projection;
    
    void main() {
        gl_Position = projection * vec4(aPos, 1.0);
    }
}

set fragmentShaderSource {
    out vec4 FragColor;
    void main() {
        // Draw white polygon
        FragColor = vec4(1.0, 1.0, 1.0, 1.0);
    }
}

# The corners of the square (0.25, 0.25) to (0.75, 0.75)
set vertices {
    0.25 0.25 0.0
    0.75 0.25 0.0
    0.75 0.75 0.0
    0.25 0.75 0.0
}

# Equivalent to glOrtho(0.0, 1.0, 0.0, 1.0, -1.0, 1.0)
set ortho_matrix {
    2.0  0.0  0.0  0.0
    0.0  2.0  0.0  0.0
    0.0  0.0 -1.0  0.0
   -1.0 -1.0  0.0  1.0
}

proc on_realize {area} {
    global vertexShaderSource fragmentShaderSource vertices ortho_matrix
    puts "GLArea Realized. Initializing Modern OpenGL state..."
    
    $area make_current
    
    # Prefix shaders for Core/ES profile
    set ptr [gtk_ffi::call glGetString pointer uint 7938]
    set glver ""
    if {$ptr != 0} { set glver [gtk_ffi::call g_strdup string pointer $ptr] }
    if {[string match "*ES*" $glver]} {
        set prefix "#version 300 es\nprecision mediump float;\n"
    } else {
        set prefix "#version 330 core\n"
    }
    
    # 1. Compile Shaders
    set vertexShader [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vertexShader "$prefix$vertexShaderSource"
    gcl::glCompileShader $vertexShader
    
    set fragmentShader [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fragmentShader "$prefix$fragmentShaderSource"
    gcl::glCompileShader $fragmentShader
    
    set shaderProgram [gcl::glCreateProgram]
    gcl::glAttachShader $shaderProgram $vertexShader
    gcl::glAttachShader $shaderProgram $fragmentShader
    gcl::glLinkProgram $shaderProgram
    set ::shaderProgram $shaderProgram
    
    gcl::glDeleteShader $vertexShader
    gcl::glDeleteShader $fragmentShader
    
    # 2. Setup VAO and VBO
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
    
    # Upload vertex data
    set dataPtr [gcl::carray::float $vertices]
    set dataSize [expr {[llength $vertices] * 4}]
    gcl::glBufferData $::GL_ARRAY_BUFFER $dataSize $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr
    
    # Position attribute
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT false 12 0
    gcl::glEnableVertexAttribArray 0
    
    gcl::glBindBuffer $::GL_ARRAY_BUFFER 0 
    gcl::glBindVertexArray 0 
}

proc on_render {area context} {
    global ortho_matrix
    $area make_current
    
    # glClearColor 0.0 0.0 0.0 0.0
    gcl::glClearColor 0.0 0.0 0.0 0.0
    gcl::glClear $::GL_COLOR_BUFFER_BIT
    
    gcl::glUseProgram $::shaderProgram
    
    # Upload Orthographic Matrix to Shader
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::shaderProgram string "projection"]
    set matPtr [gcl::carray::float $ortho_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $matPtr
    gcl::carray::free $matPtr

    gcl::glBindVertexArray $::VAO
    
    # Draw as a Triangle Fan (equivalent to GL_POLYGON for a square)
    gcl::glDrawArrays $::GL_TRIANGLE_FAN 0 4
    
    return 1
}

proc on_resize {area width height} {
    puts "GLArea Resized: $width x $height"
    # GtkGLArea handles glViewport automatically, no need to call it.
}

# --- GUI Setup ---
set win [gcl::window -title "Gtk4Tcl - Red Book: hello" -width 400 -height 400]
set box [gcl::box -orientation 1] ;# vertical box

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -onResize "on_resize %W %0 %1" -vexpand 1 -hexpand 1]
rename $gla .gla

set lbl [gcl::label -label "Modernized hello.tcl"]
rename $lbl .lbl

$box add .gla
$box add .lbl

$win configure -child $box
$win show

puts "Modernized OpenGL 'hello' demo running..."
gcl::mainLoop
