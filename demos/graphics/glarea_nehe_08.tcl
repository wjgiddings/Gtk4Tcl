#!/usr/bin/env tclsh
# NeHe Lesson 08: Blending
# Ported from Tcl3D to GTK4/Modern OpenGL

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# --- State ---
set ::xrot   0.0
set ::yrot   0.0
set ::xspeed 0.0
set ::yspeed 0.0
set ::z     -5.0
set ::filter  1       ;# 0=nearest 1=linear 2=mipmap
set ::light   0       ;# 0=off 1=on
set ::blend   0       ;# 0=off 1=on

# Light properties (ambient RGBA, diffuse RGBA, position XYZW)
set ::lightAmbient  {0.5 0.5 0.5 1.0}
set ::lightDiffuse  {1.0 1.0 1.0 1.0}
set ::lightPos      {0.0 0.0 2.0 1.0}

# Cube vertex data: X Y Z  NX NY NZ  U V  (8 floats per vertex, 36 vertices)
# Normals are per-face (all verts in a triangle share the face normal)
set ::cube_verts {
    -1.0 -1.0  1.0   0.0  0.0  1.0   0.0 0.0
     1.0 -1.0  1.0   0.0  0.0  1.0   1.0 0.0
     1.0  1.0  1.0   0.0  0.0  1.0   1.0 1.0
    -1.0 -1.0  1.0   0.0  0.0  1.0   0.0 0.0
     1.0  1.0  1.0   0.0  0.0  1.0   1.0 1.0
    -1.0  1.0  1.0   0.0  0.0  1.0   0.0 1.0

    -1.0 -1.0 -1.0   0.0  0.0 -1.0   1.0 0.0
    -1.0  1.0 -1.0   0.0  0.0 -1.0   1.0 1.0
     1.0  1.0 -1.0   0.0  0.0 -1.0   0.0 1.0
    -1.0 -1.0 -1.0   0.0  0.0 -1.0   1.0 0.0
     1.0  1.0 -1.0   0.0  0.0 -1.0   0.0 1.0
     1.0 -1.0 -1.0   0.0  0.0 -1.0   0.0 0.0

    -1.0  1.0 -1.0   0.0  1.0  0.0   0.0 1.0
    -1.0  1.0  1.0   0.0  1.0  0.0   0.0 0.0
     1.0  1.0  1.0   0.0  1.0  0.0   1.0 0.0
    -1.0  1.0 -1.0   0.0  1.0  0.0   0.0 1.0
     1.0  1.0  1.0   0.0  1.0  0.0   1.0 0.0
     1.0  1.0 -1.0   0.0  1.0  0.0   1.0 1.0

    -1.0 -1.0 -1.0   0.0 -1.0  0.0   1.0 1.0
     1.0 -1.0 -1.0   0.0 -1.0  0.0   0.0 1.0
     1.0 -1.0  1.0   0.0 -1.0  0.0   0.0 0.0
    -1.0 -1.0 -1.0   0.0 -1.0  0.0   1.0 1.0
     1.0 -1.0  1.0   0.0 -1.0  0.0   0.0 0.0
    -1.0 -1.0  1.0   0.0 -1.0  0.0   1.0 0.0

     1.0 -1.0 -1.0   1.0  0.0  0.0   1.0 0.0
     1.0  1.0 -1.0   1.0  0.0  0.0   1.0 1.0
     1.0  1.0  1.0   1.0  0.0  0.0   0.0 1.0
     1.0 -1.0 -1.0   1.0  0.0  0.0   1.0 0.0
     1.0  1.0  1.0   1.0  0.0  0.0   0.0 1.0
     1.0 -1.0  1.0   1.0  0.0  0.0   0.0 0.0

    -1.0 -1.0 -1.0  -1.0  0.0  0.0   0.0 0.0
    -1.0 -1.0  1.0  -1.0  0.0  0.0   1.0 0.0
    -1.0  1.0  1.0  -1.0  0.0  0.0   1.0 1.0
    -1.0 -1.0 -1.0  -1.0  0.0  0.0   0.0 0.0
    -1.0  1.0  1.0  -1.0  0.0  0.0   1.0 1.0
    -1.0  1.0 -1.0  -1.0  0.0  0.0   0.0 1.0
}

