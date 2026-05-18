# breakout.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Breakout Arcade" -defaultSize {800 850}]
set vbox [gcl::box -orientation vertical]
$win add $vbox

# Header
set header [gcl::box -orientation horizontal -spacing 20 -style "padding: 15px; background: #1e1e2e; border-bottom: 2px solid #313244;"]
$vbox add $header
set score_lbl [gcl::label -text "Score: 0" -style "color: #cdd6f4; font-weight: bold; font-size: 16pt;"]
$header add $score_lbl -expand 1
set level_lbl [gcl::label -text "Level: 1" -style "color: #89b4fa; font-weight: bold; font-size: 16pt;"]
$header add $level_lbl -expand 1
set lives_lbl [gcl::label -text "Lives: 3" -style "color: #f38ba8; font-weight: bold; font-size: 16pt;"]
$header add $lives_lbl

$header add [gcl::button -label "Help" -onClicked {
    gcl::dialog -title "Breakout Help" -text "Objective:\n• Destroy all bricks using the ball and paddle.\n\nControls:\n• LEFT/RIGHT ARROWS: Move paddle\n• Mouse movement also moves paddle\n• SPACE: Start ball"
}]

set ::canvas [gcl::canvas -background "#11111b" -width 800 -height 600]
$vbox add $::canvas -expand 1 -fill 1 -halign center

# Game State
set ::paddle_x 350.0; set ::paddle_w 100.0; set ::paddle_h 15.0
set ::ball_x 400.0; set ::ball_y 550.0; set ::ball_vx 0.0; set ::ball_vy 0.0; set ::ball_r 8.0
set ::bricks {}
set ::score 0; set ::lives 3; set ::current_level 1; set ::game_over 0; set ::game_started 0
set ::keys {}

proc play_sound {type} {
    set freq 440; set gain 0.15; set wave "sine"; set dur 50
    ::switch -- $type {
        "brick" { set freq 800; set dur 40 }
        "paddle" { set freq 400; set dur 30 }
        "wall" { set freq 300; set dur 20 }
        "death" { set freq 100; set dur 500; set gain 0.3; set wave "saw" }
        "next" { set freq 600; set dur 300; set wave "sine" }
    }
    set pipeline [gtk_ffi::call gst_parse_launch pointer string "audiotestsrc wave=$wave freq=$freq volume=$gain num-buffers=10 ! audioconvert ! autoaudiosink" pointer 0]
    if {$pipeline != 0} {
        gtk_ffi::call gst_element_set_state int pointer $pipeline int 4
        after $dur [list apply {{p} {
            gtk_ffi::call gst_element_set_state int pointer $p int 1
            gtk_ffi::call g_object_unref void pointer $p
        }} $pipeline]
    }
}

