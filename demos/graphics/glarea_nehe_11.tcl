#!/usr/bin/env tclsh
# NeHe Lesson 11: Flag Effect (Waving Texture)
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# --- State ---
set ::xrot 0.0
set ::yrot 0.0
set ::zrot 0.0
set ::time_sec 0.0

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
    $area make_current
    gtk_ffi::call glEnable void uint 0x0B71 ;# GL_DEPTH_TEST

    # Detect GLSL version
    set ptr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set glver ""
    if {$ptr != 0} { set glver [gtk_ffi::call g_strdup string pointer $ptr] }
    set ::glsl_prefix [expr {[string match "*ES*" $glver] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Load Tim.bmp texture
    set texFile [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson11/Data/Tim.bmp]]
    set ::flagTex [texture3d::load_texture $texFile linear 0]

    # Vertex Shader (Classic position + texcoord pass-through)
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

    # Fragment Shader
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

    # Initialize 45x45 point grid Z values matching NeHe 11
    # points(x,y,0) = x/5.0 - 4.5
    # points(x,y,1) = y/5.0 - 4.5
    # points(x,y,2) = sin((((x/5.0)*40.0)/360.0)*3.141592654*2.0)
    for {set x 0} {$x < 45} {incr x} {
        for {set y 0} {$y < 45} {incr y} {
            set ::points($x,$y,0) [expr {double(($x / 5.0) - 4.5)}]
            set ::points($x,$y,1) [expr {double(($y / 5.0) - 4.5)}]
            set ::points($x,$y,2) [expr {double(sin(((($x / 5.0) * 40.0) / 360.0) * 3.141592654 * 2.0))}]
        }
    }

    # Build VAO & VBO for dynamic streaming (44x44 quads = 1936 quads = 11616 vertices)
    # Stride = 5 floats (x, y, z, u, v) = 20 bytes
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::vao [gcl::peek $vaoPtr 0 int]
    set ::vbo [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::vao
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::vbo

    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 20 0   ;# pos (x,y,z)
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 2 $::GL_FLOAT 0 20 12  ;# tex (u,v)
    gcl::glEnableVertexAttribArray 1

    gcl::glBindVertexArray 0

    # Start animation loop
    after 16 animate
}

proc animate {} {
    set ::xrot [expr {fmod($::xrot + 0.3, 360.0)}]
    set ::yrot [expr {fmod($::yrot + 0.2, 360.0)}]
    set ::zrot [expr {fmod($::zrot + 0.4, 360.0)}]

    # NeHe 11 Cycle/Wiggle mesh points along columns:
    # Shift z coordinates left by 1 column
    for {set y 0} {$y < 45} {incr y} {
        set hold $::points(0,$y,2)
        for {set x 0} {$x < 44} {incr x} {
            set ::points($x,$y,2) $::points([expr {$x + 1}],$y,2)
        }
        set ::points(44,$y,2) $hold
    }

    if {[info commands .gla] ne ""} {
        .gla queue_render
        after 16 animate
    }
}

proc on_render {area context} {
    $area make_current

    set w [$area width]
    set h [$area height]
    if {$h == 0} { set h 1 }

    gcl::glViewport 0 0 $w $h
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]

    gcl::glUseProgram $::prog

    # Projection
    set pmat [graphene3d::perspective 45.0 [expr {double($w)/double($h)}] 0.1 100.0]
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set projPtr [graphene3d::to_float $pmat]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr
    graphene3d::free_matrix $pmat

    # Modelview: Translate -12 on Z, then rotate X, Y, Z
    set tmat [graphene3d::translate 0.0 0.0 -12.0]
    set rx   [graphene3d::rotate $::xrot 1.0 0.0 0.0]
    set ry   [graphene3d::rotate $::yrot 0.0 1.0 0.0]
    set rz   [graphene3d::rotate $::zrot 0.0 0.0 1.0]

    set r1   [graphene3d::multiply $rx $ry]
    set r2   [graphene3d::multiply $r1 $rz]
    set mv   [graphene3d::multiply $r2 $tmat]

    set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set mvPtr [graphene3d::to_float $mv]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
    gcl::free $mvPtr

    foreach mat [list $tmat $rx $ry $rz $r1 $r2 $mv] {
        graphene3d::free_matrix $mat
    }

    # Rebuild mesh vertex array from current ::points
    set meshData {}
    for {set x 0} {$x < 44} {incr x} {
        for {set y 0} {$y < 44} {incr y} {
            set x1 [expr {$x + 1}]
            set y1 [expr {$y + 1}]

            set u0 [expr {double($x) / 44.0}]
            set v0 [expr {double($y) / 44.0}]
            set u1 [expr {double($x1) / 44.0}]
            set v1 [expr {double($y1) / 44.0}]

            # Triangle 1
            lappend meshData $::points($x,$y,0)  $::points($x,$y,1)  $::points($x,$y,2)  $u0 $v0
            lappend meshData $::points($x,$y1,0) $::points($x,$y1,1) $::points($x,$y1,2) $u0 $v1
            lappend meshData $::points($x1,$y1,0) $::points($x1,$y1,1) $::points($x1,$y1,2) $u1 $v1

            # Triangle 2
            lappend meshData $::points($x,$y,0)  $::points($x,$y,1)  $::points($x,$y,2)  $u0 $v0
            lappend meshData $::points($x1,$y1,0) $::points($x1,$y1,1) $::points($x1,$y1,2) $u1 $v1
            lappend meshData $::points($x1,$y,0) $::points($x1,$y,1) $::points($x1,$y,2) $u1 $v0
        }
    }

    gcl::glBindVertexArray $::vao
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::vbo

    set dataPtr [gcl::carray::float $meshData]
    gcl::glBufferData $::GL_ARRAY_BUFFER \
        [expr {[llength $meshData] * 4}] $dataPtr 0x88E8 ;# GL_DYNAMIC_DRAW
    gcl::carray::free $dataPtr

    # Bind Texture
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::flagTex

    # Draw Flag Mesh
    gcl::glDrawArrays $::GL_TRIANGLES 0 [expr {[llength $meshData] / 5}]
    gcl::glBindVertexArray 0
}

# ---------------------------------------------------------------------------
# Key Handler
# ---------------------------------------------------------------------------
proc _key_handler {controller keyval keycode state} {
    switch $keyval {
        65361 { set ::yrot [expr {$::yrot - 2.0}] } ;# Left
        65363 { set ::yrot [expr {$::yrot + 2.0}] } ;# Right
        65362 { set ::xrot [expr {$::xrot - 2.0}] } ;# Up
        65364 { set ::xrot [expr {$::xrot + 2.0}] } ;# Down
        65365 { set ::zrot [expr {$::zrot - 2.0}] } ;# PageUp
        65366 { set ::zrot [expr {$::zrot + 2.0}] } ;# PageDown
        65307 { exit }
    }
    if {[info commands .gla] ne ""} { .gla queue_render }
    return 1
}

# ---------------------------------------------------------------------------
# Main Window setup
# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 11 - Flag Effect (Gtk4Tcl)" \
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
proc _nehe11_key {ctrl k kc st} { _key_handler $ctrl $k $kc $st; return 1 }

set _gp [gcl::get_ptr .gla]
set _wp [gcl::get_ptr $win]
gtk_ffi::call gtk_widget_set_focusable void pointer $_gp bool true
set _kc [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer $_gp pointer $_kc
gtk_ffi::signal_connect $_kc "key-pressed" {pointer uint uint uint} [list _nehe11_key]

# Ensure window gets focus for key capture
after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $_wp]
