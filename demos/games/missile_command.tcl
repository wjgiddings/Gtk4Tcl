# missile_command.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Missile Command Arcade" -defaultSize {800 750}]
set vbox [gcl::box -orientation vertical]
$win add $vbox

# Header
set header [gcl::box -orientation horizontal -spacing 20 -style "padding: 15px; background: #000000; border-bottom: 2px solid #333;"]
$vbox add $header
set score_lbl [gcl::label -text "Score: 0" -style "color: #f9e2af; font-weight: bold; font-size: 16pt;"]
$header add $score_lbl -expand 1
set level_lbl [gcl::label -text "Level: 1" -style "color: #cba6f7; font-weight: bold; font-size: 16pt;"]
$header add $level_lbl -expand 1
set missile_lbl [gcl::label -text "Missiles: 30" -style "color: #89b4fa; font-weight: bold; font-size: 16pt;"]
$header add $missile_lbl

$header add [gcl::button -label "Help" -onClicked {
    gcl::dialog -title "Missile Command Help" -text "Objective:\n• Protect your cities from incoming atmospheric strikes.\n\nControls:\n• CLICK on the sky to fire an interceptor missile from the nearest silo.\n\nRules:\n• Interceptor explosions destroy enemy missiles in their radius.\n• If a city is hit, it is destroyed. If all cities are gone, it's Game Over.\n• Intercept the Mystery UFO for a massive bonus!"
}]

set ::canvas [gcl::canvas -background "#000000" -width 800 -height 600]
$vbox add $::canvas -expand 1 -fill 1 -halign center

# Game State
set ::cities {} 
set ::silos {}  
set ::enemy_missiles {} 
set ::player_missiles {} 
set ::explosions {} 
set ::ufo {}
set ::score 0; set ::missiles_left 30; set ::current_level 1; set ::game_over 0; set ::tick_count 0

proc play_sound {type} {
    set wave "sine"; set freq 440; set dur 50; set gain 0.2
    ::switch -- $type {
        "launch" { set freq 800; set dur 100; set wave "sine" }
        "boom"   { set freq 60; set dur 300; set wave "saw"; set gain 0.4 }
        "city"   { set freq 40; set dur 800; set wave "saw"; set gain 0.6 }
        "ufo"    { set freq 1000; set dur 50; set wave "sine" }
        "next"   { set freq 1200; set dur 600; set wave "sine" }
    }
    set pipeline [gtk_ffi::call gst_parse_launch pointer string "audiotestsrc wave=$wave freq=$freq volume=$gain num-buffers=15 ! audioconvert ! autoaudiosink" pointer 0]
    if {$pipeline != 0} {
        gtk_ffi::call gst_element_set_state int pointer $pipeline int 4
        after $dur [list apply {{p} {
            gtk_ffi::call gst_element_set_state int pointer $p int 1
            gtk_ffi::call g_object_unref void pointer $p
        }} $pipeline]
    }
}

proc draw_ground {} {
    set pts {0 600 0 560 50 530 100 560 150 560 200 530 250 560 300 560 350 530 450 530 500 560 550 530 600 560 650 530 700 560 800 560 800 600}
    $::canvas create polygon $pts -fill "#f38ba8" ;# Red Ground
}

proc init_level {n} {
    $::canvas delete all
    draw_ground
    set ::cities {}; set ::silos {}; set ::enemy_missiles {}; set ::player_missiles {}; set ::explosions {}; set ::ufo {}
    set ::missiles_left [expr {30 + ($n-1)*10}]
    $::missile_lbl configure -text "Missiles: $::missiles_left"; $::level_lbl configure -text "Level: $n"
    foreach x {50 400 750} {
        set id [$::canvas create polygon [list [expr {$x-30}] 560 [expr {$x+30}] 560 $x 530] -fill "#45475a"]
        lappend ::silos [list $id $x 530 [expr {10 + ($n-1)*5}]]
    }
    foreach x {150 220 290 510 580 650} {
        set id [$::canvas create rect [list [expr {$x-10}] 550 [expr {$x+10}] 560] -fill "#89b4fa"]
        lappend ::cities [list $id $x 550 1]
    }
}

