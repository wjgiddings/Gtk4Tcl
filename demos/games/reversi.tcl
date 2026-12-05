#!/usr/bin/tclsh
# reversi_demo.tcl - Premium Reversi Pro Game for Gtk4Tcl (Namespaced Version)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl 

gcl::init

namespace eval reversi {
    variable board
    variable currentPlayer 2 ;# 1 = White, 2 = Black (Black starts)
    variable scores {0 0}
    variable validMoves {}
    variable gameMode "PvE" ;# PvP or PvE
    variable moveHistory {}
    variable thinking 0
    
    # --- Layout & Styling ---
    variable win_width 1000
    variable win_height 950
    variable cellSize 85
    variable gridWidth 1
    variable pieceRad 35
    
    # --- Animation State ---
    variable anim_data [dict create]
    variable glow_alpha 0.4
    variable glow_dir 0.05
    
    variable win ""
    variable canv ""
    variable itemIds
    variable statusLabel ""
    variable whiteScore ""
    variable blackScore ""
    variable whiteCard ""
    variable blackCard ""
    variable hoveredCell {}

    proc tick {} {
        variable anim_data
        variable glow_alpha
        variable glow_dir
        variable win
        variable canv
        
        # Pulsating glow for valid moves
        set glow_alpha [expr {$glow_alpha + $glow_dir}]
        if {$glow_alpha > 0.8} { set glow_alpha 0.8; set glow_dir -0.05 }
        if {$glow_alpha < 0.3} { set glow_alpha 0.3; set glow_dir 0.05 }
        
        set still_animating 0
        set keys [dict keys $anim_data]
        foreach pos $keys {
            lassign [dict get $anim_data $pos] frame type
            if {$frame < 15} {
                dict set anim_data $pos [list [expr {$frame + 1}] $type]
                set still_animating 1
            } else {
                dict unset anim_data $pos
            }
        }
        
        # Stop ticking if the window or canvas is destroyed
        if {[info commands $win] eq "" || [info commands $canv] eq ""} return
        
        updateDisplay
        after 33 [namespace code tick]
    }

    proc initBoard {} {
        variable board
        variable currentPlayer
        variable moveHistory
        variable thinking
        variable anim_data
        variable gameMode
        
        set moveHistory {}
        set thinking 0
        set anim_data [dict create]
        for {set r 0} {$r < 8} {incr r} {
            for {set c 0} {$c < 8} {incr c} {
                set board($r,$c) 0
            }
        }
        # Initial setup
        set board(3,3) 1; set board(4,4) 1
        set board(3,4) 2; set board(4,3) 2
        set currentPlayer 2 ;# Black starts
        updateValidMoves
        
        # Trigger AI if it's their turn at start
        if {$gameMode eq "PvE" && $currentPlayer == 2} {
            set thinking 1
            after 1000 [namespace code aiMove]
        }
    }

    proc getValidMoves {player} {
        variable board
        set moves {}
        for {set r 0} {$r < 8} {incr r} {
            for {set c 0} {$c < 8} {incr c} {
                if {$board($r,$c) == 0} {
                    set flipped [getFlippable $r $c $player]
                    if {[llength $flipped] > 0} {
                        lappend moves [list $r $c]
                    }
                }
            }
        }
        return $moves
    }

    proc getFlippable {r c player} {
        variable board
        set opponent [expr {$player == 1 ? 2 : 1}]
        set flippable {}
        
        set directions {{-1 -1} {-1 0} {-1 1} {0 -1} {0 1} {1 -1} {1 0} {1 1}}
        
        foreach dir $directions {
            lassign $dir dr dc
            set tr [expr {$r + $dr}]
            set tc [expr {$c + $dc}]
            set path {}
            
            while {$tr >= 0 && $tr < 8 && $tc >= 0 && $tc < 8 && $board($tr,$tc) == $opponent} {
                lappend path [list $tr $tc]
                incr tr $dr
                incr tc $dc
            }
            
            if {$tr >= 0 && $tr < 8 && $tc >= 0 && $tc < 8 && $board($tr,$tc) == $player} {
                set flippable [concat $flippable $path]
            }
        }
        return $flippable
    }

