#!/usr/bin/env tclsh
# Gtk4Tcl Demo: infoBar (Contextual Messages)
# Premium Refactor: Modern layout with animated revealers

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic ---
set css {
    window { background: linear-gradient(to bottom, #1e3c72, #2a5298); }
    .main-panel { background: rgba(255, 255, 255, 0.95); border-radius: 20px; margin: 30px; box-shadow: 0 10px 30px rgba(0,0,0,0.3); }
    .title-label { font-size: 26px; font-weight: 900; color: #1e3c72; margin-bottom: 12px; }
    .body-text { color: #4b5563; line-height: 1.6; margin-bottom: 25px; }
    
    /* InfoBar Enhancements */
    infobar { border-radius: 0; border: none; }
    infobar.info { background: #10b981; border-bottom: 2px solid #059669; }
    infobar.info label { color: white; font-weight: bold; }
    infobar.info image { -gtk-icon-palette: error white, warning white, success white; }
    
    infobar.warning { background: #f59e0b; border-bottom: 2px solid #d97706; }
    infobar.warning label { color: white; font-weight: bold; }
    
    button.action-btn { border-radius: 50px; padding: 12px 28px; font-weight: 800; border: none; }
    button.info-btn { background: #3b82f6; color: white; box-shadow: 0 4px 14px rgba(59, 130, 246, 0.4); }
    button.warn-btn { background: #f43f5e; color: white; box-shadow: 0 4px 14px rgba(244, 63, 94, 0.4); }
}

set win [gcl::window -title "Modern Alerts" -defaultSize {600 500}]
gcl::css set $win -data $css

set outer [gcl::box -orientation vertical -spacing 0]
$win add $outer

# --- 1. Info Bar with Revealer ---
set rev_info [gcl::revealer -transitionType "slide-down"]
set ib_info [gcl::infoBar -messageType 0 -showCloseButton 1]
$ib_info add_css_class "info"
set info_box [gcl::box -orientation horizontal -spacing 12 -margin 10]
$info_box add [gcl::image -iconName "dialog-information-symbolic"]
$info_box add [gcl::label -text "A new security patch is available for your system."]
$ib_info configure -child $info_box
$rev_info configure -child $ib_info
$outer add $rev_info

# --- 2. Warning Bar with Revealer ---
set rev_warn [gcl::revealer -transitionType "slide-down"]
set ib_warn [gcl::infoBar -messageType 1 -showCloseButton 1]
$ib_warn add_css_class "warning"
set warn_box [gcl::box -orientation horizontal -spacing 12 -margin 10]
$warn_box add [gcl::image -iconName "dialog-warning-symbolic"]
$warn_box add [gcl::label -text "<b>Security Warning:</b> Unrecognized login attempt detected." -useMarkup 1]
$ib_warn configure -child $warn_box
$rev_warn configure -child $ib_warn
$outer add $rev_warn

# --- 3. Main Content Area ---
set content [gcl::box -orientation vertical -spacing 15 -classes "main-panel" -margin 30]
$outer add $content -expand 1 -fill 1

$content add [gcl::label -text "Contextual Messaging" -classes "title-label" -halign start]
$content add [gcl::label -text "InfoBars provide a non-intrusive way to display important status updates or warnings to the user without interrupting their workflow." -classes "body-text" -wrap 1 -halign start]

set btn_grid [gcl::box -orientation horizontal -spacing 15 -halign center]
$btn_grid add [gcl::button -text "Check Updates" -classes "action-btn info-btn" -onClicked "$rev_info configure -revealChild 1"]
$btn_grid add [gcl::button -text "View Alerts" -classes "action-btn warn-btn" -onClicked "$rev_warn configure -revealChild 1"]
$content add $btn_grid

# Setup close signals (GtkInfoBar emits 'response' or we can connect to close button)
# In Gtk4Tcl, the close button on InfoBar emits a response signal.
$ib_info signal_connect "response" {int} [subst { $rev_info configure -revealChild 0 }]
$ib_warn signal_connect "response" {int} [subst { $rev_warn configure -revealChild 0 }]

$win show
gcl::mainLoop
