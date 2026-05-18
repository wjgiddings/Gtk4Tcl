#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Spellchecker Demo" -width 600 -height 400]
set box [gcl::box -orientation vertical -spacing 10 -margin 10]
$win add $box

set lbl [gcl::label -text "Type some misspelled words below (e.g. 'teh', 'tcll', 'gtk44'):"]
$box add $lbl

set sw [gcl::scrolledWindow -vexpand 1]
$box add $sw -fill 1 -expand 1

set txt [gcl::sourceView -wrapMode word -leftMargin 10 -rightMargin 10]
$sw add $txt 

# Enable spellchecking
$txt spell init en_GB
puts "Active language: [$txt spell lang]"
$txt spell check 1

set btn [gcl::button -text "Toggle Underline Style"]
$box add $btn

set styles {wavy single double none}
set current_style 0

$btn signal_connect clicked {} {
    global styles current_style txt
    set current_style [expr {($current_style + 1) % [llength $styles]}]
    set s [lindex $styles $current_style]
    $txt spell underline $s
    puts "Changed underline style to: $s"
}

$txt insert end "This is a simple demo of the Gtk4Tcl spellchecker extension.\n"
$txt insert end "It uses libspelling-1 for checking spellings.\n"
$txt insert end "Misspelled words like 'teh', 'receve', 'tcll' should be underlined in red.\n"
$txt insert end "Right-click on them to see suggestions!\n"

$win show
gcl::mainLoop
