# tetris_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Tetris" -defaultSize {400 650} -onClose { exit }]

# Main layout
set hbox [gcl::box -orientation horizontal -spacing 10 -margin 20]
$win add $hbox

# Canvas for game board
set canvas [gcl::canvas -background "#11111b" -width 300 -height 600]
$hbox add $canvas

# Sidebar for score and next piece
set sidebar [gcl::box -orientation vertical -spacing 20]
$hbox add $sidebar -expand 1

# Labels
set lbl_score [gcl::label -text "Score: 0" -style "font-size: 20px; font-weight: bold;"]
set lbl_lines [gcl::label -text "Lines: 0" -style "font-size: 16px;"]
set lbl_over [gcl::label -text "" -style "color: red; font-size: 20px; font-weight: bold;"]
$sidebar add $lbl_score
$sidebar add $lbl_lines
$sidebar add $lbl_over

# Configuration
set COLS 10
set ROWS 20
set CELL_SIZE 30
set EMPTY_COLOR "#1e1e2e"

# Initialize canvas rectangles
set ::cell_ids {}
for {set y 0} {$y < $ROWS} {incr y} {
    set row {}
    for {set x 0} {$x < $COLS} {incr x} {
        set px [expr {$x * $CELL_SIZE}]
        set py [expr {$y * $CELL_SIZE}]
        set id [$canvas create rect $px $py [expr {$px+$CELL_SIZE-1}] [expr {$py+$CELL_SIZE-1}] -fill $EMPTY_COLOR -outline "#313244"]
        lappend row $id
    }
    lappend ::cell_ids $row
}

# Tetromino Definitions (4x4 grids)
set ::SHAPES(I) {
    {0 0 0 0  1 1 1 1  0 0 0 0  0 0 0 0}
    {0 0 1 0  0 0 1 0  0 0 1 0  0 0 1 0}
    {0 0 0 0  0 0 0 0  1 1 1 1  0 0 0 0}
    {0 1 0 0  0 1 0 0  0 1 0 0  0 1 0 0}
}
set ::COLORS(I) "#89dceb"

set ::SHAPES(J) {
    {1 0 0 0  1 1 1 0  0 0 0 0  0 0 0 0}
    {0 1 1 0  0 1 0 0  0 1 0 0  0 0 0 0}
    {0 0 0 0  1 1 1 0  0 0 1 0  0 0 0 0}
    {0 1 0 0  0 1 0 0  1 1 0 0  0 0 0 0}
}
set ::COLORS(J) "#8caaee"

set ::SHAPES(L) {
    {0 0 1 0  1 1 1 0  0 0 0 0  0 0 0 0}
    {0 1 0 0  0 1 0 0  0 1 1 0  0 0 0 0}
    {0 0 0 0  1 1 1 0  1 0 0 0  0 0 0 0}
    {1 1 0 0  0 1 0 0  0 1 0 0  0 0 0 0}
}
set ::COLORS(L) "#ef9f76"

set ::SHAPES(O) {
    {0 1 1 0  0 1 1 0  0 0 0 0  0 0 0 0}
    {0 1 1 0  0 1 1 0  0 0 0 0  0 0 0 0}
    {0 1 1 0  0 1 1 0  0 0 0 0  0 0 0 0}
    {0 1 1 0  0 1 1 0  0 0 0 0  0 0 0 0}
}
set ::COLORS(O) "#e5c890"

set ::SHAPES(S) {
    {0 1 1 0  1 1 0 0  0 0 0 0  0 0 0 0}
    {0 1 0 0  0 1 1 0  0 0 1 0  0 0 0 0}
    {0 0 0 0  0 1 1 0  1 1 0 0  0 0 0 0}
    {1 0 0 0  1 1 0 0  0 1 0 0  0 0 0 0}
}
set ::COLORS(S) "#a6d189"

