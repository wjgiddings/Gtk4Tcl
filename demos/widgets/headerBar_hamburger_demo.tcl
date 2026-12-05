#!/usr/bin/tclsh
# Gtk4Tcl Demo: HeaderBar with Hamburger (popdown) Menu
#
# Demonstrates:
#   - gcl::window with a custom gcl::headerBar as the titlebar
#   - A hamburger menu button (open-menu-symbolic) in the END position
#   - A gcl::popover with a vertical list of styled menu actions
#   - The popover attached via gcl::menuButton -popover

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# ── CSS ──────────────────────────────────────────────────────────────────────
set css {
    /* Window background */
    window {
        background: linear-gradient(160deg, #0f0c29, #302b63, #24243e);
    }

    /* Custom HeaderBar */
    headerbar {
        background: linear-gradient(to right, #1a1a2e, #16213e);
        border-bottom: 1px solid rgba(255,255,255,0.08);
        min-height: 52px;
    }
    headerbar .title {
        color: #e2e8f0;
        font-weight: 700;
        font-size: 14pt;
        letter-spacing: 0.5px;
    }
    /* Subtitle label inside the header */
    headerbar .subtitle {
        color: rgba(226,232,240,0.55);
        font-size: 9pt;
    }

    /* Hamburger menu button */
    headerbar menubutton > button {
        background: transparent;
        border: none;
        color: #e2e8f0;
        padding: 6px 8px;
        border-radius: 8px;
        transition: background 200ms ease;
    }
    headerbar menubutton > button:hover {
        background: rgba(255,255,255,0.12);
    }

    /* Popover panel */
    popover > contents {
        background: #1e2340;
        border-radius: 12px;
        border: 1px solid rgba(255,255,255,0.1);
        padding: 6px;
        box-shadow: 0 8px 32px rgba(0,0,0,0.5);
    }

    /* Menu action rows inside the popover */
    .menu-item {
        border-radius: 8px;
        padding: 10px 16px;
        min-width: 200px;
        transition: background 150ms ease;
    }
    .menu-item:hover {
        background: rgba(255,255,255,0.08);
    }
    .menu-item label {
        color: #e2e8f0;
        font-size: 10pt;
    }
    .menu-item image {
        color: rgba(226,232,240,0.65);
    }

    /* Separator inside popover */
    .menu-sep {
        background: rgba(255,255,255,0.08);
        min-height: 1px;
        margin: 4px 12px;
    }

    /* Destructive item (Quit) */
    .menu-item.destructive label {
        color: #fc8181;
    }
    .menu-item.destructive image {
        color: #fc8181;
    }

    /* Content area */
    .content-area {
        padding: 40px;
    }
    .headline {
        font-size: 22pt;
        font-weight: 900;
        color: #e2e8f0;
    }
    .subline {
        font-size: 11pt;
        color: rgba(226,232,240,0.6);
        line-height: 1.7;
    }
    .badge {
        background: rgba(139,92,246,0.25);
        border-radius: 20px;
        padding: 6px 18px;
        border: 1px solid rgba(139,92,246,0.5);
    }
    .badge label {
        color: #a78bfa;
        font-size: 9pt;
        font-weight: 700;
        letter-spacing: 1.5px;
    }
}

# ── Helper: build a popover menu row ─────────────────────────────────────────
# Returns a button acting as a clickable menu item row.
proc menu_row {icon_name text classes {callback {}}} {
    set btn [gcl::button -classes "menu-item $classes"]
    set row [gcl::box -orientation horizontal -spacing 12]
    $row add [gcl::image -iconName $icon_name]
    $row add [gcl::label -text $text -halign start -expand 1]
    $btn configure -child $row
    if {$callback ne {}} {
        $btn configure -onClicked $callback
    }
    return $btn
}

# ── Build the HeaderBar ───────────────────────────────────────────────────────
set hb [gcl::headerBar -showTitleButtons 1]

# Title area – two-line title/subtitle stack
set title_box [gcl::box -orientation vertical -spacing 0]
$title_box add [gcl::label -text "Gtk4Tcl Studio" -classes "title" -halign center]
$title_box add [gcl::label -text "HeaderBar + Hamburger Menu" -classes "subtitle" -halign center]
$hb configure -child $title_box

# ── Build the Popover content ─────────────────────────────────────────────────
set pop [gcl::popover -autohide 1 -hasArrow 1]
set pop_box [gcl::box -orientation vertical -spacing 2]

# Section: File actions
$pop_box add [menu_row "document-new-symbolic"  "New Project"      "" {}]
$pop_box add [menu_row "document-open-symbolic" "Open File…"       "" {}]
$pop_box add [menu_row "document-save-symbolic" "Save"             "" {}]

# Separator
set sep1 [gcl::box -classes "menu-sep"]
$pop_box add $sep1

# Section: View
$pop_box add [menu_row "view-fullscreen-symbolic"  "Toggle Fullscreen" "" {}]
$pop_box add [menu_row "preferences-system-symbolic" "Preferences…"   "" {}]

# Separator
set sep2 [gcl::box -classes "menu-sep"]
$pop_box add $sep2

# Section: App
$pop_box add [menu_row "help-about-symbolic"       "About"            "" {}]
$pop_box add [menu_row "application-exit-symbolic" "Quit"             "destructive" {gcl::quit}]

$pop configure -child $pop_box

# ── Hamburger menu button in END position ────────────────────────────────────
set hamburger [gcl::menuButton \
    -iconName "open-menu-symbolic" \
    -popover  $pop]
$hb add $hamburger -side end

# ── Window ───────────────────────────────────────────────────────────────────
set win [gcl::window -title "HeaderBar Demo" -width 560 -height 380 -headerBar $hb]
gcl::css set $win -data $css

# ── Content ───────────────────────────────────────────────────────────────────
set content [gcl::box -orientation vertical -spacing 24 -classes "content-area"]

# Badge
set badge [gcl::box -orientation horizontal -classes "badge"]
$badge add [gcl::label -text "HAMBURGER MENU DEMO"]
$content add $badge -halign center

$content add [gcl::label \
    -text "Window Header Bar" \
    -classes "headline" \
    -halign start -useMarkup 1]

$content add [gcl::label \
    -text "Click the ☰ hamburger icon in the top-right corner of the\nheader bar to open the popdown menu. The menu is driven\nby a GtkPopover attached to a GtkMenuButton." \
    -classes "subline" \
    -wrap 1 -halign start]

$win add $content
$win show
gcl::mainLoop
