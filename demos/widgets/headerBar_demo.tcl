#!/usr/bin/tclsh
# Gtk4Tcl Demo: headerBar (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "HeaderBar Styling Comparison" -width 600 -height 400]
set main_box [gcl::box -orientation vertical -spacing 0]
$win add $main_box

# ── 1. Standard HeaderBar ──────────────────────────────────────────────────
# This replaces the default titlebar for this window (hypothetically, 
# in this demo we just place it in a box to show it)
set hdb1 [gcl::headerBar -showTitleButtons 1]
set title_lbl1 [gcl::label -text "<b>Standard Header</b>" -useMarkup 1]
$hdb1 configure -child $title_lbl1
$hdb1 add [gcl::button -iconName "document-new"] -side start
$hdb1 add [gcl::button -iconName "document-open"] -side start
$hdb1 add [gcl::button -iconName "view-refresh"] -side end

$main_box add [gcl::label -text "Standard HeaderBar:" -style "label { padding: 5px; }"]
$main_box add $hdb1

# ── Spacer Content ──────────────────────────────────────────────────────────
set content [gcl::box -orientation vertical -spacing 20 \
    -style "box { padding: 40px; background-color: #f8f9fa; }"]
$content add [gcl::label -text "The HeaderBar is a modern alternative to the TitleBar and ToolBar combination." -wrap 1]
$main_box add $content -expand 1 -fill 1

# ── 2. CSS Styled HeaderBar ────────────────────────────────────────────────
set hdb2 [gcl::headerBar -showTitleButtons 1 \
    -style "
    headerbar {
        background: linear-gradient(to right, #4b6cb7, #182848);
        color: white;
        border-bottom: 2px solid #1c315e;
        padding: 6px;
    }
    headerbar button {
        background: rgba(255,255,255,0.1);
        color: white;
        border: none;
        border-radius: 4px;
    }
    headerbar button:hover {
        background: rgba(255,255,255,0.2);
    }
    "]

set title_box [gcl::box -orientation vertical]
$title_box add [gcl::label -text "<span color='white' weight='bold'>Premium Editor</span>" -useMarkup 1]
$title_box add [gcl::label -text "<span color='#cbd5e0' size='small'>v2.0 - Project Alpha</span>" -useMarkup 1]
$hdb2 configure -child $title_box

$hdb2 add [gcl::button -iconName "format-text-bold"] -side start
$hdb2 add [gcl::button -iconName "format-text-italic"] -side start
$hdb2 add [gcl::button -text "Publish" -style "button { background: #38a169; color: white; font-weight: bold; }"] -side end

$main_box add [gcl::label -text "CSS Styled HeaderBar:" -style "label { padding: 5px; }"]
$main_box add $hdb2

$win show
gcl::mainLoop
