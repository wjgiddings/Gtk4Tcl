#!/usr/bin/tclsh
# Gtk4Tcl migrated version of Gnocl 3.24 test-guage.tcl
# Demonstrates direct migration of legacy Cairo action-list paradigm using Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set vBox [gcl::box -orientation vertical -spacing 10 -style "box { background-color: #121214; padding: 20px; }"]

# The gauge drawingArea using the new -actions option
set da [gcl::drawingArea -data 0.0 -tooltip "Gauge" -hexpand 1 -vexpand 1]
$vBox add $da

# Proc to generate the Cairo DSL actions list - identical structure to Gnocl
proc action:arc {widget {angle2 ""} } {
    # Using the new winfo helper we implemented in Gtk4Tcl
    lassign [gcl::winfo geometry $widget] x y width height
    
    set xc [expr {$width / 2.0}]
    set yc [expr {$height / 2.0}]
    set radius [expr {$width / 5.0}]
    set angle1 0.0 

    set thickness [expr {$radius / 3.0}]
    set radius [expr {$radius - $thickness / 2.0}]

    if { $angle2 == "" } { 
        set angle2 [$widget cget -data] 
    }

    $widget configure -data $angle2

    # Map angle (-200 to 20) to alpha (0 to 1)
    # Span is 220 degrees
    set alpha [expr {1.0 + $angle2 / 220.0}]
    if {$alpha < 0.0} { set alpha 0.0 }
    if {$alpha > 1.0} { set alpha 1.0 }

    set clr {1.0 0.0 0.0}

    # Two connected arcs (Trough and Active Indicator) using cairo_dsl vocabulary
    set actions "
        set_line_width $thickness
        
        # indicator (White arc)
        set_source_rgba {1.0 1.0 1.0 1.0}
        arc {$xc $yc $radius -200 $angle2}
        stroke        
        
        # trough (Red transparency proportional to value)
        set_source_rgba {$clr $alpha}
        arc {$xc $yc $radius $angle2 20}
        stroke
    "
    return [string map {\t ""} $actions] 
}

# Initial configuration of actions
$da configure -actions [action:arc $da]

# Scale to adjust value displayed in the gauge
set scl [gcl::scale \
    -tooltip "Adjust value displayed in the gauge." \
    -onChanged { %d configure -actions [action:arc %d %v] } \
    -orientation horizontal \
    -lower -200 -upper 20 -value 0 \
    -hexpand 1 \
    -data $da]

$vBox add $scl

# Create parent window
set win [gcl::window -title "Migrated Gnocl Gauge" -defaultSize {400 400}]
$win configure -child $vBox

$win show
gcl::mainLoop