proc fire_missile {tx ty} {
    if {$::missiles_left <= 0 || $::game_over} return
    set best_silo -1; set min_dist 9999; set idx 0
    foreach s $::silos {
        lassign $s sid sx sy ammo
        if {$ammo > 0} { set dist [expr {abs($sx - $tx)}]; if {$dist < $min_dist} { set min_dist $dist; set best_silo $idx } }
        incr idx
    }
    if {$best_silo != -1} {
        lassign [lindex $::silos $best_silo] sid sx sy ammo
        # Use -outline for lines in Gtk4Tcl
        set mid [$::canvas create line [list $sx $sy $sx $sy] -outline "#89b4fa" -width 2]
        lappend ::player_missiles [list $mid $sx $sy $sx $sy $sx $sy 15 $tx $ty]
        set s [lindex $::silos $best_silo]; lset ::silos $best_silo 3 [expr {[lindex $s 3] - 1}]
        incr ::missiles_left -1; $::missile_lbl configure -text "Missiles: $::missiles_left"
        play_sound "launch"
    }
}

proc update_game {args} {
    if {[info commands $::canvas] eq ""} { return 0 }
    if {$::game_over} { return 1 }
    incr ::tick_count
    
    if {$::tick_count % [expr {max(15, 60 - $::current_level*15)}] == 0} {
        set sx [expr {int(rand()*800)}]; set sy 0; set targets {}
        set idx 0; foreach c $::cities { if {[lindex $c 3]} { lappend targets [list city $idx [lindex $c 1] [lindex $c 2]] }; incr idx }
        set idx 0; foreach s $::silos { if {[lindex $s 3] > 0} { lappend targets [list silo $idx [lindex $s 1] [lindex $s 2]] }; incr idx }
        if {[llength $targets] > 0} {
            lassign [lindex $targets [expr {int(rand()*[llength $targets])}]] type tid tx ty
            set mid [$::canvas create line [list $sx $sy $sx $sy] -outline "#f9e2af" -width 2] ;# Use -outline
            set hid [$::canvas create oval [list [expr {$sx-2}] [expr {$sy-2}] [expr {$sx+2}] [expr {$sy+2}]] -fill "#ffffff" -outline ""]
            lappend ::enemy_missiles [list $mid $hid $sx $sy $sx $sy $sx $sy [expr {1.2 + $::current_level*0.4}] $type $tid $tx $ty]
        }
    }
    
    if {$::tick_count % 600 == 0 && [llength $::ufo] == 0} {
        set id [$::canvas create polygon {0 0 20 -10 40 0 20 10} -fill "#a6e3a1" -tags "ufo"]
        set ::ufo [list $id -40 100 4]
    }
    if {[llength $::ufo] > 0} {
        lassign $::ufo uid ux uy us; set ux [expr {$ux + $us}]
        $::canvas coords $uid [list $ux $uy [expr {$ux+20}] [expr {$uy-10}] [expr {$ux+40}] $uy [expr {$ux+20}] [expr {$uy+10}]]
        if {$ux > 840} { $::canvas delete $uid; set ::ufo {} } else {
            set ::ufo [list $uid $ux $uy $us]
            foreach ex $::explosions {
                lassign $ex eid exy ey r mr state
                if {[expr {sqrt(($ux+20-$exy)**2 + ($uy-$ey)**2)}] < $r} { $::canvas delete $uid; set ::ufo {}; incr ::score 1000; play_sound "boom"; $::score_lbl configure -text "Score: $::score"; break }
            }
        }
    }

    set next_pm {}
    foreach m $::player_missiles {
        lassign $m mid x1 y1 x2 y2 cx cy speed tx ty
        set dist [expr {sqrt(($tx-$cx)**2 + ($ty-$cy)**2)}]
        if {$dist < 10} {
            $::canvas delete $mid; 
            set eid [$::canvas create oval [list [expr {$tx-2}] [expr {$ty-2}] [expr {$tx+2}] [expr {$ty+2}]] -fill "#a6e3a1" -outline ""] ;# Green Explosion
            lappend ::explosions [list $eid $tx $ty 2 60 1]; play_sound "boom"
        } else {
            set step_x [expr {($tx-$cx)/$dist * $speed}]; set step_y [expr {($ty-$cy)/$dist * $speed}]
            set cx [expr {$cx + $step_x}]; set cy [expr {$cy + $step_y}]
            $::canvas coords $mid [list $x1 $y1 $cx $cy]; lappend next_pm [list $mid $x1 $y1 $x2 $y2 $cx $cy $speed $tx $ty]
        }
    }
    set ::player_missiles $next_pm
    
    set next_em {}
    foreach m $::enemy_missiles {
        lassign $m mid hid x1 y1 x2 y2 cx cy speed type tid tx ty
        set dist [expr {sqrt(($tx-$cx)**2 + ($ty-$cy)**2)}]
        if {$dist < 6} {
            $::canvas delete $hid
            $::canvas itemconfigure $mid -outline "#f9e2af" -width 1 ;# Use -outline for trace
            if {$type eq "city"} {
                set c [lindex $::cities $tid]; if {[lindex $c 3]} { lset ::cities $tid 3 0; $::canvas delete [lindex $c 0]; play_sound "city" }
            } else { lset ::silos $tid 3 0 }
        } else {
            set step_x [expr {($tx-$cx)/$dist * $speed}]; set step_y [expr {($ty-$cy)/$dist * $speed}]
            set cx [expr {$cx + $step_x}]; set cy [expr {$cy + $step_y}]
            $::canvas coords $mid [list $x1 $y1 $cx $cy]
            $::canvas coords $hid [list [expr {$cx-2}] [expr {$cy-2}] [expr {$cx+2}] [expr {$cy+2}]]
            set hit 0; foreach ex $::explosions {
                lassign $ex eid exy ey r mr state
                if {[expr {sqrt(($cx-$exy)**2 + ($cy-$ey)**2)}] < $r} { 
                    $::canvas delete $hid; set hit 1; incr ::score 25
                    $::canvas itemconfigure $mid -outline "#f9e2af" -width 1 ;# Use -outline
                    break 
                }
            }
            if {!$hit} { lappend next_em [list $mid $hid $x1 $y1 $x2 $y2 $cx $cy $speed $type $tid $tx $ty] } else { $::score_lbl configure -text "Score: $::score" }
        }
    }
    set ::enemy_missiles $next_em
    
    set next_ex {}
    foreach ex $::explosions {
        lassign $ex eid exy ey r mr state
        if {$state == 1} { set r [expr {$r + 3}]; if {$r >= $mr} { set state 2 } } else { set r [expr {$r - 1.5}]; if {$r <= 0} { $::canvas delete $eid; continue } }
        $::canvas coords $eid [list [expr {$exy-$r}] [expr {$ey-$r}] [expr {$exy+$r}] [expr {$ey+$r}]]
        lappend next_ex [list $eid $exy $ey $r $mr $state]
    }
    set ::explosions $next_ex
    
    set alive_cities 0; foreach c $::cities { if {[lindex $c 3]} { incr alive_cities } }
    if {$alive_cities == 0} { set ::game_over 1; $::canvas create text {400 300} -text "GAME OVER" -font "Sans Bold 72" -fill "#f38ba8" }
    if {[llength $::enemy_missiles] == 0 && $::missiles_left == 0 && [llength $::player_missiles] == 0} {
        if {$::current_level < 3} { incr ::current_level; play_sound "next"; init_level $::current_level } else { set ::game_over 1; $::canvas create text {400 300} -text "PLANET SAVED!" -font "Sans Bold 72" -fill "#a6e3a1" }
    }
    return 1
}

init_level 1
$::canvas bind all pressed {fire_missile %x %y}
set ::tick_id [gtk_ffi::add_tick_callback [$::canvas pointer] update_game]
$win present
$win setFocus $win
gcl::mainLoop
