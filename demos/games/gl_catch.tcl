#!/usr/bin/tclsh
# gl_catch.tcl - 3D Bucket Catch Game

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Game State ---
set score 0
set items_dropped 0
set max_items 20

set paddle_x 0.0
set ball_x 0.0
set ball_y 15.0
set ball_dy -0.2
set ball_type 0 ;# 0: Cube, 1: Pyramid
set ball_rot_x 0.0
set ball_rot_y 0.0

set game_over 0
set game_started 0

# --- GL State ---
set program 0
set vbo 0
set vao 0
set gla ""

set ::GL_VERTEX_SHADER 0x8B31
set ::GL_FRAGMENT_SHADER 0x8B30
set ::GL_ARRAY_BUFFER 0x8892
set ::GL_STATIC_DRAW 0x88E4
set ::GL_COLOR_BUFFER_BIT 0x00004000
set ::GL_DEPTH_BUFFER_BIT 0x00000100
set ::GL_DEPTH_TEST 0x0B71
set ::GL_CULL_FACE 0x0B44
set ::GL_TRIANGLES 0x0004
set ::GL_FLOAT 0x1406

set v_shader_src {
    #version 300 es
    precision mediump float;
    layout(location = 0) in vec3 position;
    layout(location = 1) in vec3 color;
    uniform mat4 mvp;
    uniform vec3 tintColor;
    out vec3 vColor;
    void main() {
        gl_Position = mvp * vec4(position, 1.0);
        vColor = color * tintColor;
    }
}

set f_shader_src {
    #version 300 es
    precision mediump float;
    in vec3 vColor;
    out vec4 fragColor;
    void main() {
        fragColor = vec4(vColor, 1.0);
    }
}

proc init_gl {area_ptr} {
    global program vbo vao v_shader_src f_shader_src
    
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $v_shader_src
    gcl::glCompileShader $vs
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $f_shader_src
    gcl::glCompileShader $fs
    
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram $program
    
    set vao_ptr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vao_ptr
    set vao [gcl::peek $vao_ptr 0 int]
    gcl::free $vao_ptr
    gcl::glBindVertexArray $vao
    
    # 36 Verts for Cube
    set cube_data {
        -1.0 -1.0  1.0   1.0 0.2 0.2   1.0 -1.0  1.0   1.0 0.2 0.2   1.0  1.0  1.0   1.0 0.2 0.2
        -1.0 -1.0  1.0   1.0 0.2 0.2   1.0  1.0  1.0   1.0 0.2 0.2  -1.0  1.0  1.0   1.0 0.2 0.2
        -1.0 -1.0 -1.0   0.2 1.0 0.2  -1.0  1.0 -1.0   0.2 1.0 0.2   1.0  1.0 -1.0   0.2 1.0 0.2
        -1.0 -1.0 -1.0   0.2 1.0 0.2   1.0  1.0 -1.0   0.2 1.0 0.2   1.0 -1.0 -1.0   0.2 1.0 0.2
        -1.0  1.0 -1.0   0.2 0.2 1.0  -1.0  1.0  1.0   0.2 0.2 1.0   1.0  1.0  1.0   0.2 0.2 1.0
        -1.0  1.0 -1.0   0.2 0.2 1.0   1.0  1.0  1.0   0.2 0.2 1.0   1.0  1.0 -1.0   0.2 0.2 1.0
        -1.0 -1.0 -1.0   1.0 1.0 0.2   1.0 -1.0 -1.0   1.0 1.0 0.2   1.0 -1.0  1.0   1.0 1.0 0.2
        -1.0 -1.0 -1.0   1.0 1.0 0.2   1.0 -1.0  1.0   1.0 1.0 0.2  -1.0 -1.0  1.0   1.0 1.0 0.2
         1.0 -1.0 -1.0   1.0 0.2 1.0   1.0  1.0 -1.0   1.0 0.2 1.0   1.0  1.0  1.0   1.0 0.2 1.0
         1.0 -1.0 -1.0   1.0 0.2 1.0   1.0  1.0  1.0   1.0 0.2 1.0   1.0 -1.0  1.0   1.0 0.2 1.0
        -1.0 -1.0 -1.0   0.2 1.0 1.0  -1.0 -1.0  1.0   0.2 1.0 1.0  -1.0  1.0  1.0   0.2 1.0 1.0
        -1.0 -1.0 -1.0   0.2 1.0 1.0  -1.0  1.0  1.0   0.2 1.0 1.0  -1.0  1.0 -1.0   0.2 1.0 1.0
    }
    
    # 18 Verts for Pyramid
    set pyr_data {
        -1.0 -1.0  1.0   1.0 0.5 0.0    1.0 -1.0  1.0   1.0 0.5 0.0    0.0  1.0  0.0   1.0 0.5 0.0
         1.0 -1.0  1.0   0.0 1.0 0.5    1.0 -1.0 -1.0   0.0 1.0 0.5    0.0  1.0  0.0   0.0 1.0 0.5
         1.0 -1.0 -1.0   0.5 0.0 1.0   -1.0 -1.0 -1.0   0.5 0.0 1.0    0.0  1.0  0.0   0.5 0.0 1.0
        -1.0 -1.0 -1.0   1.0 1.0 0.0   -1.0 -1.0  1.0   1.0 1.0 0.0    0.0  1.0  0.0   1.0 1.0 0.0
        -1.0 -1.0 -1.0   0.5 0.5 0.5    1.0 -1.0 -1.0   0.5 0.5 0.5    1.0 -1.0  1.0   0.5 0.5 0.5
        -1.0 -1.0 -1.0   0.5 0.5 0.5    1.0 -1.0  1.0   0.5 0.5 0.5   -1.0 -1.0  1.0   0.5 0.5 0.5
    }
    
    set data_list [concat $cube_data $pyr_data]
    set data [gcl::floatArray $data_list]
    
    set vbo_ptr [gcl::malloc 4]
    gcl::glGenBuffers 1 $vbo_ptr
    set vbo [gcl::peek $vbo_ptr 0 int]
    gcl::free $vbo_ptr
    
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $data_list] * 4}] $data $::GL_STATIC_DRAW
    gcl::free $data
    
    gcl::glEnable $::GL_DEPTH_TEST
    gcl::glEnable $::GL_CULL_FACE
}

