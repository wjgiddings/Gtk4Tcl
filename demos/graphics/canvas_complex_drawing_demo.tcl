# canvas_complex_drawing_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Complex Drawing Demo" -defaultSize {800 600}]
set canvas [gcl::canvas -background "#0b0b1a"]
$win add $canvas

# 1. Background Gradient
set grad [$canvas gradient create linear {0 0 0 600} -stops {0.0 "#0b0b1a" 1.0 "#1b1b3a"}]
$canvas create rect {0 0 800 600} -fill $grad -outline ""

# 2. Stars
for {set i 0} {$i < 150} {incr i} {
    set x [expr {rand() * 800}]
    set y [expr {rand() * 400}]
    set r [expr {rand() * 1.5 + 0.5}]
    $canvas create oval [list [expr {$x-$r}] [expr {$y-$r}] [expr {$x+$r}] [expr {$y+$r}]] -fill "#ffffff" -outline ""
}

# 3. Moon
$canvas create oval {600 50 720 170} -fill "#f9e2af" -outline "" -shadow {0 0 "#f9e2af" 0.6}

# 4. Mountains
set m1_pts {-100 600 50 450 200 550 350 400 500 500 650 450 900 600}
$canvas create bspline $m1_pts -fill "#313244" -outline "" -closed 1

set m2_pts {-50 600 150 500 300 580 450 450 600 550 750 480 850 600}
$canvas create bspline $m2_pts -fill "#45475a" -outline "" -closed 1

# 5. UFO Group
set ufo [$canvas create group {} -pivot {0 0} -translate {400 300}]

# Tractor Beam
set beam [$canvas create polygon {-15 10 15 10 70 300 -70 300} -fill {0.65 0.89 0.63 0.3} -outline "" -closed 1]

# UFO Dome
set dome [$canvas create arc {-40 -20 40 40} -start 0 -extent 180 -fill "#89dceb" -outline ""]
# UFO Body
set body [$canvas create oval {-70 -15 70 15} -fill "#a6adc8" -outline "#585b70" -width 2.0 -shadow {0 10 "#000000" 0.8}]
# UFO Lights
set lights {}
foreach x {-45 -25 0 25 45} {
    set l [$canvas create oval [list [expr {$x-3}] -3 [expr {$x+3}] 3] -fill "#f38ba8" -outline ""]
    lappend lights $l
}

$canvas group add $ufo $beam
$canvas group add $ufo $dome
$canvas group add $ufo $body
foreach l $lights {
    $canvas group add $ufo $l
}

# Animate the UFO
set ::t 0.0
proc animate {} {
    global canvas ufo lights t
    set t [expr {$t + 0.05}]
    
    # Hovering motion
    set tx [expr {400 + sin($t * 0.4) * 250}]
    set ty [expr {200 + cos($t * 0.9) * 80}]
    set rot [expr {sin($t * 0.6) * 12.0}]
    
    $canvas itemconfigure $ufo -translate [list $tx $ty] -rotate $rot
    
    # Blinking lights (alternate between pink and yellow)
    set blink [expr {int($t * 4) % 2}]
    set color [expr {$blink == 0 ? "#f38ba8" : "#f9e2af"}]
    foreach l $lights {
        $canvas itemconfigure $l -fill $color
    }
    
    after 30 animate
}

animate

$win present
gcl::mainLoop