# ---------------------------------------------------------------------------
proc compile_shader {type src prefix} {
    set sh [gcl::glCreateShader $type]
    gcl::glShaderSource $sh "$prefix$src"
    gcl::glCompileShader $sh
    set okPtr [gcl::malloc 4]
    set logPtr [gcl::malloc 1024]
    gtk_ffi::call glGetShaderiv void uint $sh uint 0x8B81 pointer $okPtr
    if {[gcl::peek $okPtr 0 int] == 0} {
        gcl::glGetShaderInfoLog $sh 1024 0 $logPtr
        puts "Shader compile error: [gtk_ffi::call g_strdup string pointer $logPtr]"
    }
    gcl::free $okPtr
    gcl::free $logPtr
    return $sh
}

proc load_textures {file} {
    # Load raw RGBA data once via GdkPixbuf
    set pbuf [gtk_ffi::call gdk_pixbuf_new_from_file pointer string $file pointer 0]
    if {$pbuf == 0} { error "Could not load texture: $file" }

    set w  [gtk_ffi::call gdk_pixbuf_get_width  int pointer $pbuf]
    set h  [gtk_ffi::call gdk_pixbuf_get_height int pointer $pbuf]
    set ch [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $pbuf]
    set px [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $pbuf]

    set fmt [expr {$ch == 4 ? 0x1908 : 0x1907}] ;# GL_RGBA : GL_RGB

    # Allocate 3 texture IDs
    set idPtr [gcl::malloc 12]
    gtk_ffi::call glGenTextures void int 3 pointer $idPtr
    set ::tex(0) [gcl::peek $idPtr 0  int]
    set ::tex(1) [gcl::peek $idPtr 4  int]
    set ::tex(2) [gcl::peek $idPtr 8  int]
    gcl::free $idPtr

    set GL_TEXTURE_2D        0x0DE1
    set GL_TEXTURE_MIN_FILTER 0x2801
    set GL_TEXTURE_MAG_FILTER 0x2800
    set GL_NEAREST           0x2600
    set GL_LINEAR            0x2601
    set GL_LINEAR_MIPMAP_NEAREST 0x2701
    set GL_UNSIGNED_BYTE     0x1401

    # Nearest filter
    gtk_ffi::call glBindTexture void uint $GL_TEXTURE_2D uint $::tex(0)
    gtk_ffi::call glTexParameteri void uint $GL_TEXTURE_2D uint $GL_TEXTURE_MIN_FILTER int $GL_NEAREST
    gtk_ffi::call glTexParameteri void uint $GL_TEXTURE_2D uint $GL_TEXTURE_MAG_FILTER int $GL_NEAREST
    gtk_ffi::call glTexImage2D void uint $GL_TEXTURE_2D int 0 int $fmt int $w int $h int 0 uint $fmt uint $GL_UNSIGNED_BYTE pointer $px

    # Linear filter
    gtk_ffi::call glBindTexture void uint $GL_TEXTURE_2D uint $::tex(1)
    gtk_ffi::call glTexParameteri void uint $GL_TEXTURE_2D uint $GL_TEXTURE_MIN_FILTER int $GL_LINEAR
    gtk_ffi::call glTexParameteri void uint $GL_TEXTURE_2D uint $GL_TEXTURE_MAG_FILTER int $GL_LINEAR
    gtk_ffi::call glTexImage2D void uint $GL_TEXTURE_2D int 0 int $fmt int $w int $h int 0 uint $fmt uint $GL_UNSIGNED_BYTE pointer $px

    # Mipmapped
    gtk_ffi::call glBindTexture void uint $GL_TEXTURE_2D uint $::tex(2)
    gtk_ffi::call glTexParameteri void uint $GL_TEXTURE_2D uint $GL_TEXTURE_MIN_FILTER int $GL_LINEAR_MIPMAP_NEAREST
    gtk_ffi::call glTexParameteri void uint $GL_TEXTURE_2D uint $GL_TEXTURE_MAG_FILTER int $GL_LINEAR
    gtk_ffi::call glTexImage2D void uint $GL_TEXTURE_2D int 0 int $fmt int $w int $h int 0 uint $fmt uint $GL_UNSIGNED_BYTE pointer $px
    gtk_ffi::call glGenerateMipmap void uint $GL_TEXTURE_2D

    gtk_ffi::call g_object_unref void pointer $pbuf
}