proc on_realize {area} {
    set ptr [$area pointer]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    init_gl $ptr
}

proc on_render {area context} {
    global program vbo vao
    global paddle_x ball_x ball_y game_over game_started ball_rot_x ball_rot_y ball_type
    
    set ptr [$area pointer]
    set w [gtk_ffi::call gtk_widget_get_allocated_width int pointer $ptr]
    set h [gtk_ffi::call gtk_widget_get_allocated_height int pointer $ptr]
    if {$h == 0} { set h 1 }
    
    gcl::glViewport 0 0 $w $h
    
    if {$game_over} {
        gcl::glClearColor 0.2 0.05 0.05 1.0
    } elseif {!$game_started} {
        gcl::glClearColor 0.05 0.2 0.1 1.0
    } else {
        gcl::glClearColor 0.02 0.05 0.08 1.0
    }
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    if {$program == 0} { return 1 }
    
    gcl::glUseProgram $program
    gcl::glBindVertexArray $vao
    
    set loc_mvp [gcl::glGetUniformLocation $program "mvp"]
    set loc_tint [gcl::glGetUniformLocation $program "tintColor"]
    
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 [expr {6 * 4}] 0
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 [expr {6 * 4}] [expr {3 * 4}]
    
    # 3D Projection
    set aspect [expr {double($w)/$h}]
    set proj [gcl::math::perspective 45.0 $aspect 0.1 100.0]
    set view [gcl::math::translate [gcl::math::identity] 0.0 0.0 -28.0]
    
    # --- Draw Bucket (3 Cubes) ---
    # Bucket tilt
    set b_tilt [expr {$paddle_x * -1.0}]
    
    # Base
    set m_base [gcl::math::identity]
    set m_base [gcl::math::translate $m_base $paddle_x -10.0 0.0]
    set m_base [gcl::math::rotate $m_base $b_tilt 0 1 0]
    set m_base [gcl::math::scale $m_base 3.5 0.5 1.5]
    set mvp_base [gcl::math::multiply $proj [gcl::math::multiply $view $m_base]]
    
    # Left Wall
    set m_left [gcl::math::identity]
    set m_left [gcl::math::translate $m_left [expr {$paddle_x - 3.0}] -8.5 0.0]
    set m_left [gcl::math::rotate $m_left $b_tilt 0 1 0]
    set m_left [gcl::math::scale $m_left 0.5 2.0 1.5]
    set mvp_left [gcl::math::multiply $proj [gcl::math::multiply $view $m_left]]
    
    # Right Wall
    set m_right [gcl::math::identity]
    set m_right [gcl::math::translate $m_right [expr {$paddle_x + 3.0}] -8.5 0.0]
    set m_right [gcl::math::rotate $m_right $b_tilt 0 1 0]
    set m_right [gcl::math::scale $m_right 0.5 2.0 1.5]
    set mvp_right [gcl::math::multiply $proj [gcl::math::multiply $view $m_right]]
    
    gcl::glUniform3f $loc_tint 0.4 0.6 1.0
    
    gcl::glUniformMatrix4fv $loc_mvp 1 0 $mvp_base
    gcl::glDrawArrays $::GL_TRIANGLES 0 36
    
    gcl::glUniformMatrix4fv $loc_mvp 1 0 $mvp_left
    gcl::glDrawArrays $::GL_TRIANGLES 0 36
    
    gcl::glUniformMatrix4fv $loc_mvp 1 0 $mvp_right
    gcl::glDrawArrays $::GL_TRIANGLES 0 36
    
    # --- Draw Falling Object ---
    set m_ball [gcl::math::identity]
    set m_ball [gcl::math::translate $m_ball $ball_x $ball_y 0.0]
    set m_ball [gcl::math::rotate $m_ball $ball_rot_x 1 0 0]
    set m_ball [gcl::math::rotate $m_ball $ball_rot_y 0 1 0]
    
    if {$ball_type == 0} {
        set m_ball [gcl::math::scale $m_ball 0.8 0.8 0.8]
        set mvp_ball [gcl::math::multiply $proj [gcl::math::multiply $view $m_ball]]
        gcl::glUniformMatrix4fv $loc_mvp 1 0 $mvp_ball
        gcl::glUniform3f $loc_tint 1.5 0.8 0.8
        gcl::glDrawArrays $::GL_TRIANGLES 0 36
    } else {
        set m_ball [gcl::math::scale $m_ball 1.2 1.2 1.2]
        set mvp_ball [gcl::math::multiply $proj [gcl::math::multiply $view $m_ball]]
        gcl::glUniformMatrix4fv $loc_mvp 1 0 $mvp_ball
        gcl::glUniform3f $loc_tint 0.8 1.5 0.8
        gcl::glDrawArrays $::GL_TRIANGLES 36 18
    }
    
    return 1
}

