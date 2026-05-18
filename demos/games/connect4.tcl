# connect4.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Connect 4" -defaultSize {800 800}]
set vbox [gcl::box -orientation vertical]
$win add $vbox

# Control Bar
set controls [gcl::box -orientation horizontal -spacing 20 -style "padding: 15px; background: #1e1e2e;"]
$vbox add $controls

set status_lbl [gcl::label -text "Player 1's Turn" -style "color: #f38ba8; font-weight: bold; font-size: 16pt;"]
$controls add $status_lbl -expand 1

set ::cpu_mode 1
set cpu_btn [gcl::checkButton -label "Play against CPU" -active 1 -variable ::cpu_mode]
$controls add $cpu_btn

set help_btn [gcl::button -label "Help" -onClicked {
    gcl::dialog -title "Connect 4 Help" -text "Objective:\n• Connect 4 pieces in a row (horizontally, vertically, or diagonally) before your opponent.\n\nControls:\n• Click a column to drop a piece.\n• Mouse hover shows your target column.\n• Toggle 'Play against CPU' to challenge the AI."
}]
$controls add $help_btn

set restart_btn [gcl::button -label "Restart" -onClicked {restart_game}]
$controls add $restart_btn

set quit_btn [gcl::button -label "Quit" -onClicked {exit} -styleClass "destructive-action"]
$controls add $quit_btn

set ::canvas [gcl::canvas -background "#11111b" -width 700 -height 600]
$vbox add $::canvas -expand 1 -fill 1 -halign center -valign center

# Game State
set ::cols 7; set ::rows 6
set ::board {} ;# List of lists
set ::turn 1   ;# 1 or 2
set ::game_over 0
set ::cell_size 90
set ::offset_x 35
set ::offset_y 30
set ::animating 0

proc play_sound {type} {
    set freq 440
    switch -- $type {
        "drop"  { set freq 400 }
        "win"   { set freq 600 }
    }
    set pipeline [gtk_ffi::call gst_parse_launch pointer string "audiotestsrc wave=sine freq=$freq num-buffers=5 ! audioconvert ! autoaudiosink" pointer 0]
    if {$pipeline != 0} {
        gtk_ffi::call gst_element_set_state int pointer $pipeline int 4
        after 200 [list apply {{p} {
            gtk_ffi::call gst_element_set_state int pointer $p int 1
            gtk_ffi::call g_object_unref void pointer $p
        }} $pipeline]
    }
}

proc init_board {} {
    set ::board {}
    for {set r 0} {$r < $::rows} {incr r} {
        set row {}
        for {set c 0} {$c < $::cols} {incr c} { lappend row 0 }
        lappend ::board $row
    }
}

proc draw_board {{highlight_col -1}} {
    if {[info commands $::canvas] eq ""} return
    $::canvas delete "all"
    # Draw Board Background
    $::canvas create rect {0 0 700 600} -fill "#1e1e2e" -outline ""
    
    # Draw Column Highlight
    if {$highlight_col != -1 && !$::game_over && !$::animating} {
        set hx1 [expr {$::offset_x + $highlight_col * $::cell_size - 5}]
        set hx2 [expr {$hx1 + $::cell_size + 10}]
        $::canvas create rect [list $hx1 0 $hx2 600] -fill "#313244" -outline ""
    }

    # Draw Slots
    for {set r 0} {$r < $::rows} {incr r} {
        for {set c 0} {$c < $::cols} {incr c} {
            set x1 [expr {$::offset_x + $c * $::cell_size}]
            set y1 [expr {$::offset_y + $r * $::cell_size}]
            set x2 [expr {$x1 + 80}]
            set y2 [expr {$y1 + 80}]
            
            set val [lindex [lindex $::board $r] $c]
            set color "#11111b" ;# Hole
            if {$val == 1} { set color "#f38ba8" } ;# Player 1 (Red)
            if {$val == 2} { set color "#f9e2af" } ;# Player 2 (Yellow)
            
            $::canvas create oval [list $x1 $y1 $x2 $y2] -fill $color
        }
    }
}

proc check_winner {r c p {temp_board ""}} {
    if {$temp_board eq ""} { set b $::board } else { set b $temp_board }
    set dirs {{0 1} {1 0} {1 1} {1 -1}}
    foreach d $dirs {
        set count 1
        lassign $d dr dc
        for {set i 1} {$i < 4} {incr i} {
            set nr [expr {$r + $dr * $i}]
            set nc [expr {$c + $dc * $i}]
            if {$nr >= 0 && $nr < $::rows && $nc >= 0 && $nc < $::cols && [lindex [lindex $b $nr] $nc] == $p} { incr count } else { break }
        }
        for {set i 1} {$i < 4} {incr i} {
            set nr [expr {$r - $dr * $i}]
            set nc [expr {$c - $dc * $i}]
            if {$nr >= 0 && $nr < $::rows && $nc >= 0 && $nc < $::cols && [lindex [lindex $b $nr] $nc] == $p} { incr count } else { break }
        }
        if {$count >= 4} { return 1 }
    }
    return 0
}

