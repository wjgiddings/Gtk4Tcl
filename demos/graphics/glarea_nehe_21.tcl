#!/usr/bin/env tclsh
# NeHe Lesson 21: Lines, Sound & Grid Games
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# --- GL Constants ---
set ::GL_LINES 1

# --- State ---
for {set i 0} {$i < 11} {incr i} {
    for {set j 0} {$j < 11} {incr j} {
        set ::vline($i,$j) 0
        set ::hline($i,$j) 0
    }
}

for {set i 0} {$i < 9} {incr i} {
    set ::enemy($i,x) 0
    set ::enemy($i,y) 0
    set ::enemy($i,fx) 0
    set ::enemy($i,fy) 0
    set ::enemy($i,spin) 0.0
}

set ::hourglass(x) 0
set ::hourglass(y) 0
set ::hourglass(fx) 0
set ::hourglass(fy) 0
set ::hourglass(spin) 0.0

set ::player(x) 0
set ::player(y) 0
set ::player(fx) 0
set ::player(fy) 0
set ::player(spin) 0.0

set ::keys(LEFT) 0
set ::keys(RIGHT) 0
set ::keys(UP) 0
set ::keys(DOWN) 0

set ::filled 0
set ::gameover 0
set ::anti 1
set ::lives 5
set ::level 1
set ::level2 1
set ::stage 1
set ::delay 0
set ::adjust 3
set ::steps [list 1 2 4 5 10 20]

proc rand_int {max} {
    return [expr {int(rand() * $max)}]
}

proc reset_objects {} {
    set ::player(x) 0
    set ::player(y) 0
    set ::player(fx) 0
    set ::player(fy) 0

    set num [expr {$::stage * $::level}]
    if {$num > 9} { set num 9 }
    for {set i 0} {$i < $num} {incr i} {
        set ::enemy($i,x) [expr {5 + [rand_int 6]}]
        set ::enemy($i,y) [rand_int 11]
        set ::enemy($i,fx) [expr {$::enemy($i,x) * 60}]
        set ::enemy($i,fy) [expr {$::enemy($i,y) * 40}]
    }
}

proc reset_game {} {
    set ::gameover 0
    set ::filled 0
    set ::level 1
    set ::level2 1
    set ::stage 1
    set ::lives 5

    for {set i 0} {$i < 11} {incr i} {
        for {set j 0} {$j < 11} {incr j} {
            set ::hline($i,$j) 0
            set ::vline($i,$j) 0
        }
    }
    reset_objects
    update_status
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

    # Load Textures
    set dataDir [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson21/Data]]

    set ::texFont  [texture3d::load_texture [file join $dataDir "Font.bmp"]  linear 1]
    set ::texImage [texture3d::load_texture [file join $dataDir "Image.bmp"] linear 1]

    # Shaders
    set vsrc {
        layout (location = 0) in vec2 aPos;
        layout (location = 1) in vec4 aColor;
        layout (location = 2) in vec2 aTexCoord;

        uniform mat4 projection;
        uniform mat4 modelview;

        out vec4 Color;
        out vec2 TexCoord;

        void main() {
            gl_Position = projection * modelview * vec4(aPos, 0.0, 1.0);
            Color       = aColor;
            TexCoord    = aTexCoord;
        }
    }

    set fsrc {
        in vec4 Color;
        in vec2 TexCoord;
        out vec4 FragColor;

        uniform sampler2D ourTexture;
        uniform int useTexture;

        void main() {
            if (useTexture != 0) {
                FragColor = texture(ourTexture, TexCoord) * Color;
            } else {
                FragColor = Color;
            }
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
    set ::VAO [gcl::peek $vaoPtr 0 int]
    set ::VBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::VAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO

    set stride 32 ;# 8 floats * 4 bytes
    gcl::glVertexAttribPointer 0 2 $::GL_FLOAT 0 $stride 0   ;# pos (vec2)
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 4 $::GL_FLOAT 0 $stride 8   ;# color (vec4)
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 $stride 24  ;# tex (vec2)
    gcl::glEnableVertexAttribArray 2
    gcl::glBindVertexArray 0

    reset_objects
}

proc on_resize {area width height} {
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    gtk_ffi::call glViewport void int 0 int 0 int $width int $height

    # Orthographic Projection 0..640 (left..right), 0..480 (top..bottom)
    set mat [gcl::malloc 64]
    set rl 640.0
    set tb -480.0
    set m00 [expr {2.0 / $rl}]
    set m11 [expr {2.0 / $tb}]
    set m30 -1.0
    set m31 1.0

    set floats [list \
        $m00 0.0  0.0 0.0 \
        0.0  $m11 0.0 0.0 \
        0.0  0.0  1.0 0.0 \
        $m30 $m31 0.0 1.0 \
    ]
    for {set i 0} {$i < 16} {incr i} {
        gcl::poke $mat [expr {$i * 4}] float [lindex $floats $i]
    }
    if {[info exists ::projection_matrix]} {
        gcl::free $::projection_matrix
    }
    set ::projection_matrix $mat
}

# ---------------------------------------------------------------------------
proc draw_lines {verts r g b a {lineWidth 1.0}} {
    if {[llength $verts] == 0} return

    set rawData {}
    foreach {x y} $verts {
        lappend rawData $x $y $r $g $b $a 0.0 0.0
    }

    set dataPtr [gcl::carray::float $rawData]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $rawData] * 4}] $dataPtr 0x88E8
    gcl::carray::free $dataPtr

    set useTexLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "useTexture"]
    gtk_ffi::call glUniform1i void int $useTexLoc int 0

    gtk_ffi::call glLineWidth void float $lineWidth
    gcl::glDrawArrays $::GL_LINES 0 [expr {[llength $verts] / 2}]
}

