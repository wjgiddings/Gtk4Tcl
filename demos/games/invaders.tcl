# invaders.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Space Invaders Arcade" -defaultSize {800 850}]
set vbox [gcl::box -orientation vertical]
$win add $vbox

# Header
set header [gcl::box -orientation horizontal -spacing 20 -style "padding: 15px; background: #000000; border-bottom: 2px solid #333;"]
$vbox add $header
set score_lbl [gcl::label -text "Score: 0" -style "color: #a6e3a1; font-weight: bold; font-size: 16pt;"]
$header add $score_lbl -expand 1
set level_lbl [gcl::label -text "Level: 1" -style "color: #cba6f7; font-weight: bold; font-size: 16pt;"]
$header add $level_lbl -expand 1
set lives_lbl [gcl::label -text "Lives: 3" -style "color: #f38ba8; font-weight: bold; font-size: 16pt;"]
$header add $lives_lbl

$header add [gcl::button -label "Help" -onClicked {
    gcl::dialog -title "Space Invaders Help" -text "Controls:\n• LEFT/RIGHT arrows to move your tank.\n• SPACE to fire your laser.\n\nRules:\n• Destroy the invading waves before they reach the ground.\n• Use the green bunkers for cover, but beware—they take damage too!\n• Clear three waves of increasing difficulty to win."
}]

set ::canvas [gcl::canvas -background "#000000" -width 750 -height 650]
$vbox add $::canvas -expand 1 -fill 1 -halign center

# Game State
set ::player_x 375; set ::player_y 600
set ::player_speed 6
set ::player_bullets {}
set ::alien_bullets {}
set ::aliens {} 
set ::bunkers {}
set ::alien_dir 1
set ::alien_move_tick 0
set ::alien_speed_base 40
set ::alien_speed_factor 40
set ::score 0; set ::lives 3; set ::current_level 1; set ::game_over 0
set ::keys {}

