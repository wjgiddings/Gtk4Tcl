#!/usr/bin/env tclsh
# NeHe Lesson 19: 3D Particle Engine & Explosions
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# --- State ---
set ::NUM_PARTICLES 150

set ::xg 0.0       ;# Gravity X
set ::yg -0.8      ;# Gravity Y
set ::zg 0.0       ;# Gravity Z
set ::zoom -12.0   ;# Z depth zoom
set ::colIdx 0     ;# Active Color Palette Index
set ::tickCount 0

set ::palettes [list \
    [list [list 255 100 50] [list 255 200 50] [list 100 255 255] [list 255 100 255] [list 100 255 100]] \
    [list [list 255 50 10]  [list 255 120 0]  [list 255 220 0]   [list 200 20 20]] \
    [list [list 30 200 255] [list 50 255 200] [list 120 230 255] [list 0 100 255]] \
    [list [list 255 200 50] [list 255 230 100] [list 200 150 20] [list 255 255 180]] \
]

proc reset_particle {i {initial 0}} {
    set pal [lindex $::palettes $::colIdx]
    set col [lindex $pal [expr {$i % [llength $pal]}]]

    set ::part($i,active) 1
    set ::part($i,life) 1.0
    set ::part($i,fade) [expr {0.01 + rand() * 0.02}]

    set ::part($i,r) [lindex $col 0]
    set ::part($i,g) [lindex $col 1]
    set ::part($i,b) [lindex $col 2]

    set ::part($i,x) 0.0
    set ::part($i,y) 0.0
    set ::part($i,z) 0.0

    set speed 6.0
    set ::part($i,xi) [expr {(rand() * 2.0 - 1.0) * $speed}]
    set ::part($i,yi) [expr {(rand() * 2.0 - 1.0) * $speed + 3.0}]
    set ::part($i,zi) [expr {(rand() * 2.0 - 1.0) * $speed}]
}

proc reset_all_particles {} {
    for {set i 0} {$i < $::NUM_PARTICLES} {incr i} {
        reset_particle $i 1
    }
}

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

    # Load Particle Texture
    set particleFile [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson19/Data/Particle.bmp]]

    set ::partTex [texture3d::load_texture $particleFile linear 1]

    # Shaders
    set vsrc {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec3 aColor;
        layout (location = 2) in vec2 aTexCoord;

        uniform mat4 projection;
        uniform mat4 modelview;

        out vec3 Color;
        out vec2 TexCoord;

        void main() {
            gl_Position = projection * modelview * vec4(aPos, 1.0);
            Color       = aColor;
            TexCoord    = aTexCoord;
        }
    }

    set fsrc {
        in vec3 Color;
        in vec2 TexCoord;
        out vec4 FragColor;

        uniform sampler2D ourTexture;

        void main() {
            vec4 tex = texture(ourTexture, TexCoord);
            FragColor = vec4(tex.rgb * Color, 1.0);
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
    set ::PartVAO [gcl::peek $vaoPtr 0 int]
    set ::PartVBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::PartVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::PartVBO

    set stride 32 ;# 8 floats * 4 bytes
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0   ;# pos
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 $stride 12  ;# color
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 $stride 24  ;# tex
    gcl::glEnableVertexAttribArray 2

    # Additive Blending with separate alpha destination blend (preserves GTK window alpha)
    gtk_ffi::call glBlendFuncSeparate void uint 0x0302 uint 1 uint 0 uint 1
    gtk_ffi::call glEnable void uint 0x0BE2   ;# GL_BLEND
    gtk_ffi::call glDisable void uint 0x0B71  ;# GL_DEPTH_TEST

    reset_all_particles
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

proc build_all_particles_verts {} {
    set allVerts {}
    set h 0.3 ;# quad radius (0.6 width)
    for {set i 0} {$i < $::NUM_PARTICLES} {incr i} {
        if {!$::part($i,active)} continue

        set px $::part($i,x)
        set py $::part($i,y)
        set pz $::part($i,z)
        set life $::part($i,life)

        set rf [expr {($::part($i,r) / 255.0) * $life}]
        set gf [expr {($::part($i,g) / 255.0) * $life}]
        set bf [expr {($::part($i,b) / 255.0) * $life}]

        # 6 vertices (2 triangles) per particle quad
        lappend allVerts \
            [expr {$px-$h}] [expr {$py-$h}] $pz  $rf $gf $bf  0.0 0.0 \
            [expr {$px+$h}] [expr {$py-$h}] $pz  $rf $gf $bf  1.0 0.0 \
            [expr {$px+$h}] [expr {$py+$h}] $pz  $rf $gf $bf  1.0 1.0 \
            [expr {$px-$h}] [expr {$py-$h}] $pz  $rf $gf $bf  0.0 0.0 \
            [expr {$px+$h}] [expr {$py+$h}] $pz  $rf $gf $bf  1.0 1.0 \
            [expr {$px-$h}] [expr {$py+$h}] $pz  $rf $gf $bf  0.0 1.0
    }
    return $allVerts
}

proc on_render {area context} {
    if {![info exists ::PartVAO] || ![info exists ::projection_matrix]} return

    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    gtk_ffi::call glClearColor void float 0.0 float 0.0 float 0.0 float 1.0
    gtk_ffi::call glClear void uint 0x4000 ;# GL_COLOR_BUFFER_BIT

    # Enforce GL states per frame (GTK GLArea can reset states on make_current)
    gtk_ffi::call glEnable void uint 0x0BE2   ;# GL_BLEND
    gtk_ffi::call glDisable void uint 0x0B71  ;# GL_DEPTH_TEST
    gtk_ffi::call glBlendFuncSeparate void uint 0x0302 uint 1 uint 0 uint 1

    gcl::glUseProgram $::prog

    # Projection Matrix
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set projPtr [graphene3d::to_float $::projection_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr

    # Modelview Matrix (Zoom camera back)
    set mvMat [graphene3d::translate 0.0 0.0 $::zoom]
    set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set mvPtr [graphene3d::to_float $mvMat]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
    gcl::free $mvPtr
    graphene3d::free_matrix $mvMat

    # Texture & Sampler
    set texLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "ourTexture"]
    gtk_ffi::call glUniform1i void int $texLoc int 0
    gcl::glActiveTexture 0x84C0
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::partTex

    # Upload all particle vertices in single VBO call
    set verts [build_all_particles_verts]
    set numVerts [expr {[llength $verts] / 8}]
    if {$numVerts > 0} {
        gcl::glBindVertexArray $::PartVAO
        gcl::glBindBuffer $::GL_ARRAY_BUFFER $::PartVBO
        set dataPtr [gcl::carray::float $verts]
        gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $verts] * 4}] $dataPtr 0x88E8 ;# GL_DYNAMIC_DRAW
        gcl::carray::free $dataPtr

        gcl::glDrawArrays $::GL_TRIANGLES 0 $numVerts
        gcl::glBindVertexArray 0
    }
}

