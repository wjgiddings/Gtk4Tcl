#!/usr/bin/env tclsh
# NeHe Lesson 14: 3D Outline Font & Multi-Axis Rotation
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]

# --- State ---
set ::rot 0.0

# ---------------------------------------------------------------------------
proc compile_shader {type src prefix} {
    set sh [gcl::glCreateShader $type]
    gcl::glShaderSource $sh "$prefix$src"
    gcl::glCompileShader $sh
    set okPtr  [gcl::malloc 4]
    set logPtr [gcl::malloc 1024]
    gtk_ffi::call glGetShaderiv void uint $sh uint 0x8B81 pointer $okPtr
    if {[gcl::peek $okPtr 0 int] == 0} {
        gcl::glGetShaderInfoLog $sh 1024 0 $logPtr
        puts "Shader error: [gtk_ffi::call g_strdup string pointer $logPtr]"
    }
    gcl::free $okPtr; gcl::free $logPtr
    return $sh
}

# ---------------------------------------------------------------------------
# Render dynamic 3D text texture via Cairo
# ---------------------------------------------------------------------------
proc build_text_texture {text width height} {
    set surf [gtk_ffi::call cairo_image_surface_create pointer int 0 int $width int $height]
    set cr   [gtk_ffi::call cairo_create pointer pointer $surf]

    # Transparent background
    gtk_ffi::call cairo_set_source_rgba void pointer $cr double 0.0 double 0.0 double 0.0 double 0.0
    gtk_ffi::call cairo_paint void pointer $cr

    # White vector text with strong 3D outline styling
    gtk_ffi::call cairo_set_source_rgba void pointer $cr double 1.0 double 1.0 double 1.0 double 1.0
    gtk_ffi::call cairo_select_font_face void pointer $cr string "Sans" int 0 int 1
    gtk_ffi::call cairo_set_font_size void pointer $cr double 34.0
    gtk_ffi::call cairo_move_to void pointer $cr double 15.0 double 46.0
    gtk_ffi::call cairo_show_text void pointer $cr string $text

    set pxData [gtk_ffi::call cairo_image_surface_get_data pointer pointer $surf]

    if {![info exists ::textTex]} {
        set texPtr [gcl::malloc 4]
        gcl::glGenTextures 1 $texPtr
        set ::textTex [gcl::peek $texPtr 0 int]
        gcl::free $texPtr
    }

    gcl::glBindTexture $::GL_TEXTURE_2D $::textTex
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER $::GL_LINEAR
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MAG_FILTER $::GL_LINEAR
    gcl::glTexImage2D $::GL_TEXTURE_2D 0 0x1908 $width $height 0 0x1908 0x1401 $pxData ;# GL_RGBA

    gtk_ffi::call cairo_destroy void pointer $cr
    gtk_ffi::call cairo_surface_destroy void pointer $surf
}