# ---------------------------------------------------------------------------
proc on_realize {area} {
    $area make_current

    gcl::glEnable $::GL_DEPTH_TEST
    # Face culling is required for correct blending (back faces must not overdraw front)
    gcl::glEnable 0x0B44 ;# GL_CULL_FACE

    # Blending setup:
    # RGB:   GL_SRC_ALPHA / GL_ONE_MINUS_SRC_ALPHA  (standard transparency)
    # Alpha: GL_ZERO / GL_ONE  (keep framebuffer alpha = 1.0 so GTK compositor
    #        never composites against the window background, preventing grey BG)
    # glBlendFuncSeparate(srcRGB, dstRGB, srcAlpha, dstAlpha)
    # 0x0302=GL_SRC_ALPHA  0x0303=GL_ONE_MINUS_SRC_ALPHA  0=GL_ZERO  1=GL_ONE
    gtk_ffi::call glBlendFuncSeparate void uint 0x0302 uint 0x0303 uint 0 uint 1

    # Detect GLSL version
    set ptr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set glver ""
    if {$ptr != 0} { set glver [gtk_ffi::call g_strdup string pointer $ptr] }
    if {[string match "*ES*" $glver]} {
        set ::glsl_prefix "#version 300 es\nprecision mediump float;\n"
    } else {
        set ::glsl_prefix "#version 330 core\n"
    }

    # Load textures
    set texFile [file normalize \
        [file join /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
         tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson06/Data/NeHe.bmp]]
    load_textures $texFile

    # ------- Vertex Shader -------
    set vsrc {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec3 aNormal;
        layout (location = 2) in vec2 aTexCoord;

        uniform mat4 projection;
        uniform mat4 modelview;

        out vec2  TexCoord;
        out vec3  FragNormal;
        out vec3  FragPos;

        void main() {
            vec4 worldPos   = modelview * vec4(aPos, 1.0);
            FragPos         = worldPos.xyz;
            FragNormal      = mat3(modelview) * aNormal;
            gl_Position     = projection * worldPos;
            TexCoord        = vec2(1.0 - aTexCoord.x, aTexCoord.y);
        }
    }

    # ------- Fragment Shader -------
    set fsrc {
        in vec2  TexCoord;
        in vec3  FragNormal;
        in vec3  FragPos;

        out vec4 FragColor;

        uniform sampler2D ourTexture;
        uniform int       useLighting;
        uniform vec3      lightPos;
        uniform vec4      lightAmbient;
        uniform vec4      lightDiffuse;
        uniform float     globalAlpha;  // 1.0 = opaque, 0.5 = semi-transparent

        void main() {
            vec4 texColor = texture(ourTexture, TexCoord);
            if (useLighting == 1) {
                // Ambient
                vec3 ambient = lightAmbient.rgb * texColor.rgb;
                // Diffuse
                vec3 norm     = normalize(FragNormal);
                vec3 lightDir = normalize(lightPos - FragPos);
                float diff    = max(dot(norm, lightDir), 0.0);
                vec3 diffuse  = lightDiffuse.rgb * diff * texColor.rgb;
                FragColor = vec4(ambient + diffuse, texColor.a * globalAlpha);
            } else {
                FragColor = vec4(texColor.rgb, texColor.a * globalAlpha);
            }
        }
    }

    set vs [compile_shader $::GL_VERTEX_SHADER   $vsrc $::glsl_prefix]
    set fs [compile_shader $::GL_FRAGMENT_SHADER $fsrc $::glsl_prefix]

    set ::prog [gcl::glCreateProgram]
    gcl::glAttachShader $::prog $vs
    gcl::glAttachShader $::prog $fs
    gcl::glLinkProgram  $::prog

    set okPtr  [gcl::malloc 4]
    set logPtr [gcl::malloc 1024]
    gtk_ffi::call glGetProgramiv void uint $::prog uint 0x8B82 pointer $okPtr
    if {[gcl::peek $okPtr 0 int] == 0} {
        gcl::glGetProgramInfoLog $::prog 1024 0 $logPtr
        puts "Program link error: [gtk_ffi::call g_strdup string pointer $logPtr]"
    }
    gcl::free $okPtr
    gcl::free $logPtr
    gcl::glDeleteShader $vs
    gcl::glDeleteShader $fs

    # ------- Build VAO / VBO -------
    set stride 32 ;# 8 floats * 4 bytes
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::CubeVAO [gcl::peek $vaoPtr 0 int]
    set ::CubeVBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr
    gcl::free $vboPtr

    gcl::glBindVertexArray $::CubeVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::CubeVBO

    set dataPtr [gcl::carray::float $::cube_verts]
    gcl::glBufferData $::GL_ARRAY_BUFFER \
        [expr {[llength $::cube_verts] * 4}] $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr

    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0   ;# position
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 $stride 12  ;# normal
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 $stride 24  ;# texcoord
    gcl::glEnableVertexAttribArray 2
}

