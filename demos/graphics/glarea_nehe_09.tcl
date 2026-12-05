#!/usr/bin/env tclsh
# NeHe Lesson 09: Moving Bitmaps in 3D Space (Starfield)
# Ported from Tcl3D to GTK4/Modern OpenGL

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]

# --- State ---
set ::NUM_STARS 50
set ::zoom     -15.0
set ::tilt      90.0
set ::spin      0.0
set ::twinkle   0

# Initialise star data  (angle dist r g b)
for {set i 0} {$i < $::NUM_STARS} {incr i} {
    set ::star($i,angle) 0.0
    set ::star($i,dist)  [expr {(double($i) / double($::NUM_STARS)) * 5.0}]
    set ::star($i,r)     [expr {int(rand() * 256)}]
    set ::star($i,g)     [expr {int(rand() * 256)}]
    set ::star($i,b)     [expr {int(rand() * 256)}]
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

proc load_texture {file} {
    set pbuf [gtk_ffi::call gdk_pixbuf_new_from_file pointer string $file pointer 0]
    if {$pbuf == 0} { error "Cannot load $file" }
    set w   [gtk_ffi::call gdk_pixbuf_get_width  int pointer $pbuf]
    set h   [gtk_ffi::call gdk_pixbuf_get_height int pointer $pbuf]
    set ch  [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $pbuf]
    set px  [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $pbuf]
    set fmt [expr {$ch == 4 ? 0x1908 : 0x1907}]

    set idPtr [gcl::malloc 4]
    gtk_ffi::call glGenTextures void int 1 pointer $idPtr
    set id [gcl::peek $idPtr 0 int]
    gcl::free $idPtr

    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $id
    gtk_ffi::call glTexParameteri void uint 0x0DE1 uint 0x2801 int 0x2601  ;# MIN LINEAR
    gtk_ffi::call glTexParameteri void uint 0x0DE1 uint 0x2800 int 0x2601  ;# MAG LINEAR
    gtk_ffi::call glTexImage2D void uint 0x0DE1 int 0 int $fmt \
        int $w int $h int 0 uint $fmt uint 0x1401 pointer $px
    gtk_ffi::call g_object_unref void pointer $pbuf
    return $id
}

# ---------------------------------------------------------------------------
proc on_realize {area} {
    $area make_current

    # Detect GLSL version
    set ptr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set glver ""
    if {$ptr != 0} { set glver [gtk_ffi::call g_strdup string pointer $ptr] }
    set ::glsl_prefix [expr {[string match "*ES*" $glver] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Load star texture
    set texFile [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson09/Data/Star.bmp]]
    set ::starTex [load_texture $texFile]

    # ------- Vertex Shader -------
    # Each star is a screen-aligned quad.  We pass position+colour as
    # per-instance data built CPU-side each frame into a single VBO.
    # Layout: x y z r g b u v  (8 floats per vertex, 6 verts per star)
    set vsrc {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec3 aColor;
        layout (location = 2) in vec2 aTexCoord;

        uniform mat4 projection;
        uniform mat4 modelview;

        out vec2 TexCoord;
        out vec3 StarColor;

        void main() {
            gl_Position = projection * modelview * vec4(aPos, 1.0);
            TexCoord    = aTexCoord;
            StarColor   = aColor;
        }
    }

    # ------- Fragment Shader -------
    set fsrc {
        in vec2 TexCoord;
        in vec3 StarColor;
        out vec4 FragColor;
        uniform sampler2D ourTexture;
        void main() {
            vec4 tex = texture(ourTexture, TexCoord);
            FragColor = vec4(StarColor, 1.0) * tex;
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

    # VAO / VBO — we'll upload fresh vertex data every frame (dynamic draw)
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::StarVAO [gcl::peek $vaoPtr 0 int]
    set ::StarVBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::StarVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::StarVBO

    set stride 32 ;# 8 floats * 4 bytes
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0   ;# pos
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 $stride 12  ;# colour
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 $stride 24  ;# uv
    gcl::glEnableVertexAttribArray 2

    # Blending: additive (GL_SRC_ALPHA GL_ONE) like the original NeHe lesson
    # Use Separate so framebuffer alpha stays 1.0 (no grey GTK bg)
    gtk_ffi::call glBlendFuncSeparate void uint 0x0302 uint 1 uint 0 uint 1
    gtk_ffi::call glEnable void uint 0x0BE2   ;# GL_BLEND

    # No depth buffer needed — stars are transparent quads
    gtk_ffi::call glDisable void uint 0x0B71  ;# GL_DEPTH_TEST
}

# Build a billboard quad for one star at a given world position and colour.
# Returns 6 * 8 floats (two triangles).
proc star_quad {x y z r g b size} {
    set h [expr {$size * 0.5}]
    set rf [expr {$r / 255.0}]
    set gf [expr {$g / 255.0}]
    set bf [expr {$b / 255.0}]
    # Two triangles forming a quad. Positions are in WORLD space; the vertex
    # shader applies projection*modelview, so we need to pre-rotate the quad
    # to face the camera.  We take the simpler NeHe approach: stars are drawn
    # at their world position with a small fixed offset in the view-plane
    # (just offsets in X/Y since after our tilt/rotate the view IS roughly xy).
    return [list \
        [expr {$x-$h}] [expr {$y-$h}] $z  $rf $gf $bf  0.0 0.0 \
        [expr {$x+$h}] [expr {$y-$h}] $z  $rf $gf $bf  1.0 0.0 \
        [expr {$x+$h}] [expr {$y+$h}] $z  $rf $gf $bf  1.0 1.0 \
        [expr {$x-$h}] [expr {$y-$h}] $z  $rf $gf $bf  0.0 0.0 \
        [expr {$x+$h}] [expr {$y+$h}] $z  $rf $gf $bf  1.0 1.0 \
        [expr {$x-$h}] [expr {$y+$h}] $z  $rf $gf $bf  0.0 1.0 \
    ]
}

proc on_render {area context} {
    $area make_current

    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear $::GL_COLOR_BUFFER_BIT

    gcl::glUseProgram $::prog

    # Projection
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set projPtr [graphene3d::to_float $::projection_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr

    # Bind star texture
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::starTex
    gcl::glBindVertexArray $::StarVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::StarVBO

    # Build and draw each star individually (matching NeHe's per-star transform)
    for {set loop 0} {$loop < $::NUM_STARS} {incr loop} {
        # Per-star modelview: zoom -> tilt -> spin by angle -> translate out -> un-spin -> un-tilt
        set tZoom  [graphene3d::translate 0.0 0.0 $::zoom]
        set rTilt  [graphene3d::rotate $::tilt 1.0 0.0 0.0]
        set rAngle [graphene3d::rotate $::star($loop,angle) 0.0 1.0 0.0]
        set tDist  [graphene3d::translate $::star($loop,dist) 0.0 0.0]
        set rUnAng [graphene3d::rotate [expr {-$::star($loop,angle)}] 0.0 1.0 0.0]
        set rUnTlt [graphene3d::rotate [expr {-$::tilt}] 1.0 0.0 0.0]
        set rSpin  [graphene3d::rotate $::spin 0.0 0.0 1.0]

        # Compose: zoom * tilt * angle * dist * un-angle * un-tilt * spin
        # Remember: graphene_matrix_multiply(a,b) = b*a in math
        set m1 [graphene3d::multiply $rTilt  $tZoom]
        set m2 [graphene3d::multiply $rAngle $m1]
        set m3 [graphene3d::multiply $tDist  $m2]
        set m4 [graphene3d::multiply $rUnAng $m3]
        set m5 [graphene3d::multiply $rUnTlt $m4]
        set mv [graphene3d::multiply $rSpin  $m5]

        set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
        set mvPtr [graphene3d::to_float $mv]
        gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
        gcl::free $mvPtr

        # Upload a simple centred unit quad; colour comes from the star
        set r $::star($loop,r); set g $::star($loop,g); set b $::star($loop,b)

        # Optional twinkle: draw complementary-star underneath
        if {$::twinkle} {
            set ind [expr {$::NUM_STARS - $loop - 1}]
            set verts [star_quad 0 0 0 \
                $::star($ind,r) $::star($ind,g) $::star($ind,b) 1.0]
            set dataPtr [gcl::carray::float $verts]
            gcl::glBufferData $::GL_ARRAY_BUFFER \
                [expr {[llength $verts] * 4}] $dataPtr 0x88E8 ;# GL_DYNAMIC_DRAW
            gcl::carray::free $dataPtr
            gcl::glDrawArrays $::GL_TRIANGLES 0 6
        }

        # Draw the star itself
        set verts [star_quad 0 0 0 $r $g $b 1.0]
        set dataPtr [gcl::carray::float $verts]
        gcl::glBufferData $::GL_ARRAY_BUFFER \
            [expr {[llength $verts] * 4}] $dataPtr 0x88E8 ;# GL_DYNAMIC_DRAW
        gcl::carray::free $dataPtr
        gcl::glDrawArrays $::GL_TRIANGLES 0 6

        # Free matrices
        foreach mat [list $tZoom $rTilt $rAngle $tDist $rUnAng $rUnTlt $rSpin \
                          $m1 $m2 $m3 $m4 $m5 $mv] {
            graphene3d::free_matrix $mat
        }

        # Update star state
        set ::spin [expr {$::spin + 0.01}]
        set ::star($loop,angle) [expr {$::star($loop,angle) + double($loop) / double($::NUM_STARS)}]
        set ::star($loop,dist)  [expr {$::star($loop,dist) - 0.01}]
        if {$::star($loop,dist) < 0.0} {
            set ::star($loop,dist) [expr {$::star($loop,dist) + 5.0}]
            set ::star($loop,r)    [expr {int(rand() * 256)}]
            set ::star($loop,g)    [expr {int(rand() * 256)}]
            set ::star($loop,b)    [expr {int(rand() * 256)}]
        }
    }
    return 1
}

proc on_resize {area width height} {
    if {$height == 0} { set height 1 }
    if {[info exists ::projection_matrix]} { graphene3d::free_matrix $::projection_matrix }
    set ::projection_matrix [graphene3d::perspective 45.0 \
        [expr {double($width)/double($height)}] 0.1 100.0]
}

# ---------------------------------------------------------------------------
proc _key_handler {controller keyval keycode state} {
    switch -- $keyval {
        116 { ;# t — toggle twinkle
            set ::twinkle [expr {$::twinkle ? 0 : 1}]
            puts "Twinkle: [expr {$::twinkle ? {ON} : {OFF}}]"
        }
        65362 { set ::tilt [expr {$::tilt - 1.0}] }   ;# Up
        65364 { set ::tilt [expr {$::tilt + 1.0}] }   ;# Down
        100   { set ::zoom [expr {$::zoom - 0.5}]  }   ;# d — zoom out
        105   { set ::zoom [expr {$::zoom + 0.5}]  }   ;# i — zoom in
        65307 { exit }
    }
}

# ---------------------------------------------------------------------------
set ::projection_matrix [graphene3d::perspective 45.0 1.333 0.1 100.0]

set win [gcl::window \
    -title "NeHe Lesson 09: Moving Bitmaps in 3D Space" \
    -width 640 -height 480]

set box [gcl::box -orientation 1]

proc _nehe09_key {ctrl k kc st} { _key_handler $ctrl $k $kc $st }
set _wp [gcl::get_ptr $win]
set _kc [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_event_controller_set_propagation_phase void pointer $_kc int 1
gtk_ffi::call gtk_widget_add_controller void pointer $_wp pointer $_kc
gtk_ffi::signal_connect $_kc "key-pressed" {pointer uint uint uint} [list _nehe09_key]
unset _wp _kc

set gla [gcl::glArea \
    -autoRender 1 \
    -onRender  "on_render %W %0" \
    -onRealize "on_realize %W" \
    -onResize  "on_resize %W %1 %2" \
    -vexpand 1 -hexpand 1]
rename $gla .gla
$box add .gla

$win configure -child $box
$win show

proc animate {} {
    if {[info commands .gla] ne ""} { .gla queue_render; after 16 animate }
}
after 16 animate
gcl::mainLoop
