#!/usr/bin/tclsh
# demos/widgets/actionButton_demo.tcl
# Demonstration of enhanced gcl::actionButton Megawidget (TclOO)
# Features:
#  - Semantic CSS classes (.action-button, .action-button-main, .action-button-dropdown, .action-button-popover)
#  - Layout & styling controls (-styleClass, -buttonStyleClass, -dropdownStyleClass, -dropdownHasFrame, -spacing, -flat)
#  - Native text-only items (omitted or empty icon) alongside icon items
#  - Component introspection via [$btn component <name>]

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# ==============================================================================
# Setup Test Dashboard UI
# ==============================================================================
set win [gcl::window -title "actionButton Megawidget Demo" -width 620 -height 520]

gcl::apply_css $win {
    window { background-color: #1e1e2e; }
    label { color: #cdd6f4; font-family: 'Outfit', sans-serif; font-size: 13px; }
    .heading { font-weight: bold; font-size: 15px; color: #89b4fa; }
    .card-box {
        background-color: #252538;
        border: 1px solid #3b3b54;
        border-radius: 8px;
        padding: 12px;
    }
    
    /* HUD toolbar button custom styling */
    .hud-btn {
        background-color: #313244;
        color: #a6e3a1;
        border-radius: 4px;
        font-weight: bold;
        padding: 6px 12px;
    }
    .hud-dropdown-btn {
        background-color: #313244;
        color: #a6e3a1;
        border-radius: 4px;
        padding: 6px;
    }
}

set main_box [gcl::box -orientation vertical -spacing 16 -margin 16]
$win add $main_box

set lbl_header [gcl::label -text "gcl::actionButton Component & Styling Showcase" -cssClasses "heading"]
$main_box add $lbl_header

set lbl_status [gcl::label -text "Status: Select an action option using any button below." -useMarkup 1]
$main_box add $lbl_status

# ------------------------------------------------------------------------------
# 1. Standard Split Button (Mixed Icons & Text-Only Actions)
# ------------------------------------------------------------------------------
set box_std [gcl::box -orientation vertical -spacing 8 -cssClasses "card-box"]
$main_box add $box_std

set lbl_std [gcl::label -text "1. Standard Split Button (Mixed Icons + Text-Only Actions):" -halign start]
$box_std add $lbl_std

set mixed_map [dict create \
    "save"   [dict create label "Save File"    icon "document-save-symbolic"  tooltip "Save progress to file" action { $::lbl_status configure -text "Triggered: <span color='#a6e3a1'>Save File Action</span>" }] \
    "print"  [dict create label "Print"        icon "document-print-symbolic" tooltip "Print document"         action { $::lbl_status configure -text "Triggered: <span color='#f9e2af'>Print Document</span>" }] \
    "plain"  [dict create label "Plain Text (No Icon)" icon ""               tooltip "Text-only action"       action { $::lbl_status configure -text "Triggered: <span color='#89dceb'>Text-Only Action (No Icon)</span>" }] \
    "delete" [dict create label "Delete Item"  icon "edit-delete-symbolic"    tooltip "Delete selected item"   action { $::lbl_status configure -text "Triggered: <span color='#f38ba8'>Delete Item</span>" }] \
]

set btn_row1 [gcl::box -orientation horizontal -spacing 12 -halign start]
$box_std add $btn_row1

set actBtn1 [gcl::actionButton \
    -actionMap $mixed_map \
    -selected "save" \
    -dropdownHasFrame 0 \
    -spacing 1 \
]
$btn_row1 add $actBtn1

set btn_run1 [gcl::button -text "Programmatic Trigger" -halign start]
$btn_run1 configure -onClicked [list $actBtn1 execute]
$btn_row1 add $btn_run1

# Introspection info
set btn_info [gcl::label -text "Components: root=[$actBtn1 component root] actionBtn=[$actBtn1 component actionBtn]" -halign start]
$box_std add $btn_info

# ------------------------------------------------------------------------------
# 2. Custom HUD Toolbar Button (Text-Only Angle Selector)
# ------------------------------------------------------------------------------
set box_hud [gcl::box -orientation vertical -spacing 8 -cssClasses "card-box"]
$main_box add $box_hud

set lbl_hud [gcl::label -text "2. Custom HUD Toolbar Button (Text-Only Angle Selector, Custom Classes):" -halign start]
$box_hud add $lbl_hud

set angle_map [dict create \
    "a0"   [dict create label "ANGLE 0°"   icon "" tooltip "0 Degrees"   action { $::lbl_status configure -text "HUD Angle set to: <span color='#fab387'>0°</span>" }] \
    "a45"  [dict create label "ANGLE 45°"  icon "" tooltip "45 Degrees"  action { $::lbl_status configure -text "HUD Angle set to: <span color='#fab387'>45°</span>" }] \
    "a90"  [dict create label "ANGLE 90°"  icon "" tooltip "90 Degrees"  action { $::lbl_status configure -text "HUD Angle set to: <span color='#fab387'>90°</span>" }] \
    "a180" [dict create label "ANGLE 180°" icon "" tooltip "180 Degrees" action { $::lbl_status configure -text "HUD Angle set to: <span color='#fab387'>180°</span>" }] \
]

set actBtn2 [gcl::actionButton \
    -actionMap $angle_map \
    -selected "a90" \
    -buttonStyleClass "hud-btn" \
    -dropdownStyleClass "hud-dropdown-btn" \
    -dropdownHasFrame 0 \
    -spacing 2 \
    -halign start \
]
$box_hud add $actBtn2

# ------------------------------------------------------------------------------
# 3. Clean Linked Split Button (-styleClass "linked", -flat 1)
# ------------------------------------------------------------------------------
set box_split [gcl::box -orientation vertical -spacing 8 -cssClasses "card-box"]
$main_box add $box_split

set lbl_split [gcl::label -text "3. Clean Flat Split Button (-flat 1, -buttonStyleClass 'suggested-action'):" -halign start]
$box_split add $lbl_split

set export_map [dict create \
    "png" [dict create label "Export PNG" icon "image-x-generic-symbolic" tooltip "Raster image" action { $::lbl_status configure -text "Export format: <span color='#cba6f7'>PNG</span>" }] \
    "svg" [dict create label "Export SVG" icon "image-missing-symbolic"   tooltip "Vector image" action { $::lbl_status configure -text "Export format: <span color='#cba6f7'>SVG</span>" }] \
    "pdf" [dict create label "Export PDF" icon ""                         tooltip "PDF document" action { $::lbl_status configure -text "Export format: <span color='#cba6f7'>PDF</span>" }] \
]

set actBtn3 [gcl::actionButton \
    -actionMap $export_map \
    -selected "png" \
    -buttonStyleClass "suggested-action" \
    -dropdownStyleClass "suggested-action" \
    -dropdownHasFrame 0 \
    -flat 1 \
    -halign start \
]
$box_split add $actBtn3

$win show
gcl::mainLoop
