# asteroids.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Asteroids Arcade" -defaultSize {800 850}]
set vbox [gcl::box -orientation vertical]
$win add $vbox

# Header
set header [gcl::box -orientation horizontal -spacing 20 -style "padding: 15px; background: #000000; border-bottom: 2px solid #333;"]
$vbox add $header
set score_lbl [gcl::label -text "Score: 0" -style "color: #ffffff; font-weight: bold; font-size: 16pt;"]
$header add $score_lbl -expand 1
set level_lbl [gcl::label -text "Level: 1" -style "color: #89b4fa; font-weight: bold; font-size: 16pt;"]
$header add $level_lbl -expand 1
set lives_lbl [gcl::label -text "Lives: 3" -style "color: #f38ba8; font-weight: bold; font-size: 16pt;"]
$header add $lives_lbl

$header add [gcl::button -label "Help" -onClicked {
    gcl::dialog -title "Asteroids Help" -text "Objective:\n• Destroy all asteroids while avoiding collisions.\n\nControls:\n• UP ARROW: Thrust\n• LEFT/RIGHT ARROWS: Rotate ship\n• SPACE: Fire laser"
}]

set ::canvas [gcl::canvas -background "#000000" -width 800 -height 600]
$vbox add $::canvas -expand 1 -fill 1 -halign center

# Game State
set ::ship_x 400.0; set ::ship_y 300.0
set ::ship_angle -90.0; set ::ship_vx 0.0; set ::ship_vy 0.0
set ::bullets {}
set ::asteroids {}
set ::score 0; set ::lives 3; set ::current_level 1; set ::game_over 0
set ::keys {}
set ::tick_count 0
set ::last_shot 0

# Ship points rotated 90deg so (18, 0) is the tip (pointing RIGHT at 0 degrees)
set ::ship_points {-12 -15 18 0 -12 15 -4 0}