proc spawn_item {} {
    global ball_x ball_y ball_type items_dropped max_items game_over score_lbl score
    
    incr items_dropped
    if {$items_dropped > $max_items} {
        set game_over 1
        $score_lbl configure -text "ROUND OVER! Final Score: $score / $max_items"
        return
    }
    
    set ball_x [expr {(rand() * 20.0) - 10.0}]
    set ball_y 16.0
    set ball_type [expr {int(rand() * 2)}] ;# 0 or 1
    $score_lbl configure -text "Score: $score / $max_items (Item $items_dropped)"
}

proc update_game {} {
    global paddle_x ball_x ball_y ball_dy score game_over gla game_started ball_rot_x ball_rot_y
    
    if {$gla ne ""} { $gla queue_render }
    
    if {!$game_started || $game_over} {
        set ball_rot_x [expr {$ball_rot_x + 1.0}]
        set ball_rot_y [expr {$ball_rot_y + 0.5}]
        return
    }
    
    set ball_y [expr {$ball_y + $ball_dy}]
    set ball_rot_x [expr {$ball_rot_x + 3.0}]
    set ball_rot_y [expr {$ball_rot_y + 4.0}]
    
    # Bucket logic
    # Bucket center: paddle_x. Mouth is ~ paddle_x - 3.0 to paddle_x + 3.0
    # Bottom plate surface is around Y = -9.5
    
    if {$ball_y < -9.0 && $ball_y > -10.5} {
        if {abs($ball_x - $paddle_x) < 2.5} {
            # CAUGHT!
            incr score
            spawn_item
            return
        }
    }
    
    # MISSED
    if {$ball_y < -12.0} {
        spawn_item
    }
}