# ---------------------------------------------------------------------------
proc on_realize {area} {
    $area make_current
    gtk_ffi::call glEnable void uint 0x0B71 ;# GL_DEPTH_TEST

    # Enable Alpha Blending for transparent font texture background
    gtk_ffi::call glEnable void uint 0x0BE2 ;# GL_BLEND
    gtk_ffi::call glBlendFunc void uint 0x0302 uint 0x0303 ;# GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA

    # Generate initial text texture
    build_text_texture "NeHe - 0.00" 512 64

    # Detect GLSL version
    set ptr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set glver ""
    if {$ptr != 0} { set glver [gtk_ffi::call g_strdup string pointer $ptr] }
    set ::glsl_prefix [expr {[string match "*ES*" $glver] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Shaders (Directional Light + Color Tint + Extruded 3D Text Geometry)
    set vsrc {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec3 aNormal;
        layout (location = 2) in vec2 aTexCoord;

        uniform mat4 projection;
        uniform mat4 modelview;

        out vec3 Normal;
        out vec2 TexCoord;

        void main() {
            gl_Position = projection * modelview * vec4(aPos, 1.0);
            Normal      = mat3(modelview) * aNormal;
            TexCoord    = aTexCoord;
        }
    }

    set fsrc {
        in vec3 Normal;
        in vec2 TexCoord;

        out vec4 FragColor;

        uniform sampler2D ourTexture;
        uniform vec3 uColor;

        void main() {
            vec3 norm = normalize(Normal);
            vec3 lightDir = normalize(vec3(0.3, 0.8, 1.0));
            float diff = max(dot(norm, lightDir), 0.4);

            vec4 tex = texture(ourTexture, TexCoord);
            FragColor = vec4(uColor * diff, tex.a);
        }
    }

    set vs [compile_shader $::GL_VERTEX_SHADER   $vsrc $::glsl_prefix]
    set fs [compile_shader $::GL_FRAGMENT_SHADER $fsrc $::glsl_prefix]
    set ::prog [gcl::glCreateProgram]
    gcl::glAttachShader $::prog $vs
    gcl::glAttachShader $::prog $fs
    gcl::glLinkProgram  $::prog
    gcl::glDeleteShader $vs
    gcl::glDeleteShader $fs

    # Build 3D Extruded Box Text Mesh (Front face + Back face + 4 side rim faces)
    # Stride = 8 floats: x, y, z, nx, ny, nz, u, v (32 bytes)
    set w 2.0
    set h 0.3
    set d 0.15

    set meshData [list \
        -$w  $h  $d   0.0 0.0 1.0   0.0 0.0 \
        -$w -$h  $d   0.0 0.0 1.0   0.0 1.0 \
         $w -$h  $d   0.0 0.0 1.0   1.0 1.0 \
        -$w  $h  $d   0.0 0.0 1.0   0.0 0.0 \
         $w -$h  $d   0.0 0.0 1.0   1.0 1.0 \
         $w  $h  $d   0.0 0.0 1.0   1.0 0.0 \
        -$w  $h -$d   0.0 0.0 -1.0  1.0 0.0 \
         $w  $h -$d   0.0 0.0 -1.0  0.0 0.0 \
         $w -$h -$d   0.0 0.0 -1.0  0.0 1.0 \
        -$w  $h -$d   0.0 0.0 -1.0  1.0 0.0 \
         $w -$h -$d   0.0 0.0 -1.0  0.0 1.0 \
        -$w -$h -$d   0.0 0.0 -1.0  1.0 1.0 \
        -$w  $h -$d   0.0 1.0 0.0   0.0 0.0 \
        -$w  $h  $d   0.0 1.0 0.0   0.0 1.0 \
         $w  $h  $d   0.0 1.0 0.0   1.0 1.0 \
        -$w  $h -$d   0.0 1.0 0.0   0.0 0.0 \
         $w  $h  $d   0.0 1.0 0.0   1.0 1.0 \
         $w  $h -$d   0.0 1.0 0.0   1.0 0.0 \
        -$w -$h -$d   0.0 -1.0 0.0  0.0 0.0 \
         $w -$h -$d   0.0 -1.0 0.0  1.0 0.0 \
         $w -$h  $d   0.0 -1.0 0.0  1.0 1.0 \
        -$w -$h -$d   0.0 -1.0 0.0  0.0 0.0 \
         $w -$h  $d   0.0 -1.0 0.0  1.0 1.0 \
        -$w -$h  $d   0.0 -1.0 0.0  0.0 1.0 \
        -$w -$h -$d  -1.0 0.0 0.0   0.0 1.0 \
        -$w -$h  $d  -1.0 0.0 0.0   1.0 1.0 \
        -$w  $h  $d  -1.0 0.0 0.0   1.0 0.0 \
        -$w -$h -$d  -1.0 0.0 0.0   0.0 1.0 \
        -$w  $h  $d  -1.0 0.0 0.0   1.0 0.0 \
        -$w  $h -$d  -1.0 0.0 0.0   0.0 0.0 \
         $w -$h -$d   1.0 0.0 0.0   1.0 1.0 \
         $w  $h -$d   1.0 0.0 0.0   1.0 0.0 \
         $w  $h  $d   1.0 0.0 0.0   0.0 0.0 \
         $w -$h -$d   1.0 0.0 0.0   1.0 1.0 \
         $w  $h  $d   1.0 0.0 0.0   0.0 0.0 \
         $w -$h  $d   1.0 0.0 0.0   0.0 1.0 \
    ]

    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::textVAO [gcl::peek $vaoPtr 0 int]
    set ::textVBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::textVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::textVBO

    set dataPtr [gcl::carray::float $meshData]
    gcl::glBufferData $::GL_ARRAY_BUFFER \
        [expr {[llength $meshData] * 4}] $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr

    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 32 0   ;# pos (x,y,z)
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 32 12  ;# norm (nx,ny,nz)
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 32 24  ;# tex (u,v)
    gcl::glEnableVertexAttribArray 2

    gcl::glBindVertexArray 0
}

proc on_render {area context} {
    $area make_current

    set winW [$area width]
    set winH [$area height]
    if {$winH == 0} { set winH 1 }

    gcl::glViewport 0 0 $winW $winH
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]

    # Update dynamic string counter text
    set strText [format "NeHe - %3.2f" [expr {$::rot / 50.0}]]
    build_text_texture $strText 512 64

    gcl::glUseProgram $::prog

    # Dynamic Projection Matrix
    set pmat [graphene3d::perspective 45.0 [expr {double($winW)/double($winH)}] 0.1 100.0]
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set projPtr [graphene3d::to_float $pmat]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr
    graphene3d::free_matrix $pmat

    # NeHe 14 Multi-Axis Rotation & Pulsing Color Math
    set rotX $::rot
    set rotY [expr {$::rot * 1.5}]
    set rotZ [expr {$::rot * 1.4}]

    set colR [expr {abs(cos($::rot / 20.0))}]
    set colG [expr {abs(sin($::rot / 25.0))}]
    set colB [expr {1.0 - 0.5 * abs(cos($::rot / 17.0))}]

    # Modelview composition: Translate -6 on Z, then rotate X, Y, Z
    # In graphene3d::multiply(A, B) = B * A:
    # M = T * Rx * Ry * Rz
    set tmat [graphene3d::translate 0.0 0.0 -6.0]
    set rx   [graphene3d::rotate $rotX 1.0 0.0 0.0]
    set ry   [graphene3d::rotate $rotY 0.0 1.0 0.0]
    set rz   [graphene3d::rotate $rotZ 0.0 0.0 1.0]

    set m1   [graphene3d::multiply $rx $tmat]
    set m2   [graphene3d::multiply $ry $m1]
    set mv   [graphene3d::multiply $rz $m2]

    set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set mvPtr [graphene3d::to_float $mv]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
    gcl::free $mvPtr

    foreach mat [list $tmat $rx $ry $rz $m1 $m2 $mv] {
        graphene3d::free_matrix $mat
    }

    set colorLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "uColor"]
    gtk_ffi::call glUniform3f void int $colorLoc float [expr {double($colR)}] float [expr {double($colG)}] float [expr {double($colB)}]

    # Bind Texture & Draw 3D Extruded Text Mesh (36 vertices)
    gcl::glBindTexture $::GL_TEXTURE_2D $::textTex
    gcl::glBindVertexArray $::textVAO
    gcl::glDrawArrays $::GL_TRIANGLES 0 36
    gcl::glBindVertexArray 0
}

