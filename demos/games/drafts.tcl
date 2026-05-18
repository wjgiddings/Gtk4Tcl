# drafts.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Drafts (Checkers)" -defaultSize {700 850}]
set vbox [gcl::box -orientation vertical]
$win add $vbox

# Header
set header [gcl::box -orientation horizontal -spacing 20 -style "padding: 15px; background: #1e1e2e;"]
$vbox add $header
set status_lbl [gcl::label -text "White's Turn" -style "color: #cdd6f4; font-weight: bold; font-size: 16pt;"]
$header add $status_lbl -expand 1

set ::cpu_mode 1
set cpu_btn [gcl::checkButton -label "Play against CPU" -active 1 -variable ::cpu_mode]
$header add $cpu_btn

$header add [gcl::button -label "Restart" -onClicked {restart_game}]
$header add [gcl::button -label "Help" -onClicked {
    gcl::dialog -title "Drafts Help" -text "Objective:\n• Capture all of your opponent's pieces or block them from moving.\n\nRules:\n• Pieces move diagonally forward to an adjacent empty square.\n• Jumps are captures. If you jump over an opponent's piece, it is removed.\n• Kings (marked with 'K') can move and jump diagonally in both directions."
}]
$header add [gcl::button -label "Quit" -onClicked {exit} -styleClass "destructive-action"]

set ::canvas [gcl::canvas -background "#11111b" -width 640 -height 640]
$vbox add $::canvas -expand 1 -fill 1 -halign center -valign center

# Game State
set ::board {} ;# 8x8 list of lists. 0=empty, 1=white, 2=red, 11=white king, 22=red king
set ::turn 1   ;# 1 (White) or 2 (Red)
set ::selected -1 ;# {r c}
set ::cell_size 80
set ::game_over 0
set ::animating 0

