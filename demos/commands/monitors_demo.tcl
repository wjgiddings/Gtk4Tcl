#!/usr/bin/tclsh
# Gtk4Tcl Demo: Monitor detection
# Demonstrates querying display monitor information

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Display Monitors" -width 450 -height 300]
set box [gcl::box -orientation vertical -spacing 15 -style "box { padding: 20px; }"]
$win add $box

$box add [gcl::label -text "<b>Detected Monitors</b>" -useMarkup 1 -style "label { font-size: 16px; }"]

set monitors_info [gcl::monitors -info]

if {[llength $monitors_info] == 0} {
    $box add [gcl::label -text "No monitors detected or unsupported backend."]
} else {
    foreach mon $monitors_info {
        set id [dict get $mon id]
        set manuf [dict get $mon manufacturer]
        set model [dict get $mon model]
        set geom [dict get $mon geometry]
        set refresh [expr {[dict get $mon refresh] / 1000.0}]
        set scale [dict get $mon scale]
        
        if {$manuf eq ""} { set manuf "Unknown" }
        if {$model eq ""} { set model "Unknown" }
        
        set x [lindex $geom 0]; set y [lindex $geom 1]
        set w [lindex $geom 2]; set h [lindex $geom 3]
        
        set frame [gcl::frame]
        set vbox [gcl::box -orientation vertical -spacing 5 -style "box { padding: 10px; }"]
        $frame configure -child $vbox
        
        $vbox add [gcl::label -text "<b>Monitor $id: $manuf $model</b>" -useMarkup 1 -xalign 0]
        $vbox add [gcl::label -text "Geometry: ${w}x${h} at (${x}, ${y})" -xalign 0]
        $vbox add [gcl::label -text "Refresh Rate: [format %.2f $refresh] Hz" -xalign 0]
        $vbox add [gcl::label -text "Scale Factor: ${scale}x" -xalign 0]
        
        set btn [gcl::button -text "Identify Monitor $id" -styleClass "suggested-action" -style "button { margin-top: 10px; }"]
        $btn configure -onClicked [list show_notif $id]
        $vbox add $btn
        
        $box add $frame
    }
}

proc show_notif {id} {
    set nwin [gcl::window -title "Notification" -decorated 0]
    set box [gcl::box -orientation vertical -halign center -valign center]
    $nwin configure -child $box
    set lbl [gcl::label -text "<span size='72000' weight='bold' color='white'>Hello from Monitor $id</span>" -useMarkup 1]
    $box add $lbl
    $nwin moveToMonitor $id
    $nwin show
    after 2000 [list catch [list $nwin destroy]]
}

set close_btn [gcl::button -text "Close" -style "button { margin-top: 10px; }"]
$close_btn configure -onClicked { $win destroy }
$box add $close_btn

$win show
gcl::mainLoop
