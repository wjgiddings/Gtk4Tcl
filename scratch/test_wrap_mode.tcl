#!/usr/bin/tclsh

package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Wrap Mode Test" -width 400 -height 300]
set vbox [gcl::box -orientation vertical]
$win add $vbox

set text [gcl::text -wrapMode word -text "This is a long line of text that should wrap if word wrapping is enabled. If it is set to none, it will just keep going horizontally."]
$vbox add $text -expand 1 -fill 1

set hbox [gcl::box -orientation horizontal -spacing 10]
$vbox add $hbox

foreach mode {none char word wordChar} {
    $hbox add [gcl::button -text $mode -onClicked "$text configure -wrapMode $mode"]
}

$win show
gcl::mainLoop
