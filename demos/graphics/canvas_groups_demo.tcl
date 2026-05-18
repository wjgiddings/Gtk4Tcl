# canvas_groups_demo.tcl - Hierarchical Transformations & Groups
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Canvas Hierarchical Groups - Solar System" -width 1000 -height 800 -onClose { exit }]

# Professional dark theme background
set canv [gcl::canvas -width 1000 -height 800 -background "#0b0e14"]

# Create a starry background
for {set i 0} {$i < 200} {incr i} {
    set x [expr {rand() * 1000}]
    set y [expr {rand() * 800}]
    set r [expr {rand() * 1.5}]
    $canv create oval [expr {$x-$r}] [expr {$y-$r}] [expr {$x+$r}] [expr {$y+$r}] -fill "white" -outline "" -opacity [expr {rand()}]
}

# --- Solar System Hierarchy ---

# 1. The Sun (Static at center)
set sun_group [$canv create group -translate {500 400}]
$canv create oval -40 -40 40 40 -fill "#f1c40f" -outline "#f39c12" -width 4 -parent $sun_group -tags sun
$canv create oval -45 -45 45 45 -fill "#f1c40f" -opacity 0.3 -outline "" -parent $sun_group ;# Glow

# 2. Earth Group (Orbits Sun)
set earth_orbit_group [$canv create group -parent $sun_group]
set earth_group [$canv create group -parent $earth_orbit_group -translate {250 0}]
$canv create oval -15 -15 15 15 -fill "#3498db" -outline "#2980b9" -width 2 -parent $earth_group -tags earth

# 3. Moon Group (Orbits Earth)
set moon_orbit_group [$canv create group -parent $earth_group]
set moon_group [$canv create group -parent $moon_orbit_group -translate {50 0}]
$canv create oval -6 -6 6 6 -fill "#bdc3c7" -outline "#95a5a6" -width 1 -parent $moon_group -tags moon

# 4. Mars Group (Further orbit)
set mars_orbit_group [$canv create group -parent $sun_group]
set mars_group [$canv create group -parent $mars_orbit_group -translate {400 0}]
$canv create oval -12 -12 12 12 -fill "#e67e22" -outline "#d35400" -width 2 -parent $mars_group -tags mars

# --- Animation ---

set ::earth_angle 0
set ::moon_angle 0
set ::mars_angle 0
set ::rotation_speed 1.0

$canv tick {
    set ::earth_angle [expr {$::earth_angle + 1.0 * $::rotation_speed}]
    set ::moon_angle [expr {$::moon_angle + 4.0 * $::rotation_speed}]
    set ::mars_angle [expr {$::mars_angle + 0.6 * $::rotation_speed}]
    
    $canv itemconfigure $earth_orbit_group -rotate $::earth_angle
    $canv itemconfigure $moon_orbit_group -rotate $::moon_angle
    $canv itemconfigure $mars_orbit_group -rotate $::mars_angle
    
    # Self-rotation
    $canv itemconfigure $earth_group -rotate [expr {$::earth_angle * 2}]
}

# --- UI Controls ---

set controls [gcl::box -orientation horizontal -spacing 20 -marginTop 10 -marginBottom 10 -marginStart 10]

# Speed Control
$controls add [gcl::label -text "Orbit Speed:"]
set scale_speed [gcl::scale -from 0 -to 5 -value 1 -widthRequest 200]
$scale_speed signal_connect value-changed {pointer} {
    set ::rotation_speed [%W get]
}
$controls add $scale_speed

# Reset Button
set btn_reset [gcl::button -label "Reset Orbits" -onClicked {
    set ::earth_angle 0
    set ::moon_angle 0
    set ::mars_angle 0
}]
$controls add $btn_reset

# Zoom Control (Scaling the Sun group scales the whole system)
$controls add [gcl::label -text "System Zoom:"]
set scale_zoom [gcl::scale -from 0.5 -to 2.0 -value 1 -widthRequest 150]
$scale_zoom signal_connect value-changed {pointer} {
    set z [%W get]
    $canv itemconfigure $sun_group -scale $z
}
$controls add $scale_zoom

# --- Interaction ---

# Dragging the Sun moves the whole system
$canv bind sun <pressed> {
    set ::drag_x %x
    set ::drag_y %y
}
$canv bind sun motion {
    if {[info exists ::drag_x]} {
        set dx [expr {%x - $::drag_x}]
        set dy [expr {%y - $::drag_y}]
        $canv move $sun_group [list $dx $dy]
        set ::drag_x %x
        set ::drag_y %y
    }
}
$canv bind sun <released> {
    unset -nocomplain ::drag_x
    unset -nocomplain ::drag_y
}

# --- Layout ---

set main_layout [gcl::box -orientation vertical]
$main_layout add $canv -expand 1 -fill 1
$main_layout add $controls

$win add $main_layout
$win show

gcl::mainLoop
