#!/usr/bin/tclsh
# Gtk4Tcl Demo: Picture Widget

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "GtkPicture Demo" -width 600 -height 500]
set box [gcl::box -orientation vertical -spacing 10 -style "box { padding: 20px; }"]
$win add $box

$box add [gcl::label -text "GtkPicture Widget" -style "label { font-size: 24px; font-weight: bold; }"]

# Create a picture widget
set pic [gcl::picture -keepAspectRatio 1 -canShrink 1 -style "picture { background: #f0f0f0; border-radius: 10px; }"]
$box add $pic -expand 1 -fill 1

# Controls
set btn_box [gcl::box -orientation horizontal -spacing 10]
$btn_box add [gcl::button -text "Load Image..." -onClicked {
    set res [gcl::fileDialog -parent $win -title "Select Image"]
    if {$res ne ""} {
        $pic configure -file $res
    }
}]

set aspect 1
$btn_box add [gcl::checkButton -label "Keep Aspect Ratio" -active 1 -onToggled {
    set aspect [expr {!$aspect}]
    $pic configure -keepAspectRatio $aspect
}]

$box add $btn_box -expand 0 -fill 0 -align center

$win show
gcl::mainLoop
