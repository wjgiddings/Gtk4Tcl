#!/usr/bin/env tclsh
# Gtk4Tcl Demo: Canvas Text Positioning
# Demonstrates all nine native -align options in a 3x3 visual grid.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic CSS ---
set css {
    window { background: #0f172a; }
    .header-box { background: rgba(255,255,255,0.03); border-radius: 12px; padding: 20px; border: 1px solid rgba(255,255,255,0.05); }
    .title { color: #f8fafc; font-size: 20px; font-weight: 900; }
    .subtitle { color: #38bdf8; font-size: 11px; font-weight: bold; opacity: 0.8; letter-spacing: 1px; }
    
    .control-panel { background: rgba(255,255,255,0.02); border-radius: 12px; padding: 15px; border: 1px solid rgba(255,255,255,0.04); min-width: 250px; }
    .control-label { color: #94a3b8; font-size: 12px; font-weight: bold; margin-bottom: 5px; }
    .btn-action { background: #38bdf8; color: #0f172a; font-weight: bold; padding: 8px 16px; border-radius: 6px; }
    .btn-action:hover { background: #7dd3fc; }
}

set win [gcl::window -title "Canvas Text Positioning Demo" -defaultSize {1080 650}]
gcl::css set $win -data $css

set root [gcl::box -orientation vertical -spacing 20 -margin 25]
$win add $root

# Header
set header [gcl::box -orientation vertical -spacing 5 -classes "header-box"]
$header add [gcl::label -text "CANVAS TEXT ALIGNMENT ENGINE" -classes "title"]
$header add [gcl::label -text "VISUALIZING ALL NINE NATIVE -ALIGN OPTIONS IN A 3x3 GRID" -classes "subtitle"]
$root add $header

# Main Content Area
set main_hbox [gcl::box -orientation horizontal -spacing 20]
$root add $main_hbox -expand 1 -fill 1

# Left Panel: Controls
set side_panel [gcl::box -orientation vertical -spacing 15 -classes "control-panel" -valign start]
$main_hbox add $side_panel

$side_panel add [gcl::label -text "INPUT TEXT" -classes "control-label" -halign start]
set text_entry [gcl::entry -text "Morphology" -placeholder "Type text here..."]
$side_panel add $text_entry -fill 1

$side_panel add [gcl::label -text "FONT SPECIFICATION" -classes "control-label" -halign start]
set font_entry [gcl::entry -text "Sans Bold 10"]
$side_panel add $font_entry -fill 1

set update_btn [gcl::button -text "UPDATE CANVAS" -classes "btn-action"]
$side_panel add $update_btn -fill 1

# Right Panel: Canvas
set can [gcl::canvas -width 760 -height 420 -background "#1e293b" -style "border-radius: 16px; border: 2px solid #334155;"]
$main_hbox add $can -expand 1 -fill 1

# Logic to update and draw
proc refresh_canvas {} {
    global can text_entry font_entry
    
    set txt [$text_entry get]
    set font_spec [$font_entry get]
    if {$txt eq ""} { set txt "Sample" }
    
    # Clear canvas
    $can delete all
    
    # Define the 3x3 grid cells
    # Format: {cx cy align_mode color}
    set cells [list \
        [list 140 100 "topLeft" "#38bdf8"] \
        [list 380 100 "top" "#38bdf8"] \
        [list 620 100 "topRight" "#38bdf8"] \
        [list 140 220 "left" "#10b981"] \
        [list 380 220 "center" "#10b981"] \
        [list 620 220 "right" "#10b981"] \
        [list 140 340 "bottomLeft" "#fbbf24"] \
        [list 380 340 "bottom" "#fbbf24"] \
        [list 620 340 "bottomRight" "#fbbf24"] \
    ]
    
    foreach cell $cells {
        lassign $cell cx cy align_mode color
        
        # 1. Draw crosshair guidelines
        $can create line [expr {$cx - 30}] $cy [expr {$cx + 30}] $cy -outline "#475569" -width 1 -dash {4 4}
        $can create line $cx [expr {$cy - 30}] $cx [expr {$cy + 30}] -outline "#475569" -width 1 -dash {4 4}
        
        # 2. Draw the test text using native alignment
        $can create text $cx $cy -text $txt -font $font_spec -fill "#f8fafc" -align $align_mode
        
        # 3. Draw anchor dot at intersection point
        $can create oval [expr {$cx - 3}] [expr {$cy - 3}] [expr {$cx + 3}] [expr {$cy + 3}] -fill "#ef4444" -outline ""
        
        # 4. Draw label for the alignment mode
        $can create text $cx [expr {$cy - 45}] -text "-align $align_mode" -font "Sans Bold 9" -fill $color -align "center"
    }
}

# Bind update event to button click
$update_btn configure -onClicked {
    refresh_canvas
}

# Bind entry activating (Enter key) to refresh
$text_entry configure -onActivate { refresh_canvas }
$font_entry configure -onActivate { refresh_canvas }

# Initial Draw
refresh_canvas

$win show
gcl::mainLoop