proc init_level {n} {
    $::canvas delete all
    set ::bricks {}
    set ::game_started 0
    set ::ball_x 400.0; set ::ball_y 550.0; set ::ball_vx 0.0; set ::ball_vy 0.0
    set ::paddle_x 350.0
    
    set rows [expr {4 + $n}]
    set cols 10
    set bw [expr {800.0 / $cols}]
    set bh 25.0
    set colors {#f38ba8 #fab387 #f9e2af #a6e3a1 #89b4fa #cba6f7}
    
    for {set r 0} {$r < $rows} {incr r} {
        set color [lindex $colors [expr {$r % [llength $colors]}]]
        for {set c 0} {$c < $cols} {incr c} {
            set x1 [expr {$c * $bw + 2}]
            set y1 [expr {$r * $bh + 50}]
            set x2 [expr {($c+1) * $bw - 2}]
            set y2 [expr {($r+1) * $bh + 50 - 4}]
            set bid [$::canvas create rect [list $x1 $y1 $x2 $y2] -fill $color -outline "#11111b" -width 1]
            lappend ::bricks [list $bid $x1 $y1 $x2 $y2]
        }
    }
    
    set ::paddle_id [$::canvas create rect [list $::paddle_x 570 [expr {$::paddle_x + $::paddle_w}] 585] -fill "#89b4fa" -outline "white" -width 2]
    set ::ball_id [$::canvas create oval [list [expr {$::ball_x - $::ball_r}] [expr {$::ball_y - $::ball_r}] [expr {$::ball_x + $::ball_r}] [expr {$::ball_y + $::ball_r}]] -fill "#f9e2af" -outline ""]
    
    $::canvas create text {400 400} -text "PRESS SPACE TO START" -font "Sans Bold 24" -fill "#89b4fa" -tags "msg"
    $::level_lbl configure -text "Level: $n"
}

proc update_game {args} {
    if {[info commands $::canvas] eq ""} { return 0 }
    if {$::game_over} { return 1 }
    
    # Paddle Input
    set speed 12
    if {[lsearch $::keys "Left"] != -1} { set ::paddle_x [expr {$::paddle_x - $speed}] }
    if {[lsearch $::keys "Right"] != -1} { set ::paddle_x [expr {$::paddle_x + $speed}] }
    
    if {$::paddle_x < 0} { set ::paddle_x 0 }
    if {$::paddle_x > [expr {800 - $::paddle_w}]} { set ::paddle_x [expr {800 - $::paddle_w}] }
    
    $::canvas coords $::paddle_id [list $::paddle_x 570 [expr {$::paddle_x + $::paddle_w}] 585]
    
    if {!$::game_started} {
        set ::ball_x [expr {$::paddle_x + $::paddle_w/2}]
        set ::ball_y 562.0
        $::canvas coords $::ball_id [list [expr {$::ball_x - $::ball_r}] [expr {$::ball_y - $::ball_r}] [expr {$::ball_x + $::ball_r}] [expr {$::ball_y + $::ball_r}]]
        if {[lsearch $::keys "space"] != -1} {
            set ::game_started 1
            $::canvas delete "msg"
            set ::ball_vx 5.0; set ::ball_vy -6.0
        }
        return 1
    }
    
    # Ball Physics
    set ::ball_x [expr {$::ball_x + $::ball_vx}]
    set ::ball_y [expr {$::ball_y + $::ball_vy}]
    
    # Wall Collisions
    if {$::ball_x < $::ball_r} { set ::ball_x $::ball_r; set ::ball_vx [expr {-$::ball_vx}]; play_sound "wall" }
    if {$::ball_x > [expr {800 - $::ball_r}]} { set ::ball_x [expr {800 - $::ball_r}]; set ::ball_vx [expr {-$::ball_vx}]; play_sound "wall" }
    if {$::ball_y < $::ball_r} { set ::ball_y $::ball_r; set ::ball_vy [expr {-$::ball_vy}]; play_sound "wall" }
    
    # Paddle Collision
    if {$::ball_vy > 0 && $::ball_y > 562 && $::ball_y < 580} {
        if {$::ball_x > $::paddle_x && $::ball_x < [expr {$::paddle_x + $::paddle_w}]} {
            set ::ball_vy [expr {-$::ball_vy}]
            # Add spin based on where it hit the paddle
            set hit_pos [expr {($::ball_x - ($::paddle_x + $::paddle_w/2)) / ($::paddle_w/2)}]
            set ::ball_vx [expr {$::ball_vx + $hit_pos * 4.0}]
            if {$::ball_vx > 8} { set ::ball_vx 8 }; if {$::ball_vx < -8} { set ::ball_vx -8 }
            play_sound "paddle"
        }
    }
    
    # Death
    if {$::ball_y > 620} {
        incr ::lives -1; $::lives_lbl configure -text "Lives: $::lives"; play_sound "death"
        if {$::lives <= 0} {
            set ::game_over 1
            $::canvas create text {400 300} -text "GAME OVER" -font "Sans Bold 72" -fill "#f38ba8"
        } else {
            set ::game_started 0
            $::canvas create text {400 400} -text "PRESS SPACE TO START" -font "Sans Bold 24" -fill "#89b4fa" -tags "msg"
        }
    }
    
    # Brick Collision
    set next_bricks {}
    set hit 0
    foreach brick $::bricks {
        lassign $brick bid bx1 by1 bx2 by2
        if {!$hit && $::ball_x > $bx1 && $::ball_x < $bx2 && $::ball_y > $by1 && $::ball_y < $by2} {
            $::canvas delete $bid
            # Basic collision response (vertical flip usually sufficient for bricks)
            set ::ball_vy [expr {-$::ball_vy}]
            incr ::score 10
            $::score_lbl configure -text "Score: $::score"
            play_sound "brick"
            set hit 1
        } else {
            lappend next_bricks $brick
        }
    }
    set ::bricks $next_bricks
    
    if {[llength $::bricks] == 0 && !$::game_over} {
        incr ::current_level; play_sound "next"; init_level $::current_level
    }
    
    $::canvas coords $::ball_id [list [expr {$::ball_x - $::ball_r}] [expr {$::ball_y - $::ball_r}] [expr {$::ball_x + $::ball_r}] [expr {$::ball_y + $::ball_r}]]
    return 1
}

# --- Mouse Input ---
set motion [gtk_ffi::call gtk_event_controller_motion_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer [$::canvas pointer] pointer $motion
gtk_ffi::signal_connect $motion "motion" {double double} {
    set ::paddle_x [expr {%0 - $::paddle_w/2}]
}

# --- Keyboard Input ---
proc get_key_name {val} {
    if {$val == 65361} { return "Left" }
    if {$val == 65363} { return "Right" }
    if {$val == 32} { return "space" }
    return ""
}
proc on_key_press {ctrl val code state} {
    set n [get_key_name $val]
    if {$n ne "" && [lsearch $::keys $n] == -1} { lappend ::keys $n }
    return 1
}
proc on_key_release {ctrl val code state} {
    set n [get_key_name $val]
    set i [lsearch $::keys $n]
    if {$i != -1} { set ::keys [lreplace $::keys $i $i] }
    return 1
}
set ec [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer [$win pointer] pointer $ec
gtk_ffi::signal_connect $ec "key-pressed" {pointer uint uint uint} on_key_press
gtk_ffi::signal_connect $ec "key-released" {pointer uint uint uint} on_key_release

init_level 1
$::canvas tick update_game
$win present
gcl::mainLoop