proc on_tick {widget frame_clock} {
    set dt 0.016

    for {set i 0} {$i < $::NUM_PARTICLES} {incr i} {
        if {!$::part($i,active)} continue

        # Physics position update
        set ::part($i,x) [expr {$::part($i,x) + $::part($i,xi) * $dt}]
        set ::part($i,y) [expr {$::part($i,y) + $::part($i,yi) * $dt}]
        set ::part($i,z) [expr {$::part($i,z) + $::part($i,zi) * $dt}]

        # Gravity acceleration
        set ::part($i,xi) [expr {$::part($i,xi) + $::xg * $dt}]
        set ::part($i,yi) [expr {$::part($i,yi) + $::yg * $dt}]
        set ::part($i,zi) [expr {$::part($i,zi) + $::zg * $dt}]

        # Decay life
        set ::part($i,life) [expr {$::part($i,life) - $::part($i,fade)}]

        # Respawn dead particle
        if {$::part($i,life) <= 0.0} {
            reset_particle $i
        }
    }

    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
    return 1
}

# ---------------------------------------------------------------------------
proc update_status {} {
    set palNames [list "Rainbow" "Fire" "Cyan Glow" "Gold"]
    set pName [lindex $palNames $::colIdx]
    if {[info commands .lbl] ne ""} {
        .lbl configure -label "Palette: $pName | Gravity: ($::xg, $::yg) | Zoom: $::zoom"
    }
}

proc cycle_palette {} {
    set ::colIdx [expr {($::colIdx + 1) % [llength $::palettes]}]
    reset_all_particles
    update_status
}

proc _key_handler {ctrl keyval keycode state} {
    switch $keyval {
        32       { reset_all_particles }
        99 - 67  { cycle_palette }
        65365    { set ::zoom [expr {$::zoom + 1.0}]; update_status }
        65366    { set ::zoom [expr {$::zoom - 1.0}]; update_status }
        65362    { set ::yg [expr {$::yg + 0.5}]; update_status }
        65364    { set ::yg [expr {$::yg - 0.5}]; update_status }
        65361    { set ::xg [expr {$::xg - 0.5}]; update_status }
        65363    { set ::xg [expr {$::xg + 0.5}]; update_status }
        65307    { exit }
    }
    return 1
}

# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 19 - Particle Engine & Explosions (Gtk4Tcl)" \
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

set btnReset [gcl::button -label "Burst Explosion (Space)"]
$btnReset signal_connect "clicked" {} { reset_all_particles }

set btnPal [gcl::button -label "Color Palette (C)"]
$btnPal signal_connect "clicked" {} { cycle_palette }

set lbl [gcl::label -label ""]
rename $lbl .lbl

$ctrlBox add $btnReset
$ctrlBox add $btnPal
$ctrlBox add .lbl

$mainBox add $ctrlBox
update_status

$win configure -child $mainBox
$win show

# Initialize default projection matrix
set ::projection_matrix [graphene3d::perspective 45.0 1.307 0.1 100.0]

set _gp [gcl::get_ptr .gla]
set _wp [gcl::get_ptr $win]
gtk_ffi::call gtk_widget_set_focusable void pointer $_gp bool true
set _kc [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer $_gp pointer $_kc
gtk_ffi::signal_connect $_kc "key-pressed" {pointer uint uint uint} [list _key_handler]

after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $_wp]
gtk_ffi::add_tick_callback $_wp on_tick

gcl::mainLoop
