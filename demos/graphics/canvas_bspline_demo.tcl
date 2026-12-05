# canvas_bspline_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl Canvas B-Spline Demonstration" -defaultSize {800 600}]
set canvas [gcl::canvas -background "#1e1e2e"]
$win add $canvas

# The control points for the bspline
set spline_points {100.0 300.0 200.0 100.0 400.0 150.0 600.0 100.0 700.0 300.0 600.0 450.0 300.0 400.0}

# Create a polyline to show the control polygon
set polyline_id [$canvas create line $spline_points -width 2.0 -outline "#a6adc8" -dash {5.0 5.0}]

# Create the bspline
set bspline_id [$canvas create bspline $spline_points -width 5.0 -outline "#a6e3a1" -fill ""]

# Create handles
set handles {}
foreach {x y} $spline_points {
    set h [$canvas create oval [list [expr {$x-10}] [expr {$y-10}] [expr {$x+10}] [expr {$y+10}]] -fill "#f38ba8" -tags "handle"]
    lappend handles $h
}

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
    foreach h $::handles {
        %W itemconfigure $h -fill "#f38ba8"
    }
}

$canvas bind all motion {
    if {$::dragging && $::drag_id ne ""} {
        # Move the handle oval to center on mouse
        %W coords $::drag_id [list [expr {%x - 10}] [expr {%y - 10}] [expr {%x + 10}] [expr {%y + 10}]]
        
        # Find which index this handle is
        set idx [lsearch $::handles $::drag_id]
        if {$idx >= 0} {
            # Update spline points
            set ::spline_points [lreplace $::spline_points [expr {$idx*2}] [expr {$idx*2+1}] %x %y]
            
            # Update polyline
            %W coords $::polyline_id $::spline_points
            
            # Update bspline
            %W coords $::bspline_id $::spline_points
        }
    }
}

# Add some instructions
set text_id [$canvas create text {400 500} -text "Drag the control points to modify the uniform cubic B-Spline" -font "Sans 16" -fill "#cdd6f4"]
set text_id2 [$canvas create text {400 530} -text "The dashed line shows the control polygon." -font "Sans 12" -fill "#a6adc8"]

$win present
gcl::mainLoop
