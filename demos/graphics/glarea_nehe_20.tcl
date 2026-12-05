#!/usr/bin/env tclsh
# NeHe Lesson 20: Masking & Alpha Channel Textures
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# --- State ---
set ::masking 1      ;# Masking ON / OFF
set ::scene 0        ;# Scene 0 or 1
set ::roll 0.0       ;# Rolling texture offset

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
proc on_realize {area} {
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    # Detect GLSL version
    set strPtr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set glver ""
    if {$strPtr != 0} { set glver [gtk_ffi::call g_strdup string pointer $strPtr] }
    set ::glsl_prefix [expr {[string match "*ES*" $glver] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Load Textures: Logo, Mask1, Image1, Mask2, Image2
    set dataDir [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson20/Data]]

    set ::texLogo  [texture3d::load_texture [file join $dataDir "Logo.bmp"]   linear 1]
    set ::texMask1 [texture3d::load_texture [file join $dataDir "Mask1.bmp"]  linear 1]
    set ::texImg1  [texture3d::load_texture [file join $dataDir "Image1.bmp"] linear 1]
    set ::texMask2 [texture3d::load_texture [file join $dataDir "Mask2.bmp"]  linear 1]
    set ::texImg2  [texture3d::load_texture [file join $dataDir "Image2.bmp"] linear 1]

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

        void main() {
            FragColor = texture(ourTexture, TexCoord);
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

    # VAO / VBO setup
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::QuadVAO [gcl::peek $vaoPtr 0 int]
    set ::QuadVBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::QuadVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::QuadVBO

    set stride 20 ;# 5 floats * 4 bytes
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0   ;# pos
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 2 $::GL_FLOAT 0 $stride 12  ;# tex
    gcl::glEnableVertexAttribArray 1
    gcl::glBindVertexArray 0
}

proc on_resize {area width height} {
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    gtk_ffi::call glViewport void int 0 int 0 int $width int $height

    if {$height <= 0} { set height 1 }
    set aspect [expr {double($width) / double($height)}]

    if {[info exists ::projection_matrix]} {
        graphene3d::free_matrix $::projection_matrix
    }
    set ::projection_matrix [graphene3d::perspective 45.0 $aspect 0.1 100.0]
}

proc draw_quad {texId xMin yMin xMax yMax uMin vMin uMax vMax} {
    set verts [list \
        $xMin $yMin 0.0  $uMin $vMin \
        $xMax $yMin 0.0  $uMax $vMin \
        $xMax $yMax 0.0  $uMax $vMax \
        $xMin $yMin 0.0  $uMin $vMin \
        $xMax $yMax 0.0  $uMax $vMax \
        $xMin $yMax 0.0  $uMin $vMax \
    ]

    set dataPtr [gcl::carray::float $verts]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::QuadVBO
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $verts] * 4}] $dataPtr 0x88E8
    gcl::carray::free $dataPtr

    set texLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "ourTexture"]
    gtk_ffi::call glUniform1i void int $texLoc int 0
    gcl::glActiveTexture 0x84C0
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $texId

    gcl::glDrawArrays $::GL_TRIANGLES 0 6
}