proc play_sound {type} {
    set wave "square"; set freq 440; set dur 50; set gain 0.2
    ::switch -- $type {
        "shoot" { set freq 800; set dur 40; set wave "sine" }
        "hit"   { set freq 100; set dur 100; set wave "saw"; set gain 0.4 }
        "death" { set freq 150; set dur 300; set wave "saw"; set gain 0.5 }
        "alien" { set freq [expr {200 - ($::alien_speed_factor / 2)}]; set dur 30 }
        "next"  { set freq 600; set dur 500; set wave "sine" }
        "gameover" { set freq 50; set dur 1000; set wave "saw" }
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

proc create_alien_shape {x y type} {
    set pts {}
    ::switch -- $type {
        1 { set color "#cba6f7"; set pts {-4 -12 4 -12 4 -8 12 -8 12 0 4 0 4 4 8 12 4 12 0 4 -4 12 -8 12 -4 4 -4 0 -12 0 -12 -8 -4 -8} }
        2 { set color "#a6e3a1"; set pts {-8 -12 -4 -12 -4 -8 4 -8 4 -12 8 -12 12 -8 12 4 8 4 8 12 4 12 4 4 -4 4 -4 12 -8 12 -8 4 -12 4 -12 -8} }
        3 { set color "#89dceb"; set pts {-12 -8 -8 -8 -8 -12 8 -12 8 -8 12 -8 12 0 8 0 12 12 4 12 4 4 -4 4 -4 12 -12 12 -8 0 -12 0} }
        default { set color "#f5c2e7"; set pts {-8 -12 8 -12 12 -4 8 4 12 12 8 12 4 4 -4 4 -8 12 -12 12 -8 4 -12 -4} }
    }
    set actual_pts {}
    foreach {px py} $pts { lappend actual_pts [expr {$x + $px}] [expr {$y + $py}] }
    set id [$::canvas create polygon $actual_pts -fill $color -tags "alien"]
    $::canvas create rect [list [expr {$x-5}] [expr {$y-4}] [expr {$x-2}] [expr {$y}]] -fill "#000000" -tags "eye_$id"
    $::canvas create rect [list [expr {$x+2}] [expr {$y-4}] [expr {$x+5}] [expr {$y}]] -fill "#000000" -tags "eye_$id"
    return $id
}

proc init_level {n} {
    set ::aliens {}; set ::bunkers {}; set ::player_bullets {}; set ::alien_bullets {}
    $::canvas delete all
    set start_y [expr {50 + $n * 30}]
    set ::alien_speed_base [expr {45 - $n * 5}]
    set ::alien_speed_factor $::alien_speed_base
    $::level_lbl configure -text "Level: $n"
    
    # Aliens
    for {set r 0} {$r < 5} {incr r} {
        for {set c 0} {$c < 11} {incr c} {
            set ax [expr {100 + $c * 50}]; set ay [expr {$start_y + $r * 40}]
            set type [expr {($r == 0) ? 1 : (($r < 3) ? 2 : (($r == 3) ? 3 : 4))}]
            set aid [create_alien_shape $ax $ay $type]
            lappend ::aliens [list $aid $ax $ay $type]
        }
    }
    # Bunkers
    for {set b 0} {$b < 4} {incr b} {
        set bx [expr {100 + $b * 180}]; set by 520
        for {set br 0} {$br < 3} {incr br} {
            for {set bc 0} {$bc < 5} {incr bc} {
                set bid [$::canvas create rect [list [expr {$bx + $bc*12}] [expr {$by + $br*12}] [expr {$bx + ($bc+1)*12}] [expr {$by + ($br+1)*12}]] -fill "#a6e3a1" -outline "#000000"]
                lappend ::bunkers [list $bid [expr {$bx + $bc*12 + 6}] [expr {$by + $br*12 + 6}] 1]
            }
        }
    }
    # Player
    set ::player_item [$::canvas create rect [list [expr {$::player_x-20}] [expr {$::player_y-10}] [expr {$::player_x+20}] [expr {$::player_y+10}]] -fill "#fab387"]
    $::canvas create rect [list [expr {$::player_x-5}] [expr {$::player_y-20}] [expr {$::player_x+5}] [expr {$::player_y-10}]] -fill "#fab387" -tags "turret"
}

proc update_game {args} {
    if {[info commands $::canvas] eq ""} { return 0 }
    if {$::game_over} { return 1 }
    if {[lsearch $::keys "Left"] != -1 && $::player_x > 30} { set ::player_x [expr {$::player_x - $::player_speed}] }
    if {[lsearch $::keys "Right"] != -1 && $::player_x < 720} { set ::player_x [expr {$::player_x + $::player_speed}] }
    $::canvas coords $::player_item [list [expr {$::player_x-20}] [expr {$::player_y-10}] [expr {$::player_x+20}] [expr {$::player_y+10}]]
    $::canvas coords "turret" [list [expr {$::player_x-5}] [expr {$::player_y-20}] [expr {$::player_x+5}] [expr {$::player_y-10}]]

    # Bullets
    set next_pb {}
    foreach b $::player_bullets {
        lassign $b bid bx by; set by [expr {$by - 10}]
        if {$by < 0} { $::canvas delete $bid } else {
            $::canvas coords $bid [list [expr {$bx-2}] [expr {$by-10}] [expr {$bx+2}] [expr {$by}]]
            set hit 0; set new_aliens {}
            foreach a $::aliens {
                lassign $a aid ax ay at
                if {abs($bx - $ax) < 20 && abs($by - $ay) < 15} {
                    $::canvas delete $aid; $::canvas delete "eye_$aid"; $::canvas delete $bid; set hit 1; incr ::score 100; play_sound "hit"
                    set ::alien_speed_factor [expr {$::alien_speed_factor * 0.98}]
                } else { lappend new_aliens $a }
            }
            set ::aliens $new_aliens; if {$hit} { $::score_lbl configure -text "Score: $::score"; continue }
            set new_bunkers {}
            foreach bun $::bunkers {
                lassign $bun buid bux buy buh; if {abs($bx - $bux) < 10 && abs($by - $buy) < 10} { $::canvas delete $buid; $::canvas delete $bid; set hit 1; continue } else { lappend new_bunkers $bun }
            }
            set ::bunkers $new_bunkers; if {$hit} { continue }; lappend next_pb [list $bid $bx $by]
        }
    }
    set ::player_bullets $next_pb

    set next_ab {}
    foreach b $::alien_bullets {
        lassign $b bid bx by; set by [expr {$by + 6}]
        if {$by > 650} { $::canvas delete $bid } else {
            $::canvas coords $bid [list [expr {$bx-2}] [expr {$by}] [expr {$bx+2}] [expr {$by+10}]]
            set hit 0
            if {abs($bx - $::player_x) < 25 && abs($by - $::player_y) < 15} {
                $::canvas delete $bid; incr ::lives -1; $::lives_lbl configure -text "Lives: $::lives"; play_sound "death"
                if {$::lives <= 0} { finalize_game 0 }; set hit 1
            }
            if {$hit} { continue }
            set new_bunkers {}
            foreach bun $::bunkers {
                lassign $bun buid bux buy buh; if {abs($bx - $bux) < 10 && abs($by - $buy) < 10} { $::canvas delete $buid; $::canvas delete $bid; set hit 1; continue } else { lappend new_bunkers $bun }
            }
            set ::bunkers $new_bunkers; if {$hit} { continue }; lappend next_ab [list $bid $bx $by]
        }
    }
    set ::alien_bullets $next_ab

    # Alien Move
    incr ::alien_move_tick
    if {$::alien_move_tick > $::alien_speed_factor} {
        set ::alien_move_tick 0; play_sound "alien"
        set shift_down 0; set min_x 800; set max_x 0
        foreach a $::aliens { lassign $a aid ax ay at; if {$ax < $min_x} { set min_x $ax }; if {$ax > $max_x} { set max_x $ax } }
        if {($::alien_dir == 1 && $max_x > 710) || ($::alien_dir == -1 && $min_x < 40)} { set ::alien_dir [expr {$::alien_dir * -1}]; set shift_down 1 }
        set next_aliens {}
        foreach a $::aliens {
            lassign $a aid ax ay at
            if {$shift_down} { set ay [expr {$ay + 25}] } else { set ax [expr {$ax + $::alien_dir * 15}] }
            $::canvas coords $aid [list_offset $ax $ay [get_pts $at]]
            $::canvas coords "eye_$aid" [list [expr {$ax-5}] [expr {$ay-4}] [expr {$ax-2}] [expr {$ay}] [expr {$ax+2}] [expr {$ay-4}] [expr {$ax+5}] [expr {$ay}]]
            lappend next_aliens [list $aid $ax $ay $at]
            if {$ay > 580} { finalize_game 0 }
            if {rand() > [expr {0.99 - $::current_level * 0.005}]} {
                set bid [$::canvas create rect [list [expr {$ax-2}] [expr {$ay}] [expr {$ax+2}] [expr {$ay+10}]] -fill "#ffffff"]
                lappend ::alien_bullets [list $bid $ax $ay]
            }
        }
        set ::aliens $next_aliens
    }
    if {[llength $::aliens] == 0} {
        if {$::current_level < 3} { incr ::current_level; play_sound "next"; init_level $::current_level } else { finalize_game 1 }
    }
    return 1
}

proc get_pts {type} {
    ::switch -- $type {
        1 { return {-4 -12 4 -12 4 -8 12 -8 12 0 4 0 4 4 8 12 4 12 0 4 -4 12 -8 12 -4 4 -4 0 -12 0 -12 -8 -4 -8} }
        2 { return {-8 -12 -4 -12 -4 -8 4 -8 4 -12 8 -12 12 -8 12 4 8 4 8 12 4 12 4 4 -4 4 -4 12 -8 12 -8 4 -12 4 -12 -8} }
        3 { return {-12 -8 -8 -8 -8 -12 8 -12 8 -8 12 -8 12 0 8 0 12 12 4 12 4 4 -4 4 -4 12 -12 12 -8 0 -12 0} }
        default { return {-8 -12 8 -12 12 -4 8 4 12 12 8 12 4 4 -4 4 -8 12 -12 12 -8 4 -12 -4} }
    }
}
proc list_offset {x y pts} { set res {}; foreach {px py} $pts { lappend res [expr {$x + $px}] [expr {$y + $py}] }; return $res }

proc finalize_game {win} {
    set ::game_over 1; play_sound "gameover"
    set msg [expr {$win ? "VICTORY!" : "DEFEAT!"}]; set color [expr {$win ? "#a6e3a1" : "#f38ba8"}]
    $::canvas create text {375 300} -text $msg -font "Sans Bold 72" -fill $color
}

set ec [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer [$win pointer] pointer $ec
gtk_ffi::signal_connect $ec "key-pressed" {pointer uint uint uint} on_key
gtk_ffi::signal_connect $ec "key-released" {pointer uint uint uint} on_key_release
proc on_key {ctrl keyval keycode state} {
    set k [gdk_keyval_name $keyval]
    if {[lsearch $::keys $k] == -1} { lappend ::keys $k }
    if {$k eq "space" && !$::game_over} {
        set bid [$::canvas create rect [list [expr {$::player_x-2}] [expr {$::player_y-20}] [expr {$::player_x+2}] [expr {$::player_y-10}]] -fill "#ffffff"]
        lappend ::player_bullets [list $bid $::player_x [expr {$::player_y-20}]]; play_sound "shoot"
    }
    return 1
}
proc on_key_release {ctrl keyval keycode state} {
    set k [gdk_keyval_name $keyval]
    set idx [lsearch $::keys $k]; if {$idx != -1} { set ::keys [lreplace $::keys $idx $idx] }
    return 1
}
proc gdk_keyval_name {val} {
    ::switch -- $val { 65361 { return "Left" } 65363 { return "Right" } 32 { return "space" } default { return "" } }
}

init_level 1
set ::tick_id [gtk_ffi::add_tick_callback [$::canvas pointer] update_game]
$win present
$win setFocus $win
gcl::mainLoop
