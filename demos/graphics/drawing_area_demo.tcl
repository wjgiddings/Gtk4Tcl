set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- State ---
set angle 0.0

# --- Drawing Callback ---
# This proc is called whenever the widget needs to be redrawn.
# args: da (widget), cr (cairo context), w (width), h (height)
proc on_draw {da cr w h} {
    global angle
    
    # 1. Clear background (Deep Navy)
    gtk_ffi::call cairo_set_source_rgb void pointer $cr double 0.05 double 0.05 double 0.1
    gtk_ffi::call cairo_paint void pointer $cr
    
    # 2. Draw a Grid (Subtle)
    gtk_ffi::call cairo_set_source_rgba void pointer $cr double 0.2 double 0.2 double 0.4 double 0.4
    gtk_ffi::call cairo_set_line_width void pointer $cr double 1.0
    for {set x 0} {$x <= $w} {incr x 50} {
        gtk_ffi::call cairo_move_to void pointer $cr double $x double 0
        gtk_ffi::call cairo_line_to void pointer $cr double $x double $h
    }
    for {set y 0} {$y <= $h} {incr y 50} {
        gtk_ffi::call cairo_move_to void pointer $cr double 0 double $y
        gtk_ffi::call cairo_line_to void pointer $cr double $w double $y
    }
    gtk_ffi::call cairo_stroke void pointer $cr

    set cx [expr {$w / 2.0}]
    set cy [expr {$h / 2.0}]
    
    # 3. Draw an Animated Orbiting Circle
    set orbit_r 100.0
    set ox [expr {$cx + $orbit_r * cos($angle)}]
    set oy [expr {$cy + $orbit_r * sin($angle)}]
    
    # Path
    gtk_ffi::call cairo_set_source_rgba void pointer $cr double 0.5 double 0.5 double 0.8 double 0.2
    gtk_ffi::call cairo_arc void pointer $cr double $cx double $cy double $orbit_r double 0.0 double [expr {2.0 * 3.14159}]
    gtk_ffi::call cairo_stroke void pointer $cr
    
    # Orbiting sphere
    gtk_ffi::call cairo_set_source_rgb void pointer $cr double 0.3 double 0.8 double 1.0
    gtk_ffi::call cairo_arc void pointer $cr double $ox double $oy double 20.0 double 0.0 double [expr {2.0 * 3.14159}]
    gtk_ffi::call cairo_fill void pointer $cr
    
    # 4. Central Sun
    gtk_ffi::call cairo_set_source_rgb void pointer $cr double 1.0 double 0.8 double 0.2
    gtk_ffi::call cairo_arc void pointer $cr double $cx double $cy double 40.0 double 0.0 double [expr {2.0 * 3.14159}]
    gtk_ffi::call cairo_fill void pointer $cr
    
    # 5. Legend
    gtk_ffi::call cairo_set_source_rgb void pointer $cr double 0.9 double 0.9 double 1.0
    gtk_ffi::call cairo_select_font_face void pointer $cr string "Sans" int 0 int 1
    gtk_ffi::call cairo_set_font_size void pointer $cr double 18.0
    gtk_ffi::call cairo_move_to void pointer $cr double 20.0 double [expr {$h - 20.0}]
    gtk_ffi::call cairo_show_text void pointer $cr string "Gtk4Tcl: Hardware-Accelerated Cairo Rendering"
    
    return 1
}

# --- Animation Tick ---
proc on_tick {da} {
    global angle
    set angle [expr {$angle + 0.05}]
    # Request a redraw
    gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]
    return 1
}

# --- GUI Setup ---
set win [gcl::window -title "Animated Drawing Area" -defaultSize {600 500}]
set da [gcl::drawingArea -onDraw {on_draw %0 %1 %2 %3}]
$win configure -child $da

# Attach the animation loop
$da tick {on_tick %W}

$win show
gcl::mainLoop