# ---------------------------------------------------------------------------
proc on_render {area context} {
    $area make_current

    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]

    gcl::glUseProgram $::prog

    # --- Upload projection ---
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set projPtr [graphene3d::to_float $::projection_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr

    # --- Build modelview: translate then rotate ---
    set tMat  [graphene3d::translate 0.0 0.0 $::z]
    set rxMat [graphene3d::rotate $::xrot 1.0 0.0 0.0]
    set ryMat [graphene3d::rotate $::yrot 0.0 1.0 0.0]
    set rMat  [graphene3d::multiply $rxMat $ryMat]
    set mvMat [graphene3d::multiply $rMat $tMat]

    set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set mvPtr [graphene3d::to_float $mvMat]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
    gcl::free $mvPtr

    graphene3d::free_matrix $mvMat
    graphene3d::free_matrix $rMat
    graphene3d::free_matrix $rxMat
    graphene3d::free_matrix $ryMat
    graphene3d::free_matrix $tMat

    # --- Lighting uniforms ---
    set litLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "useLighting"]
    gtk_ffi::call glUniform1i void int $litLoc int $::light

    if {$::light} {
        set lpLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "lightPos"]
        set laLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "lightAmbient"]
        set ldLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "lightDiffuse"]

        gtk_ffi::call glUniform3f void int $lpLoc \
            float [lindex $::lightPos 0] \
            float [lindex $::lightPos 1] \
            float [lindex $::lightPos 2]
        gtk_ffi::call glUniform4f void int $laLoc \
            float [lindex $::lightAmbient 0] float [lindex $::lightAmbient 1] \
            float [lindex $::lightAmbient 2] float [lindex $::lightAmbient 3]
        gtk_ffi::call glUniform4f void int $ldLoc \
            float [lindex $::lightDiffuse 0] float [lindex $::lightDiffuse 1] \
            float [lindex $::lightDiffuse 2] float [lindex $::lightDiffuse 3]
    }

    # --- globalAlpha: 0.5 when blending, 1.0 when opaque ---
    set alphaLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "globalAlpha"]
    set alphaVal [expr {$::blend ? 0.5 : 1.0}]
    gtk_ffi::call glUniform1f void int $alphaLoc float $alphaVal

    # --- Blending — toggle on/off based on state ---
    # GL_BLEND=0x0BE2  GL_CULL_FACE=0x0B44
    if {$::blend} {
        gtk_ffi::call glEnable  void uint 0x0BE2  ;# GL_BLEND on
        gtk_ffi::call glDisable void uint 0x0B44  ;# GL_CULL_FACE off — lets back faces
        ;# show through front faces for the glass/ghost effect
        gtk_ffi::call glDepthMask void bool 0     ;# don't write depth while transparent
    } else {
        gtk_ffi::call glDisable void uint 0x0BE2  ;# GL_BLEND off
        gtk_ffi::call glEnable  void uint 0x0B44  ;# GL_CULL_FACE back on
        gtk_ffi::call glDepthMask void bool 1
    }

    # --- Bind active texture ---
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::tex($::filter)
    gcl::glBindVertexArray $::CubeVAO
    gcl::glDrawArrays $::GL_TRIANGLES 0 36

    # Restore depth writes after transparent draw
    gtk_ffi::call glDepthMask void bool 1

    # --- Update rotation from speed ---
    set ::xrot [expr {$::xrot + $::xspeed}]
    set ::yrot [expr {$::yrot + $::yspeed}]

    return 1
}

