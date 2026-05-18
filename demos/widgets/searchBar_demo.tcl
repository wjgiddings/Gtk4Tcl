#!/usr/bin/env tclsh
# Gtk4Tcl Demo: searchBar (Premium Colourful)
# Demonstrates vibrant styling and modern layout for search interfaces

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic ---
set css {
    window { background: linear-gradient(135deg, #0f172a, #334155); }
    .main-panel { background: rgba(255, 255, 255, 0.05); border-radius: 24px; padding: 40px; }
    .header { font-size: 24px; font-weight: 800; color: #ffffff; margin-bottom: 25px; text-shadow: 0 4px 10px rgba(0,0,0,0.3); }
    
    /* Vibrant SearchBar Styling */
    .premium-search > revealer > box {
        background: rgba(255, 255, 255, 0.1);
        border: 2px solid #38bdf8;
        border-radius: 50px;
        padding: 6px 20px;
        box-shadow: 0 0 20px rgba(56, 189, 248, 0.3);
    }
    
    .premium-search entry {
        background: transparent;
        border: none;
        box-shadow: none;
        color: white;
        font-size: 18px;
        font-weight: 500;
    }
    .premium-search entry:focus { caret-color: #38bdf8; }
    
    button.toggle-btn {
        background: #38bdf8;
        color: #0f172a;
        border-radius: 50px;
        font-weight: bold;
        padding: 10px 24px;
        border: none;
    }
    button.toggle-btn:hover { background: #7dd3fc; }
}

set win [gcl::window -title "Premium Search" -defaultSize {550 400}]
gcl::css set $win -data $css

set root [gcl::box -orientation vertical -spacing 0]
$win add $root

set content [gcl::box -orientation vertical -spacing 20 -margin 40 -classes "main-panel"]
$root add $content -expand 1 -fill 1

$content add [gcl::label -text "Unified Search Interface" -classes "header" -halign start]
$content add [gcl::label -text "GtkSearchBar provides a revealable surface for input. It is commonly used in application headers or content explorers." -wrap 1 -style "label { color: rgba(255,255,255,0.6); line-height: 1.5; }"]

# --- Premium Search Bar ---
set sbar [gcl::searchBar -searchModeEnabled 1 -classes "premium-search"]
set entry [gcl::entry -placeholder "Search your digital universe..."]
$sbar configure -child $entry
$content add $sbar

# --- Controls ---
set controls [gcl::box -orientation horizontal -spacing 15 -marginTop 20 -halign center]
$content add $controls

$controls add [gcl::button -text "Toggle Search Bar" -classes "toggle-btn" -onClicked {
    set mode [$sbar cget -searchModeEnabled]
    set new_mode [expr {!$mode}]
    $sbar configure -searchModeEnabled $new_mode
    if {$new_mode} {
        $results show
    } else {
        $results hide
    }
}]

# Mock Results Area
set results [gcl::box -orientation vertical -spacing 10 -marginTop 10]
$results add [gcl::label -text "RECENT SEARCHES" -style "label { font-size: 10px; font-weight: 800; color: #38bdf8; opacity: 0.8; }"]
foreach {icon text} { "folder-symbolic" "System Archives" "text-x-generic-symbolic" "Security Protocol 4.10" "image-x-generic-symbolic" "Architecture Mockup" } {
    set row [gcl::box -orientation horizontal -spacing 12 -style "box { background: rgba(255,255,255,0.03); padding: 10px; border-radius: 12px; }"]
    $row add [gcl::image -iconName $icon -style "image { opacity: 0.5; }"]
    $row add [gcl::label -text $text -style "label { color: rgba(255,255,255,0.8); }"]
    $results add $row
}
$content add $results

$win show
gcl::mainLoop