set ::SHAPES(T) {
    {0 1 0 0  1 1 1 0  0 0 0 0  0 0 0 0}
    {0 1 0 0  0 1 1 0  0 1 0 0  0 0 0 0}
    {0 0 0 0  1 1 1 0  0 1 0 0  0 0 0 0}
    {0 1 0 0  1 1 0 0  0 1 0 0  0 0 0 0}
}
set ::COLORS(T) "#ca9ee6"

set ::SHAPES(Z) {
    {1 1 0 0  0 1 1 0  0 0 0 0  0 0 0 0}
    {0 0 1 0  0 1 1 0  0 1 0 0  0 0 0 0}
    {0 0 0 0  1 1 0 0  0 1 1 0  0 0 0 0}
    {0 1 0 0  1 1 0 0  1 0 0 0  0 0 0 0}
}
set ::COLORS(Z) "#e78284"

set ::TYPES {I J L O S T Z}

# Game State
set ::grid {}
for {set y 0} {$y < $ROWS} {incr y} {
    set row {}
    for {set x 0} {$x < $COLS} {incr x} { lappend row "" }
    lappend ::grid $row
}

set ::score 0
set ::lines 0
set ::game_over 0
set ::drop_speed 500

# Current piece
set ::curr_type ""
set ::curr_rot 0
set ::curr_x 3
set ::curr_y 0

proc draw {} {
    global canvas cell_ids grid curr_type curr_rot curr_x curr_y SHAPES COLORS EMPTY_COLOR ROWS COLS
    
    # Create a copy of grid to draw
    set display_grid $grid
    
    # Overlay current piece
    if {$curr_type ne ""} {
        set shape [lindex $SHAPES($curr_type) $curr_rot]
        set color $COLORS($curr_type)
        
        for {set r 0} {$r < 4} {incr r} {
            for {set c 0} {$c < 4} {incr c} {
                set idx [expr {$r * 4 + $c}]
                if {[lindex $shape $idx]} {
                    set px [expr {$curr_x + $c}]
                    set py [expr {$curr_y + $r}]
                    if {$py >= 0 && $py < $ROWS && $px >= 0 && $px < $COLS} {
                        # update display grid
                        set row [lindex $display_grid $py]
                        lset row $px $color
                        lset display_grid $py $row
                    }
                }
            }
        }
    }
    
    # Apply colors to canvas rects
    for {set y 0} {$y < $ROWS} {incr y} {
        for {set x 0} {$x < $COLS} {incr x} {
            set color [lindex $display_grid $y $x]
            if {$color eq ""} { set color $EMPTY_COLOR }
            set id [lindex $cell_ids $y $x]
            $canvas itemconfigure $id -fill $color
        }
    }
}

proc check_collision {type rot x y} {
    global grid SHAPES ROWS COLS
    set shape [lindex $SHAPES($type) $rot]
    for {set r 0} {$r < 4} {incr r} {
        for {set c 0} {$c < 4} {incr c} {
            set idx [expr {$r * 4 + $c}]
            if {[lindex $shape $idx]} {
                set px [expr {$x + $c}]
                set py [expr {$y + $r}]
                
                # Check bounds
                if {$px < 0 || $px >= $COLS || $py >= $ROWS} { return 1 }
                
                # Check grid collision (only if within grid vertically)
                if {$py >= 0} {
                    if {[lindex $grid $py $px] ne ""} { return 1 }
                }
            }
        }
    }
    return 0
}

proc lock_piece {} {
    global grid curr_type curr_rot curr_x curr_y SHAPES COLORS
    set shape [lindex $SHAPES($curr_type) $curr_rot]
    set color $COLORS($curr_type)
    
    for {set r 0} {$r < 4} {incr r} {
        for {set c 0} {$c < 4} {incr c} {
            set idx [expr {$r * 4 + $c}]
            if {[lindex $shape $idx]} {
                set px [expr {$curr_x + $c}]
                set py [expr {$curr_y + $r}]
                if {$py >= 0} {
                    set row [lindex $grid $py]
                    lset row $px $color
                    lset grid $py $row
                }
            }
        }
    }
}

