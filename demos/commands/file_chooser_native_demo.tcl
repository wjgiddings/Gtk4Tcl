#!/usr/bin/tclsh
# Gtk4Tcl Demo: Native File Chooser (Legacy/Native)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Native Chooser Demo" -width 400 -height 200]
set box [gcl::box -orientation vertical -spacing 20 -style "box { padding: 40px; }"]
$win add $box

set lbl [gcl::label -text "Select a file using the native dialog"]
$box add $lbl

$box add [gcl::button -text "Open Native Dialog" -onClicked {
    set fc [gcl::fileChooser -title "Open File (Native)" -action open]
    $fc show
    set res [$fc get]
    if {$res ne ""} {
        $lbl configure -text "Native selection: [file tail $res]"
    }
    $fc destroy
}]

$win show
gcl::mainLoop
