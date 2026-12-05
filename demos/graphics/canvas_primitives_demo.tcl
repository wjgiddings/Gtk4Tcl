# canvas_primitives_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Canvas Primitives Showcase" -width 800 -height 600 -onClose { exit }]
# Catppuccin Macchiato colors
set bg_color "#24273a"
set card_color "#363a4f"
set text_color "#cad3f5"
set accent1 "#8aadf4" ;# blue
set accent2 "#f5a97f" ;# peach
set accent3 "#a6da95" ;# green
set accent4 "#c6a0f6" ;# mauve
set accent5 "#ed8796" ;# red
set accent6 "#eed49f" ;# yellow
set accent7 "#8bd5ca" ;# teal
set accent8 "#f4dbd6" ;# rosewater
set accent9 "#91d7e3" ;# sky

set canvas [gcl::canvas -background $bg_color]
$win add $canvas

# Helper proc to draw a card
proc draw_card {canvas x y w h title prim_color label_y} {
    global card_color text_color
    $canvas create rounded_rect $x $y [expr {$x+$w}] [expr {$y+$h}] -radius 15 -fill $card_color -outline "" -shadow {0 4 "#181825" 0.6}
    $canvas create text [expr {$x+$w/2}] $label_y -text $title -font "Sans Bold 14" -fill $text_color
}

# Grid Layout parameters
set cols 3
set rows 3
set pad 20
set card_w [expr {(800 - ($cols + 1) * $pad) / $cols}]
set card_h [expr {(600 - ($rows + 1) * $pad) / $rows}]

# Card 1: Rect (Col 0, Row 0)
set c1_x $pad; set c1_y $pad
draw_card $canvas $c1_x $c1_y $card_w $card_h "rect" $accent1 [expr {$c1_y + $card_h - 25}]
$canvas create rect [expr {$c1_x+60}] [expr {$c1_y+30}] [expr {$c1_x+$card_w-60}] [expr {$c1_y+$card_h-50}] -fill $accent1 -outline "" -shadow {0 2 "#181825" 0.5}

# Card 2: Oval (Col 1, Row 0)
set c2_x [expr {$pad*2 + $card_w}]; set c2_y $pad
draw_card $canvas $c2_x $c2_y $card_w $card_h "oval" $accent2 [expr {$c2_y + $card_h - 25}]
$canvas create oval [expr {$c2_x+50}] [expr {$c2_y+30}] [expr {$c2_x+$card_w-50}] [expr {$c2_y+$card_h-50}] -fill $accent2 -outline "" -shadow {0 2 "#181825" 0.5}

# Card 3: Line (Col 2, Row 0)
set c3_x [expr {$pad*3 + $card_w*2}]; set c3_y $pad
draw_card $canvas $c3_x $c3_y $card_w $card_h "line" $accent3 [expr {$c3_y + $card_h - 25}]
$canvas create line [expr {$c3_x+40}] [expr {$c3_y+45}] [expr {$c3_x+$card_w-40}] [expr {$c3_y+45}] -width 8 -cap "round" -outline $accent3 -shadow {0 2 "#181825" 0.5}
$canvas create line [expr {$c3_x+40}] [expr {$c3_y+75}] [expr {$c3_x+$card_w-40}] [expr {$c3_y+75}] -width 4 -dash {5 5} -outline $accent3 -shadow {0 2 "#181825" 0.5}

# Card 4: Polygon (Col 0, Row 1)
set c4_x $pad; set c4_y [expr {$pad*2 + $card_h}]
draw_card $canvas $c4_x $c4_y $card_w $card_h "polygon" $accent4 [expr {$c4_y + $card_h - 25}]
set cx [expr {$c4_x + $card_w/2}]
set cy [expr {$c4_y + ($card_h-40)/2 + 10}]
set r 45
# Hexagon
set pts {}
for {set i 0} {$i < 6} {incr i} {
    set a [expr {$i * 3.14159 / 3}]
    lappend pts [expr {$cx + $r * sin($a)}]
    lappend pts [expr {$cy - $r * cos($a)}]
}
$canvas create polygon $pts -fill $accent4 -outline "" -shadow {0 2 "#181825" 0.5}

# Card 5: Arc (Col 1, Row 1)
set c5_x [expr {$pad*2 + $card_w}]; set c5_y [expr {$pad*2 + $card_h}]
draw_card $canvas $c5_x $c5_y $card_w $card_h "arc" $accent5 [expr {$c5_y + $card_h - 25}]
$canvas create arc [expr {$c5_x+60}] [expr {$c5_y+30}] [expr {$c5_x+$card_w-60}] [expr {$c5_y+$card_h-50}] -start 30 -extent 300 -fill $accent5 -outline "" -shadow {0 2 "#181825" 0.5}

# Card 6: Curve (Col 2, Row 1)
set c6_x [expr {$pad*3 + $card_w*2}]; set c6_y [expr {$pad*2 + $card_h}]
draw_card $canvas $c6_x $c6_y $card_w $card_h "curve" $accent6 [expr {$c6_y + $card_h - 25}]
$canvas create curve [expr {$c6_x+30}] [expr {$c6_y+80}] [expr {$c6_x+80}] [expr {$c6_y+10}] [expr {$c6_x+$card_w-80}] [expr {$c6_y+120}] [expr {$c6_x+$card_w-30}] [expr {$c6_y+30}] -outline $accent6 -width 6 -shadow {0 2 "#181825" 0.5}

# Card 7: Path (Col 0, Row 2)
set c7_x $pad; set c7_y [expr {$pad*3 + $card_h*2}]
draw_card $canvas $c7_x $c7_y $card_w $card_h "path" $accent7 [expr {$c7_y + $card_h - 25}]
set path_cmd "moveto [expr {$c7_x+50}] [expr {$c7_y+80}] curveto [expr {$c7_x+90}] [expr {$c7_y+20}] [expr {$c7_x+150}] [expr {$c7_y+140}] [expr {$c7_x+190}] [expr {$c7_y+80}] lineto [expr {$c7_x+190}] [expr {$c7_y+110}] lineto [expr {$c7_x+50}] [expr {$c7_y+110}] closepath"
$canvas create path $path_cmd -fill $accent7 -outline "" -shadow {0 2 "#181825" 0.5}

# Card 8: Rounded Rect (Col 1, Row 2)
set c8_x [expr {$pad*2 + $card_w}]; set c8_y [expr {$pad*3 + $card_h*2}]
draw_card $canvas $c8_x $c8_y $card_w $card_h "rounded_rect" $accent8 [expr {$c8_y + $card_h - 25}]
$canvas create rounded_rect [expr {$c8_x+50}] [expr {$c8_y+30}] [expr {$c8_x+$card_w-50}] [expr {$c8_y+$card_h-50}] -radius 25 -fill $accent8 -outline "" -shadow {0 2 "#181825" 0.5}

# Card 9: Text (Col 2, Row 2)
set c9_x [expr {$pad*3 + $card_w*2}]; set c9_y [expr {$pad*3 + $card_h*2}]
draw_card $canvas $c9_x $c9_y $card_w $card_h "text" $accent9 [expr {$c9_y + $card_h - 25}]
$canvas create text [expr {$c9_x+$card_w/2}] [expr {$c9_y+65}] -text "Hello" -font "Sans Bold Italic 32" -fill $accent9 -shadow {0 2 "#181825" 0.5}

$win present
gcl::mainLoop
