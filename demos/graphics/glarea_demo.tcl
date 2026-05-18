set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: GLArea (Stage 9.1) ---

set phase 0.0

proc on_render {area context} {
    global phase
    if {![info exists phase]} { set phase 0.0 }
    
    # Ensure context is current
    $area make_current
    
    set r [expr {(sin($phase) + 1.0) / 2.0}]
    set g [expr {(cos($phase) + 1.0) / 2.0}]
    set b [expr {(sin($phase * 0.5) + 1.0) / 2.0}]
    
    gcl::glClearColor $r $g $b 1.0
    gcl::glClear $::GL_COLOR_BUFFER_BIT
    
    # Check for GL errors
    set err [$area get_error]
    if {$err ne ""} { puts "GL Error during render: $err" }
    
    set phase [expr {$phase + 0.05}]
    return 1 ;# Handled
}

proc on_realize {area} {
    puts "GLArea Realized. Pointer: [$area pointer]"
    set err [$area get_error]
    if {$err ne ""} {
        puts "GLArea initialization error: $err"
    }
}

set win [gcl::window -title "GtkGLArea Demo" -width 600 -height 400]

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -widthRequest 400 -heightRequest 400]
rename $gla .gla

$win configure -child .gla
$win show

# Animation loop
proc animate {} {
    if {[info commands .gla] ne ""} {
        .gla queue_render
        after 16 animate ;# ~60 FPS
    }
}
animate

puts "OpenGL Background clearing demo running..."
gcl::mainLoop
