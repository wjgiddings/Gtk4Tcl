#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

# --- Application Window Setup ---
set win [gcl::window -title "Gtk4Tcl 1.0.0 Grand Showcase" -width 900 -height 700]

set hb [gcl::headerBar -title "Gtk4Tcl 1.0.0" -showTitleButtons 1]
$win configure -headerBar $hb

set btn_print [gcl::button -iconName "document-print-symbolic" -tooltip "Print Current Diagram"]
$hb add $btn_print

set main_box [gcl::box -orientation vertical]
$win add $main_box

set nb [gcl::notebook]
$main_box add $nb

# --- Page 1: Interactive Canvas Gallery ---
set pg1 [gcl::box -orientation vertical -spacing 15 -margin 30]
set lbl1 [gcl::label -text "Retained-Mode Vector Engine" -style "font-size: 24px; font-weight: 800; color: #2e3436;"]
$pg1 add $lbl1

set canv_box [gcl::box -orientation vertical -style "border: 1px solid #ccc; border-radius: 12px; background: white; padding: 10px;"]
set canv [gcl::canvas -width 800 -height 400]
$canv configure -accessibleLabel "Showcase Diagram" -accessibleDescription "An interactive vector diagram showcasing shapes and text."
$canv_box add $canv
$pg1 add $canv_box

# Populate the Canvas with high-fidelity shapes
$canv create rect {50 50 250 150} -fill "#e9f5fe" -outline "#3584e4" -width 2
$canv create oval {300 80 500 280} -fill "#fdf0f0" -outline "#e01b24" -width 4
$canv create polygon {100 350 200 250 300 350} -fill "#f6fdf6" -outline "#26a269" -width 2
$canv create text {70 80} -text "Gtk4Tcl 1.0.0" -font "Outfit Bold 32" -outline "#2e3436"
$canv create text {70 130} -text "Native Printing | ARIA Metadata | Focus Control" -font "Sans 14" -outline "#5e6c6e"

$nb addPage $pg1 "Canvas & Graphics"

# --- Page 2: Accessibility & Standards ---
set pg2 [gcl::box -orientation vertical -spacing 20 -margin 40]
set lbl2 [gcl::label -text "Accessibility & Inclusivity" -style "font-size: 24px; font-weight: 800;"]
$pg2 add $lbl2

set desc2 [gcl::label -text "Gtk4Tcl provides first-class support for ARIA metadata.\nEvery widget can be labeled and described for assistive technologies." -justification center]
$pg2 add $desc2

set btn_acc [gcl::button -text "Interactive Button"]
$btn_acc configure -accessibleLabel "Demonstration Button" -accessibleDescription "This button demonstrates ARIA metadata application."
$pg2 add $btn_acc

$nb addPage $pg2 "Accessibility"

# --- Page 3: Release Credits ---
set pg3 [gcl::box -orientation vertical -spacing 20 -margin 60 -align center]
set logo [gcl::label -text "Gtk4Tcl" -style "font-size: 56px; font-weight: 900; color: #3584e4;"]
$pg3 add $logo
set sub [gcl::label -text "The Modern Tcl Bridge" -style "font-size: 18px; color: #777;"]
$pg3 add $sub

set btn_exit [gcl::button -text "Close Showcase" -styleClass "destructive-action"]
$btn_exit signal_connect clicked {} { exit }
$pg3 add $btn_exit

$nb addPage $pg3 "About"

# --- Printing Logic ---
$btn_print signal_connect clicked {} {
    global win canv
    set op [gcl::print_operation -nPages 1 -jobName "Gtk4Tcl Showcase Export"]
    $canv print $op
    $op run print_dialog $win
}

$win show
gcl::mainLoop