proc draw_textured_quad {x y w h uMin vMin uMax vMax texId {r 1.0} {g 1.0} {b 1.0} {a 1.0}} {
    set rawData [list \
        $x $y                           $r $g $b $a  $uMin $vMin \
        [expr {$x+$w}] $y               $r $g $b $a  $uMax $vMin \
        [expr {$x+$w}] [expr {$y+$h}]   $r $g $b $a  $uMax $vMax \
        $x $y                           $r $g $b $a  $uMin $vMin \
        [expr {$x+$w}] [expr {$y+$h}]   $r $g $b $a  $uMax $vMax \
        $x [expr {$y+$h}]               $r $g $b $a  $uMin $vMax \
    ]

    set dataPtr [gcl::carray::float $rawData]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $rawData] * 4}] $dataPtr 0x88E8
    gcl::carray::free $dataPtr

    set useTexLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "useTexture"]
    gtk_ffi::call glUniform1i void int $useTexLoc int 1

    set texLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "ourTexture"]
    gtk_ffi::call glUniform1i void int $texLoc int 0
    gcl::glActiveTexture 0x84C0
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $texId

    gcl::glDrawArrays $::GL_TRIANGLES 0 6
}

# ---------------------------------------------------------------------------
proc on_render {area context} {
    if {![info exists ::VAO] || ![info exists ::projection_matrix]} return

    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    gtk_ffi::call glClearColor void float 0.0 float 0.0 float 0.0 float 1.0
    gtk_ffi::call glClear void uint 0x4100

    gtk_ffi::call glEnable void uint 0x0BE2   ;# GL_BLEND
    gtk_ffi::call glBlendFunc void uint 0x0302 uint 0x0303 ;# GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA

    gcl::glUseProgram $::prog
    gcl::glBindVertexArray $::VAO

    # Projection
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $::projection_matrix

    # Identity Modelview
    set identity [graphene3d::translate 0.0 0.0 0.0]
    set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set mvPtr [graphene3d::to_float $identity]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
    gcl::free $mvPtr
    graphene3d::free_matrix $identity

    # Check Grid Filled Status
    set ::filled 1

    # 1. Draw Grid Lines & Textured Filled Cells
    for {set i 0} {$i < 11} {incr i} {
        for {set j 0} {$j < 11} {incr j} {
            set l1 [expr {$i * 60}]
            set l2 [expr {$j * 40}]

            # Horizontal Line Segment
            if {$i < 10} {
                if {!$::hline($i,$j)} { set ::filled 0 }
                set color [expr {$::hline($i,$j) ? [list 1.0 1.0 1.0 1.0] : [list 0.0 0.5 1.0 1.0]}]
                lassign $color r g b a
                set lines [list [expr {20 + $l1}] [expr {70 + $l2}] [expr {80 + $l1}] [expr {70 + $l2}]]
                draw_lines $lines $r $g $b $a 2.0
            }

            # Vertical Line Segment
            if {$j < 10} {
                if {!$::vline($i,$j)} { set ::filled 0 }
                set color [expr {$::vline($i,$j) ? [list 1.0 1.0 1.0 1.0] : [list 0.0 0.5 1.0 1.0]}]
                lassign $color r g b a
                set lines [list [expr {20 + $l1}] [expr {70 + $l2}] [expr {20 + $l1}] [expr {110 + $l2}]]
                draw_lines $lines $r $g $b $a 2.0
            }

            # Textured Box Fill when all 4 surrounding lines traced
            if {$i < 10 && $j < 10} {
                if {$::hline($i,$j) && $::hline($i,[expr {$j+1}]) && \
                    $::vline($i,$j) && $::vline([expr {$i+1}],$j)} {
                    set uMin [expr {$i / 10.0}]
                    set vMin [expr {$j / 10.0}]
                    set uMax [expr {($i + 1) / 10.0}]
                    set vMax [expr {($j + 1) / 10.0}]
                    draw_textured_quad [expr {20 + $l1 + 1}] [expr {70 + $l2 + 1}] 58 38 \
                        $uMin $vMin $uMax $vMax $::texImage
                }
            }
        }
    }

    # 2. Draw Hourglass Item
    if {$::hourglass(fx) == 1} {
        set hx [expr {20.0 + ($::hourglass(x) * 60)}]
        set hy [expr {70.0 + ($::hourglass(y) * 40)}]
        set hLines [list \
            [expr {$hx - 5}] [expr {$hy - 5}] [expr {$hx + 5}] [expr {$hy + 5}] \
            [expr {$hx + 5}] [expr {$hy - 5}] [expr {$hx - 5}] [expr {$hy + 5}] \
        ]
        draw_lines $hLines 1.0 1.0 0.0 1.0 2.0
    }

    # 3. Draw Player Symbol (Green Spinning Cross)
    set px [expr {$::player(fx) + 20.0 + 30.0}]
    set py [expr {$::player(fy) + 70.0 + 20.0}]
    set pLines [list \
        [expr {$px - 6}] [expr {$py - 6}] [expr {$px + 6}] [expr {$px + 6}] \
        [expr {$px + 6}] [expr {$py - 6}] [expr {$px - 6}] [expr {$py + 6}] \
        [expr {$px - 8}] $py               [expr {$px + 8}] $py \
        $px              [expr {$py - 8}] $px              [expr {$py + 8}] \
    ]
    draw_lines $pLines 0.0 1.0 0.2 1.0 2.0

    # 4. Draw Enemy Symbols (Red Diamond Blades)
    set num [expr {$::stage * $::level}]
    if {$num > 9} { set num 9 }
    for {set i 0} {$i < $num} {incr i} {
        set ex [expr {$::enemy($i,fx) + 20.0 + 30.0}]
        set ey [expr {$::enemy($i,fy) + 70.0 + 20.0}]
        set eLines [list \
            $ex [expr {$ey - 8}] [expr {$ex - 8}] $ey \
            [expr {$ex - 8}] $ey $ex [expr {$ey + 8}] \
            $ex [expr {$ey + 8}] [expr {$ex + 8}] $ey \
            [expr {$ex + 8}] $ey $ex [expr {$ey - 8}] \
            [expr {$ex - 6}] [expr {$ey - 6}] [expr {$ex + 6}] [expr {$ey + 6}] \
            [expr {$ex + 6}] [expr {$ey - 6}] [expr {$ex - 6}] [expr {$ey + 6}] \
        ]
        draw_lines $eLines 1.0 0.2 0.2 1.0 2.0
    }

    gcl::glBindVertexArray 0
}