# ---------------------------------------------------------------------------
# GTK4 Frame Clock Tick Callback (Synchronized 60FPS continuous motion)
# ---------------------------------------------------------------------------
proc on_tick {widget frame_clock} {
    set ::rot [expr {$::rot + 0.5}]
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
    return 1 ;# G_SOURCE_CONTINUE
}

# ---------------------------------------------------------------------------
# Key Handler
# ---------------------------------------------------------------------------
proc _key_handler {controller keyval keycode state} {
    switch $keyval {
        65307 { exit }
    }
    return 1
}

# ---------------------------------------------------------------------------
# Main Window setup
# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 14 - 3D Outline Font (Gtk4Tcl)" \
    -width 640 -height 480]

set box [gcl::box -orientation 1]

set gla [gcl::glArea \
    -autoRender 1 \
    -onRender  "on_render %W %0" \
    -onRealize "on_realize %W" \
    -vexpand 1 -hexpand 1 \
    -hasDepthBuffer 1]
rename $gla .gla
$box add .gla

$win configure -child $box
$win show

# Key controller
proc _nehe14_key {ctrl k kc st} { _key_handler $ctrl $k $kc $st; return 1 }

set _gp [gcl::get_ptr .gla]
set _wp [gcl::get_ptr $win]
gtk_ffi::call gtk_widget_set_focusable void pointer $_gp bool true
set _kc [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer $_gp pointer $_kc
gtk_ffi::signal_connect $_kc "key-pressed" {pointer uint uint uint} [list _nehe14_key]

# Ensure window gets focus for key capture
after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $_wp]

# Attach GTK frame clock tick callback directly to window widget
gtk_ffi::add_tick_callback $_wp on_tick

gcl::mainLoop
