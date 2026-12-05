#!/usr/bin/env tclsh
# Gtk4Tcl Demo: Vertical Paned (Premium Colourful)
# Demonstrates vertical splitting with modern aesthetics

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic ---
set css {
    window { background: #0f172a; }
    .header { font-size: 18px; font-weight: 800; color: #38bdf8; margin-bottom: 10px; }
    .panel-top { background: linear-gradient(135deg, #1e293b, #334155); border-radius: 12px; }
    .panel-bottom { background: #1e293b; border-radius: 12px; border: 1px solid rgba(255,255,255,0.05); }
    
    paned separator { 
        background-image: none;
        background-color: #38bdf8; 
        min-height: 8px; 
        min-width: 8px;
        margin: 4px 0; 
        border-radius: 4px;
    }
    paned separator:hover {
        background-image: none;
        background-color: #0ea5e9;
    }
    
    textview text { background: transparent; color: rgba(255,255,255,0.8); font-family: "Monospace"; line-height: 1.6; }
}

set win [gcl::window -title "Modern Vertical Split" -defaultSize {500 600}]
gcl::apply_global_css $css

# Create a vertical paned widget
set pan [gcl::paned -orientation vertical -position 0.4]
$win add $pan

# --- 1. Top Section (Terminal/Status) ---
set top [gcl::box -orientation vertical -spacing 15 -margin 20 -classes "panel-top"]
$top add [gcl::label -text "System Monitor" -classes "header" -halign start]
$top add [gcl::label -text "Real-time metrics and process logs are displayed here. Use the handle below to expand the editor workspace." -wrap 1 -style "label { color: rgba(255,255,255,0.6); }"]

set grid [gcl::box -orientation horizontal -spacing 10]
foreach {lbl val color} { "CPU" "42%" "#f43f5e" "MEM" "68%" "#10b981" "NET" "1.2MB/s" "#3b82f6" } {
    set b [gcl::box -orientation vertical -spacing 4 -hexpand 1 -style "box { background: rgba(0,0,0,0.2); padding: 10px; border-radius: 8px; }"]
    $b add [gcl::label -text $lbl -style "label { font-size: 10px; font-weight: bold; opacity: 0.5; }"]
    $b add [gcl::label -text $val -style "label { font-size: 16px; font-weight: 900; color: $color; }"]
    $grid add $b
}
$top add $grid

$pan add $top

# --- 2. Bottom Section (Editor) ---
set bottom [gcl::box -orientation vertical -spacing 15 -margin 20 -classes "panel-bottom"]
$bottom add [gcl::label -text "Protocol Editor" -classes "header" -halign start]

set scr [gcl::scrolledWindow -hexpand 1 -vexpand 1]
set txt [gcl::text -wrapMode word]
$txt insert "/*\n * Gtk4Tcl Vertical Paned Protocol\n * Status: STABLE\n */\n\ndefine_protocol \"X-ALPHA\" {\n    set_security_level 4\n    enable_encryption true\n    route_to_uplink 0x01\n}\n\n// Start monitoring..."
$scr add $txt
$bottom add $scr -expand 1 -fill 1

$pan add $bottom

$win show
gcl::mainLoop
