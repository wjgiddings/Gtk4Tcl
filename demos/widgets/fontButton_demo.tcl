#!/usr/bin/tclsh
# Gtk4Tcl Demo: fontButton (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Premium Global CSS Stylesheet ---
set css {
    window { background-color: #0f172a; }
    label { color: #f8fafc; }
    .container { padding: 30px; }
    .section-title { font-size: 14px; font-weight: bold; color: #38bdf8; }
    
    /* Style the inner button of GtkFontButton via custom class */
    .premium-font button {
        background-image: none;
        background-color: #1e293b;
        border: 1px solid #334155;
        border-radius: 10px;
        padding: 10px 16px;
        color: #38bdf8;
        font-weight: bold;
        box-shadow: 0 4px 6px -1px rgba(0,0,0,0.1);
    }
    
    .premium-font button:hover {
        background-image: none;
        background-color: #334155;
        border-color: #38bdf8;
        color: #ffffff;
    }
}

gcl::apply_global_css $css

set win [gcl::window -title "FontButton Styling Comparison" -width 450 -height 320]
set box [gcl::box -orientation vertical -spacing 35 -classes "container"]
$win add $box

# ── 1. Standard FontButton ──────────────────────────────────────────────────
$box add [gcl::label -text "Standard FontButton" -classes "section-title" -halign start]
set fob1 [gcl::fontButton -title "Select a font"]
$box add $fob1

# ── 2. CSS Styled FontButton ────────────────────────────────────────────────
$box add [gcl::label -text "Premium CSS Styled FontButton" -classes "section-title" -halign start]
set fob2 [gcl::fontButton -title "Pick your typography" -classes "premium-font"]
$box add $fob2

$win show
gcl::mainLoop
