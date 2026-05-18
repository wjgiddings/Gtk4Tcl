#!/usr/bin/env tclsh
# Gtk4Tcl Demo: GtkOverlay
# Premium Refactor: Glassmorphism-style UI using modern GTK4 techniques

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic ---
set css {
    window { background: #0f172a; }
    .base-layer { background: linear-gradient(135deg, #1e293b, #334155, #1e293b); }
    
    .glass-panel { 
        background-color: rgba(255, 255, 255, 0.05); 
        border: 1px solid rgba(255, 255, 255, 0.1); 
        border-radius: 24px; 
        padding: 40px; 
    }
    
    .badge {
        background-color: #38bdf8;
        color: #0f172a;
        padding: 6px 16px;
        border-radius: 20px;
        font-weight: 800;
        font-size: 11px;
    }
    
    .notification {
        background: #1e293b;
        color: white;
        border: 1px solid rgba(255, 255, 255, 0.1);
        padding: 12px 24px;
        border-radius: 12px;
        box-shadow: 0 10px 25px -5px rgba(0, 0, 0, 0.3);
    }
    
    button.premium-btn {
        background: #38bdf8;
        color: #0f172a;
        border-radius: 12px;
        font-weight: bold;
        padding: 10px 20px;
    }
    button.premium-btn:hover { background: #7dd3fc; }
}

set win [gcl::window -title "Premium Overlay" -defaultSize {700 500}]
gcl::css set $win -data $css

set ov [gcl::overlay]
$win add $ov

# 1. Base Layer (Animated/Gradient)
set base [gcl::box -classes "base-layer" -hexpand 1 -vexpand 1]
$ov add $base

# 2. Top-Right Status Badge
set badge [gcl::label -text "SYSTEM LIVE" -classes "badge" -margin 30]
$ov addOverlay $badge
$badge configure -halign end -valign start

# 3. Central Glass Panel
set panel [gcl::box -orientation vertical -spacing 20 -classes "glass-panel" -margin 60]
$panel add [gcl::label -text "<b>Retained-Mode Overlay</b>" -useMarkup 1 -style "label { font-size: 28px; color: white; }"]
$panel add [gcl::label -text "GtkOverlay allows layering multiple widgets with absolute or relative positioning. Perfect for HUDs, floating controls, and notifications." -wrap 1 -style "label { color: rgba(255,255,255,0.6); line-height: 1.4; }"]
$panel add [gcl::button -text "Execute Protocol" -classes "premium-btn" -halign center]

$ov addOverlay $panel
$panel configure -halign center -valign center

# 4. Floating Notification
set rev [gcl::revealer -transitionType "slide-up" -transitionDuration 800]
set note [gcl::label -text "Connection to uplink established." -classes "notification" -marginBottom 40]
$rev configure -child $note
$ov addOverlay $rev
$rev configure -halign center -valign end

# Logic: Show notification
after 1000 { $rev configure -revealChild 1 }
after 5000 { $rev configure -revealChild 0 }

$win show
gcl::mainLoop