proc cleanup_gl_resources {} {
    global program vbo vao
    if {$program != 0} {
        gcl::glDeleteProgram $program
        set program 0
    }
    if {$vbo != 0} {
        set ptr [gcl::malloc 4]
        gcl::poke $ptr 0 int $vbo
        gcl::glDeleteBuffers 1 $ptr
        gcl::free $ptr
        set vbo 0
    }
    if {$vao != 0} {
        set ptr [gcl::malloc 4]
        gcl::poke $ptr 0 int $vao
        gcl::glDeleteVertexArrays 1 $ptr
        gcl::free $ptr
        set vao 0
    }
}

proc on_key_press {ctrl keyval keycode state} {
    global paddle_x game_started game_over
    
    if {$keyval == 65361 || $keyval == 97} { ;# Left
        set paddle_x [expr {max(-12.0, $paddle_x - 1.5)}]
    } elseif {$keyval == 65363 || $keyval == 100} { ;# Right
        set paddle_x [expr {min(12.0, $paddle_x + 1.5)}]
    } elseif {$keyval == 32} { ;# Space
        if {$game_over || !$game_started} {
            restart_game
        }
    }
    return 1
}

proc restart_game {} {
    global score items_dropped max_items ball_y ball_dy game_over game_started score_lbl ball_rot_x
    set score 0
    set items_dropped 0
    set ball_dy -0.25
    set game_over 0
    set game_started 1
    set ball_rot_x 0.0
    spawn_item
}

# --- UI Setup ---
set win [gcl::window -title "3D Bucket Catch" -width 700 -height 800 -style "window { background: #0f172a; }"]
set vbox [gcl::box -orientation vertical]
$win configure -child $vbox

set header [gcl::box -orientation horizontal -spacing 20 -style "padding: 15px; background: linear-gradient(to right, #0f172a, #1e293b); border-bottom: 2px solid #334155;"]
set title_lbl [gcl::label -text "<b>Bucket Catch 3D</b>" -useMarkup 1 -style "color: #38bdf8; font-size: 22px;"]
set score_lbl [gcl::label -text "Press SPACE to Start" -style "color: #fbbf24; font-size: 18px; font-weight: bold;"]
$header add $title_lbl
$header add [gcl::box -spacing 0] -expand 1
$header add $score_lbl
$vbox add $header

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
$vbox add $gla -expand 1 -fill 1

set btn_box [gcl::box -orientation horizontal -spacing 15 -style "padding: 15px; background: #1e293b;"]
set left_btn [gcl::button -label "Move Left (A)" -onClicked { set ::paddle_x [expr {max(-12.0, $::paddle_x - 1.5)}] }]
set start_btn [gcl::button -label "Start Round" -styleClass "suggested-action" -onClicked { restart_game }]
set right_btn [gcl::button -label "Move Right (D)" -onClicked { set ::paddle_x [expr {min(12.0, $::paddle_x + 1.5)}] }]

$btn_box add $left_btn -expand 1
$btn_box add $start_btn -expand 1
$btn_box add $right_btn -expand 1
$vbox add $btn_box

set ec [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer [$win pointer] pointer $ec
gtk_ffi::signal_connect $ec "key-pressed" {pointer uint uint uint} on_key_press

$win configure -onDestroy { cleanup_gl_resources }

$gla tick {
    update_game
}

$win show
gcl::mainLoop
