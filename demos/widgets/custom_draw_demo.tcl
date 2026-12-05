#!/usr/bin/tclsh
# Gtk4Tcl Demo: Custom Drawing Widget and Cairo DSL Actions
# Demonstrates:
#   1. Custom Cairo DSL drawingArea via -actions
#   2. High-level composite drawing widget creation via gcl::defineCustomWidget
#   3. Real-time value updates and hardware-accelerated GTK4 redraws
#   4. Fully responsive size scaling

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# ==============================================================================
# 1. Define a custom Gauge widget using gcl::defineCustomWidget
# ==============================================================================
gcl::defineCustomWidget Gauge {
    -value 0.0
    -min 0.0
    -max 100.0
    -title "Performance"
    -color "#00b894"
} {
    # Inner drawing logic (Cairo DSL)
    # Available variables:
    #   $value, $min, $max, $title, $color
    #   $width, $height (current widget dimensions)
    #   $cr (cairo context pointer)
    
    # Clear background (Sleek deep dark background)
    set_source_rgba 0.07 0.08 0.11 1.0
    paint
    
    # Geometry calculations
    set cx [expr {$width / 2.0}]
    set cy [expr {$height / 2.0}]
    set r [expr {($width < $height ? $width : $height) * 0.36}]
    set thickness [expr {$r * 0.16}]
    
    # Outer trough radius
    set tr_radius [expr {$r - $thickness / 2.0}]
    
    # Draw Background Trough
    set_line_width $thickness
    set_line_cap round
    set_source_rgba 0.16 0.18 0.24 1.0
    # Arc from 135 degrees to 405 degrees (270 degree span)
    arc $cx $cy $tr_radius 135 45
    stroke
    
    # Draw Value Arc
    set pct [expr {($value - $min) / (double($max - $min))}]
    if {$pct < 0.0} { set pct 0.0 }
    if {$pct > 1.0} { set pct 1.0 }
    set angle_span 270.0
    set target_angle [expr {135.0 + $pct * $angle_span}]
    
    # Parse hex color
    set r_val 0.0; set g_val 0.7; set b_val 0.7
    if {[string match "#*" $color]} {
        set hex [string trimleft $color "#"]
        if {[string length $hex] == 6} {
            binary scan [binary decode hex $hex] c3 bytes
            set r_val [expr {([lindex $bytes 0] & 0xFF) / 255.0}]
            set g_val [expr {([lindex $bytes 1] & 0xFF) / 255.0}]
            set b_val [expr {([lindex $bytes 2] & 0xFF) / 255.0}]
        }
    }
    
    # Active value arc
    if {$pct > 0.0} {
        set_source_rgba $r_val $g_val $b_val 1.0
        arc $cx $cy $tr_radius 135 $target_angle
        stroke
    }
    
    # Draw text in the center
    # Main value
    set_source_rgba 0.95 0.96 0.98 1.0
    select_font_face "Outfit" 0 1
    set val_fs [expr {$r * 0.38}]
    set_font_size $val_fs
    set val_str [format "%.1f" $value]
    
    # Simple text offset approximation for centering
    move_to [expr {$cx - $val_fs * [string length $val_str] * 0.28}] [expr {$cy + $val_fs * 0.35}]
    show_text $val_str
    
    # Label / Title
    set_source_rgba 0.55 0.58 0.65 1.0
    select_font_face "Outfit" 0 0
    set title_fs [expr {$r * 0.16}]
    set_font_size $title_fs
    move_to [expr {$cx - $title_fs * [string length $title] * 0.32}] [expr {$cy + $r * 0.65}]
    show_text $title
}

# ==============================================================================
# 2. Main Window GUI Setup
# ==============================================================================
set win [gcl::window -title "Cairo Custom Widgets & DSL" -defaultSize {800 600}]
set main_box [gcl::box -orientation vertical -spacing 15 -style "box { background-color: #0f111a; padding: 25px; }"]
$win configure -child $main_box

