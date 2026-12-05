# canvas_curve_demo.tcl
# Source the local version to avoid picking up the system-installed one
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Canvas Curve Demonstration" -defaultSize {800 600}]
set canvas [gcl::canvas -background "#1e1e2e"]
$win add $canvas

# The curve coordinates: start, cp1, cp2, end
set curve_points {100.0 300.0 200.0 100.0 600.0 100.0 700.0 300.0}

# Create tangent lines
set t1 [$canvas create line [list 100 300 200 100] -width 2.0 -outline "#a6adc8" -dash {5.0 5.0}]
set t2 [$canvas create line [list 700 300 600 100] -width 2.0 -outline "#a6adc8" -dash {5.0 5.0}]

# Create the curve
set curve_id [$canvas create curve $curve_points -width 5.0 -outline "#cba6f7"]

# Create handles
set h1 [$canvas create oval [list 85 285 115 315] -fill "#f38ba8" -tags "handle p0"]
set h2 [$canvas create oval [list 185 85 215 115] -fill "#89b4fa" -tags "handle cp1"]
set h3 [$canvas create oval [list 585 85 615 115] -fill "#89b4fa" -tags "handle cp2"]
set h4 [$canvas create oval [list 685 285 715 315] -fill "#f38ba8" -tags "handle p1"]

# State for dragging
set ::dragging 0
set ::drag_id ""

$canvas bind handle pressed {
    set ::dragging 1
    set ::drag_id %id
    %W itemconfigure %id -fill "#f9e2af"
}

$canvas bind all released {
    set ::dragging 0
    set ::drag_id ""
    # Reset colors
    %W itemconfigure $h1 -fill "#f38ba8"
    %W itemconfigure $h2 -fill "#89b4fa"
    %W itemconfigure $h3 -fill "#89b4fa"
    %W itemconfigure $h4 -fill "#f38ba8"
}

$canvas bind all motion {
    if {$::dragging && $::drag_id ne ""} {
        # Move the handle oval to center on mouse
        %W coords $::drag_id [list [expr {%x - 15}] [expr {%y - 15}] [expr {%x + 15}] [expr {%y + 15}]]
        
        # Update curve points based on which handle is moving
        global curve_points
        if {$::drag_id eq $h1} {
            set curve_points [lreplace $curve_points 0 1 %x %y]
            %W coords $t1 [list %x %y [lindex $curve_points 2] [lindex $curve_points 3]]
        } elseif {$::drag_id eq $h2} {
            set curve_points [lreplace $curve_points 2 3 %x %y]
            %W coords $t1 [list [lindex $curve_points 0] [lindex $curve_points 1] %x %y]
        } elseif {$::drag_id eq $h3} {
            set curve_points [lreplace $curve_points 4 5 %x %y]
            %W coords $t2 [list [lindex $curve_points 6] [lindex $curve_points 7] %x %y]
        } elseif {$::drag_id eq $h4} {
            set curve_points [lreplace $curve_points 6 7 %x %y]
            %W coords $t2 [list %x %y [lindex $curve_points 4] [lindex $curve_points 5]]
        }
        
        # Update curve
        %W coords $curve_id $curve_points
    }
}

# Add some instructions
set text_id [$canvas create text {400 500} -text "Drag the control points to modify the cubic Bezier curve" -font "Sans 16" -fill "#cdd6f4"]

$win present
gcl::mainLoop
