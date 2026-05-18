#!/usr/bin/tclsh
# Gtk4Tcl Demo: window -headerBar option
# Demonstrates setting a custom HeaderBar as the window titlebar

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# 1. Create a HeaderBar
set hb [gcl::headerBar -showTitleButtons 1 \
    -style "
    headerbar {
        background: linear-gradient(to right, #6a11cb, #2575fc);
        color: white;
        min-height: 48px;
    }
    headerbar label {
        color: white;
        font-weight: bold;
        font-size: 14pt;
    }
    "]

# Add some buttons to the HeaderBar
set btn_new [gcl::button -iconName "document-new" -tooltip "New Document"]
set btn_open [gcl::button -iconName "document-open" -tooltip "Open Document"]
set btn_save [gcl::button -iconName "document-save" -tooltip "Save Document"]

$hb add $btn_new -side start
$hb add $btn_open -side start
$hb add $btn_save -side end

# Set a custom title widget
set title_lbl [gcl::label -text "Gcl Modern App" -useMarkup 1]
$hb configure -child $title_lbl

# 2. Create the Window and use the new -headerBar option
set win [gcl::window -title "HeaderBar Demo" -width 500 -height 300 -headerBar $hb]

# Add some content to the window
set box [gcl::box -orientation vertical -spacing 20 -style "box { padding: 40px; }"]
$box add [gcl::label -text "This window uses a custom <b>GtkHeaderBar</b> as its titlebar." -useMarkup 1]
$box add [gcl::label -text "The <i>-headerBar</i> option handles the <i>gtk_window_set_titlebar</i> call automatically." -useMarkup 1]

$win add $box
$win show

gcl::mainLoop
