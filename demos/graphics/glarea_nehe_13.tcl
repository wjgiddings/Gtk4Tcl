#!/usr/bin/env tclsh
# NeHe Lesson 13: 2D/3D Texture Atlas Font Rendering
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]

# --- State ---
set ::cnt1 0.0
set ::cnt2 0.0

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
# Generate dynamic text texture using Cairo
# ---------------------------------------------------------------------------
# ---------------------------------------------------------------------------
# Generate static text texture once during realize
# ---------------------------------------------------------------------------
proc build_text_texture {text width height} {
    set surf [gtk_ffi::call cairo_image_surface_create pointer int 0 int $width int $height]
    set cr   [gtk_ffi::call cairo_create pointer pointer $surf]

    # Clear transparent
    gtk_ffi::call cairo_set_source_rgba void pointer $cr double 0.0 double 0.0 double 0.0 double 0.0
    gtk_ffi::call cairo_paint void pointer $cr

    # Draw crisp white text
    gtk_ffi::call cairo_set_source_rgba void pointer $cr double 1.0 double 1.0 double 1.0 double 1.0
    gtk_ffi::call cairo_select_font_face void pointer $cr string "Sans" int 0 int 1
    gtk_ffi::call cairo_set_font_size void pointer $cr double 32.0
    gtk_ffi::call cairo_move_to void pointer $cr double 15.0 double 45.0
    gtk_ffi::call cairo_show_text void pointer $cr string $text

    set pxData [gtk_ffi::call cairo_image_surface_get_data pointer pointer $surf]

    set texPtr [gcl::malloc 4]
    gcl::glGenTextures 1 $texPtr
    set ::textTex [gcl::peek $texPtr 0 int]
    gcl::free $texPtr

    gcl::glBindTexture $::GL_TEXTURE_2D $::textTex
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER $::GL_LINEAR
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MAG_FILTER $::GL_LINEAR
    gcl::glTexImage2D $::GL_TEXTURE_2D 0 0x1908 $width $height 0 0x1908 0x1401 $pxData

    gtk_ffi::call cairo_destroy void pointer $cr
    gtk_ffi::call cairo_surface_destroy void pointer $surf
}

# ---------------------------------------------------------------------------
proc on_realize {area} {
    $area make_current
    gtk_ffi::call glDisable void uint 0x0B71 ;# Disable GL_DEPTH_TEST

    # Enable Alpha Blending for transparent font texture background
    gtk_ffi::call glEnable void uint 0x0BE2 ;# GL_BLEND
    gtk_ffi::call glBlendFunc void uint 0x0302 uint 0x0303 ;# GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA

    # Pre-render text texture once (eliminates per-frame C-FFI allocation overhead)
    build_text_texture "Active OpenGL Text With NeHe" 512 64

    # Detect GLSL version
    set ptr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set glver ""
    if {$ptr != 0} { set glver [gtk_ffi::call g_strdup string pointer $ptr] }
    set ::glsl_prefix [expr {[string match "*ES*" $glver] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Shaders
    set vsrc {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec2 aTexCoord;

        uniform mat4 projection;
        uniform mat4 modelview;

        out vec2 TexCoord;

        void main() {
            gl_Position = projection * modelview * vec4(aPos, 1.0);
            TexCoord    = aTexCoord;
        }
    }

    set fsrc {
        in vec2 TexCoord;
        out vec4 FragColor;

        uniform sampler2D ourTexture;
        uniform vec3 uColor;

        void main() {
            vec4 tex = texture(ourTexture, TexCoord);
            FragColor = vec4(uColor, tex.a);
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

    # Build Quad Mesh VAO & VBO
    # Layout: x y z u v (5 floats, 20 bytes stride)
    set w 2.0
    set h 0.25
    set quadData [list \
        -$w  $h  0.0  0.0 0.0 \
        -$w -$h  0.0  0.0 1.0 \
         $w -$h  0.0  1.0 1.0 \
        -$w  $h  0.0  0.0 0.0 \
         $w -$h  0.0  1.0 1.0 \
         $w  $h  0.0  1.0 0.0 \
    ]

    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::quadVAO [gcl::peek $vaoPtr 0 int]
    set ::quadVBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::quadVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::quadVBO

    set dataPtr [gcl::carray::float $quadData]
    gcl::glBufferData $::GL_ARRAY_BUFFER \
        [expr {[llength $quadData] * 4}] $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr

    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 20 0   ;# pos (x,y,z)
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 2 $::GL_FLOAT 0 20 12  ;# tex (u,v)
    gcl::glEnableVertexAttribArray 1

    gcl::glBindVertexArray 0

    # Cache Projection Matrix
    set ::projMat [graphene3d::perspective 45.0 [expr {640.0 / 480.0}] 0.1 100.0]
}

proc on_render {area context} {
    $area make_current

    set winW [$area width]
    set winH [$area height]
    if {$winH == 0} { set winH 1 }

    gcl::glViewport 0 0 $winW $winH
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]

    gcl::glUseProgram $::prog

    # Upload Projection
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set projPtr [graphene3d::to_float $::projMat]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr

    # NeHe 13 Position & Pulsing Color Math (Smooth harmonic motion)
    set posX [expr {0.4 * cos($::cnt1)}]
    set posY [expr {0.3 * sin($::cnt2)}]
    set posZ -6.0

    set colR [expr {abs(cos($::cnt1))}]
    set colG [expr {abs(sin($::cnt2))}]
    set colB [expr {1.0 - 0.5 * abs(cos($::cnt1 + $::cnt2))}]

    set tmat [graphene3d::translate $posX $posY $posZ]
    set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set mvPtr [graphene3d::to_float $tmat]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
    gcl::free $mvPtr
    graphene3d::free_matrix $tmat

    set colorLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "uColor"]
    gtk_ffi::call glUniform3f void int $colorLoc float [expr {double($colR)}] float [expr {double($colG)}] float [expr {double($colB)}]

    # Bind Texture & Draw Text Quad
    gcl::glBindTexture $::GL_TEXTURE_2D $::textTex
    gcl::glBindVertexArray $::quadVAO
    gcl::glDrawArrays $::GL_TRIANGLES 0 6
    gcl::glBindVertexArray 0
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
    -title "NeHe Lesson 13 - Bitmap Font Rendering (Gtk4Tcl)" \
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

# ---------------------------------------------------------------------------
# GTK4 Frame Clock Tick Callback (Synchronized with display refresh)
# ---------------------------------------------------------------------------
proc on_tick {widget frame_clock} {
    set ::cnt1 [expr {$::cnt1 + 0.03}]
    set ::cnt2 [expr {$::cnt2 + 0.02}]
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
    return 1 ;# G_SOURCE_CONTINUE
}

# Key controller
proc _nehe13_key {ctrl k kc st} { _key_handler $ctrl $k $kc $st; return 1 }

set _gp [gcl::get_ptr .gla]
set _wp [gcl::get_ptr $win]
gtk_ffi::call gtk_widget_set_focusable void pointer $_gp bool true
set _kc [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer $_gp pointer $_kc
gtk_ffi::signal_connect $_kc "key-pressed" {pointer uint uint uint} [list _nehe13_key]

# Ensure window gets focus for key capture
after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $_wp]

# Attach GTK frame clock tick callback directly to window widget
gtk_ffi::add_tick_callback $_wp on_tick

gcl::mainLoop
