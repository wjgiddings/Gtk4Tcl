# pong.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Canvas Pong" -defaultSize {800 680}]
set vbox [gcl::box -orientation vertical]
$win add $vbox

# Control Bar
set controls [gcl::box -orientation horizontal -spacing 20 -style "padding: 10px; background: #1e1e2e;"]
$vbox add $controls

# Clean up any existing pong timer
if {[info exists ::pong_tick_id]} { catch { gtk_ffi::call gtk_widget_remove_tick_callback void pointer [$::canvas pointer] int $::pong_tick_id }; unset ::pong_tick_id }

set ::cpu_mode 1
set cpu_btn [gcl::checkButton -label "Play against CPU" -active 1 -variable ::cpu_mode]
$controls add $cpu_btn

set timer_lbl [gcl::label -text "Time: 01:00" -style "color: #cdd6f4; font-family: monospace; font-size: 14pt;"]
$controls add $timer_lbl -expand 1 -halign end

set quit_btn [gcl::button -label "Quit" -onClicked {exit} -styleClass "destructive-action"]
$controls add $quit_btn

set help_btn [gcl::button -label "Help" -onClicked {
    gcl::dialog -title "Pong Help" -text "Controls:\n• UP/DOWN arrows or W/S to move paddle.\n• Scroll wheel over canvas for fine control.\n\nRules:\n• Bounce the ball past the opponent's paddle.\n• Play against the CPU or a friend.\n• Highest score after 60 seconds wins!"
}]
$controls add $help_btn

set start_btn [gcl::button -label "Start Game" -onClicked {start_game}]
$controls add $start_btn

set restart_btn [gcl::button -label "Reset" -onClicked {restart_game}]
$controls add $restart_btn

proc start_game {} {
    if {$::game_over || !$::game_started} {
        set ::game_started 1
        set ::game_over 0
        set ::start_time [clock seconds]
        $::canvas delete "startmsg"
        $::canvas delete "gameover"
        reset_ball 1
    }
}

proc restart_game {} {
    set ::score1 0; set ::score2 0
    set ::game_started 0
    set ::game_over 0
    set ::ballx 400; set ::bally 300
    set ::ball_dx 0; set ::ball_dy 0
    set ::p1y 250; set ::p2y 250
    if {[info commands $::canvas] ne ""} {
        $::canvas itemconfigure $::s1 -text "0"
        $::canvas itemconfigure $::s2 -text "0"
        $::canvas delete "gameover"
        $::canvas delete "startmsg"
        $::canvas create text {400 300} -text "PRESS START" -font "Sans Bold 48" -fill "#89b4fa" -tags "startmsg"
        $::canvas coords $::ball {392 292 408 308}
        $::canvas coords $::p1 {30 250 50 350}
        $::canvas coords $::p2 {750 250 770 350}
    }
    $::timer_lbl configure -text "Time: 01:00"
}

set ::canvas [gcl::canvas -background "#11111b" -width 800 -height 600]
$vbox add $::canvas

# Game state
set ::p1y 250; set ::p2y 250
set ::p1_dir 0; set ::p2_dir 0
set ::paddle_speed 10
set ::ballx 400; set ::bally 300
set ::ball_dx 0; set ::ball_dy 0
set ::score1 0; set ::score2 0
set ::game_duration 60
set ::start_time [clock seconds]
set ::game_over 0
set ::game_started 0

# Draw elements
set ::p1 [$::canvas create rect {30 250 50 350} -fill "white"]
set ::p2 [$::canvas create rect {750 250 770 350} -fill "white"]
set ::ball [$::canvas create oval {392 292 408 308} -fill "#f9e2af"]
set ::s1 [$::canvas create text {200 100} -text "0" -font "Sans 60" -fill "white"]
set ::s2 [$::canvas create text {600 100} -text "0" -font "Sans 60" -fill "white"]
$::canvas create line {400 0 400 600} -dash {10 10} -width 2 -outline "#313244"

# Initial Message
$::canvas create text {400 300} -text "PRESS START" -font "Sans Bold 48" -fill "#89b4fa" -tags "startmsg"