    proc updateValidMoves {} {
        variable currentPlayer
        variable validMoves
        if {$currentPlayer == 0} {
            set validMoves {}
        } else {
            set validMoves [getValidMoves $currentPlayer]
        }
    }

    proc makeMove {r c} {
        variable board
        variable currentPlayer
        variable validMoves
        variable moveHistory
        variable thinking
        variable gameMode
        variable anim_data
        
        puts "DEBUG: makeMove at $r,$c player=$currentPlayer thinking=$thinking moves=[llength $validMoves]"
        
        if {$currentPlayer == 0 || $thinking} {
            puts "DEBUG: makeMove rejected: currentPlayer=$currentPlayer thinking=$thinking"
            return
        }

        set moveFound 0
        foreach m $validMoves {
            if {[lindex $m 0] == $r && [lindex $m 1] == $c} {
                set moveFound 1
                break
            }
        }
        if {!$moveFound} {
            puts "DEBUG: makeMove rejected: move $r,$c not in validMoves"
            return
        }

        # Save state for undo
        lappend moveHistory [array get board]

        set flipped [getFlippable $r $c $currentPlayer]
        set board($r,$c) $currentPlayer
        
        # Trigger flip animations
        foreach pos $flipped {
            lassign $pos fr fc
            set board($fr,$fc) $currentPlayer
            dict set anim_data $fr,$fc [list 0 "flip"]
        }
        
        # Switch player
        set nextPlayer [expr {$currentPlayer == 1 ? 2 : 1}]
        set opponentMoves [getValidMoves $nextPlayer]
        
        if {[llength $opponentMoves] > 0} {
            set currentPlayer $nextPlayer
        } else {
            set currentMoves [getValidMoves $currentPlayer]
            if {[llength $currentMoves] == 0} {
                set currentPlayer 0
            } else {
                # Opponent skips turn
            }
        }
        updateValidMoves
        updateDisplay
        
        if {$gameMode eq "PvE" && $currentPlayer == 2} {
            set thinking 1
            after 1000 [namespace code aiMove]
        }
    }

    proc aiMove {} {
        variable board
        variable currentPlayer
        variable validMoves
        variable thinking
        
        set thinking 0
        if {$currentPlayer != 2} return
        if {[llength $validMoves] == 0} return
        
        # Heuristic weighting for Reversi
        set weights {
            {100 -20  10   5   5  10 -20 100}
            {-20 -50  -2  -2  -2  -2 -50 -20}
            { 10  -2   5   1   1   5  -2  10}
            {  5  -2   1   1   1   1  -2   5}
            {  5  -2   1   1   1   1  -2   5}
            { 10  -2   5   1   1   5  -2  10}
            {-20 -50  -2  -2  -2  -2 -50 -20}
            {100 -20  10   5   5  10 -20 100}
        }

        set bestMoves {}
        set maxScore -10000
        
        foreach move $validMoves {
            lassign $move r c
            set flipped [getFlippable $r $c 2]
            set score [expr {[llength $flipped] + [lindex [lindex $weights $r] $c]}]
            
            if {$score > $maxScore} {
                set maxScore $score
                set bestMoves [list $move]
            } elseif {$score == $maxScore} {
                lappend bestMoves $move
            }
        }
        
        set best [lindex $bestMoves [expr {int(rand()*[llength $bestMoves])}]]
        makeMove [lindex $best 0] [lindex $best 1]
    }

    proc undoMove {} {
        variable board
        variable moveHistory
        variable currentPlayer
        variable gameMode
        if {[llength $moveHistory] == 0} return
        
        array set board [lindex $moveHistory end]
        set moveHistory [lrange $moveHistory 0 end-1]
        
        if {$gameMode eq "PvE" && [llength $moveHistory] > 0 && $currentPlayer == 1} {
            array set board [lindex $moveHistory end]
            set moveHistory [lrange $moveHistory 0 end-1]
        } else {
            set currentPlayer [expr {$currentPlayer == 1 ? 2 : 1}]
        }
        
        updateValidMoves
        updateDisplay
    }

