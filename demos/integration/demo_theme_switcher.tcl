lappend auto_path [pwd]
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl
gcl::init

# 1. Setup Theme Tokens & Initial Style
gcl::theme::add_style ".custom-card" {
    background-color: @bg_secondary;
    border: 2px solid @accent;
    border-radius: 12px;
    padding: 20px;
    margin: 10px;
}

gcl::theme::add_style ".theme-title" {
    font-size: 24px;
    font-weight: 800;
    color: @accent;
    margin-bottom: 10px;
}

# Initial Theme
gcl::theme::use_dark_palette
gcl::theme::apply

# 2. Build UI
set win [gcl::window -title "Gtk4Tcl Theme Switcher" -width 600 -height 500]
set box [gcl::box -orientation vertical -spacing 15 -margin 20]
$win add $box

$box add [gcl::label -text "Dynamic Theming Engine" -styleClass "theme-title"]

set switcher_box [gcl::box -orientation horizontal -spacing 10 -halign center]
$box add $switcher_box

set btn_dark [gcl::button -label "Premium Dark"]
$btn_dark signal_connect clicked {} {
    gcl::theme::use_dark_palette
    gcl::theme::apply
    puts "Switched to Dark Theme"
}
$switcher_box add $btn_dark

set btn_light [gcl::button -label "Clean Light"]
$btn_light signal_connect clicked {} {
    gcl::theme::use_light_palette
    gcl::theme::apply
    puts "Switched to Light Theme"
}
$switcher_box add $btn_light

# Sample Widgets
set card [gcl::box -styleClass "custom-card" -orientation vertical -spacing 10]
$box add $card

$card add [gcl::label -text "I react to theme changes instantly!" -xalign 0]
$card add [gcl::entry -text "Sample Input Field"]
$card add [gcl::button -label "Accent Action Button" -halign start]

set status_box [gcl::box -orientation horizontal -spacing 5]
$box add $status_box
$status_box add [gcl::spinner -active 1]
$status_box add [gcl::label -text "Processing with @accent theme color..."]

$win show
gcl::mainLoop
