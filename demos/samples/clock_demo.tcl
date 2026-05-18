#!/usr/bin/env tclsh
# Gtk4Tcl Demo: World Clock (Canvas & Pivots)
# Demonstrates multiple timezones using canvas rotation and pivot points

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic ---
set css {
    window { background: #0f172a; }
    .clock-card { background: rgba(255, 255, 255, 0.03); border-radius: 24px; padding: 20px; border: 1px solid rgba(255,255,255,0.05); }
    .city-label { font-size: 20px; font-weight: 900; color: #ffffff; margin-bottom: 5px; }
    .offset-label { font-size: 11px; font-weight: bold; color: #38bdf8; opacity: 0.7; letter-spacing: 1px; }
}

set win [gcl::window -title "Global Time Console" -defaultSize {900 450}]
gcl::css set $win -data $css

set root [gcl::box -orientation horizontal -spacing 30 -margin 40 -halign center]
$win add $root

# --- Clock Constructor ---
proc create_clock {parent city timezone offset} {
    set card [gcl::box -orientation vertical -spacing 10 -classes "clock-card" -halign center]
    $parent add $card
    
    $card add [gcl::label -text [string toupper $city] -classes "city-label"]
    $card add [gcl::label -text "UTC $offset" -classes "offset-label"]
    
    set canv [gcl::canvas -width 220 -height 220 -style "drawingarea { background: transparent; }"]
    $card add $canv
    
    # Draw Clock Face
    $canv create oval 10 10 210 210 -outline "rgba(255,255,255,0.1)" -width 4
    $canv create oval 105 105 115 115 -fill "#38bdf8" ;# Center dot
    
    # Draw Hour Markers
    for {set i 0} {$i < 12} {incr i} {
        set angle [expr {$i * 30 * 3.14159/180}]
        set x1 [expr {110 + 80 * sin($angle)}]
        set y1 [expr {110 - 80 * cos($angle)}]
        set x2 [expr {110 + 95 * sin($angle)}]
        set y2 [expr {110 - 95 * cos($angle)}]
        $canv create line $x1 $y1 $x2 $y2 -outline "rgba(255,255,255,0.3)" -width 2
    }
    
    # Create Hands (initial state)
    # Pivot is always center: {110 110}
    set h_hand [$canv create line 110 110 110 60 -outline "#ffffff" -width 6 -cap round -pivot {110 110}]
    set m_hand [$canv create line 110 110 110 40 -outline "#38bdf8" -width 4 -cap round -pivot {110 110}]
    set s_hand [$canv create line 110 110 110 30 -outline "#f43f5e" -width 2 -cap round -pivot {110 110}]
    
    # Update loop
    $canv tick [list update_time $canv $timezone $h_hand $m_hand $s_hand]
    
    return $canv
}

proc update_time {canv timezone h m s} {
    set now [clock seconds]
    set time_str [clock format $now -format "%H %M %S" -timezone $timezone]
    # Use scan to prevent "invalid octal" errors (08, 09)
    scan [lindex $time_str 0] %d hour
    scan [lindex $time_str 1] %d min
    scan [lindex $time_str 2] %d sec
    
    # Calculate angles
    set s_angle [expr {$sec * 6}]
    set m_angle [expr {$min * 6 + $sec * 0.1}]
    set h_angle [expr {($hour % 12) * 30 + $min * 0.5}]
    
    $canv itemconfigure $s -rotate $s_angle
    $canv itemconfigure $m -rotate $m_angle
    $canv itemconfigure $h -rotate $h_angle
    
    return 1
}

# --- Initialize Clocks ---
# Note: Timezone names vary by system, but these are standard IANA names
create_clock $root "New York" ":America/New_York" "-5:00"
create_clock $root "London"   ":Europe/London"   "+0:00"
create_clock $root "Beijing"  ":Asia/Shanghai"   "+8:00"

$win show
gcl::mainLoop