# Title Label
set lbl_header [gcl::label -text "Gtk4Tcl Cairo DSL & Custom Widgets" -style "label { font-size: 22px; font-weight: bold; color: #ffffff; margin-bottom: 5px; }"]
$main_box add $lbl_header

# Grid for displaying multiple widgets side by side
set grid [gcl::grid -columnSpacing 20 -rowSpacing 20 -hexpand 1 -vexpand 1]
$main_box add $grid

# Define three custom gauges with different colors and titles
set cpu_gauge [gcl::Gauge -title "CPU Load" -color "#0984e3" -value 32.5 -hexpand 1 -vexpand 1]
set mem_gauge [gcl::Gauge -title "Memory" -color "#e84393" -value 68.2 -hexpand 1 -vexpand 1]
set temp_gauge [gcl::Gauge -title "Temperature" -color "#d63031" -value 42.0 -hexpand 1 -vexpand 1]

# Add to grid: column, row, col_span, row_span
$grid attach $cpu_gauge 0 0 1 1
$grid attach $mem_gauge 1 0 1 1
$grid attach $temp_gauge 2 0 1 1

# ==============================================================================
# 3. Standard drawingArea using the -actions Cairo DSL script option
# ==============================================================================
set draw_actions {
    # 1. Background gradient (dark radial backdrop)
    pattern_create_radial [expr {$w/2}] [expr {$h/2}] 5 [expr {$w/2}] [expr {$h/2}] [expr {$w/2}]
    pattern_add_color_stop_rgba 0.0 0.12 0.14 0.22 1.0
    pattern_add_color_stop_rgba 1.0 0.05 0.05 0.08 1.0
    set_source pattern
    paint
    pattern_destroy
    
    # 2. Draw outer boundary ring
    set_source_rgba 0.2 0.24 0.35 0.4
    set_line_width 1.5
    arc [expr {$w/2}] [expr {$h/2}] [expr {($w < $h ? $w : $h) * 0.4}] 0 360
    stroke
    
    # 3. Draw a decorative crosshair in the center
    set_source_rgba 0.0 0.8 1.0 0.2
    set_line_width 1.0
    move_to [expr {$w/2}] 10
    line_to [expr {$w/2}] [expr {$h - 10}]
    move_to 10 [expr {$h/2}]
    line_to [expr {$w - 10}] [expr {$h/2}]
    stroke
    
    # 4. Draw orbiting target sphere
    set_source_rgba 0.0 0.75 1.0 0.8
    arc [expr {$w/2 + ($w/4) * cos($::angle)}] [expr {$h/2 + ($h/4) * sin($::angle)}] 18.0 0 360
    fill
}

set orbit_area [gcl::drawingArea -actions $draw_actions -hexpand 1 -vexpand 1]
$grid attach $orbit_area 0 1 3 1

# Controls Box
set ctrl_box [gcl::box -orientation horizontal -spacing 20 -style "box { background-color: #1e2130; padding: 15px; border-radius: 8px; }"]
$main_box add $ctrl_box

set lbl_ctrl [gcl::label -text "Adjust Value:" -style "label { color: #a0a5c0; font-size: 14px; font-weight: bold; }"]
$ctrl_box add $lbl_ctrl

# Scale slider to dynamically adjust the gauge values
set val_slider [gcl::scale -orientation horizontal -lower 0 -upper 100 -value 45 -hexpand 1]
$ctrl_box add $val_slider

# Update gauges dynamically when slider is moved
$val_slider configure -onChanged {
    $::cpu_gauge configure -value %v
    # Memory and Temp react with scaling factor to show varied behavior
    $::mem_gauge configure -value [expr {%v * 0.9}]
    $::temp_gauge configure -value [expr {25.0 + %v * 0.55}]
}

# ==============================================================================
# 4. Animation Loop
# ==============================================================================
set angle 0.0
proc animate {} {
    global angle
    set angle [expr {$angle + 0.04}]
    # Force orbit area redraw
    gtk_ffi::call gtk_widget_queue_draw void pointer [$::orbit_area pointer]
    
    after 30 animate
}

$win show
after 100 animate

gcl::mainLoop
