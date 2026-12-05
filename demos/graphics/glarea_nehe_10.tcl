#!/usr/bin/env tclsh
# NeHe Lesson 10: Loading and Moving Through a 3D World
# Ported from Tcl3D to GTK4/Modern OpenGL

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# --- Camera state ---
set ::xpos       0.0
set ::zpos       0.0
set ::yrot       0.0          ;# heading (degrees)
set ::walkbias   0.0          ;# bobbing offset
set ::walkbiasangle 0.0
set ::lookupdown 0.0
set ::filter     1            ;# texture filter index
set ::blend      0

set ::DATA_DIR [file normalize [file join \
    /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
    tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson10/Data]]

# ---------------------------------------------------------------------------
# Parse World.txt into triangles
proc setup_world {filename} {
    set fh [open $filename r]
    # Skip comment/blank lines, find NUMPOLLIES
    while {[gets $fh line] >= 0} {
        set line [string trim $line]
        if {[string match "NUMPOLLIES*" $line]} {
            scan $line "NUMPOLLIES %d" ::numTriangles
            break
        }
    }
    set ::worldVerts {}
    for {set i 0} {$i < $::numTriangles} {incr i} {
        for {set v 0} {$v < 3} {incr v} {
            # Read non-blank, non-comment lines
            while {[gets $fh line] >= 0} {
                set line [string trim $line]
                if {$line ne "" && ![string match "//*" $line]} break
            }
            if {[scan $line "%f %f %f %f %f" x y z u vv] == 5} {
                lappend ::worldVerts $x $y $z $u $vv
            }
        }
    }
    close $fh
    puts "World loaded: $::numTriangles triangles, [expr {[llength $::worldVerts]/5}] vertices"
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
    $area make_current
    gcl::glEnable $::GL_DEPTH_TEST

    # Detect GLSL version
    set ptr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set glver ""
    if {$ptr != 0} { set glver [gtk_ffi::call g_strdup string pointer $ptr] }
    set ::glsl_prefix [expr {[string match "*ES*" $glver] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Load mud texture (3 filter variants)
    set mudFile [file join $::DATA_DIR Mud.bmp]
    set ::tex(0) [texture3d::load_texture $mudFile nearest 0]
    set ::tex(1) [texture3d::load_texture $mudFile linear  0]
    set ::tex(2) [texture3d::load_texture $mudFile linear  1]

    # Blending (used when ::blend == 1)
    gtk_ffi::call glBlendFuncSeparate void uint 0x0302 uint 0x0303 uint 0 uint 1

    # Shaders — simple textured pass-through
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
        in  vec2 TexCoord;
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

    # Upload world geometry to VBO (static — it never changes)
    # Layout: x y z u v  (5 floats, 20 bytes stride)
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::WorldVAO [gcl::peek $vaoPtr 0 int]
    set ::WorldVBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::WorldVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::WorldVBO

    set dataPtr [gcl::carray::float $::worldVerts]
    gcl::glBufferData $::GL_ARRAY_BUFFER \
        [expr {[llength $::worldVerts] * 4}] $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr

    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 20 0   ;# position
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 2 $::GL_FLOAT 0 20 12  ;# texcoord
    gcl::glEnableVertexAttribArray 1
}

# ---------------------------------------------------------------------------
proc on_render {area context} {
    $area make_current

    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]

    # Blending toggle
    if {$::blend} {
        gtk_ffi::call glEnable  void uint 0x0BE2
    } else {
        gtk_ffi::call glDisable void uint 0x0BE2
    }

    gcl::glUseProgram $::prog

    # Upload projection
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set projPtr [graphene3d::to_float $::projection_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr

    # Build camera modelview matching original NeHe order:
    # graphene_matrix_multiply(a,b) = b*a, so:
    #   multiply(rYaw, rPitch) = R_pitch * R_yaw
    #   multiply(tCam, m1)     = R_pitch * R_yaw * T
    set sceneroty [expr {360.0 - $::yrot}]
    set rPitch [graphene3d::rotate $::lookupdown 1.0 0.0 0.0]
    set rYaw   [graphene3d::rotate $sceneroty   0.0 1.0 0.0]
    set tCam   [graphene3d::translate \
        [expr {-$::xpos}] \
        [expr {-$::walkbias - 0.25}] \
        [expr {-$::zpos}]]

    set m1 [graphene3d::multiply $rYaw   $rPitch]
    set mv [graphene3d::multiply $tCam   $m1]

    set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set mvPtr [graphene3d::to_float $mv]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
    gcl::free $mvPtr

    foreach mat [list $rPitch $rYaw $tCam $m1 $mv] {
        graphene3d::free_matrix $mat
    }

    # Draw world
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::tex($::filter)
    gcl::glBindVertexArray $::WorldVAO
    gcl::glDrawArrays $::GL_TRIANGLES 0 [expr {$::numTriangles * 3}]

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
    set piover180 0.0174532925
    switch -- $keyval {
        98  { ;# b — toggle blending
            set ::blend [expr {$::blend ? 0 : 1}]
            puts "Blending: [expr {$::blend ? {ON} : {OFF}}]"
        }
        102 { ;# f — cycle filter
            set ::filter [expr {($::filter + 1) % 3}]
            puts "Filter: $::filter"
        }
        65362 { ;# Up — walk forward
            set ::xpos [expr {$::xpos - sin($::yrot * $piover180) * 0.05}]
            set ::zpos [expr {$::zpos - cos($::yrot * $piover180) * 0.05}]
            set ::walkbiasangle [expr {$::walkbiasangle + 10.0}]
            if {$::walkbiasangle > 359.0} { set ::walkbiasangle [expr {$::walkbiasangle - 360.0}] }
            set ::walkbias [expr {sin($::walkbiasangle * $piover180) / 20.0}]
        }
        65364 { ;# Down — walk backward
            set ::xpos [expr {$::xpos + sin($::yrot * $piover180) * 0.05}]
            set ::zpos [expr {$::zpos + cos($::yrot * $piover180) * 0.05}]
            set ::walkbiasangle [expr {$::walkbiasangle - 10.0}]
            if {$::walkbiasangle < 1.0} { set ::walkbiasangle [expr {$::walkbiasangle + 360.0}] }
            set ::walkbias [expr {sin($::walkbiasangle * $piover180) / 20.0}]
        }
        65363 {
            # Right — turn right
            set ::yrot [expr {$::yrot - 1.5}]
        }
        65361 {
            # Left — turn left
            set ::yrot [expr {$::yrot + 1.5}]
        }
        65365 {
            # PgUp — look up
            set ::lookupdown [expr {$::lookupdown - 1.0}]
        }
        65366 {
            # PgDn — look down
            set ::lookupdown [expr {$::lookupdown + 1.0}]
        }
        65307 { exit }
    }
    # Redraw after every key event
    if {[info commands .gla] ne ""} { .gla queue_render }
}

# ---------------------------------------------------------------------------
# Load world data before creating window
setup_world [file join $::DATA_DIR World.txt]

set ::projection_matrix [graphene3d::perspective 45.0 1.333 0.1 100.0]

set win [gcl::window \
    -title "NeHe Lesson 10: Moving Through a 3D World" \
    -width 640 -height 480]

proc show_help {} {
    set dlg [gcl::window -title "Help" -width 300 -height 200]
    set box [gtk_ffi::call gtk_box_new pointer uint 1 int 20] ;# VERTICAL, spacing 20
    
    set msg "Keyboard Controls:\nUP/DOWN: Walk Forward/Backward\nLEFT/RIGHT: Turn Left/Right\nPgUp/PgDn: Look Up/Down\nB: Toggle Blending\nF: Cycle Filters\nESC: Quit"
    set lbl [gtk_ffi::call gtk_label_new pointer string $msg]
    gtk_ffi::call gtk_box_append void pointer $box pointer $lbl
    
    $dlg configure -child $box
    
    gtk_ffi::call gtk_window_set_transient_for void pointer [gcl::get_ptr $dlg] pointer [gcl::get_ptr $::win]
    gtk_ffi::call gtk_window_set_modal void pointer [gcl::get_ptr $dlg] bool true
    
    $dlg show
}

set header [gtk_ffi::call gtk_header_bar_new pointer]
gtk_ffi::call gtk_window_set_titlebar void pointer [gcl::get_ptr $::win] pointer $header

set help_btn [gtk_ffi::call gtk_button_new_with_label pointer string "Help"]
gtk_ffi::call gtk_widget_set_focusable void pointer $help_btn bool false
gtk_ffi::call gtk_header_bar_pack_end void pointer $header pointer $help_btn
proc _on_help {btn} { show_help; return 0 }
gtk_ffi::signal_connect $help_btn "clicked" {pointer} [list _on_help]

set box [gcl::box -orientation 1]

proc _nehe10_key {ctrl k kc st} { _key_handler $ctrl $k $kc $st; return 1 }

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

# Attach key controller to the GtkGLArea (matching working pong/asteroids pattern):
# - Controller on the interactive widget (GtkGLArea)
# - grab_focus on the WINDOW so GTK4 routes WM focus → first focusable child
# - Return 1 from handler so GTK4's built-in focus navigation can't consume the event
set _gp [gcl::get_ptr .gla]
set _wp [gcl::get_ptr $win]
set _kc [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_event_controller_set_propagation_phase void pointer $_kc uint 1 ;# GTK_PHASE_CAPTURE
gtk_ffi::call gtk_widget_add_controller void pointer $_wp pointer $_kc
gtk_ffi::signal_connect $_kc "key-pressed" {pointer uint uint uint} [list _nehe10_key]
# Delay grab_focus until after the event loop has processed the window map
after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $_wp]
unset _gp _wp _kc

# Trigger an initial render so the world is visible before any key is pressed
proc animate {} {
    if {[info commands .gla] ne ""} { .gla queue_render; after 16 animate }
}
after 16 animate
gcl::mainLoop