# Keyboard input
set ec [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer [$win pointer] pointer $ec

proc on_key_press {controller keyval keycode state} {
    if {!$::game_started || $::game_over} { return 0 }
    if {$keyval == 119 || $keyval == 87 || $keyval == 65362} { set ::p1_dir -1 }
    if {$keyval == 115 || $keyval == 83 || $keyval == 65364} { set ::p1_dir 1 }
    return 1
}

proc on_key_release {controller keyval keycode state} {
    if {($keyval == 119 || $keyval == 87 || $keyval == 65362) && $::p1_dir == -1} { set ::p1_dir 0 }
    if {($keyval == 115 || $keyval == 83 || $keyval == 65364) && $::p1_dir == 1} { set ::p1_dir 0 }
    return 1
}

gtk_ffi::signal_connect $ec "key-pressed" {pointer uint uint uint} on_key_press
gtk_ffi::signal_connect $ec "key-released" {pointer uint uint uint} on_key_release

# Mouse Wheel
set sc [gtk_ffi::call gtk_event_controller_scroll_new pointer int 1]
gtk_ffi::call gtk_widget_add_controller void pointer [$::canvas pointer] pointer $sc
proc on_scroll {controller dx dy} {
    if {!$::game_started || $::game_over} { return 0 }
    set ::p1y [expr {$::p1y + ($dy * 30)}]
    if {$::p1y < 0} { set ::p1y 0 }
    if {$::p1y > 500} { set ::p1y 500 }
    return 1
}
gtk_ffi::signal_connect $sc "scroll" {pointer double double} on_scroll

proc play_sound {type} {
    set freq 440
    set dur 0.05
    switch -- $type {
        "hit"   { set freq 440; set dur 0.05 }
        "wall"  { set freq 330; set dur 0.03 }
        "score" { set freq 220; set dur 0.2 }
    }
    set pipeline [gtk_ffi::call gst_parse_launch pointer string "audiotestsrc wave=sine freq=$freq num-buffers=5 ! audioconvert ! autoaudiosink" pointer 0]
    if {$pipeline != 0} {
        gtk_ffi::call gst_element_set_state int pointer $pipeline int 4
        after [expr {int($dur * 1000) + 100}] [list apply {{p} {
            gtk_ffi::call gst_element_set_state int pointer $p int 1
            gtk_ffi::call g_object_unref void pointer $p
        }} $pipeline]
    }
}

proc reset_ball {winner} {
    play_sound "score"
    set ::ballx 400; set ::bally 300
    set ::ball_dy [expr {(rand() * 10) - 5}]
    if {$winner == 1} { set ::ball_dx 6 } else { set ::ball_dx -6 }
}

proc update_game {args} {
    if {[info commands $::canvas] eq ""} { return 0 }
    if {!$::game_started || $::game_over} { return 1 }

    set elapsed [expr {[clock seconds] - $::start_time}]
    set remaining [expr {$::game_duration - $elapsed}]
    if {$remaining <= 0} {
        set remaining 0; set ::game_over 1
        $::canvas create text {400 300} -text "GAME OVER" -font "Sans Bold 72" -fill "#f38ba8" -tags "gameover"
        set winner "DRAW"
        if {$::score1 > $::score2} { set winner "PLAYER 1 WINS!" }
        if {$::score2 > $::score1} { set winner "PLAYER 2 WINS!" }
        $::canvas create text {400 400} -text $winner -font "Sans 32" -fill "white" -tags "gameover"
        play_sound "score"
    }
    $::timer_lbl configure -text [format "Time: %02d:%02d" [expr {$remaining / 60}] [expr {$remaining % 60}]]

    if {$::cpu_mode} {
        set center [expr {$::p2y + 50}]
        if {$::ballx > 350} {
            if {$::bally < $center - 15} { set ::p2_dir -0.85 } elseif {$::bally > $center + 15} { set ::p2_dir 0.85 } else { set ::p2_dir 0 }
        } else {
            if {$center < 290} { set ::p2_dir 0.3 } elseif {$center > 310} { set ::p2_dir -0.3 } else { set ::p2_dir 0 }
        }
    }
    
    set ::p1y [expr {$::p1y + ($::p1_dir * $::paddle_speed)}]
    set ::p2y [expr {$::p2y + ($::p2_dir * $::paddle_speed)}]
    if {$::p1y < 0} { set ::p1y 0 }; if {$::p1y > 500} { set ::p1y 500 }
    if {$::p2y < 0} { set ::p2y 0 }; if {$::p2y > 500} { set ::p2y 500 }
    
    $::canvas coords $::p1 [list 30 $::p1y 50 [expr {$::p1y+100}]]
    $::canvas coords $::p2 [list 750 $::p2y 770 [expr {$::p2y+100}]]
    
    set ::ballx [expr {$::ballx + $::ball_dx}]
    set ::bally [expr {$::bally + $::ball_dy}]
    
    if {$::bally <= 8 || $::bally >= 592} {
        set ::ball_dy [expr {-$::ball_dy}]
        play_sound "wall"
    }
    
    if {$::ballx <= 58 && $::ballx >= 30 && $::bally >= $::p1y && $::bally <= [expr {$::p1y+100}]} {
        set ::ball_dx [expr {abs($::ball_dx) * 1.06}]
        set ::ball_dy [expr {$::ball_dy + ($::bally - ($::p1y+50)) * 0.18}]
        play_sound "hit"
    }
    if {$::ballx >= 742 && $::ballx <= 770 && $::bally >= $::p2y && $::bally <= [expr {$::p2y+100}]} {
        set ::ball_dx [expr {-abs($::ball_dx) * 1.06}]
        set ::ball_dy [expr {$::ball_dy + ($::bally - ($::p2y+50)) * 0.18}]
        play_sound "hit"
    }
    
    if {$::ballx < -50} {
        incr ::score2; $::canvas itemconfigure $::s2 -text $::score2; reset_ball 2
    } elseif {$::ballx > 850} {
        incr ::score1; $::canvas itemconfigure $::s1 -text $::score1; reset_ball 1
    }
    $::canvas coords $::ball [list [expr {$::ballx-8}] [expr {$::bally-8}] [expr {$::ballx+8}] [expr {$::bally+8}]]
    return 1
}

set ::timer_lbl $timer_lbl
set ::pong_tick_id [gtk_ffi::add_tick_callback [$::canvas pointer] update_game]

$win present
gtk_ffi::call gtk_widget_grab_focus void pointer [$win pointer]
gcl::mainLoop
