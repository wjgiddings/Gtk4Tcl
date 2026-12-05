#!/usr/bin/tclsh
# Gtk4Tcl Demo: checkButton with -drawIndicator 0 (Button-styled Mode Selector Tabs)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Buffer Selector (-drawIndicator 0 Demo)" -setSize 0.4]
set box [gcl::box -orientation vertical -spacing 20 -margin 20]
$win add $box

set title [gcl::label -text "Grouped CheckButtons without Indicators" -style {
    label { font-size: 16px; font-weight: bold; margin-bottom: 10px; }
}]
$box add $title

# Horizontal box for BUF A / BUF B toggle buttons (as shown in image)
set buf_box [gcl::box -orientation horizontal -spacing 10 -halign center]
$box add $buf_box

set bufA [gcl::checkButton -text "BUF A" -active 1  -drawIndicator 0]
set bufB [gcl::checkButton -text "BUF B" -group $bufA -drawIndicator 0]

$buf_box add $bufA
$buf_box add $bufB

# Studio Mode Selector Tabs
set studio_box [gcl::box -orientation horizontal -spacing 5 -halign center]
$box add $studio_box

set b1 [gcl::checkButton -text "Paint"      -active 1  -drawIndicator 0]
set b2 [gcl::checkButton -text "Frame3D"    -group $b1 -drawIndicator 0]
set b3 [gcl::checkButton -text "FontEditor" -group $b1 -drawIndicator 0]
set b4 [gcl::checkButton -text "Animator"   -group $b1 -drawIndicator 0]
set b5 [gcl::checkButton -text "Image3D"    -group $b1 -drawIndicator 0]
set b6 [gcl::checkButton -text "Titler"     -group $b1 -drawIndicator 0]

foreach btn [list $b1 $b2 $b3 $b4 $b5 $b6] {
    $studio_box add $btn
}

# Status label showing active selection
set status [gcl::label -text "Selected Buffer: BUF A | Selected Mode: Paint"]
$box add $status

proc update_status {bA bB b1 b2 b3 b4 b5 b6 st} {
    set active_buf [expr {[$bA cget -active] ? "BUF A" : "BUF B"}]
    set active_mode "Paint"
    foreach btn [list $b1 $b2 $b3 $b4 $b5 $b6] {
        if {[$btn cget -active]} { set active_mode [$btn cget -text] }
    }
    $st configure -text "Selected Buffer: $active_buf | Selected Mode: $active_mode"
}

foreach btn [list $bufA $bufB $b1 $b2 $b3 $b4 $b5 $b6] {
    $btn configure -onToggled [list update_status $bufA $bufB $b1 $b2 $b3 $b4 $b5 $b6 $status]
}

$win show
gcl::mainLoop
