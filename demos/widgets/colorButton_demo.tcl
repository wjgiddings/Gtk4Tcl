#!/usr/bin/env tclsh
# Gtk4Tcl Demo: colorDialogButton (Modern & Colorful)
# Demonstrates the modern replacement for the deprecated colorButton.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic ---
set css {
    window { background: linear-gradient(135deg, #1a1a1a, #4a00e0); }
    .card { background: rgba(255, 255, 255, 0.08); border-radius: 24px; padding: 35px; border: 1px solid rgba(255,255,255,0.15); }
    .header { font-size: 13px; font-weight: 900; color: #a5b4fc; margin-bottom: 20px; letter-spacing: 2px; }
    .title { font-size: 32px; font-weight: 900; color: white; margin-bottom: 30px; }
    
    /* Modern ColorDialogButton Styling */
    .modern-cb button {
        background: linear-gradient(135deg, #00f2fe, #4facfe);
        border-radius: 12px;
        padding: 14px 32px;
        color: #000000;
        font-weight: 900;
        border: none;
        box-shadow: 0 10px 20px rgba(79, 172, 254, 0.3);
    }
    .modern-cb button:hover {
        background: linear-gradient(135deg, #4facfe, #00f2fe);
        box-shadow: 0 15px 30px rgba(79, 172, 254, 0.5);
    }
}

set win [gcl::window -title "Modern Color Selection" -defaultSize {600 450}]
gcl::css set $win -data $css

set root [gcl::box -orientation vertical -spacing 0]
$win add $root

set content_area [gcl::box -orientation vertical -spacing 10 -margin 40]
$root add $content_area -expand 1 -fill 1

$content_area add [gcl::label -text "Modern Interface" -classes "header"]
$content_area add [gcl::label -text "GtkColorDialogButton" -classes "title" -halign start]
$content_area add [gcl::label -text "Since GTK 4.10, GtkColorButton is deprecated. The new GtkColorDialogButton offers a cleaner API and a more robust dialog interaction model." -wrap 1 -style "label { color: rgba(255,255,255,0.7); line-height: 1.5; margin-bottom: 30px; }"]

set row [gcl::box -orientation horizontal -spacing 30]
$content_area add $row

# 1. Default Modern Button
set col1 [gcl::box -orientation vertical -spacing 12 -classes "card" -hexpand 1]
$col1 add [gcl::label -text "STANDARD" -classes "header" -halign start]
set dlg1 [gcl::colorDialog -title "Standard Selection"]
set cb1 [gcl::colorDialogButton -dialog $dlg1]
$col1 add $cb1
$row add $col1

# 2. CSS Styled Modern Button
set col2 [gcl::box -orientation vertical -spacing 12 -classes "card" -hexpand 1]
$col2 add [gcl::label -text "CUSTOM STYLE" -classes "header" -halign start]
set dlg2 [gcl::colorDialog -title "Premium Selection"]
set cb2 [gcl::colorDialogButton -dialog $dlg2 -classes "modern-cb"]
$col2 add $cb2
$row add $col2

$win show
gcl::mainLoop