# ---------------------------------------------------------------------------
proc handle_game_logic {} {
    set step [lindex $::steps $::adjust]
    set num [expr {$::stage * $::level}]
    if {$num > 9} { set num 9 }

    if {!$::gameover} {
        # Enemy Pathfinding & Movement
        for {set i 0} {$i < $num} {incr i} {
            if {$::enemy($i,x) < $::player(x) && $::enemy($i,fy) == ($::enemy($i,y) * 40)} {
                incr ::enemy($i,x)
            }
            if {$::enemy($i,x) > $::player(x) && $::enemy($i,fy) == ($::enemy($i,y) * 40)} {
                incr ::enemy($i,x) -1
            }
            if {$::enemy($i,y) < $::player(y) && $::enemy($i,fx) == ($::enemy($i,x) * 60)} {
                incr ::enemy($i,y)
            }
            if {$::enemy($i,y) > $::player(y) && $::enemy($i,fx) == ($::enemy($i,x) * 60)} {
                incr ::enemy($i,y) -1
            }

            if {$::delay > (3 - $::level) && $::hourglass(fx) != 2} {
                set ::delay 0
                for {set j 0} {$j < $num} {incr j} {
                    if {$::enemy($j,fx) < ($::enemy($j,x) * 60)} { set ::enemy($j,fx) [expr {$::enemy($j,fx) + $step}] }
                    if {$::enemy($j,fx) > ($::enemy($j,x) * 60)} { set ::enemy($j,fx) [expr {$::enemy($j,fx) - $step}] }
                    if {$::enemy($j,fy) < ($::enemy($j,y) * 40)} { set ::enemy($j,fy) [expr {$::enemy($j,fy) + $step}] }
                    if {$::enemy($j,fy) > ($::enemy($j,y) * 40)} { set ::enemy($j,fy) [expr {$::enemy($j,fy) - $step}] }
                }
            }

            # Enemy Collision
            if {$::enemy($i,fx) == $::player(fx) && $::enemy($i,fy) == $::player(fy)} {
                incr ::lives -1
                if {$::lives <= 0} {
                    set ::gameover 1
                }
                reset_objects
                update_status
            }
        }

        # Player Controls & Grid Tracing
        if {$::keys(RIGHT) && $::player(x) < 10 && $::player(fx) == ($::player(x) * 60) && $::player(fy) == ($::player(y) * 40)} {
            set ::hline($::player(x),$::player(y)) 1
            incr ::player(x)
        }
        if {$::keys(LEFT) && $::player(x) > 0 && $::player(fx) == ($::player(x) * 60) && $::player(fy) == ($::player(y) * 40)} {
            incr ::player(x) -1
            set ::hline($::player(x),$::player(y)) 1
        }
        if {$::keys(DOWN) && $::player(y) < 10 && $::player(fx) == ($::player(x) * 60) && $::player(fy) == ($::player(y) * 40)} {
            set ::vline($::player(x),$::player(y)) 1
            incr ::player(y)
        }
        if {$::keys(UP) && $::player(y) > 0 && $::player(fx) == ($::player(x) * 60) && $::player(fy) == ($::player(y) * 40)} {
            incr ::player(y) -1
            set ::vline($::player(x),$::player(y)) 1
        }

        # Player Fine Position Smooth Step
        if {$::player(fx) < ($::player(x) * 60)} { set ::player(fx) [expr {$::player(fx) + $step}] }
        if {$::player(fx) > ($::player(x) * 60)} { set ::player(fx) [expr {$::player(fx) - $step}] }
        if {$::player(fy) < ($::player(y) * 40)} { set ::player(fy) [expr {$::player(fy) + $step}] }
        if {$::player(fy) > ($::player(y) * 40)} { set ::player(fy) [expr {$::player(fy) - $step}] }
    }

    # Grid Stage Clear Check
    if {$::filled} {
        incr ::stage
        if {$::stage > 3} {
            set ::stage 1
            incr ::level
            incr ::level2
            if {$::level > 3} {
                set ::level 3
                incr ::lives
                if {$::lives > 5} { set ::lives 5 }
            }
        }
        reset_objects
        for {set i 0} {$i < 11} {incr i} {
            for {set j 0} {$j < 11} {incr j} {
                if {$i < 10} { set ::hline($i,$j) 0 }
                if {$j < 10} { set ::vline($i,$j) 0 }
            }
        }
        update_status
    }

    incr ::delay
}

