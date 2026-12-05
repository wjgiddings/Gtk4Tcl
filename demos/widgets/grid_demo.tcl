#!/usr/bin/tclsh
# Gtk4Tcl Demo: grid (Standard vs CSS Styling) yes!

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Grid Layout & Widget Styling" -width 400 -height 300]

# 1. Container Styling
# Standard options for spacing + CSS for background and border
set grid [gcl::grid -columnSpacing 15 -rowSpacing 15 \
    -style "
    grid { 
        background-color: #f8f9fa; 
        padding: 25px; 
        border-radius: 12px; 
        border: 1px solid #dee2e6;
        box-shadow: 0 4px 6px rgba(0,0,0,0.05);
    }"]

# 2. Child Widget Styling
# Adding buttons that showcase different CSS styles within the same grid
$grid add [gcl::button -text "Default" -widthRequest 100] 0 0

$grid add [gcl::button -text "Primary" -widthRequest 100 \
    -style "button { background: #007bff; color: white; border-radius: 4px; font-weight: bold; } button:hover { background: #0069d9; }"] 1 0

$grid add [gcl::button -text "Outline" -widthRequest 100 \
    -style "button { background: transparent; border: 2px solid #6c757d; color: #6c757d; } button:hover { background: #6c757d; color: white; }"] 0 1

$grid add [gcl::button -text "Danger" -widthRequest 100 \
    -style "button { background: #dc3545; color: white; border-radius: 20px; text-transform: uppercase; } button:hover { background: #c82333; }"] 1 1

$win add $grid
$win show
gcl::mainLoop
