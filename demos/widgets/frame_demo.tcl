#!/usr/bin/tclsh
# Gtk4Tcl Demo: frame (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Premium Global CSS Stylesheet ---
set css {
    window {
        background-color: #0f172a;
    }
    
    label {
        color: #f8fafc;
    }
    
    .frame-container {
        padding: 20px;
    }
    
    .section-title {
        font-size: 14px;
        font-weight: bold;
        color: #38bdf8;
    }
    
    .premium-frame {
        background-color: #1e293b;
        border: 1px solid #334155;
        border-radius: 16px;
        padding: 10px;
    }
    
    /* GtkFrame label selection */
    .premium-frame > label {
        color: #38bdf8;
        font-weight: 800;
        font-size: 13px;
        padding: 2px 10px;
    }
    
    /* Inner content alignment */
    .inner-box {
        padding: 15px;
    }
}

gcl::apply_global_css $css

set win [gcl::window -title "Frame Styling Comparison" -width 500 -height 440]
set box [gcl::box -orientation vertical -spacing 30 -classes "frame-container"]
$win add $box

# ── 1. Standard Frame ───────────────────────────────────────────────────────
$box add [gcl::label -text "Standard Frame" -classes "section-title" -halign start]
set frm1 [gcl::frame -label "User Details"]
set inner1 [gcl::box -orientation vertical -spacing 10 -classes "inner-box"]
$inner1 add [gcl::label -text "Name: John Doe" -halign start]
$inner1 add [gcl::label -text "Email: john@example.com" -halign start]
$frm1 configure -child $inner1
$box add $frm1

# ── 2. CSS Styled Frame ─────────────────────────────────────────────────────
$box add [gcl::label -text "Premium Styled Frame" -classes "section-title" -halign start]
set frm2 [gcl::frame -label "Security Settings" -classes "premium-frame"]

set inner2 [gcl::box -orientation vertical -spacing 10 -classes "inner-box"]
$inner2 add [gcl::checkButton -text "Enable Two-Factor Authentication" -active 1]
$inner2 add [gcl::checkButton -text "Remember this device"]
$frm2 configure -child $inner2
$box add $frm2

$win show
gcl::mainLoop