proc play_sound {type} {
    set wave "sine"; set freq 440; set dur 50; set gain 0.2
    ::switch -- $type {
        "fire"  { set freq 800; set dur 40; set wave "sine" }
        "boom"  { set freq 80; set dur 200; set wave "saw"; set gain 0.4 }
        "thrust" { set freq 120; set dur 40; set wave "saw"; set gain 0.1 }
        "death" { set freq 50; set dur 500; set wave "saw"; set gain 0.5 }
        "next"  { set freq 600; set dur 400; set wave "sine" }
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

proc create_asteroid {x y size} {
    set pts {}
    set num_pts [expr {8 + int(rand()*5)}]
    set radius [expr {$size == 3 ? 40 : ($size == 2 ? 20 : 10)}]
    for {set i 0} {$i < $num_pts} {incr i} {
        set a [expr {$i * 2 * 3.14159 / $num_pts}]
        set r [expr {$radius * (0.8 + rand()*0.4)}]
        lappend pts [expr {cos($a)*$r}] [expr {sin($a)*$r}]
    }
    set id [$::canvas create polygon $pts -outline "white" -fill "" -width 2]
    set vx [expr {(rand()*2-1) * (4-$size) * 0.7}]
    set vy [expr {(rand()*2-1) * (4-$size) * 0.7}]
    lappend ::asteroids [list $id $x $y $vx $vy $size $pts]
}

proc init_level {n} {
    $::canvas delete all
    set ::asteroids {}; set ::bullets {}
    set ::ship_x 400.0; set ::ship_y 300.0; set ::ship_vx 0.0; set ::ship_vy 0.0; set ::ship_angle -90.0
    for {set i 0} {$i < [expr {2 + $n}]} {incr i} {
        set ax [expr {rand()*800}]; set ay [expr {rand()*600}]
        while {[expr {sqrt(($ax-400)**2 + ($ay-300)**2)}] < 150} { set ax [expr {rand()*800}]; set ay [expr {rand()*600}] }
        create_asteroid $ax $ay 3
    }
    set ::ship_id [$::canvas create polygon {*}$::ship_points -outline "white" -fill "" -width 2]
    $::level_lbl configure -text "Level: $n"
}

proc update_game {args} {
    if {[info commands $::canvas] eq ""} { return 0 }
    if {$::game_over} { return 1 }
    incr ::tick_count
    
    # Input
    if {[lsearch $::keys "Left"] != -1} { set ::ship_angle [expr {$::ship_angle - 6.0}] }
    if {[lsearch $::keys "Right"] != -1} { set ::ship_angle [expr {$::ship_angle + 6.0}] }
    if {[lsearch $::keys "Up"] != -1} {
        set rad [expr {$::ship_angle * 3.14159 / 180.0}]
        set ::ship_vx [expr {$::ship_vx + cos($rad)*0.25}]
        set ::ship_vy [expr {$::ship_vy + sin($rad)*0.25}]
        if {$::tick_count % 8 == 0} { play_sound "thrust" }
    }
    
    # Physics
    set ::ship_vx [expr {$::ship_vx * 0.985}]; set ::ship_vy [expr {$::ship_vy * 0.985}]
    set ::ship_x [expr {fmod($::ship_x + $::ship_vx + 800, 800)}]
    set ::ship_y [expr {fmod($::ship_y + $::ship_vy + 600, 600)}]
    $::canvas itemconfigure $::ship_id -translate [list $::ship_x $::ship_y] -rotate $::ship_angle
    
    # Firing
    if {[lsearch $::keys "space"] != -1 && ($::tick_count - $::last_shot > 12)} {
        set rad [expr {$::ship_angle * 3.14159 / 180.0}]
        # Firing from the tip (18, 0)
        set bx [expr {$::ship_x + cos($rad)*18.0}]
        set by [expr {$::ship_y + sin($rad)*18.0}]
        set bid [$::canvas create oval [list [expr {$bx-2}] [expr {$by-2}] [expr {$bx+2}] [expr {$by+2}]] -fill "#ffffff" -outline ""]
        lappend ::bullets [list $bid $bx $by [expr {cos($rad)*12}] [expr {sin($rad)*12}] 60]
        set ::last_shot $::tick_count
        play_sound "fire"
    }
    
    # Bullets
    set next_bullets {}
    foreach b $::bullets {
        lassign $b bid bx by bvx bvy life
        set bx [expr {fmod($bx + $bvx + 800, 800)}]; set by [expr {fmod($by + $bvy + 600, 600)}]
        incr life -1
        if {$life > 0} {
            $::canvas coords $bid [list [expr {$bx-2}] [expr {$by-2}] [expr {$bx+2}] [expr {$by+2}]]
            set hit 0; set next_asts {}
            foreach a $::asteroids {
                lassign $a aid ax ay avx avy asize apts
                if {[expr {sqrt(($bx-$ax)**2 + ($by-$ay)**2)}] < [expr {$asize*12+5}]} {
                    set hit 1; $::canvas delete $bid; $::canvas delete $aid; play_sound "boom"; incr ::score [expr {$asize*100}]
                    $::score_lbl configure -text "Score: $::score"
                    if {$asize > 1} { create_asteroid $ax $ay [expr {$asize-1}]; create_asteroid $ax $ay [expr {$asize-1}] }
                } else { lappend next_asts $a }
            }
            set ::asteroids $next_asts
            if {!$hit} { lappend next_bullets [list $bid $bx $by $bvx $bvy $life] }
        } else { $::canvas delete $bid }
    }
    set ::bullets $next_bullets
    
    # Asteroids
    set next_asts {}
    foreach a $::asteroids {
        lassign $a aid ax ay avx avy asize apts
        set ax [expr {fmod($ax + $avx + 800, 800)}]
        set ay [expr {fmod($ay + $avy + 600, 600)}]
        $::canvas itemconfigure $aid -translate [list $ax $ay]
        if {[expr {sqrt(($::ship_x-$ax)**2 + ($::ship_y-$ay)**2)}] < [expr {$asize*12+15}]} {
            incr ::lives -1; $::lives_lbl configure -text "Lives: $::lives"; play_sound "death"
            if {$::lives <= 0} { set ::game_over 1; $::canvas create text {400 300} -text "GAME OVER" -font "Sans Bold 72" -fill "red" } else { set ::ship_x 400.0; set ::ship_y 300.0; set ::ship_vx 0.0; set ::ship_vy 0.0 }
        }
        lappend next_asts [list $aid $ax $ay $avx $avy $asize $apts]
    }
    set ::asteroids $next_asts
    if {[llength $::asteroids] == 0 && !$::game_over} { incr ::current_level; play_sound "next"; init_level $::current_level }
    return 1
}

proc get_key_name {val} {
    if {$val == 65362} { return "Up" }
    if {$val == 65361} { return "Left" }
    if {$val == 65363} { return "Right" }
    if {$val == 32 || $val == 65507 || $val == 65508} { return "space" }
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
gtk_ffi::call gtk_widget_grab_focus void pointer [$win pointer]
gcl::mainLoop
