#!/usr/bin/env tclsh
# Gtk4Tcl Demo: Canvas DnD Spawner
# Demonstrates the fix for the 'Yellow Oval' issue where item-based DnD 
# was failing due to incorrect GType marshalling.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic ---
set css {
    window { background: #0f172a; }
    .header-box { background: rgba(255,255,255,0.03); border-radius: 12px; padding: 20px; border: 1px solid rgba(255,255,255,0.05); }
    .title { color: #f8fafc; font-size: 24px; font-weight: 900; }
    .subtitle { color: #38bdf8; font-size: 13px; font-weight: bold; opacity: 0.8; letter-spacing: 1px; }
    .emitter { background: linear-gradient(to bottom, #38bdf8, #1d4ed8); border-radius: 12px; min-width: 120px; min-height: 120px; }
    .emitter-label { color: white; font-weight: bold; }
    .stats-label { color: #94a3b8; font-size: 12px; }
}

set win [gcl::window -title "Canvas DnD Spawner" -defaultSize {800 600}]
gcl::css set $win -data $css

set root [gcl::box -orientation vertical -spacing 20 -margin 30]
$win add $root

# Header
set header [gcl::box -orientation vertical -spacing 5 -classes "header-box"]
$header add [gcl::label -text "DRAG-AND-DROP SPHERE GENERATOR" -classes "title"]
$header add [gcl::label -text "FIX VERIFICATION: GTYPE MARSHALLING & COORDINATE PRECISION" -classes "subtitle"]
$root add $header

# Main Content Area
set main_hbox [gcl::box -orientation horizontal -spacing 30]
$root add $main_hbox -expand 1 -fill 1

# Left Panel: The Emitter (Drag Source)
set side_panel [gcl::box -orientation vertical -spacing 15]
$main_hbox add $side_panel

set emitter_box [gcl::box -orientation vertical -spacing 10 -classes "emitter" -valign center -halign center]
$emitter_box add [gcl::image -iconName "input-gaming-symbolic" -pixelSize 48]
$emitter_box add [gcl::label -text "DRAG ME" -classes "emitter-label"]
$side_panel add $emitter_box

set stats_lbl [gcl::label -text "Items Spawned: 0" -classes "stats-label"]
$side_panel add $stats_lbl

# Right Panel: The Canvas (Drop Target)
set can [gcl::canvas -width 550 -height 400 -background "#1e293b" -style "border-radius: 16px; border: 2px dashed #334155;"]
$main_hbox add $can -expand 1 -fill 1

# --- Logic ---

set spawn_count 0

# 1. Setup DnD for the Emitter widget
set ds [gcl::dnd::source $emitter_box -actions {copy}]
$ds configure -onPrepare {
    puts "DEBUG: Drag started from emitter"
    return [gtk_ffi::content_provider_new_for_string "SPAWN_CORE"]
}

# 2. Setup DnD for the Canvas
# The canvas itself will act as the target
$can dndTarget {} {all} -formatTypes string -preload 1

# 3. Bind the 'all' Drop event to the Canvas
# This is where the yellow oval issue lived.
$can bind all <Drop> {
    global spawn_count stats_lbl
    
    puts "DEBUG: Drop received at %x, %y with value '%v'"
    
    # VERIFICATION: If %v is "SPAWN_CORE", the GType marshalling is fixed!
    if {[string match "SPAWN_CORE*" {%v}]} {
        incr spawn_count
        $stats_lbl configure -text "Items Spawned: $spawn_count"
        
        # Create a "Particle" (Yellow Oval) at the exact drop location
        set color [lindex {"#fbbf24" "#f59e0b" "#fcd34d"} [expr {int(rand()*3)}]]
        set id [$can create oval [expr {%x - 25}] [expr {%y - 25}] [expr {%x + 25}] [expr {%y + 25}] \
                -fill $color -outline "white" -width 2]
        
        # Add a small subtle text ID for the item
        $can create text %x %y -text "#$spawn_count" -fill "#0f172a" -font "Sans Bold 8"
        
        return 1
    } else {
        puts "ERROR: Payload extraction failed. Received: '%v'"
        return 0
    }
}

$win show
gcl::mainLoop
