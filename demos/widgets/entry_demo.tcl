#!/usr/bin/tclsh
# Gtk4Tcl Demo: entry (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Entry Styling Comparison" -width 400 -height 300]
set box [gcl::box -orientation vertical -spacing 20]
$win add $box

# 1. Standard Option Styling
# Using built-in entry properties
set ent1 [gcl::entry -text "Standard Entry" -tooltip "Default GTK entry styling"]

# 2. CSS Styling
# Using universal -style to create a modern 'Material' style input
set ent2 [gcl::entry -text "Modern CSS Entry" \
    -style "
    entry { 
        border: none;
        border-bottom: 2px solid #6200EE;
        border-radius: 4px 4px 0 0;
        padding: 10px;
        background: #f5f5f5;
        font-family: 'Outfit', sans-serif;
        color: #333;
        transition: all 0.2s ease;
    }
    entry:focus {
        background: #ebebeb;
        border-bottom: 2px solid #3700B3;
        box-shadow: inset 0 -1px 0 #3700B3;
    }
    entry selection {
        background-color: #bb86fc;
        color: white;
    }
    "]

# 3. Input Method Editor (IME) Hints
# Enabling word-completion and emoji suggestion keyboard integration
set ent3 [gcl::entry -placeholder "Type here (Completion & Emoji enabled)..." \
    -inputHints "word-completion emoji" \
    -tooltip "Uses -inputHints 'word-completion emoji' to request IME suggestions"]

$box add $ent1
$box add $ent2
$box add $ent3

$win show
gcl::mainLoop