proc on_render {area context} {
    if {![info exists ::QuadVAO] || ![info exists ::projection_matrix]} return

    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    gtk_ffi::call glClearColor void float 0.0 float 0.0 float 0.0 float 1.0
    gtk_ffi::call glClear void uint 0x4100 ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT

    gcl::glUseProgram $::prog
    gcl::glBindVertexArray $::QuadVAO

    # Set Projection Uniform
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set projPtr [graphene3d::to_float $::projection_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr

    set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]

    # 1. Draw Background Rolling Logo Texture
    gtk_ffi::call glDisable void uint 0x0BE2  ;# GL_BLEND
    gtk_ffi::call glEnable void uint 0x0B71   ;# GL_DEPTH_TEST

    set mvBg [graphene3d::translate 0.0 0.0 -2.1]
    set mvBgPtr [graphene3d::to_float $mvBg]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvBgPtr
    gcl::free $mvBgPtr
    graphene3d::free_matrix $mvBg

    set vScroll [expr {$::roll}]
    draw_quad $::texLogo -1.1 -1.1 1.1 1.1 0.0 [expr {$vScroll + 3.0}] 3.0 $vScroll

    # 2. Prepare Blending & Masking
    gtk_ffi::call glEnable void uint 0x0BE2   ;# GL_BLEND
    gtk_ffi::call glDisable void uint 0x0B71  ;# GL_DEPTH_TEST

    if {$::scene == 1} {
        # --- SCENE 2: Rotating Star ---
        set tmat [graphene3d::translate 0.0 0.0 -2.0]
        set rmat [graphene3d::rotate [expr {$::roll * 360.0}] 0.0 0.0 1.0]
        set mvScene [graphene3d::multiply $rmat $tmat]

        set mvScPtr [graphene3d::to_float $mvScene]
        gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvScPtr
        gcl::free $mvScPtr
        graphene3d::free_matrix $tmat
        graphene3d::free_matrix $rmat
        graphene3d::free_matrix $mvScene

        if {$::masking} {
            # Masking Stage: GL_DST_COLOR, GL_ZERO
            gtk_ffi::call glBlendFuncSeparate void uint 0x0306 uint 0 uint 0 uint 1
            draw_quad $::texMask2 -1.1 -1.1 1.1 1.1 0.0 0.0 1.0 1.0
            # Image Stage: GL_ONE, GL_ONE
            gtk_ffi::call glBlendFuncSeparate void uint 1 uint 1 uint 0 uint 1
        }
        draw_quad $::texImg2 -1.1 -1.1 1.1 1.1 0.0 0.0 1.0 1.0

    } else {
        # --- SCENE 1: Rolling Stripes ---
        set mvScene [graphene3d::translate 0.0 0.0 -2.0]
        set mvScPtr [graphene3d::to_float $mvScene]
        gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvScPtr
        gcl::free $mvScPtr
        graphene3d::free_matrix $mvScene

        set uRoll $::roll
        if {$::masking} {
            # Masking Stage: GL_DST_COLOR, GL_ZERO
            gtk_ffi::call glBlendFuncSeparate void uint 0x0306 uint 0 uint 0 uint 1
            draw_quad $::texMask1 -1.1 -1.1 1.1 1.1 $uRoll 0.0 [expr {$uRoll + 4.0}] 4.0
            # Image Stage: GL_ONE, GL_ONE
            gtk_ffi::call glBlendFuncSeparate void uint 1 uint 1 uint 0 uint 1
        }
        draw_quad $::texImg1 -1.1 -1.1 1.1 1.1 $uRoll 0.0 [expr {$uRoll + 4.0}] 4.0
    }

    gcl::glBindVertexArray 0
}

proc on_tick {widget frame_clock} {
    set ::roll [expr {$::roll + 0.003}]
    if {$::roll > 1.0} {
        set ::roll [expr {$::roll - 1.0}]
    }

    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
    return 1
}

# ---------------------------------------------------------------------------
proc update_status {} {
    set maskStr [expr {$::masking ? "ON" : "OFF"}]
    set sceneStr [expr {$::scene + 1}]
    if {[info commands .lbl] ne ""} {
        .lbl configure -label "Masking: $maskStr | Scene: $sceneStr | Roll: [format "%.2f" $::roll]"
    }
}

proc toggle_masking {} {
    set ::masking [expr {!$::masking}]
    update_status
}

proc toggle_scene {} {
    set ::scene [expr {1 - $::scene}]
    update_status
}

proc _key_handler {ctrl keyval keycode state} {
    switch $keyval {
        109 - 77 { toggle_masking } ;# 'm' or 'M'
        115 - 83 { toggle_scene }   ;# 's' or 'S'
        65307    { exit }           ;# ESC
    }
    return 1
}

# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 20 - Masking & Alpha Channel Textures (Gtk4Tcl)" \
    -width 680 -height 520]

set mainBox [gcl::box -orientation 1]

set gla [gcl::glArea \
    -autoRender 1 \
    -onRender  "on_render %W %0" \
    -onRealize "on_realize %W" \
    -onResize  "on_resize %W %1 %2" \
    -vexpand 1 -hexpand 1 \
    -hasDepthBuffer 1]
rename $gla .gla
$mainBox add .gla

set ctrlBox [gcl::box -orientation 0 -spacing 8]

set btnMask [gcl::button -label "Toggle Masking (M)"]
$btnMask signal_connect "clicked" {} { toggle_masking }

set btnScene [gcl::button -label "Switch Scene (S)"]
$btnScene signal_connect "clicked" {} { toggle_scene }

set lbl [gcl::label -label ""]
rename $lbl .lbl

$ctrlBox add $btnMask
$ctrlBox add $btnScene
$ctrlBox add .lbl

$mainBox add $ctrlBox
update_status

$win configure -child $mainBox
$win show

set _gp [gcl::get_ptr .gla]
set _wp [gcl::get_ptr $win]
gtk_ffi::call gtk_widget_set_focusable void pointer $_gp bool true
set _kc [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer $_gp pointer $_kc
gtk_ffi::signal_connect $_kc "key-pressed" {pointer uint uint uint} [list _key_handler]

after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $_wp]
gtk_ffi::add_tick_callback $_wp on_tick

gcl::mainLoop
