#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

# Source the math library
source [file join [file dirname [info script]] graphene3d.tcl]

# --- Modernized NeHe Lesson 03 ---

set vertexShaderSource {
    layout (location = 0) in vec3 aPos;
    layout (location = 1) in vec3 aColor;
    uniform mat4 projection;
    uniform mat4 modelview;
    out vec3 ourColor;
    
    void main() {
        gl_Position = projection * modelview * vec4(aPos, 1.0);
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

# Triangle vertices (x, y, z, r, g, b)
set triangle_verts {
     0.0  1.0  0.0   1.0 0.0 0.0
    -1.0 -1.0  0.0   0.0 1.0 0.0
     1.0 -1.0  0.0   0.0 0.0 1.0
}

# Quad vertices (x, y, z, r, g, b)
set quad_verts {
    -1.0  1.0  0.0   0.5 0.5 1.0
     1.0  1.0  0.0   0.5 0.5 1.0
     1.0 -1.0  0.0   0.5 0.5 1.0
    -1.0 -1.0  0.0   0.5 0.5 1.0
}

proc on_realize {area} {
    global vertexShaderSource fragmentShaderSource triangle_verts quad_verts
    $area make_current
    
    set ptr [gtk_ffi::call glGetString pointer uint 7938]
    set glver ""
    if {$ptr != 0} { set glver [gtk_ffi::call g_strdup string pointer $ptr] }
    if {[string match "*ES*" $glver]} {
        set prefix "#version 300 es\nprecision mediump float;\n"
    } else {
        set prefix "#version 330 core\n"
    }
    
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
    
    # Setup Triangle VAO
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers 1 $vboPtr
    set ::TriVAO [gcl::peek $vaoPtr 0 int]
    set ::TriVBO [gcl::peek $vboPtr 0 int]
    gcl::glBindVertexArray $::TriVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::TriVBO
    set dataPtr [gcl::carray::float $triangle_verts]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $triangle_verts] * 4}] $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr
    
    # Position: size=3, stride=24, offset=0
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT false 24 0
    gcl::glEnableVertexAttribArray 0
    # Color: size=3, stride=24, offset=12
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT false 24 12
    gcl::glEnableVertexAttribArray 1

    # Setup Quad VAO
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers 1 $vboPtr
    set ::QuadVAO [gcl::peek $vaoPtr 0 int]
    set ::QuadVBO [gcl::peek $vboPtr 0 int]
    gcl::glBindVertexArray $::QuadVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::QuadVBO
    set dataPtr [gcl::carray::float $quad_verts]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $quad_verts] * 4}] $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr
    
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT false 24 0
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT false 24 12
    gcl::glEnableVertexAttribArray 1
    
    gcl::free $vaoPtr
    gcl::free $vboPtr
}

proc on_render {area context} {
    $area make_current
    gcl::glClearColor 0.0 0.0 0.0 0.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    gcl::glUseProgram $::shaderProgram
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::shaderProgram string "projection"]
    set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::shaderProgram string "modelview"]
    
    set projPtr [graphene3d::to_float $::projection_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr

    set mvTri [graphene3d::translate -1.5 0.0 -6.0]
    set mvTriPtr [graphene3d::to_float $mvTri]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvTriPtr
    gcl::free $mvTriPtr
    
    gcl::glBindVertexArray $::TriVAO
    gcl::glDrawArrays $::GL_TRIANGLES 0 3
    
    graphene3d::free_matrix $mvTri
    
    set mvQuad [graphene3d::translate 1.5 0.0 -6.0]
    set mvQuadPtr [graphene3d::to_float $mvQuad]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvQuadPtr
    gcl::free $mvQuadPtr

    gcl::glBindVertexArray $::QuadVAO
    gcl::glDrawArrays $::GL_TRIANGLE_FAN 0 4
    
    graphene3d::free_matrix $mvQuad
    
    return 1
}

proc on_resize {area width height} {
    if {$height == 0} { set height 1 }
    set aspect [expr {double($width)/double($height)}]
    if {[info exists ::projection_matrix]} {
        graphene3d::free_matrix $::projection_matrix
    }
    set ::projection_matrix [graphene3d::perspective 45.0 $aspect 0.1 100.0]
}

set win [gcl::window -title "NeHe Lesson 03: Colors" -width 640 -height 480]
set box [gcl::box -orientation 1]
set ::projection_matrix [graphene3d::perspective 45.0 1.33 0.1 100.0]

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -onResize "on_resize %W %1 %2" -vexpand 1 -hexpand 1 -hasDepthBuffer 1]
rename $gla .gla
$box add .gla

$win configure -child $box
$win show
gcl::mainLoop
