#!/usr/bin/tclsh
# Gtk4Tcl GridView Demo
# Demonstrates high-performance virtualized grid layout.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# Premium Dark Theme CSS
set css {
    window { background-color: #0f172a; }
    .header { padding: 30px; background: linear-gradient(to right, #0ea5e9, #2563eb); border-radius: 0 0 20px 20px; }
    .header label { color: white; font-family: 'Outfit', sans-serif; }
    .grid-item { padding: 10px; transition: all 0.2s; border-radius: 12px; }
    .grid-item:hover { background: rgba(255,255,255,0.05); }
    .icon-box { min-width: 100px; min-height: 100px; border-radius: 10px; background: #1e293b; border: 1px solid #334155; }
    .item-label { color: #94a3b8; font-size: 0.9em; font-weight: 500; margin-top: 8px; }
    gridview { background: transparent; padding: 20px; }
}

set win [gcl::window -title "Gtk4Tcl | GridView Explorer" -width 800 -height 650 -style $css]
$win signal_connect destroy {} { exit }

set main_box [gcl::box -orientation vertical]
$win add $main_box

# Header
set header [gcl::box -orientation vertical -spacing 5 -styleClass "header"]
$header add [gcl::label -text "<span size='xx-large' weight='bold'>System Icons</span>" -useMarkup 1]
$header add [gcl::label -text "Virtualized GridView rendering 60+ items with O(1) memory." -style "opacity: 0.8;"]
$main_box add $header

# Data Store
set store [gcl::listStore]
set icons {
    "folder" "camera" "video" "music" "document" "image" "mail" "calendar"
    "settings" "search" "user" "star" "heart" "home" "trash" "edit"
    "print" "lock" "unlock" "link" "globe" "cloud" "bell" "check"
    "cross" "plus" "minus" "play" "pause" "stop" "fast-forward" "rewind"
    "volume-up" "volume-down" "volume-mute" "battery-full" "battery-low" "wifi" "bluetooth" "cpu"
    "harddisk" "mouse" "keyboard" "monitor" "printer" "scanner" "phone" "tablet"
    "laptop" "desktop" "gamepad" "microphone" "headphones" "calculator" "terminal" "code"
    "database" "briefcase" "cart" "gift" "map" "compass" "trophy" "medal"
}

foreach icon $icons {
    $store append [list [string totitle $icon] "${icon}-symbolic"]
}

# GridView
set gview [gcl::gridView -minColumns 3 -maxColumns 8 -model [gcl::selectionModel $store single]]

$gview setFactory -setup {
    set box [gcl::box -orientation vertical -spacing 4 -halign center -styleClass "grid-item"]
    
    set icon_box [gcl::box -styleClass "icon-box" -halign center -valign center]
    set img [gcl::image -pixelSize 48 -style "opacity: 0.8;"]
    $icon_box add $img -expand 1 -fill 1
    
    set lbl [gcl::label -styleClass "item-label" -halign center]
    
    $box add $icon_box
    $box add $lbl
    
    gcl::assets set $box [list img $img lbl $lbl box $icon_box]
    return $box
} -bind {
    set refs [gcl::assets %W]
    set img [lindex $refs 1]
    set lbl [lindex $refs 3]
    
    set name [lindex $::gcl::v 0]
    set icon [lindex $::gcl::v 1]
    
    $lbl configure -text $name
    $img configure -iconName $icon
}

set scroll [gcl::scrolledWindow -vexpand 1]
$scroll add $gview
$main_box add $scroll -expand 1 -fill 1

# Footer / Status
set footer [gcl::box -orientation horizontal -style "padding: 10px; background: #0f172a; border-top: 1px solid #1e293b;"]
set status_lbl [gcl::label -text "Select an item to see details..." -style "color: #64748b; font-size: 0.85em;"]
$footer add $status_lbl
$main_box add $footer

$gview signal_connect "activate" {uint} [subst {
    set idx %1
    set data \[gcl::_cv_get_data \[gtk_ffi::call g_list_model_get_item pointer pointer [$store pointer] int \$idx\]\]
    $status_lbl configure -text "Activated: \[lindex \$data 0\] (Index \$idx)" -style "color: #38bdf8;"
}]

$win show
gcl::mainLoop
