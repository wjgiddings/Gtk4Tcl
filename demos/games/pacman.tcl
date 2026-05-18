# pacman.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Pac-Man Arcade" -defaultSize {600 800}]
set vbox [gcl::box -orientation vertical]
$win add $vbox

# Header
set header [gcl::box -orientation horizontal -spacing 20 -style "padding: 10px; background: #1e1e2e; border-bottom: 2px solid #313244;"]
$vbox add $header
set score_lbl [gcl::label -text "Score: 0" -style "color: #f9e2af; font-weight: bold; font-size: 16pt;"]
$header add $score_lbl -expand 1
set level_lbl [gcl::label -text "Level: 1" -style "color: #cba6f7; font-weight: bold; font-size: 16pt;"]
$header add $level_lbl
set lives_lbl [gcl::label -text "Lives: 3" -style "color: #f38ba8; font-weight: bold; font-size: 16pt;"]
$header add $lives_lbl

set ::canvas [gcl::canvas -background "#11111b" -width 570 -height 600]
$vbox add $::canvas -expand 1 -fill 1 -halign center

# Game State
set ::tile_size 30
set ::score 0
set ::lives 3
set ::current_level 1
set ::game_over 0
set ::game_started 0
set ::tick_count 0

set ::mazes {
    {
        "WWWWWWWWWWWWWWWWWWW"
        "W........W........W"
        "W.WW.WWW.W.WWW.WW.W"
        "W.WW.WWW.W.WWW.WW.W"
        "W.................W"
        "W.WW.W.WWWWW.W.WW.W"
        "W....W...W...W....W"
        "WWWW.WWW W WWW.WWWW"
        "   W.W       W.W"
        "WWWW.W WW-WW W.WWWW"
        "    .  W   W  .    "
        "WWWW.W WWWWW W.WWWW"
        "   W.W       W.W"
        "WWWW.W WWWWW W.WWWW"
        "W........W........W"
        "W.WW.WWW.W.WWW.WW.W"
        "W..W...........W..W"
        "WW.W.W.WWWWW.W.W.WW"
        "W....W...W...W....W"
        "WWWWWWWWWWWWWWWWWWW"
    }
    {
        "WWWWWWWWWWWWWWWWWWW"
        "W.................W"
        "W.WWWW.WWWWW.WWWW.W"
        "W.W....W...W....W.W"
        "W.W.WW.W.W.W.WW.W.W"
        "W...W..W.W.W..W...W"
        "W.W.WW.W.W.W.WW.W.W"
        "W.W....W...W....W.W"
        "W.WWWW.WWWWW.WWWW.W"
        "W.................W"
        "W.WWWW.WWWWW.WWWW.W"
        "W.W....W...W....W.W"
        "W.W.WW.W.W.W.WW.W.W"
        "W...W..W.W.W..W...W"
        "W.W.WW.W.W.W.WW.W.W"
        "W.W....W...W....W.W"
        "W.WWWW.WWWWW.WWWW.W"
        "W.................W"
        "WWWWWWWWWWWWWWWWWWW"
    }
    {
        "WWWWWWWWWWWWWWWWWWW"
        "W........W........W"
        "W.WWWWWW.W.WWWWWW.W"
        "W.W......W......W.W"
        "W.W.WWWW.W.WWWW.W.W"
        "W.W.W....W....W.W.W"
        "W.W.W.WW.W.WW.W.W.W"
        "W.W.W.W..W..W.W.W.W"
        "W.W.W.W.W W.W.W.W.W"
        "W.W.W.W W W.W.W.W.W"
        "W.W.W.W..W..W.W.W.W"
        "W.W.W.WW.W.WW.W.W.W"
        "W.W.W....W....W.W.W"
        "W.W.WWWW.W.WWWW.W.W"
        "W.W......W......W.W"
        "W.WWWWWW.W.WWWWWW.W"
        "W........W........W"
        "WWWWWWWWWWWWWWWWWWW"
    }
}

set ::pac_x 9; set ::pac_y 15
set ::pac_dir_x 0; set ::pac_dir_y 0
set ::pac_next_dir_x 0; set ::pac_next_dir_y 0
set ::pac_mouth 0
set ::pac_mouth_dir 1

set ::ghost_colors {"#f38ba8" "#fab387" "#89b4fa" "#f5c2e7"}
set ::ghosts {}
set ::dots {}
set ::pac_item ""
set ::ghost_items {}

proc init_level {n} {
    set ::maze_layout [lindex $::mazes [expr {$n - 1}]]
    set ::pac_x 9; set ::pac_y 15
    set ::pac_dir_x 0; set ::pac_dir_y 0
    set ::pac_next_dir_x 0; set ::pac_next_dir_y 0
    set ::ghosts {}
    set speed [expr {12 - $n}]
    if {$speed < 4} { set speed 4 }
    set ::ghost_tick_rate $speed
    
    # Place ghosts at center
    set idx 0
    foreach c $::ghost_colors {
        lappend ::ghosts [list [expr {8 + $idx % 3}] [expr {8 + $idx / 3}] $c 0 0]
        incr idx
    }
    draw_maze
    draw_actors
    $::level_lbl configure -text "Level: $::current_level"
}