proc animate_drop {col target_row current_row p} {
    set ::animating 1
    if {$current_row > 0} {
        set prev [expr {$current_row - 1}]
        set r_list [lindex $::board $prev]
        set r_list [lreplace $r_list $col $col 0]
        set ::board [lreplace $::board $prev $prev $r_list]
    }
    set r_list [lindex $::board $current_row]
    set r_list [lreplace $r_list $col $col $p]
    set ::board [lreplace $::board $current_row $current_row $r_list]
    
    draw_board
    
    if {$current_row < $target_row} {
        after 40 [list animate_drop $col $target_row [expr {$current_row + 1}] $p]
    } else {
        set ::animating 0
        play_sound "drop"
        if {[check_winner $target_row $col $p]} {
            finalize_win $p
        } else {
            next_turn
        }
    }
}

proc finalize_win {p} {
    set ::game_over 1
    play_sound "win"
    global status_lbl
    if {$p == 1} {
        $status_lbl configure -text "PLAYER 1 WINS!" -style "color: #f38ba8; font-weight: bold; font-size: 20pt;"
    } else {
        $status_lbl configure -text "PLAYER 2 WINS!" -style "color: #f9e2af; font-weight: bold; font-size: 20pt;"
    }
}

proc next_turn {} {
    set ::turn [expr {$::turn == 1 ? 2 : 1}]
    global status_lbl
    if {$::turn == 1} {
        $status_lbl configure -text "Player 1's Turn" -style "color: #f38ba8; font-weight: bold; font-size: 16pt;"
    } else {
        $status_lbl configure -text "CPU is thinking..." -style "color: #f9e2af; font-weight: bold; font-size: 16pt;"
        if {$::cpu_mode} {
            after 800 cpu_move
        } else {
            $status_lbl configure -text "Player 2's Turn" -style "color: #f9e2af; font-weight: bold; font-size: 16pt;"
        }
    }
}

proc cpu_move {} {
    if {$::game_over} return
    set best_col -1
    
    # 1. Try to win
    for {set c 0} {$c < $::cols} {incr c} {
        set r [get_lowest_row $c]
        if {$r != -1} {
            set b_tmp $::board
            set r_list [lindex $b_tmp $r]
            set r_list [lreplace $r_list $c $c 2]
            set b_tmp [lreplace $b_tmp $r $r $r_list]
            if {[check_winner $r $c 2 $b_tmp]} { set best_col $c; break }
        }
    }
    
    # 2. Block player
    if {$best_col == -1} {
        for {set c 0} {$c < $::cols} {incr c} {
            set r [get_lowest_row $c]
            if {$r != -1} {
                set b_tmp $::board
                set r_list [lindex $b_tmp $r]
                set r_list [lreplace $r_list $c $c 1]
                set b_tmp [lreplace $b_tmp $r $r $r_list]
                if {[check_winner $r $c 1 $b_tmp]} { set best_col $c; break }
            }
        }
    }
    
    # 3. Random valid move
    if {$best_col == -1} {
        set valid {}
        foreach c {3 2 4 1 5 0 6} {
            if {[get_lowest_row $c] != -1} { lappend valid $c }
        }
        if {[llength $valid] > 0} {
            set best_col [lindex $valid 0] ;# Prefer center
        }
    }
    
    if {$best_col != -1} { drop_piece $best_col }
}

proc get_lowest_row {col} {
    for {set r [expr {$::rows - 1}]} {$r >= 0} {incr r -1} {
        if {[lindex [lindex $::board $r] $col] == 0} { return $r }
    }
    return -1
}

proc drop_piece {col} {
    if {$::game_over || $::animating} return
    set row [get_lowest_row $col]
    if {$row == -1} return
    animate_drop $col $row 0 $::turn
}

proc on_click {x y} {
    if {$::cpu_mode && $::turn == 2} return
    set col [expr {int(($x - $::offset_x) / $::cell_size)}]
    if {$col >= 0 && $col < $::cols} { drop_piece $col }
}

proc on_motion {x y} {
    if {$::game_over || $::animating} return
    if {$::cpu_mode && $::turn == 2} { draw_board; return }
    set col [expr {int(($x - $::offset_x) / $::cell_size)}]
    if {$col >= 0 && $col < $::cols} { draw_board $col } else { draw_board }
}

# Connect canvas events
$::canvas bind all pressed {on_click %x %y}
$::canvas bind all motion {on_motion %x %y}
$::canvas bind all leave {draw_board}

proc restart_game {} {
    set ::game_over 0
    set ::turn 1
    init_board
    draw_board
    global status_lbl
    $status_lbl configure -text "Player 1's Turn" -style "color: #f38ba8; font-weight: bold; font-size: 16pt;"
}

init_board
draw_board
$win present
gcl::mainLoop
