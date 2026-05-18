#!/usr/bin/env tclsh
# Gtk4Tcl Demo: actionBar (Premium Colourful Edition)
# Demonstrates vibrant styling and modern layout

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic ---
set css {
    window { background: linear-gradient(135deg, #0f2027, #203a43, #2c5364); }
    .main-panel { background: rgba(255, 255, 255, 0.05); padding: 40px; }
    .header { font-size: 28px; font-weight: 900; color: #ffffff; text-shadow: 0 2px 10px rgba(0,0,0,0.5); }
    .sub-header { color: rgba(255,255,255,0.7); line-height: 1.6; }
    
    /* Vibrant ActionBar Styling */
    .premium-bar > revealer > box {
        background: linear-gradient(to right, #8e2de2, #4a00e0);
        border-top: 2px solid rgba(255,255,255,0.2);
        padding: 12px 20px;
    }
    
    .gold-bar > revealer > box {
        background: linear-gradient(to right, #f2994a, #f2c94c);
        border-top: 2px solid rgba(255,255,255,0.2);
        padding: 12px 20px;
    }
    
    button.glow-btn {
        background: rgba(255,255,255,0.1);
        color: white;
        border-radius: 12px;
        font-weight: bold;
        border: 1px solid rgba(255,255,255,0.3);
    }
    button.glow-btn:hover { background: rgba(255,255,255,0.2); border-color: white; }
    
    button.action-btn {
        border-radius: 50px;
        padding: 8px 24px;
        font-weight: 800;
        border: none;
        box-shadow: 0 4px 15px rgba(0,0,0,0.3);
    }
}

set win [gcl::window -title "Colourful ActionBars" -defaultSize {600 500}]
gcl::css set $win -data $css

set root [gcl::box -orientation vertical -spacing 0]
$win add $root

# --- 1. Content Area ---
set content [gcl::box -orientation vertical -spacing 20 -classes "main-panel"]
$content add [gcl::label -text "Action Control Center" -classes "header" -halign start]
$content add [gcl::label -text "The Action Bar provides a persistent surface for contextual operations. Below we demonstrate two distinct vibrant themes: 'Neon Purple' and 'Golden Amber'." -classes "sub-header" -wrap 1 -halign start]
$root add $content -expand 1 -fill 1

# --- 2. Neon Purple ActionBar ---
set abr1 [gcl::actionBar -classes "premium-bar"]
$abr1 add [gcl::button -text "Cancel" -classes "glow-btn"]
$abr1 add [gcl::button -text "Review" -classes "glow-btn"]
$abr1 add [gcl::button -text "Confirm" -classes "action-btn" -style "button { background: white; color: #4a00e0; }"]

$root add [gcl::label -text "<b>NEON THEME</b>" -useMarkup 1 -style "label { color: #f093fb; padding: 15px 10px 5px 10px; font-size: 14px; font-weight: bold; letter-spacing: 1px; }"]
$root add $abr1

# --- 3. Golden Amber ActionBar ---
set abr2 [gcl::actionBar -classes "gold-bar"]
$abr2 add [gcl::button -text "Discard" -classes "glow-btn" -style "button { background: #5d4037; color: white; border: none; }"]
set sync [gcl::button -text "Sync Database" -classes "action-btn" -style "button { background: #1e293b; color: #f2c94c; }"]
$abr2 add $sync

$root add [gcl::label -text "<b>AMBER THEME</b>" -useMarkup 1 -style "label { color: #f2994a; padding: 15px 10px 5px 10px; font-size: 14px; font-weight: bold; letter-spacing: 1px; }"]
$root add $abr2

$win show
gcl::mainLoop