    proc setupUI {} {
        variable win; variable canv; variable win_width; variable win_height
        variable boardContainer; variable layout; variable sidebar
        variable whiteCard; variable whiteScore; variable blackCard; variable blackScore
        variable ctrls; variable statusLabel; variable modeBtn; variable cellSize
        
        set win [gcl::window -title "Reversi Master Pro" -width $win_width -height $win_height]
        $win signal_connect close-request {} { %W destroy; exit }
        
        set css "
          window { background-color: #020617; }
          .main-panel { padding: 40px; }
          .glass-card { 
            background: rgba(30, 41, 59, 0.7);
            border: 1px solid rgba(255, 255, 255, 0.1);
            border-radius: 24px; padding: 24px;
            box-shadow: 0 8px 32px 0 rgba(0, 0, 0, 0.37);
          }
          .active-indicator { border: 2px solid #38bdf8; background: rgba(56, 189, 248, 0.1); }
          .white-indicator { border: 2px solid #f8fafc; background: rgba(248, 250, 252, 0.05); }
          button { background: linear-gradient(to bottom, #1e293b, #0f172a); color: #f1f5f9; border: 1px solid #334155; border-radius: 12px; padding: 12px 24px; font-weight: 700; font-size: 13px; }
          button:hover { border-color: #38bdf8; box-shadow: 0 0 15px rgba(56, 189, 248, 0.3); }
          .btn-primary { background: #38bdf8; color: #020617; border: none; }
          .btn-primary:hover { background: #7dd3fc; }
          .score-label { font-size: 48px; font-weight: 900; color: white; }
          .name-label { font-size: 11px; font-weight: 800; color: #94a3b8; letter-spacing: 0.15em; }
          .status-label { font-weight: 900; font-size: 14px; margin-top: 10px; color: #94a3b8; }
          .status-player { color: #f8fafc; }
          .status-cpu { color: #38bdf8; }
        "
        gcl::css set $win -data $css
        
        set layout [gcl::box -orientation horizontal -spacing 40 -style "padding: 40px;"]
        $win add $layout
        
        set boardContainer [gcl::box -orientation vertical -spacing 0]
        $layout add $boardContainer
        
        set boardSize [expr {8 * $cellSize}]
        set canv [gcl::canvas -widthRequest [expr {$boardSize + 30}] -heightRequest [expr {$boardSize + 30}] -halign center -valign center -hexpand 0 -vexpand 0 \
            -style "background-color: #064e3b; border: 15px solid #065f46; border-radius: 20px; box-shadow: 0 20px 50px rgba(0,0,0,0.5);"]
        $boardContainer add $canv
        
        $canv bind all motion [namespace code {
            variable cellSize
            set hoveredCell [list [expr {int(%y / $cellSize)}] [expr {int(%x / $cellSize)}]]
        }]
        $canv bind all leave [namespace code { set hoveredCell {} }]
        
        set sidebar [gcl::box -orientation vertical -spacing 24 -style "min-width: 240px;"]
        $layout add $sidebar
        
        lassign [createScoreWidget "WHITE (YOU)" "white-indicator"] whiteCard whiteScore
        lassign [createScoreWidget "BLACK (CPU)" "active-indicator"] blackCard blackScore
        $sidebar add $whiteCard
        $sidebar add $blackCard
        
        set ctrls [gcl::box -orientation vertical -spacing 12 -styleClass "glass-card"]
        $sidebar add $ctrls
        
        $ctrls add [gcl::button -label "NEW MATCH" -styleClass "btn-primary" -onClicked [namespace code { initBoard; updateDisplay }]]
        $ctrls add [gcl::button -label "UNDO LAST" -onClicked [namespace code { undoMove }]]
        
        set modeBtn [gcl::button -label "MODE: PLAYER VS CPU" -onClicked [namespace code {
            variable gameMode; variable whiteCard; variable blackCard
            if {$gameMode eq "PvE"} {
                set gameMode "PvP"
                %W configure -label "MODE: PLAYER VS PLAYER"
            } else {
                set gameMode "PvE"
                %W configure -label "MODE: PLAYER VS CPU"
            }
            initBoard; updateDisplay
        }]]
        $ctrls add $modeBtn
        
        $ctrls add [gcl::button -label "HELP & RULES" -onClicked [namespace code {
            gcl::dialog -title "Reversi Help" -text "Objective:\n• Have the majority of pieces on the board at the end of the game.\n\nRules:\n• Outflank your opponent's pieces by placing yours in a line (horizontally, vertically, or diagonally).\n• Trapped pieces are flipped to your color.\n• If a player cannot make a valid move, their turn is skipped."
        }]]
        
        set statusLabel [gcl::label -text "YOUR TURN" -styleClass "status-label"]
        $ctrls add $statusLabel
        
        createPersistentItems
        $win show
    }

    proc createScoreWidget {name colorClass} {
        set box [gcl::box -orientation vertical -spacing 8 -styleClass "glass-card"]
        set l1 [gcl::label -text $name -styleClass "name-label"]
        set l2 [gcl::label -text "2" -styleClass "score-label"]
        $box add $l1
        $box add $l2
        return [list $box $l2]
    }

    proc createPersistentItems {} {
        variable canv; variable itemIds; variable cellSize; variable gridWidth
        set boardSize [expr {8 * $cellSize}]
        $canv delete all
        
        for {set i 0} {$i <= 8} {incr i} {
            set pos [expr {$i * $cellSize}]
            $canv create line [list $pos 0 $pos $boardSize] -outline "#065f46" -width $gridWidth
            $canv create line [list 0 $pos $boardSize $pos] -outline "#065f46" -width $gridWidth
        }
        
        for {set r 0} {$r < 8} {incr r} {
            for {set c 0} {$c < 8} {incr c} {
                set cx [expr {($c + 0.5) * $cellSize}]
                set cy [expr {($r + 0.5) * $cellSize}]
                set itemIds($r,$c,glow) [$canv create oval [list [expr {$cx-8}] [expr {$cy-8}] [expr {$cx+8}] [expr {$cy+8}]] -fill "" -outline ""]
                set itemIds($r,$c,shadow) [$canv create oval {0 0 0 0} -fill "" -outline ""]
                set itemIds($r,$c,body)   [$canv create oval {0 0 0 0} -fill "" -outline ""]
                set itemIds($r,$c,gloss)  [$canv create oval {0 0 0 0} -fill "" -outline ""]
                set hitId [$canv create rect [list [expr {$c*$cellSize}] [expr {$r*$cellSize}] [expr {($c+1)*$cellSize}] [expr {($r+1)*$cellSize}]] -fill {0 0 0 0} -outline "" -width 0 -tags hitbox]
                $canv bind $hitId pressed [namespace code [list makeMove $r $c]]
            }
        }
        $canv raise hitbox
        set itemIds(overlay,bg) [$canv create rect {0 0 0 0} -fill "" -outline ""]
        set itemIds(overlay,text) [$canv create text {300 300} -text "" -font "Outfit ExtraBold 32" -outline ""]
    }

    proc updateDisplay {} {
        variable board; variable currentPlayer; variable anim_data; variable glow_alpha
        variable validMoves; variable thinking; variable itemIds; variable canv; variable win
        variable statusLabel; variable whiteScore; variable blackScore; variable whiteCard; variable blackCard
        variable cellSize; variable pieceRad; variable hoveredCell

        if {[info commands $win] eq "" || [info commands $canv] eq ""} return
        
        set bCount 0; set wCount 0
        for {set r 0} {$r < 8} {incr r} {
            for {set c 0} {$c < 8} {incr c} {
                set cx [expr {($c + 0.5) * $cellSize}]
                set cy [expr {($r + 0.5) * $cellSize}]
                set is_valid 0
                foreach move $validMoves { if {[lindex $move 0] == $r && [lindex $move 1] == $c} { set is_valid 1; break } }
                
                if {$is_valid} {
                    set alpha $glow_alpha
                    set size 14
                    if {$hoveredCell eq [list $r $c]} { set size 18; set alpha [expr {min(1.0, $alpha+0.2)}] }
                    $canv coords $itemIds($r,$c,glow) [list [expr {$cx-$size}] [expr {$cy-$size}] [expr {$cx+$size}] [expr {$cy+$size}]]
                    $canv itemconfigure $itemIds($r,$c,glow) -fill [list 0.22 0.74 0.97 $alpha] -outline [list 0.5 0.9 1.0 [expr {$alpha*0.5}]] -width 1
                } else {
                    $canv itemconfigure $itemIds($r,$c,glow) -fill "" -outline ""
                }

                if {$board($r,$c) != 0} {
                    set player $board($r,$c)
                    incr [expr {$player == 1 ? "wCount" : "bCount"}]
                    set scale 1.0
                    if {[dict exists $anim_data $r,$c]} {
                        lassign [dict get $anim_data $r,$c] frame type
                        set scale [expr {abs(cos(($frame/15.0) * 3.14159))}]
                        if {$frame < 8} { set player [expr {$player == 1 ? 2 : 1}] }
                    }
                    set dr [expr {$pieceRad * $scale}]
                    $canv coords $itemIds($r,$c,shadow) [list [expr {$cx-$dr+2}] [expr {$cy-$pieceRad+4}] [expr {$cx+$dr+2}] [expr {$cy+35+4}]]
                    $canv coords $itemIds($r,$c,body)   [list [expr {$cx-$dr}] [expr {$cy-$pieceRad}] [expr {$cx+$dr}] [expr {$cy+35}]]
                    if {$player == 1} {
                        $canv itemconfigure $itemIds($r,$c,shadow) -fill {0 0 0 0.2}
                        $canv itemconfigure $itemIds($r,$c,body)   -fill "#f8fafc" -outline "#cbd5e1"
                    } else {
                        $canv itemconfigure $itemIds($r,$c,shadow) -fill {0 0 0 0.4}
                        $canv itemconfigure $itemIds($r,$c,body)   -fill "#0f172a" -outline "#020617"
                    }
                } else {
                    $canv itemconfigure $itemIds($r,$c,shadow) -fill ""; $canv itemconfigure $itemIds($r,$c,body) -fill "" -outline ""
                }
            }
        }
        
        $blackScore configure -label $bCount; $whiteScore configure -label $wCount
        $whiteCard remove_css_class "white-indicator"; $blackCard remove_css_class "active-indicator"
        $statusLabel remove_css_class "status-player"; $statusLabel remove_css_class "status-cpu"
        
        if {$currentPlayer == 1} {
            $statusLabel configure -label "YOUR TURN"; $statusLabel add_css_class "status-player"; $whiteCard add_css_class "white-indicator"
        } elseif {$currentPlayer == 2} {
            $statusLabel configure -label [expr {$thinking ? "CPU THINKING..." : "BLACK'S TURN"}]; $statusLabel add_css_class "status-cpu"; $blackCard add_css_class "active-indicator"
        } else {
            set msg "DRAW MATCH"; set color "#94a3b8"
            if {$bCount > $wCount} { set msg "BLACK VICTORIOUS"; set color "#38bdf8" }
            if {$wCount > $bCount} { set msg "WHITE VICTORIOUS"; set color "#f8fafc" }
            $statusLabel configure -label $msg -style "color: $color;"
            $canv coords $itemIds(overlay,bg) {50 250 550 350}; $canv itemconfigure $itemIds(overlay,bg) -fill {0.01 0.02 0.09 0.9} -outline $color -width 2
            $canv itemconfigure $itemIds(overlay,text) -text $msg -outline $color; $canv raise $itemIds(overlay,bg); $canv raise $itemIds(overlay,text)
        }
    }

    proc main {} {
        setupUI
        initBoard
        tick
        gcl::mainLoop
    }
}

reversi::main
