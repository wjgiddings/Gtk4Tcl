#!/usr/bin/env tclsh
# Gtk4Tcl Demo: Canvas Layers & Pivots
# Demonstrates relative layering (raise/lower) and transformation pivots

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic ---
set css {
    window { background: #0f172a; }
    .card { background: rgba(255, 255, 255, 0.05); border-radius: 20px; padding: 25px; }
    .header { font-size: 20px; font-weight: 800; color: #ffffff; margin-bottom: 20px; }
    button.action-btn { background: #38bdf8; color: #0f172a; border-radius: 8px; font-weight: bold; }
}

set win [gcl::window -title "Canvas Engine Evolution" -defaultSize {800 600}]
gcl::css set $win -data $css

set root [gcl::box -orientation horizontal -spacing 20 -margin 30]
$win add $root

# --- 1. Canvas Area ---
set cv_box [gcl::box -orientation vertical -spacing 10 -hexpand 1]
$root add $cv_box

set canv [gcl::canvas -width 500 -height 500 -style "drawingarea { background: #1e293b; border-radius: 12px; }"]
$cv_box add $canv

# Create some layered shapes
set r1 [$canv create rect 100 100 300 300 -fill "#f43f5e" -tags "red"]
set r2 [$canv create rect 150 150 350 350 -fill "#10b981" -tags "green"]
set r3 [$canv create rect 200 200 400 400 -fill "#3b82f6" -tags "blue"]

# Create a rotating arm with a pivot
set arm [$canv create rect 240 240 400 260 -fill "#fbbf24" -tags "arm"]
$canv itemconfigure $arm -pivot {250 250}

# --- 2. Controls Area ---
set ctrl_box [gcl::box -orientation vertical -spacing 15 -widthRequest 200 -classes "card"]
$root add $ctrl_box

$ctrl_box add [gcl::label -text "Layering Control" -classes "header"]

$ctrl_box add [gcl::button -text "Blue Above Red" -classes "action-btn" -onClicked {
    $canv raise blue red
}]

$ctrl_box add [gcl::button -text "Red Above Green" -classes "action-btn" -onClicked {
    $canv raise red green
}]

$ctrl_box add [gcl::button -text "Green to Front" -classes "action-btn" -onClicked {
    $canv raise green
}]

$ctrl_box add [gcl::button -text "Blue to Back" -classes "action-btn" -onClicked {
    $canv lower blue
}]

$ctrl_box add [gcl::separator -orientation horizontal -marginTop 10 -marginBottom 10]

$ctrl_box add [gcl::label -text "Pivot Rotation" -classes "header"]

set angle 0
proc rotate_arm {canv arm} {
    global angle
    set angle [expr {($angle + 5) % 360}]
    $canv itemconfigure $arm -rotate $angle
    return 1
}

$canv tick "rotate_arm $canv $arm"

$win show
gcl::mainLoop
