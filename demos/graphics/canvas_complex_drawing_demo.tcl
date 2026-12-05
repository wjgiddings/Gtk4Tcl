# canvas_complex_drawing_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Murmuration of Starlings" -defaultSize {800 600}]
set canvas [gcl::canvas -background "#11111b"]
$win add $canvas

# Sky background
set sky_grad [$canvas gradient create linear {0 0 0 600} -stops {0.0 "#11111b" 1.0 "#1e1e2e"}]
$canvas create rect {0 0 800 600} -fill $sky_grad -outline ""

$canvas create text {400 20} -text "Click anywhere to spawn a Predator!" -font "Sans Bold 16" -fill "#cdd6f4"

# Configuration
set NUM_BOIDS 130
set MAX_SPEED 6.0
set MAX_FORCE 0.2
set PERCEPTION 60.0

# Boid data
set ::boids_x {}
set ::boids_y {}
set ::boids_vx {}
set ::boids_vy {}
set ::boids_id {}

for {set i 0} {$i < $NUM_BOIDS} {incr i} {
    lappend ::boids_x [expr {rand() * 800}]
    lappend ::boids_y [expr {rand() * 600}]
    
    set angle [expr {rand() * 3.14159 * 2}]
    set speed [expr {rand() * 2 + 2}]
    lappend ::boids_vx [expr {cos($angle) * $speed}]
    lappend ::boids_vy [expr {sin($angle) * $speed}]
    
    # A simple triangle representing a bird
    set id [$canvas create polygon {0 0 0 0 0 0} -fill "#a6e3a1" -outline "#94e2d5"]
    lappend ::boids_id $id
}

# Predator data
set ::predator_active 0
set ::predator_x 0
set ::predator_y 0
set ::predator_vx 0
set ::predator_vy 0
set ::predator_id [$canvas create polygon {0 0 0 0 0 0} -fill "#f38ba8" -outline "#f38ba8"]
# Hide initially
$canvas coords $::predator_id {0 0 0 0 0 0}

proc dist {x1 y1 x2 y2} {
    set dx [expr {$x1 - $x2}]
    set dy [expr {$y1 - $y2}]
    return [expr {sqrt($dx*$dx + $dy*$dy)}]
}

proc mag {vx vy} {
    return [expr {sqrt($vx*$vx + $vy*$vy)}]
}

proc normalize {vx vy} {
    set m [mag $vx $vy]
    if {$m > 0} {
        return [list [expr {$vx / $m}] [expr {$vy / $m}]]
    }
    return [list 0 0]
}

proc limit {vx vy max} {
    set m [mag $vx $vy]
    if {$m > $max} {
        set n [normalize $vx $vy]
        return [list [expr {[lindex $n 0] * $max}] [expr {[lindex $n 1] * $max}]]
    }
    return [list $vx $vy]
}

proc update_bird_poly {canvas id x y vx vy size} {
    # Calculate angle
    set angle [expr {atan2($vy, $vx)}]
    # Tip
    set x1 [expr {$x + cos($angle) * $size}]
    set y1 [expr {$y + sin($angle) * $size}]
    # Left wing
    set x2 [expr {$x + cos($angle + 2.5) * ($size * 0.8)}]
    set y2 [expr {$y + sin($angle + 2.5) * ($size * 0.8)}]
    # Right wing
    set x3 [expr {$x + cos($angle - 2.5) * ($size * 0.8)}]
    set y3 [expr {$y + sin($angle - 2.5) * ($size * 0.8)}]
    
    $canvas coords $id [list $x1 $y1 $x2 $y2 $x3 $y3]
}

