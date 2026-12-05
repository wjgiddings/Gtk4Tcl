#!/usr/bin/tclsh
# Gtk4Tcl Demo: entry (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Premium Global CSS Stylesheet ---
set css {
    window { background-color: #0f172a; }
    label { color: #f8fafc; }
    .container { padding: 30px; }
    .section-title { font-size: 14px; font-weight: bold; color: #38bdf8; }
    
    /* Standard entry base */
    entry {
        background-image: none;
        background-color: #1e293b;
        border: 1px solid #334155;
        border-radius: 8px;
        padding: 10px 14px;
        color: #f8fafc;
    }
    entry:focus {
        border-color: #38bdf8;
    }
    
    /* Premium Modern 'Material' styled entry */
    entry.premium-entry {
        background-image: none;
        background-color: #1e293b;
        border: none;
        border-bottom: 2px solid #334155;
        border-radius: 6px 6px 0 0;
        padding: 12px 14px;
        color: #f8fafc;
    }
    entry.premium-entry:focus {
        background-image: none;
        background-color: #0f172a;
        border-bottom-color: #38bdf8;
    }
    
    /* Text selection styling */
    entry selection {
        background-color: #38bdf8;
        color: #0f172a;
    }
}

gcl::apply_global_css $css

set win [gcl::window -title "Entry Styling Comparison" -width 450 -height 420]
set box [gcl::box -orientation vertical -spacing 25 -classes "container"]
$win add $box

# 1. Standard Option Styling
$box add [gcl::label -text "Standard Entry" -classes "section-title" -halign start]
set ent1 [gcl::entry -text "Standard Entry" -tooltip "Default GTK entry styling"]
$box add $ent1

# 2. CSS Styling
$box add [gcl::label -text "Modern CSS Entry (Material Style)" -classes "section-title" -halign start -marginTop 10]
set ent2 [gcl::entry -text "Modern CSS Entry" -classes "premium-entry"]
$box add $ent2

# 3. Input Method Editor (IME) Hints
$box add [gcl::label -text "Input Hints (Completion & Emoji)" -classes "section-title" -halign start -marginTop 10]
set ent3 [gcl::entry -placeholder "Type here (Completion & Emoji enabled)..." \
    -inputHints "word-completion emoji" \
    -tooltip "Uses -inputHints 'word-completion emoji' to request IME suggestions"]
$box add $ent3

$win show
gcl::mainLoop