proc on_resize {area width height} {
    if {$height == 0} { set height 1 }
    set aspect [expr {double($width) / double($height)}]
    if {[info exists ::projection_matrix]} {
        graphene3d::free_matrix $::projection_matrix
    }
    set ::projection_matrix [graphene3d::perspective 45.0 $aspect 0.1 100.0]
}

# ---------------------------------------------------------------------------
# Key handler — GTK4 key-press-event on the window
proc on_key {keyval} {
    set names {Nearest Linear Mipmapped}
    switch -- $keyval {
        98  { ;# b — toggle blending
            set ::blend [expr {$::blend ? 0 : 1}]
            puts "Blending: [expr {$::blend ? {ON} : {OFF}}]"
        }
        108 { ;# l — toggle light
            set ::light [expr {$::light ? 0 : 1}]
            puts "Lighting: [expr {$::light ? {ON} : {OFF}}]"
        }
        102 { ;# f — cycle filter
            set ::filter [expr {($::filter + 1) % 3}]
            puts "Filter: [lindex $names $::filter] (tex=$::tex($::filter))"
        }
        65362 { ;# Up arrow
            set ::xspeed [expr {$::xspeed - 0.5}]
            puts "xspeed=$::xspeed"
        }
        65364 { ;# Down arrow
            set ::xspeed [expr {$::xspeed + 0.5}]
            puts "xspeed=$::xspeed"
        }
        65361 { ;# Left arrow
            set ::yspeed [expr {$::yspeed - 0.5}]
            puts "yspeed=$::yspeed"
        }
        65363 { ;# Right arrow
            set ::yspeed [expr {$::yspeed + 0.5}]
            puts "yspeed=$::yspeed"
        }
        100 { ;# d — move cube away
            set ::z [expr {$::z - 1.0}]
            puts "z=$::z"
        }
        105 { ;# i — move cube closer
            set ::z [expr {$::z + 1.0}]
            puts "z=$::z"
        }
        65307 { exit }  ;# Escape
    }
}


# ---------------------------------------------------------------------------
set ::projection_matrix [graphene3d::perspective 45.0 1.333 0.1 100.0]

set win [gcl::window \
    -title "NeHe Lesson 08: Blending" \
    -width 640 -height 480]

set box [gcl::box -orientation 1]

# Wire keyboard input manually with GTK_PHASE_CAPTURE so the window
# intercepts key events before GtkGLArea consumes them.
proc _key_handler {controller keyval keycode state} { on_key $keyval }
set _win_ptr [gcl::get_ptr $win]
set _key_ctrl [gtk_ffi::call gtk_event_controller_key_new pointer]
# GTK_PHASE_CAPTURE = 1  (GTK_PHASE_BUBBLE=2 is the default and misses events)
gtk_ffi::call gtk_event_controller_set_propagation_phase void pointer $_key_ctrl int 1
gtk_ffi::call gtk_widget_add_controller void pointer $_win_ptr pointer $_key_ctrl
gtk_ffi::signal_connect $_key_ctrl "key-pressed" {pointer uint uint uint} [list _key_handler]
unset _win_ptr _key_ctrl

set gla [gcl::glArea \
    -autoRender 1 \
    -onRender  "on_render %W %0" \
    -onRealize "on_realize %W" \
    -onResize  "on_resize %W %1 %2" \
    -vexpand 1 -hexpand 1 \
    -hasDepthBuffer 1]
rename $gla .gla
$box add .gla

$win configure -child $box
$win show

proc animate {} {
    if {[info commands .gla] ne ""} {
        .gla queue_render
        after 16 animate
    }
}
after 16 animate

gcl::mainLoop
