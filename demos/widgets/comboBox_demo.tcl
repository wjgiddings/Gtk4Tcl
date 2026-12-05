#!/usr/bin/tclsh
# Gtk4Tcl Demo: comboBox (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Premium Global CSS Stylesheet ---
set css {
    window { background-color: #0f172a; }
    label { color: #f8fafc; }
    .container { padding: 30px; }
    .section-title { font-size: 14px; font-weight: bold; color: #38bdf8; }
    
    /* Style the inner button of GtkComboBox via custom class */
    .premium-combo button {
        background-image: none;
        background-color: #1e293b;
        border: 1px solid #334155;
        border-radius: 10px;
        padding: 8px 16px;
        color: #38bdf8;
        font-weight: bold;
        box-shadow: 0 4px 6px -1px rgba(0,0,0,0.1);
    }
    
    .premium-combo button:hover {
        background-image: none;
        background-color: #334155;
        border-color: #38bdf8;
        color: #ffffff;
    }
}

gcl::apply_global_css $css

set win [gcl::window -title "ComboBox Styling Comparison" -width 450 -height 320]
set box [gcl::box -orientation vertical -spacing 25 -classes "container"]
$win add $box

# 1. Standard ComboBox
$box add [gcl::label -text "Standard ComboBox" -classes "section-title" -halign start]
set cb1 [gcl::comboBox -active 0]
$cb1 append "Red"
$cb1 append "Green"
$cb1 append "Blue"
$box add $cb1

# 2. CSS Styled ComboBox
$box add [gcl::label -text "Premium CSS Styled ComboBox" -classes "section-title" -halign start -marginTop 10]
set cb2 [gcl::comboBox -active 1 -classes "premium-combo"]
$cb2 append "Option Alpha"
$cb2 append "Option Beta"
$cb2 append "Option Gamma"
$box add $cb2

$win show
gcl::mainLoop