proc clear_lines {} {
    global grid ROWS COLS score lines lbl_score lbl_lines drop_speed
    set new_grid {}
    set cleared 0
    
    foreach row $grid {
        set full 1
        foreach cell $row {
            if {$cell eq ""} { set full 0; break }
        }
        if {$full} {
            incr cleared
        } else {
            lappend new_grid $row
        }
    }
    
    if {$cleared > 0} {
        # Add new empty lines at top
        for {set i 0} {$i < $cleared} {incr i} {
            set empty_row {}
            for {set x 0} {$x < $COLS} {incr x} { lappend empty_row "" }
            set new_grid [linsert $new_grid 0 $empty_row]
        }
        set grid $new_grid
        
        # Update score
        set points [list 0 100 300 500 800]
        set score [expr {$score + [lindex $points $cleared]}]
        set lines [expr {$lines + $cleared}]
        
        # Speed up
        set drop_speed [expr {max(100, 500 - ($lines * 10))}]
        
        $lbl_score configure -text "Score: $score"
        $lbl_lines configure -text "Lines: $lines"
    }
}

proc spawn_piece {} {
    global TYPES curr_type curr_rot curr_x curr_y game_over lbl_over
    
    set r [expr {int(rand() * [llength $TYPES])}]
    set curr_type [lindex $TYPES $r]
    set curr_rot 0
    set curr_x 3
    set curr_y -1
    
    if {[check_collision $curr_type $curr_rot $curr_x $curr_y]} {
        set game_over 1
        $lbl_over configure -text "GAME OVER"
    }
}

proc game_loop {} {
    global game_over drop_speed curr_type curr_rot curr_x curr_y
    if {$game_over} return
    
    if {[check_collision $curr_type $curr_rot $curr_x [expr {$curr_y + 1}]]} {
        lock_piece
        clear_lines
        spawn_piece
    } else {
        incr curr_y
    }
    draw
    after $drop_speed game_loop
}

# Input Handling
proc get_key_name {val} {
    if {$val == 65361} { return "Left" }
    if {$val == 65362} { return "Up" }
    if {$val == 65363} { return "Right" }
    if {$val == 65364} { return "Down" }
    if {$val == 32} { return "space" }
    return ""
}

proc on_key_press {ctrl val code state} {
    if {$::game_over} { return 1 }
    
    set key [get_key_name $val]
    if {$key eq ""} { return 1 }
    
    if {$key eq "Left"} {
        if {![check_collision $::curr_type $::curr_rot [expr {$::curr_x - 1}] $::curr_y]} {
            incr ::curr_x -1
            draw
        }
    } elseif {$key eq "Right"} {
        if {![check_collision $::curr_type $::curr_rot [expr {$::curr_x + 1}] $::curr_y]} {
            incr ::curr_x 1
            draw
        }
    } elseif {$key eq "Up"} {
        set next_rot [expr {($::curr_rot + 1) % 4}]
        if {![check_collision $::curr_type $next_rot $::curr_x $::curr_y]} {
            set ::curr_rot $next_rot
            draw
        }
    } elseif {$key eq "Down"} {
        if {![check_collision $::curr_type $::curr_rot $::curr_x [expr {$::curr_y + 1}]]} {
            incr ::curr_y
            draw
        }
    } elseif {$key eq "space"} {
        while {![check_collision $::curr_type $::curr_rot $::curr_x [expr {$::curr_y + 1}]]} {
            incr ::curr_y
        }
        lock_piece
        clear_lines
        spawn_piece
        draw
    }
    return 1
}

set ec [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer [$win pointer] pointer $ec
gtk_ffi::signal_connect $ec "key-pressed" {pointer uint uint uint} on_key_press

# Start Game
spawn_piece
draw
after 500 game_loop

$win show
gcl::mainLoop
