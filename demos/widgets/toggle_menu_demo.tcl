#!/usr/bin/tclsh
# Gtk4Tcl Demo: Toggle & Menu Buttons (Reworked)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

set win [gcl::window -title "Modern Control Buttons" -width 450 -height 400]
set box [gcl::box -orientation vertical -spacing 30 -margin 40]
$win add $box

# 1. Toggle Button (Switch Style)
$box add [gcl::label -text "<b>Toggle Controls</b>" -useMarkup 1 -halign start]
set tbox [gcl::box -orientation horizontal -spacing 15]
set tgl [gcl::toggleButton -iconName "media-playback-start-symbolic" -cssClasses "circular"]
set tlbl [gcl::label -text "Service is Stopped"]
$tgl configure -onToggled {
    set active [%W cget -active]
    if {$active} {
        %W configure -iconName "media-playback-stop-symbolic" -cssClasses "destructive-action circular"
        $tlbl configure -text "Service is Running"
    } else {
        %W configure -iconName "media-playback-start-symbolic" -cssClasses "suggested-action circular"
        $tlbl configure -text "Service is Stopped"
    }
}
$tbox add $tgl
$tbox add $tlbl
$box add $tbox

# 2. Menu Button (with GMenu)
$box add [gcl::label -text "<b>Application Menu</b>" -useMarkup 1 -halign start -marginTop 10]
set mbtn [gcl::menuButton -label "Actions" -iconName "open-menu-symbolic"]

# Build a proper GMenu
set m [gcl::menu]
$m add [gcl::menuItem -label "New Document" -action "app.new"]
$m add [gcl::menuItem -label "Open File..." -action "app.open"]
$m add [gcl::separator]
$m add [gcl::menuItem -label "Quit" -action "app.quit"]

# Assign the menu model
# In GCL, we might need a specific command to set the menu model if not in constructor
# But GtkMenuButton has 'menu-model' property
$mbtn configure -model $m
$box add $mbtn

# 3. Custom Popover (Complex Content)
$box add [gcl::label -text "<b>Custom Popover</b>" -useMarkup 1 -halign start -marginTop 10]
set pbtn [gcl::menuButton -label "Quick Settings" -iconName "emblem-system-symbolic"]
set pop [gcl::popover]
set pbox [gcl::box -orientation vertical -spacing 10 -margin 15]
$pbox add [gcl::label -text "Brightness"]
$pbox add [gcl::scale -from 0 -to 100 -value 80]
$pbox add [gcl::checkButton -text "Airplane Mode"]
$pop configure -child $pbox
$pbtn configure -popover $pop
$box add $pbtn

$win show
gcl::mainLoop