proc on_tick {widget frame_clock} {
    handle_game_logic
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
    return 1
}

# ---------------------------------------------------------------------------
proc update_status {} {
    set antiStr [expr {$::anti ? "ON" : "OFF"}]
    set stateStr [expr {$::gameover ? "GAME OVER (Space to restart)" : "Active"}]
    if {[info commands .lbl] ne ""} {
        .lbl configure -label "Level: $::level2 | Stage: $::stage | Lives: $::lives | Status: $stateStr"
    }
}

proc toggle_anti {} {
    set ::anti [expr {!$::anti}]
    update_status
}

proc show_help {} {
    set msg "GRID RUNNER (NeHe Lesson 21) INSTRUCTIONS\n\n\
• Objective: Move your green player icon across all grid lines to complete each box.\n\
• Filling Boxes: Tracing all 4 sides of a grid square unlocks the tile image underneath!\n\
• Clear the Grid: Enclose every grid box to advance to the next level and stage.\n\n\
CONTROLS:\n\
• Arrow Keys: Move Player (Up, Down, Left, Right)\n\
• Space: Reset / Start New Game\n\
• A: Toggle Line Antialiasing (Smooth vs Sharp)\n\
• H: Show this Help window\n\
• ESC: Exit Game\n\n\
HAZARDS & ITEMS:\n\
• Red Diamond Blades (Enemies): Avoid them! They track your movement.\n\
• Yellow Hourglass: Appears randomly. Move onto it to temporarily freeze all enemies!"

    gcl::dialog -title "Grid Runner - Instructions" -text $msg
}