proc play_sound {type} {
    set wave "sine"; set freq 440; set dur 50; set gain 0.3
    ::switch -- $type {
        "select"  { set freq 600; set dur 40 }
        "move"    { set freq 400; set dur 80; set wave "square" }
        "capture" { set freq 200; set dur 150; set wave "saw" }
        "win"     { set freq 800; set dur 500; set wave "square" }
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

proc init_board {} {
    set ::board {}
    for {set r 0} {$r < 8} {incr r} {
        set row {}
        for {set c 0} {$c < 8} {incr c} {
            set val 0
            if {(($r + $c) % 2) != 0} {
                if {$r < 3} { set val 2 } elseif {$r > 4} { set val 1 }
            }
            lappend row $val
        }
        lappend ::board $row
    }
}

proc draw_board {} {
    $::canvas delete all
    for {set r 0} {$r < 8} {incr r} {
        for {set c 0} {$c < 8} {incr c} {
            set x1 [expr {$c * $::cell_size}]; set y1 [expr {$r * $::cell_size}]
            set x2 [expr {$x1 + $::cell_size}]; set y2 [expr {$y1 + $::cell_size}]
            set color [expr {(($r + $c) % 2) == 0 ? "#313244" : "#1e1e2e"}]
            if {$::selected ne "-1"} {
                lassign $::selected sr sc
                if {$r == $sr && $c == $sc} { set color "#45475a" }
            }
            $::canvas create rect [list $x1 $y1 $x2 $y2] -fill $color -outline ""
            set val [lindex [lindex $::board $r] $c]
            if {$val != 0} {
                set px1 [expr {$x1 + 10}]; set py1 [expr {$y1 + 10}]
                set px2 [expr {$x2 - 10}]; set py2 [expr {$y2 - 10}]
                set pcolor [expr {($val == 1 || $val == 11) ? "#cdd6f4" : "#f38ba8"}]
                $::canvas create oval [list $px1 $py1 $px2 $py2] -fill $pcolor
                if {$val > 10} {
                    $::canvas create text [list [expr {($x1+$x2)/2}] [expr {($y1+$y2)/2}]] -text "K" -fill "#11111b" -font "Sans Bold 20"
                }
            }
        }
    }
}

proc get_piece {r c} { return [lindex [lindex $::board $r] $c] }
proc set_piece {r c v} {
    set row [lindex $::board $r]
    set row [lreplace $row $c $c $v]
    set ::board [lreplace $::board $r $r $row]
}

proc is_valid_move {sr sc dr dc {p -1}} {
    if {$p == -1} { set p [get_piece $sr $sc] }
    if {[get_piece $dr $dc] != 0} { return 0 }
    set dr_diff [expr {$dr - $sr}]
    set dc_diff [expr {abs($dc - $sc)}]
    if {$dc_diff == 1} {
        if {$p == 1 && $dr_diff == -1} { return 1 }
        if {$p == 2 && $dr_diff == 1} { return 1 }
        if {$p > 10 && abs($dr_diff) == 1} { return 1 }
    }
    if {$dc_diff == 2} {
        set mid_r [expr {($sr + $dr) / 2}]
        set mid_c [expr {($sc + $dc) / 2}]
        set mid_p [get_piece $mid_r $mid_c]
        if {$mid_p != 0 && ($mid_p % 10) != ($p % 10)} {
            if {$p == 1 && $dr_diff == -2} { return 1 }
            if {$p == 2 && $dr_diff == 2} { return 1 }
            if {$p > 10 && abs($dr_diff) == 2} { return 1 }
        }
    }
    return 0
}

proc execute_move {sr sc dr dc} {
    set p [get_piece $sr $sc]
    set captured 0
    if {abs($dr - $sr) == 2} {
        set mid_r [expr {($sr + $dr) / 2}]; set mid_c [expr {($sc + $dc) / 2}]
        set_piece $mid_r $mid_c 0; set captured 1
    }
    if {$p == 1 && $dr == 0} { set p 11 }
    if {$p == 2 && $dr == 7} { set p 22 }
    set_piece $sr $sc 0; set_piece $dr $dc $p
    set ::selected -1
    if {$captured} { play_sound "capture" } else { play_sound "move" }
    set ::turn [expr {$::turn == 1 ? 2 : 1}]
    update_status; draw_board; check_win
    if {!$::game_over && $::turn == 2 && $::cpu_mode} { after 800 cpu_move }
}

proc cpu_move {} {
    if {$::game_over || $::turn == 1} return
    set jumps {}; set moves {}
    for {set r 0} {$r < 8} {incr r} {
        for {set c 0} {$c < 8} {incr c} {
            set p [get_piece $r $c]
            if {$p != 0 && ($p % 10) == 2} {
                foreach {dr dc} {-1 -1 -1 1 1 -1 1 1 -2 -2 -2 2 2 -2 2 2} {
                    set nr [expr {$r + $dr}]; set nc [expr {$c + $dc}]
                    if {$nr >= 0 && $nr < 8 && $nc >= 0 && $nc < 8} {
                        if {[is_valid_move $r $c $nr $nc $p]} {
                            if {abs($dr) == 2} { lappend jumps [list $r $c $nr $nc] } else { lappend moves [list $r $c $nr $nc] }
                        }
                    }
                }
            }
        }
    }
    if {[llength $jumps] > 0} {
        lassign [lindex $jumps [expr {int(rand()*[llength $jumps])}]] sr sc dr dc
        execute_move $sr $sc $dr $dc
    } elseif {[llength $moves] > 0} {
        lassign [lindex $moves [expr {int(rand()*[llength $moves])}]] sr sc dr dc
        execute_move $sr $sc $dr $dc
    }
}

proc on_click {x y} {
    if {$::game_over || ($::turn == 2 && $::cpu_mode)} return
    set c [expr {int($x / $::cell_size)}]; set r [expr {int($y / $::cell_size)}]
    if {$c < 0 || $c >= 8 || $r < 0 || $r >= 8} return
    set val [get_piece $r $c]
    if {$::selected eq "-1"} {
        if {$val != 0 && ($val % 10) == $::turn} {
            set ::selected [list $r $c]; play_sound "select"; draw_board
        }
    } else {
        lassign $::selected sr sc
        if {$r == $sr && $c == $sc} { set ::selected -1; draw_board; return }
        if {[is_valid_move $sr $sc $r $c]} { execute_move $sr $sc $r $c } else { set ::selected -1; draw_board }
    }
}

proc update_status {} {
    global status_lbl
    if {$::turn == 1} {
        $status_lbl configure -text "White's Turn" -style "color: #cdd6f4; font-weight: bold; font-size: 16pt;"
    } else {
        $status_lbl configure -text [expr {$::cpu_mode ? "CPU is thinking..." : "Red's Turn"}] -style "color: #f38ba8; font-weight: bold; font-size: 16pt;"
    }
}

proc check_win {} {
    set w 0; set r 0
    foreach row $::board {
        foreach p $row { if {$p == 1 || $p == 11} { incr w }; if {$p == 2 || $p == 22} { incr r } }
    }
    if {$w == 0} { finalize_win 2 } elseif {$r == 0} { finalize_win 1 }
}

proc finalize_win {p} {
    set ::game_over 1; play_sound "win"
    global status_lbl
    if {$p == 1} { $status_lbl configure -text "WHITE WINS!" -style "color: #cdd6f4; font-weight: bold; font-size: 20pt;" } else { $status_lbl configure -text "RED WINS!" -style "color: #f38ba8; font-weight: bold; font-size: 20pt;" }
}

proc restart_game {} {
    set ::game_over 0; set ::turn 1; set ::selected -1; init_board; draw_board; update_status
}

init_board
draw_board
$::canvas bind all pressed {on_click %x %y}
$win present
gcl::mainLoop
