#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

# Source the math library we just created
source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# --- Modernized NeHe Lesson 06 ---

set ::xrot 0.0
set ::yrot 0.0
set ::zrot 0.0

proc on_realize {area} {
    puts "GLArea Realized. Initializing Modern OpenGL state..."
    $area make_current
    
    # Enable Depth Testing
    gcl::glEnable $::GL_DEPTH_TEST
    
    # Load Texture
    set texFile [file normalize [file join /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos/tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson06/Data/NeHe.bmp]]
    set ::texture [texture3d::load_texture $texFile "linear" 1]

    # Vertex Shader (accepts position and texcoord)
    set vertexShaderSource {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec2 aTexCoord;
        uniform mat4 projection;
        uniform mat4 modelview;
        out vec2 TexCoord;
        void main()
        {
           gl_Position = projection * modelview * vec4(aPos, 1.0);
           TexCoord = vec2(1.0 - aTexCoord.x, aTexCoord.y);
        }
    }

    # Fragment Shader (samples texture)
    set fragmentShaderSource {
        in vec2 TexCoord;
        out vec4 FragColor;
        uniform sampler2D ourTexture;
        void main()
        {
           FragColor = texture(ourTexture, TexCoord);
        }
    }

    set ptr [gtk_ffi::call glGetString pointer uint 0x1F02]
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
    
    set successPtr [gcl::malloc 4]
    set logPtr [gcl::malloc 1024]
    
    gtk_ffi::call glGetShaderiv void uint $vertexShader uint 0x8B81 pointer $successPtr
    set success [gcl::peek $successPtr 0 int]
    if {$success == 0} {
        gcl::glGetShaderInfoLog $vertexShader 1024 0 $logPtr
        puts "Vertex Shader compile failed! Log: [gtk_ffi::call g_strdup string pointer $logPtr]"
    }

    set fragmentShader [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fragmentShader "$prefix$fragmentShaderSource"
    gcl::glCompileShader $fragmentShader

    gtk_ffi::call glGetShaderiv void uint $fragmentShader uint 0x8B81 pointer $successPtr
    set success [gcl::peek $successPtr 0 int]
    if {$success == 0} {
        gcl::glGetShaderInfoLog $fragmentShader 1024 0 $logPtr
        puts "Fragment Shader compile failed! Log: [gtk_ffi::call g_strdup string pointer $logPtr]"
    }

    set ::shaderProgram [gcl::glCreateProgram]
    gcl::glAttachShader $::shaderProgram $vertexShader
    gcl::glAttachShader $::shaderProgram $fragmentShader
    gcl::glLinkProgram $::shaderProgram
    
    gtk_ffi::call glGetProgramiv void uint $::shaderProgram uint 0x8B82 pointer $successPtr
    set success [gcl::peek $successPtr 0 int]
    if {$success == 0} {
        gcl::glGetProgramInfoLog $::shaderProgram 1024 0 $logPtr
        puts "Program link failed! Log: [gtk_ffi::call g_strdup string pointer $logPtr]"
    }
    gcl::free $successPtr
    gcl::free $logPtr

    gcl::glDeleteShader $vertexShader
    gcl::glDeleteShader $fragmentShader

    # Cube Data (Position XYZ + TexCoord UV)
    set cube_verts {
        -1.0 -1.0  1.0   0.0 0.0
         1.0 -1.0  1.0   1.0 0.0
         1.0  1.0  1.0   1.0 1.0
        -1.0 -1.0  1.0   0.0 0.0
         1.0  1.0  1.0   1.0 1.0
        -1.0  1.0  1.0   0.0 1.0
        
        -1.0 -1.0 -1.0   1.0 0.0
        -1.0  1.0 -1.0   1.0 1.0
         1.0  1.0 -1.0   0.0 1.0
        -1.0 -1.0 -1.0   1.0 0.0
         1.0  1.0 -1.0   0.0 1.0
         1.0 -1.0 -1.0   0.0 0.0
        
        -1.0  1.0 -1.0   0.0 1.0
        -1.0  1.0  1.0   0.0 0.0
         1.0  1.0  1.0   1.0 0.0
        -1.0  1.0 -1.0   0.0 1.0
         1.0  1.0  1.0   1.0 0.0
         1.0  1.0 -1.0   1.0 1.0
        
        -1.0 -1.0 -1.0   1.0 1.0
         1.0 -1.0 -1.0   0.0 1.0
         1.0 -1.0  1.0   0.0 0.0
        -1.0 -1.0 -1.0   1.0 1.0
         1.0 -1.0  1.0   0.0 0.0
        -1.0 -1.0  1.0   1.0 0.0
        
         1.0 -1.0 -1.0   1.0 0.0
         1.0  1.0 -1.0   1.0 1.0
         1.0  1.0  1.0   0.0 1.0
         1.0 -1.0 -1.0   1.0 0.0
         1.0  1.0  1.0   0.0 1.0
         1.0 -1.0  1.0   0.0 0.0
        
        -1.0 -1.0 -1.0   0.0 0.0
        -1.0 -1.0  1.0   1.0 0.0
        -1.0  1.0  1.0   1.0 1.0
        -1.0 -1.0 -1.0   0.0 0.0
        -1.0  1.0  1.0   1.0 1.0
        -1.0  1.0 -1.0   0.0 1.0
    }

    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers 1 $vboPtr
    set ::CubeVAO [gcl::peek $vaoPtr 0 int]
    set ::CubeVBO [gcl::peek $vboPtr 0 int]
    
    gcl::glBindVertexArray $::CubeVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::CubeVBO
    set dataPtr [gcl::carray::float $cube_verts]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $cube_verts] * 4}] $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr
    
    # Position attribute (location = 0)
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 20 0
    gcl::glEnableVertexAttribArray 0
    
    # TexCoord attribute (location = 1)
    gcl::glVertexAttribPointer 1 2 $::GL_FLOAT 0 20 12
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

    gcl::glBindTexture $texture3d::GL_TEXTURE_2D $::texture
    gcl::glBindVertexArray $::CubeVAO

    # Draw Cube
    set tMat [graphene3d::translate 0.0 0.0 -5.0]
    set rxMat [graphene3d::rotate $::xrot 1.0 0.0 0.0]
    set ryMat [graphene3d::rotate $::yrot 0.0 1.0 0.0]
    set rzMat [graphene3d::rotate $::zrot 0.0 0.0 1.0]
    
    set rMat1 [graphene3d::multiply $rxMat $ryMat]
    set rMat [graphene3d::multiply $rMat1 $rzMat]
    
    # Rotation first, then translate: graphene_matrix_multiply(a,b) = b*a in math terms
    # so multiply(R, T) gives T*R*v = translate(rotate(v)) = spin in place
    set mvCube [graphene3d::multiply $rMat $tMat]
    set mvCubePtr [graphene3d::to_float $mvCube]
    
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvCubePtr
    
    gcl::glDrawArrays $::GL_TRIANGLES 0 36

    # Free matrices
    gcl::free $mvCubePtr
    graphene3d::free_matrix $mvCube
    graphene3d::free_matrix $rMat
    graphene3d::free_matrix $rMat1
    graphene3d::free_matrix $rzMat
    graphene3d::free_matrix $ryMat
    graphene3d::free_matrix $rxMat
    graphene3d::free_matrix $tMat
    
    set ::xrot [expr {$::xrot + 0.3}]
    set ::yrot [expr {$::yrot + 0.2}]
    set ::zrot [expr {$::zrot + 0.4}]
    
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

# --- GUI Setup ---
set win [gcl::window -title "NeHe Lesson 06: Texture Mapping" -width 640 -height 480]
set box [gcl::box -orientation 1]
set ::projection_matrix [graphene3d::perspective 45.0 1.33 0.1 100.0]

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -onResize "on_resize %W %1 %2" -vexpand 1 -hexpand 1 -hasDepthBuffer 1]
rename $gla .gla
$box add .gla

$win configure -child $box
$win show

# Basic animation loop
proc animate {} {
    if {[info commands .gla] ne ""} {
        .gla queue_render
        after 16 animate
    }
}
after 16 animate

gcl::mainLoop
