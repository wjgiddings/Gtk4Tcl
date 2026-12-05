#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

# Source the math library
source [file join [file dirname [info script]] graphene3d.tcl]

# --- Modernized NeHe Lesson 05 ---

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

# Pyramid vertices (4 triangles: Front, Right, Back, Left)
set pyramid_verts {
     0.0  1.0  0.0    1.0 0.0 0.0
    -1.0 -1.0  1.0    0.0 1.0 0.0
     1.0 -1.0  1.0    0.0 0.0 1.0
     0.0  1.0  0.0    1.0 0.0 0.0
     1.0 -1.0  1.0    0.0 0.0 1.0
     1.0 -1.0 -1.0    0.0 1.0 0.0
     0.0  1.0  0.0    1.0 0.0 0.0
     1.0 -1.0 -1.0    0.0 1.0 0.0
    -1.0 -1.0 -1.0    0.0 0.0 1.0
     0.0  1.0  0.0    1.0 0.0 0.0
    -1.0 -1.0 -1.0    0.0 0.0 1.0
    -1.0 -1.0  1.0    0.0 1.0 0.0
}

# Cube vertices (6 quads * 2 triangles each = 36 vertices total)
set cube_verts {
     1.0  1.0 -1.0    0.0 1.0 0.0
    -1.0  1.0 -1.0    0.0 1.0 0.0
    -1.0  1.0  1.0    0.0 1.0 0.0
    -1.0  1.0  1.0    0.0 1.0 0.0
     1.0  1.0  1.0    0.0 1.0 0.0
     1.0  1.0 -1.0    0.0 1.0 0.0
     1.0 -1.0  1.0    1.0 0.5 0.0
    -1.0 -1.0  1.0    1.0 0.5 0.0
    -1.0 -1.0 -1.0    1.0 0.5 0.0
    -1.0 -1.0 -1.0    1.0 0.5 0.0
     1.0 -1.0 -1.0    1.0 0.5 0.0
     1.0 -1.0  1.0    1.0 0.5 0.0
     1.0  1.0  1.0    1.0 0.0 0.0
    -1.0  1.0  1.0    1.0 0.0 0.0
    -1.0 -1.0  1.0    1.0 0.0 0.0
    -1.0 -1.0  1.0    1.0 0.0 0.0
     1.0 -1.0  1.0    1.0 0.0 0.0
     1.0  1.0  1.0    1.0 0.0 0.0
     1.0 -1.0 -1.0    1.0 1.0 0.0
    -1.0 -1.0 -1.0    1.0 1.0 0.0
    -1.0  1.0 -1.0    1.0 1.0 0.0
    -1.0  1.0 -1.0    1.0 1.0 0.0
     1.0  1.0 -1.0    1.0 1.0 0.0
     1.0 -1.0 -1.0    1.0 1.0 0.0
    -1.0  1.0  1.0    0.0 0.0 1.0
    -1.0  1.0 -1.0    0.0 0.0 1.0
    -1.0 -1.0 -1.0    0.0 0.0 1.0
    -1.0 -1.0 -1.0    0.0 0.0 1.0
    -1.0 -1.0  1.0    0.0 0.0 1.0
    -1.0  1.0  1.0    0.0 0.0 1.0
     1.0  1.0 -1.0    1.0 0.0 1.0
     1.0  1.0  1.0    1.0 0.0 1.0
     1.0 -1.0  1.0    1.0 0.0 1.0
     1.0 -1.0  1.0    1.0 0.0 1.0
     1.0 -1.0 -1.0    1.0 0.0 1.0
     1.0  1.0 -1.0    1.0 0.0 1.0
}

set ::rtri 0.0
set ::rquad 0.0

proc on_realize {area} {
    global vertexShaderSource fragmentShaderSource pyramid_verts cube_verts
    $area make_current
    
    # Enable Depth Testing for 3D!
    gcl::glEnable $::GL_DEPTH_TEST
    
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
    
    # Setup Pyramid VAO
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers 1 $vboPtr
    set ::PyrVAO [gcl::peek $vaoPtr 0 int]
    set ::PyrVBO [gcl::peek $vboPtr 0 int]
    gcl::glBindVertexArray $::PyrVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::PyrVBO
    set dataPtr [gcl::carray::float $pyramid_verts]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $pyramid_verts] * 4}] $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr
    
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT false 24 0
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT false 24 12
    gcl::glEnableVertexAttribArray 1

    # Setup Cube VAO
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers 1 $vboPtr
    set ::CubeVAO [gcl::peek $vaoPtr 0 int]
    set ::CubeVBO [gcl::peek $vboPtr 0 int]
    gcl::glBindVertexArray $::CubeVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::CubeVBO
    set dataPtr [gcl::carray::float $cube_verts]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $cube_verts] * 4}] $dataPtr $::GL_STATIC_DRAW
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

    # Draw Pyramid (Rotate on Y axis)
    set tMat [graphene3d::translate -1.5 0.0 -6.0]
    set rMat [graphene3d::rotate $::rtri 0.0 1.0 0.0]
    set mvTri [graphene3d::multiply $rMat $tMat]
    set mvTriPtr [graphene3d::to_float $mvTri]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvTriPtr
    gcl::free $mvTriPtr
    
    gcl::glBindVertexArray $::PyrVAO
    gcl::glDrawArrays $::GL_TRIANGLES 0 12
    
    graphene3d::free_matrix $tMat
    graphene3d::free_matrix $rMat
    graphene3d::free_matrix $mvTri
    
    # Draw Cube (Rotate on X, Y, Z axes)
    set tMat [graphene3d::translate 1.5 0.0 -7.0]
    set rxMat [graphene3d::rotate $::rquad 1.0 0.0 0.0]
    set ryMat [graphene3d::rotate $::rquad 0.0 1.0 0.0]
    set rzMat [graphene3d::rotate $::rquad 0.0 0.0 1.0]
    
    set rMat1 [graphene3d::multiply $rxMat $ryMat]
    set rMat [graphene3d::multiply $rMat1 $rzMat]
    set mvQuad [graphene3d::multiply $rMat $tMat]
    
    set mvQuadPtr [graphene3d::to_float $mvQuad]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvQuadPtr
    gcl::free $mvQuadPtr

    gcl::glBindVertexArray $::CubeVAO
    gcl::glDrawArrays $::GL_TRIANGLES 0 36
    
    graphene3d::free_matrix $tMat
    graphene3d::free_matrix $rxMat
    graphene3d::free_matrix $ryMat
    graphene3d::free_matrix $rzMat
    graphene3d::free_matrix $rMat1
    graphene3d::free_matrix $rMat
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

proc animate {} {
    set ::rtri [expr {$::rtri + 0.2}]
    set ::rquad [expr {$::rquad - 0.15}]
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
    after 16 animate
}

set win [gcl::window -title "NeHe Lesson 05: 3D Shapes" -width 640 -height 480]
set box [gcl::box -orientation 1]
set ::projection_matrix [graphene3d::perspective 45.0 1.33 0.1 100.0]

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -onResize "on_resize %W %1 %2" -vexpand 1 -hexpand 1 -hasDepthBuffer 1]
rename $gla .gla
$box add .gla

$win configure -child $box
$win show

after 100 animate
gcl::mainLoop