proc step {} {
    global MAX_SPEED MAX_FORCE PERCEPTION NUM_BOIDS
    
    # Store old positions for calculating forces safely
    set old_x $::boids_x
    set old_y $::boids_y
    set old_vx $::boids_vx
    set old_vy $::boids_vy
    
    for {set i 0} {$i < $NUM_BOIDS} {incr i} {
        set x [lindex $old_x $i]
        set y [lindex $old_y $i]
        set vx [lindex $old_vx $i]
        set vy [lindex $old_vy $i]
        
        set sep_x 0; set sep_y 0
        set ali_x 0; set ali_y 0
        set coh_x 0; set coh_y 0
        set flee_x 0; set flee_y 0
        set total 0
        
        # O(N^2) loop
        for {set j 0} {$j < $NUM_BOIDS} {incr j} {
            if {$i == $j} continue
            set ox [lindex $old_x $j]
            set oy [lindex $old_y $j]
            set d [dist $x $y $ox $oy]
            
            if {$d > 0 && $d < $PERCEPTION} {
                # Separation
                set dx [expr {$x - $ox}]
                set dy [expr {$y - $oy}]
                set len [mag $dx $dy]
                set sep_x [expr {$sep_x + ($dx / ($len * $len))}]
                set sep_y [expr {$sep_y + ($dy / ($len * $len))}]
                
                # Alignment
                set ali_x [expr {$ali_x + [lindex $old_vx $j]}]
                set ali_y [expr {$ali_y + [lindex $old_vy $j]}]
                
                # Cohesion
                set coh_x [expr {$coh_x + $ox}]
                set coh_y [expr {$coh_y + $oy}]
                
                incr total
            }
        }
        
        # Predator interaction
        if {$::predator_active} {
            set pd [dist $x $y $::predator_x $::predator_y]
            if {$pd < 150} {
                set dx [expr {$x - $::predator_x}]
                set dy [expr {$y - $::predator_y}]
                set len [mag $dx $dy]
                if {$len > 0} {
                    set flee_x [expr {($dx / $len) * $MAX_SPEED}]
                    set flee_y [expr {($dy / $len) * $MAX_SPEED}]
                }
            }
        }
        
        # Apply forces
        set ax 0; set ay 0
        if {$total > 0} {
            # Normalize alignment
            set ali_x [expr {$ali_x / $total}]
            set ali_y [expr {$ali_y / $total}]
            set ali_n [normalize $ali_x $ali_y]
            set ali_x [expr {[lindex $ali_n 0] * $MAX_SPEED - $vx}]
            set ali_y [expr {[lindex $ali_n 1] * $MAX_SPEED - $vy}]
            set ali_lim [limit $ali_x $ali_y $MAX_FORCE]
            
            # Normalize cohesion
            set coh_x [expr {$coh_x / $total}]
            set coh_y [expr {$coh_y / $total}]
            set des_x [expr {$coh_x - $x}]
            set des_y [expr {$coh_y - $y}]
            set des_n [normalize $des_x $des_y]
            set steer_x [expr {[lindex $des_n 0] * $MAX_SPEED - $vx}]
            set steer_y [expr {[lindex $des_n 1] * $MAX_SPEED - $vy}]
            set coh_lim [limit $steer_x $steer_y $MAX_FORCE]
            
            # Normalize separation
            set sep_x [expr {$sep_x / $total}]
            set sep_y [expr {$sep_y / $total}]
            set sep_n [normalize $sep_x $sep_y]
            set sep_x [expr {[lindex $sep_n 0] * $MAX_SPEED - $vx}]
            set sep_y [expr {[lindex $sep_n 1] * $MAX_SPEED - $vy}]
            set sep_lim [limit $sep_x $sep_y $MAX_FORCE]
            
            # Combine forces with weights
            set ax [expr {[lindex $sep_lim 0]*1.5 + [lindex $ali_lim 0]*1.0 + [lindex $coh_lim 0]*1.0}]
            set ay [expr {[lindex $sep_lim 1]*1.5 + [lindex $ali_lim 1]*1.0 + [lindex $coh_lim 1]*1.0}]
        }
        
        # Add flee force
        if {$flee_x != 0 || $flee_y != 0} {
            set steer_x [expr {$flee_x - $vx}]
            set steer_y [expr {$flee_y - $vy}]
            set flee_lim [limit $steer_x $steer_y [expr {$MAX_FORCE * 3}]]
            set ax [expr {$ax + [lindex $flee_lim 0]*3.5}]
            set ay [expr {$ay + [lindex $flee_lim 1]*3.5}]
        }
        
        # Update velocities
        set nvx [expr {$vx + $ax}]
        set nvy [expr {$vy + $ay}]
        set lim_v [limit $nvx $nvy $MAX_SPEED]
        set nvx [lindex $lim_v 0]
        set nvy [lindex $lim_v 1]
        
        # Fallback if stationary
        if {[mag $nvx $nvy] < 0.1} {
            set nvx [expr {rand()*2-1}]
            set nvy [expr {rand()*2-1}]
        }
        
        # Update positions
        set nx [expr {$x + $nvx}]
        set ny [expr {$y + $nvy}]
        
        # Screen wrap
        if {$nx < -20} { set nx 820 }
        if {$nx > 820} { set nx -20 }
        if {$ny < -20} { set ny 620 }
        if {$ny > 620} { set ny -20 }
        
        lset ::boids_x $i $nx
        lset ::boids_y $i $ny
        lset ::boids_vx $i $nvx
        lset ::boids_vy $i $nvy
        
        update_bird_poly $::canvas [lindex $::boids_id $i] $nx $ny $nvx $nvy 8.0
    }
    
    # Update predator
    if {$::predator_active} {
        set px $::predator_x; set py $::predator_y
        set pvx $::predator_vx; set pvy $::predator_vy
        
        # Predator chases the center of mass roughly
        set cx 400; set cy 300
        set n [normalize [expr {$cx - $px}] [expr {$cy - $py}]]
        set ax [expr {[lindex $n 0] * 0.1}]
        set ay [expr {[lindex $n 1] * 0.1}]
        
        set pvx [expr {$pvx + $ax}]
        set pvy [expr {$pvy + $ay}]
        set lim [limit $pvx $pvy [expr {$MAX_SPEED * 1.5}]]
        set pvx [lindex $lim 0]
        set pvy [lindex $lim 1]
        
        set px [expr {$px + $pvx}]
        set py [expr {$py + $pvy}]
        
        # Bounce off walls
        if {$px < 0 || $px > 800} { set pvx [expr {-$pvx}] }
        if {$py < 0 || $py > 600} { set pvy [expr {-$pvy}] }
        
        set ::predator_x $px
        set ::predator_y $py
        set ::predator_vx $pvx
        set ::predator_vy $pvy
        
        update_bird_poly $::canvas $::predator_id $px $py $pvx $pvy 16.0
    }
    
    after 30 step
}

$canvas bind all pressed {
    set ::predator_active 1
    set ::predator_x %x
    set ::predator_y %y
    set ::predator_vx [expr {rand()*10 - 5}]
    set ::predator_vy [expr {rand()*10 - 5}]
}

step

$win present
gcl::mainLoop
