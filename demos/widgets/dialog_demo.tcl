#!/usr/bin/tclsh
# Gtk4Tcl Demo: dialog (Simple Helper with Custom Child)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Dialog Helper Demo" -width 400 -height 300]
set main_box [gcl::box -orientation vertical -spacing 20 \
    -style "box { padding: 40px; }"]
$win add $main_box

$main_box add [gcl::label -text "<b>Dialog Helper Demonstration</b>" -useMarkup 1]

# 1. Simple text dialog
set btn1 [gcl::button -text "Show Text Dialog" -onClicked {
    gcl::dialog -title "Message" -text "This is a simple message dialog."
}]
$main_box add $btn1

# 2. Dialog with custom child
set btn2 [gcl::button -text "Show Custom Child Dialog" -onClicked {
    set box [gcl::box -orientation horizontal -spacing 15]
    $box add [gcl::image -iconName "dialog-information" -pixelSize 48]
    
    set inner [gcl::box -orientation vertical -spacing 5]
    $inner add [gcl::label -text "<b>Custom Layout</b>" -useMarkup 1 -xalign 0]
    $inner add [gcl::label -text "This dialog uses the new -child option to embed a complex layout including an image." -wrap 1 -xalign 0]
    $box add $inner
    
    gcl::dialog -title "Custom Child" -child $box
}]
$main_box add $btn2

$win show
gcl::mainLoop