proc _key_handler {ctrl keyval keycode state} {
    switch $keyval {
        65361 { set ::keys(LEFT) 1;  set ::keys(RIGHT) 0; set ::keys(UP) 0; set ::keys(DOWN) 0 } ;# Left
        65363 { set ::keys(RIGHT) 1; set ::keys(LEFT) 0;  set ::keys(UP) 0; set ::keys(DOWN) 0 } ;# Right
        65362 { set ::keys(UP) 1;    set ::keys(DOWN) 0;  set ::keys(LEFT) 0; set ::keys(RIGHT) 0 } ;# Up
        65364 { set ::keys(DOWN) 1;  set ::keys(UP) 0;    set ::keys(LEFT) 0; set ::keys(RIGHT) 0 } ;# Down
        32    { reset_game }                                                                      ;# Space
        97 - 65   { toggle_anti }                                                                 ;# 'a' / 'A'
        104 - 72  { show_help }                                                                   ;# 'h' / 'H'
        65307 { exit }                                                                            ;# ESC
    }
    return 1
}

# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 21 - Grid Runner & Line Antialiasing (Gtk4Tcl)" \
    -width 680 -height 560]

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

set btnReset [gcl::button -label "New Game (Space)"]
$btnReset signal_connect "clicked" {} { reset_game }

set btnAnti [gcl::button -label "Antialiasing (A)"]
$btnAnti signal_connect "clicked" {} { toggle_anti }

set btnHelp [gcl::button -label "Help (H)"]
$btnHelp signal_connect "clicked" {} { show_help }

set lbl [gcl::label -label ""]
rename $lbl .lbl

$ctrlBox add $btnReset
$ctrlBox add $btnAnti
$ctrlBox add $btnHelp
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
