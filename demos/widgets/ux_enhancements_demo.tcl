#!/usr/bin/tclsh
# Gtk4Tcl Demo: UX Enhancements (Modernized)
# Demonstrates GtkEditableLabel, GtkEmojiChooser, and GtkShortcutsWindow

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

proc on_emoji_picked {emoji} {
    puts "Emoji Picked: $emoji"
    .elbl configure -text "Selected Symbol: $emoji"
}

set win [gcl::window -title "UX Enhancements Lab" -width 500 -height 600]

# Premium modern aesthetic
gcl::css set $win -data "
    window { background: linear-gradient(135deg, #0f172a 0%, #1e293b 100%); }
    .title { font-size: 20px; font-weight: 800; color: #f8fafc; margin-bottom: 5px; }
    .label-header { font-size: 13px; font-weight: bold; color: #38bdf8; margin-top: 15px; }
    .card { background: #1e293b; border-radius: 12px; padding: 20px; border: 1px solid #334155; }
    
    editablelabel { 
        font-size: 15px; 
        padding: 8px 12px; 
        border-radius: 8px; 
        background: #0f172a; 
        color: #cbd5e1; 
        border: 1px solid #334155;
    }
    
    button { 
        background: linear-gradient(to bottom, #6366f1, #4f46e5); 
        color: white; 
        border-radius: 8px; 
        padding: 6px 12px; 
        font-weight: 600;
    }
    button:hover { background: #4338ca; }
    button:active { background: #3730a3; }

    .hotkey-list { background: #0f172a; border-radius: 8px; padding: 15px; border: 1px solid #334155; margin-top: 10px; }
    .hotkey-item { font-size: 13px; font-weight: bold; font-family: monospace; color: #38bdf8; }
    .hotkey-desc { font-size: 13px; color: #cbd5e1; }
"

set main_box [gcl::box -orientation vertical -spacing 15 -margin 30]
$win add $main_box

$main_box add [gcl::label -text "Modern UX Enhancements" -classes "title" -halign start]

set card [gcl::box -orientation vertical -spacing 20 -classes "card"]
$main_box add $card

# 1. GtkEditableLabel
$card add [gcl::label -text "IN-PLACE EDITABLE LABEL" -classes "label-header" -halign start]
set elbl [gcl::editableLabel -text "Click here to edit me!" -halign start]
rename $elbl .elbl
$card add .elbl

# 2. GtkEmojiChooser
$card add [gcl::label -text "POPOVER EMOJI SELECTOR" -classes "label-header" -halign start]
set emo [gcl::emojiChooser -onEmojiPicked "on_emoji_picked %v"]
rename $emo .emo

set btn_emo [gcl::button -text "Open Symbol Picker" -halign start]
$btn_emo configure -onClicked ".emo popup"
$card add $btn_emo

# CRITICAL: GtkPopover subclasses MUST have a parent widget inside the widget tree before realization
gtk_ffi::call gtk_widget_set_parent void pointer [.emo pointer] pointer [$btn_emo pointer]

# Helper to programmatically build the GtkShortcutsWindow structure programmatically
proc populate_shortcuts_window {swin} {
    # 1. Create a Section
    set sec_gtype [gtk_ffi::call gtk_shortcuts_section_get_type long]
    set sec_ptr [gtk_ffi::call g_object_new pointer long $sec_gtype pointer 0]
    gtk_ffi::call g_object_set void pointer $sec_ptr string "title" string "UX Lab Keyboard Shortcuts" string "section-name" string "main" pointer 0
    gtk_ffi::call gtk_shortcuts_window_add_section void pointer [$swin pointer] pointer $sec_ptr

    # 2. Create a Group
    set grp_gtype [gtk_ffi::call gtk_shortcuts_group_get_type long]
    set grp_ptr [gtk_ffi::call g_object_new pointer long $grp_gtype pointer 0]
    gtk_ffi::call g_object_set void pointer $grp_ptr string "title" string "General Actions" pointer 0
    gtk_ffi::call gtk_widget_set_parent void pointer $grp_ptr pointer $sec_ptr

    # 3. Add Shortcut Items to Group
    set sc_gtype [gtk_ffi::call gtk_shortcuts_shortcut_get_type long]

    # Shortcut 1: Ctrl + E (Emoji picker)
    set sc1 [gtk_ffi::call g_object_new pointer long $sc_gtype pointer 0]
    gtk_ffi::call g_object_set void pointer $sc1 string "title" string "Open Emoji Symbol Picker" string "accelerator" string "<Ctrl>e" pointer 0
    gtk_ffi::call gtk_widget_set_parent void pointer $sc1 pointer $grp_ptr

    # Shortcut 2: Ctrl + K (Shortcuts window)
    set sc2 [gtk_ffi::call g_object_new pointer long $sc_gtype pointer 0]
    gtk_ffi::call g_object_set void pointer $sc2 string "title" string "Present Shortcuts Help Dialog" string "accelerator" string "<Ctrl>k" pointer 0
    gtk_ffi::call gtk_widget_set_parent void pointer $sc2 pointer $grp_ptr

    # Shortcut 3: Escape (Close application)
    set sc3 [gtk_ffi::call g_object_new pointer long $sc_gtype pointer 0]
    gtk_ffi::call g_object_set void pointer $sc3 string "title" string "Close UX Lab Application" string "accelerator" string "Escape" pointer 0
    gtk_ffi::call gtk_widget_set_parent void pointer $sc3 pointer $grp_ptr
}

# 3. GtkShortcutsWindow
$card add [gcl::label -text "SEARCHABLE KEYBOARD SHORTCUTS DIALOG" -classes "label-header" -halign start]
set swin [gcl::shortcutsWindow]
rename $swin .swin
gtk_ffi::call g_object_set void pointer [.swin pointer] string "hide-on-close" bool 1 pointer 0
populate_shortcuts_window .swin

set btn_short [gcl::button -text "Show Shortcuts Window" -halign start]
$btn_short configure -onClicked ".swin present"
$card add $btn_short

# 4. Interactive Keyboard Shortcut Visual Guide
$card add [gcl::label -text "ACTIVE KEYBOARD SHORTCUTS" -classes "label-header" -halign start]
set hk_box [gcl::box -orientation vertical -spacing 8 -classes "hotkey-list"]
$card add $hk_box

# Hotkey 1
set row1 [gcl::box -orientation horizontal -spacing 10]
$row1 add [gcl::label -text "Ctrl + E" -classes "hotkey-item" -halign start]
$row1 add [gcl::label -text "—  Open Emoji Symbol Picker" -classes "hotkey-desc" -halign start]
$hk_box add $row1

# Hotkey 2
set row2 [gcl::box -orientation horizontal -spacing 10]
$row2 add [gcl::label -text "Ctrl + K" -classes "hotkey-item" -halign start]
$row2 add [gcl::label -text "—  Present Shortcuts Help Dialog" -classes "hotkey-desc" -halign start]
$hk_box add $row2

# Hotkey 3
set row3 [gcl::box -orientation horizontal -spacing 10]
$row3 add [gcl::label -text "Escape" -classes "hotkey-item" -halign start]
$row3 add [gcl::label -text "—  Close UX Lab Application" -classes "hotkey-desc" -halign start]
$hk_box add $row3

# --- Keyboard Shortcut Capture & Routing (GtkEventControllerKey) ---
proc on_key_press {controller keyval keycode state} {
    # Escape key (0xff1b) -> Close Application
    if {$keyval == 0xff1b} {
        exit
    }
    
    # Control Modifier (state & 4)
    set has_ctrl [expr {($state & 4) != 0}]
    if {$has_ctrl} {
        # 'e' / 'E' (keyval 101 / 69) -> Ctrl+E (Popup emoji selector)
        if {$keyval == 101 || $keyval == 69} {
            .emo popup
            return 1
        }
        # 'k' / 'K' (keyval 107 / 75) -> Ctrl+K (Show keyboard shortcuts window)
        if {$keyval == 107 || $keyval == 75} {
            .swin present
            return 1
        }
    }
    return 0
}

set key_ctrl [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer [$win pointer] pointer $key_ctrl
gtk_ffi::signal_connect $key_ctrl "key-pressed" {pointer uint uint uint} on_key_press

# Cleanly unparent the popover when the window close is requested to prevent GtkButton finalization warnings
gtk_ffi::signal_connect [$win pointer] "close-request" {pointer} [list apply {{win} {
    if {[info commands .emo] ne ""} {
        set emo_ptr [.emo pointer]
        if {$emo_ptr != 0} {
            gtk_ffi::call gtk_widget_unparent void pointer $emo_ptr
        }
    }
    return 0
}} [$win pointer]] bool

$win show
gcl::mainLoop