proc draw_maze {} {
    $::canvas delete all
    set ::dots {}
    set y 0
    foreach row $::maze_layout {
        set x 0
        foreach char [split $row ""] {
            set x1 [expr {$x * $::tile_size}]; set y1 [expr {$y * $::tile_size}]
            set x2 [expr {$x1 + $::tile_size}]; set y2 [expr {$y1 + $::tile_size}]
            if {$char eq "W"} {
                $::canvas create rect [list $x1 $y1 $x2 $y2] -fill "#1e66f5" -outline "#11111b" -width 2
            } elseif {$char eq "."} {
                set cx [expr {($x1 + $x2) / 2.0}]; set cy [expr {($y1 + $y2) / 2.0}]
                set dot [$::canvas create oval [list [expr {$cx-3}] [expr {$cy-3}] [expr {$cx+3}] [expr {$cy+3}]] -fill "#f9e2af" -tags "dot"]
                lappend ::dots [list $x $y $dot]
            }
            incr x
        }
        incr y
    }
}

proc play_sound {type} {
    set wave "square"; set freq 440; set dur 50; set gain 0.3
    ::switch -- $type {
        "waka"  { set freq [expr {200 + ($::tick_count % 5) * 50}]; set dur 40; set wave "sine" }
        "eat"   { set freq 900; set dur 60; set wave "square" }
        "death" { set freq 150; set dur 500; set wave "saw"; set gain 0.5 }
        "win"   { set freq 1000; set dur 800; set wave "square"; set gain 0.4 }
        "next"  { set freq 600; set dur 300; set wave "sine" }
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

proc create_ghost_shape {x y color} {
    set r 12; set pts {}
    for {set a 180} {$a <= 360} {incr a 20} {
        set rad [expr {$a * 3.14159 / 180.0}]
        lappend pts [expr {$x + cos($rad)*$r}] [expr {$y + sin($rad)*$r}]
    }
    lappend pts [expr {$x + $r}] [expr {$y + $r}]
    lappend pts [expr {$x + $r*0.6}] [expr {$y + $r*0.7}]
    lappend pts [expr {$x + $r*0.2}] [expr {$y + $r}]
    lappend pts [expr {$x - $r*0.2}] [expr {$y + $r*0.7}]
    lappend pts [expr {$x - $r*0.6}] [expr {$y + $r}]
    lappend pts [expr {$x - $r}] [expr {$y + $r}]
    $::canvas create polygon $pts -fill $color -tags "actor"
    $::canvas create oval [list [expr {$x-6}] [expr {$y-4}] [expr {$x-2}] [expr {$y}]] -fill "white" -tags "actor"
    $::canvas create oval [list [expr {$x+2}] [expr {$y-4}] [expr {$x+6}] [expr {$y}]] -fill "white" -tags "actor"
}

proc draw_actors {} {
    $::canvas delete "actor"
    # Pac-Man
    set px [expr {$::pac_x * $::tile_size + 15}]; set py [expr {$::pac_y * $::tile_size + 15}]
    set angle 0
    if {$::pac_dir_x == 1} { set angle 0 } elseif {$::pac_dir_x == -1} { set angle 180 }
    if {$::pac_dir_y == 1} { set angle 90 } elseif {$::pac_dir_y == -1} { set angle 270 }
    set m $::pac_mouth; set pts {}; lappend pts $px $py
    for {set a [expr {$angle + $m}]} {$a <= [expr {$angle + 360 - $m}]} {incr a 20} {
        set rad [expr {$a * 3.14159 / 180.0}]
        lappend pts [expr {$px + cos($rad)*13}] [expr {$py + sin($rad)*13}]
    }
    $::canvas create polygon $pts -fill "#f9e2af" -tags "actor"
    # Ghosts
    foreach g $::ghosts {
        lassign $g gx gy color dx dy
        create_ghost_shape [expr {$gx * $::tile_size + 15}] [expr {$gy * $::tile_size + 15}] $color
    }
}

proc is_wall {x y} {
    if {$x < 0} { set x 18 } elseif {$x >= 19} { set x 0 }
    if {$y < 0 || $y >= [llength $::maze_layout]} { return 1 }
    set row [lindex $::maze_layout $y]
    return [expr {[string index $row $x] eq "W"}]
}

proc update_game {args} {
    if {[info commands $::canvas] eq ""} { return 0 }
    if {$::game_over || !$::game_started} { return 1 }
    incr ::tick_count
    set ::pac_mouth [expr {$::pac_mouth + $::pac_mouth_dir * 8}]
    if {$::pac_mouth >= 45} { set ::pac_mouth_dir -1 } elseif {$::pac_mouth <= 0} { set ::pac_mouth_dir 1 }
    
    if {$::tick_count % 8 == 0} {
        if {$::pac_next_dir_x != 0 || $::pac_next_dir_y != 0} {
            set nx [expr {$::pac_x + $::pac_next_dir_x}]; set ny [expr {$::pac_y + $::pac_next_dir_y}]
            if {![is_wall $nx $ny]} { set ::pac_dir_x $::pac_next_dir_x; set ::pac_dir_y $::pac_next_dir_y }
        }
        set nx [expr {$::pac_x + $::pac_dir_x}]; set ny [expr {$::pac_y + $::pac_dir_y}]
        if {$nx < 0} { set nx 18 } elseif {$nx >= 19} { set nx 0 }
        if {![is_wall $nx $ny]} {
            set ::pac_x $nx; set ::pac_y $ny
            if {$::pac_dir_x != 0 || $::pac_dir_y != 0} { play_sound "waka" }
            set new_dots {}
            foreach d $::dots {
                lassign $d dx dy did
                if {$dx == $::pac_x && $dy == $::pac_y} {
                    $::canvas delete $did; incr ::score 10; $::score_lbl configure -text "Score: $::score"; play_sound "eat"
                } else { lappend new_dots $d }
            }
            set ::dots $new_dots
            if {[llength $::dots] == 0} {
                if {$::current_level < 3} {
                    incr ::current_level; play_sound "next"; init_level $::current_level
                } else {
                    set ::game_over 1; play_sound "win"; $::canvas create text {285 300} -text "ARCADE CLEARED!" -font "Sans Bold 48" -fill "#a6e3a1"
                }
            }
        }
    }
    if {$::tick_count % $::ghost_tick_rate == 0} {
        set new_ghosts {}
        foreach g $::ghosts {
            lassign $g gx gy color dx dy
            set nx [expr {$gx + $dx}]; set ny [expr {$gy + $dy}]
            if {[is_wall $nx $ny] || (rand() > 0.8)} {
                set valid {}
                foreach d {{1 0} {-1 0} {0 1} {0 -1}} { if {![is_wall [expr {$gx+[lindex $d 0]}] [expr {$gy+[lindex $d 1]}]]} { lappend valid $d } }
                if {[llength $valid] > 0} { lassign [lindex $valid [expr {int(rand()*[llength $valid])}]] dx dy }
            }
            set gx [expr {$gx + $dx}]; set gy [expr {$gy + $dy}]
            if {$gx < 0} { set gx 18 } elseif {$gx >= 19} { set gx 0 }
            lappend new_ghosts [list $gx $gy $color $dx $dy]
            if {$gx == $::pac_x && $gy == $::pac_y} {
                incr ::lives -1; $::lives_lbl configure -text "Lives: $::lives"; play_sound "death"
                if {$::lives <= 0} { set ::game_over 1; $::canvas create text {285 300} -text "GAME OVER" -font "Sans Bold 48" -fill "#f38ba8" } else { set ::pac_x 9; set ::pac_y 15; set ::pac_dir_x 0; set ::pac_dir_y 0 }
            }
        }
        set ::ghosts $new_ghosts
    }
    draw_actors; return 1
}

set ec [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer [$win pointer] pointer $ec
gtk_ffi::signal_connect $ec "key-pressed" {pointer uint uint uint} on_key
proc on_key {ctrl keyval keycode state} {
    set ::game_started 1
    if {$keyval == 65362} { set ::pac_next_dir_x 0; set ::pac_next_dir_y -1 }
    if {$keyval == 65364} { set ::pac_next_dir_x 0; set ::pac_next_dir_y 1 }
    if {$keyval == 65361} { set ::pac_next_dir_x -1; set ::pac_next_dir_y 0 }
    if {$keyval == 65363} { set ::pac_next_dir_x 1; set ::pac_next_dir_y 0 }
    return 1
}

set footer [gcl::box -orientation horizontal -spacing 10 -style "padding: 10px; background: #1e1e2e;"]
$vbox add $footer
$footer add [gcl::button -label "Help" -onClicked {
    gcl::dialog -title "Pac-Man Help" -text "Objective:\n• Eat all the pellets in the maze while avoiding the ghosts.\n\nControls:\n• Use ARROW KEYS to change direction.\n• Pac-Man moves automatically once a direction is chosen.\n\nRules:\n• If a ghost touches you, you lose a life.\n• Clear the maze to advance to the next level."
}]
$footer add [gcl::button -label "Quit" -onClicked {exit} -styleClass "destructive-action"] -expand 1 -halign end

init_level 1
set ::pac_tick_id [gtk_ffi::add_tick_callback [$::canvas pointer] update_game]
$win present
gcl::mainLoop
