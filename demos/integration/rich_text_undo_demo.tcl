#!/usr/bin/tclsh
# Gtk4Tcl: Rich Text Editor Demo with Undo/Redo
# Demonstrates rich-text formatting (Bold, Italic, Underline, Strikethrough, Heading, Color)
# with full Undo and Redo support for both text and formatting tags.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set css {
    .toolbar {
        background: #f8f9fa;
        padding: 6px 10px;
        border-bottom: 1px solid #dee2e6;
    }
    .editor {
        font-family: 'Cantarell', 'Inter', 'Sans', sans-serif;
        font-size: 15px;
        background: #ffffff;
        color: #212529;
    }
    .btn-tool {
        padding: 4px 8px;
        margin: 0 1px;
        border-radius: 6px;
    }
    .status-bar {
        background: #f1f3f5;
        border-top: 1px solid #dee2e6;
        padding: 4px 12px;
        font-size: 12px;
        color: #6c757d;
    }
}

set win [gcl::window -title "Gtk4Tcl Rich Text Editor with Undo/Redo" -width 780 -height 540 -style $css]
set main_box [gcl::box -orientation vertical]
$win add $main_box

# --- Toolbar ---
set toolbar [gcl::box -orientation horizontal -spacing 3 -styleClass "toolbar"]
$main_box add $toolbar

# Helper: Update status bar message
proc set_status {msg} {
    global status_lbl
    $status_lbl configure -text $msg
}

# Helper: Toggle tag over active selection
proc toggle_tag {tag_name} {
    global tv
    set range [$tv selection range]
    if {$range eq ""} {
        set_status "Select text first before applying formatting ($tag_name)"
        return
    }
    set start [lindex $range 0]
    set end [lindex $range 1]
    
    # Check if the start of selection already has the tag
    set tags [$tv tag get $start]
    if {[lsearch -exact $tags $tag_name] != -1} {
        $tv tag remove $tag_name $start $end
        set_status "Removed $tag_name (Press Undo to restore)"
    } else {
        $tv tag add $tag_name $start $end
        set_status "Applied $tag_name (Press Undo to revert)"
    }
}

# --- Undo / Redo Actions ---
set btn_undo [gcl::button -iconName "edit-undo-symbolic" -tooltip "Undo (Ctrl+Z)" -styleClass "btn-tool" -onClicked {
    $tv undo
    set_status "Action undone"
}]
$toolbar add $btn_undo

set btn_redo [gcl::button -iconName "edit-redo-symbolic" -tooltip "Redo (Ctrl+Shift+Z)" -styleClass "btn-tool" -onClicked {
    $tv redo
    set_status "Action redone"
}]
$toolbar add $btn_redo

$toolbar add [gcl::separator -orientation vertical -margin 4]

# --- Formatting Buttons ---
foreach {label tag icon tip} {
    "B" "bold"      "format-text-bold-symbolic"          "Bold"
    "I" "italic"    "format-text-italic-symbolic"        "Italic"
    "U" "underline" "format-text-underline-symbolic"     "Underline"
    "S" "strike"    "format-text-strikethrough-symbolic" "Strikethrough"
} {
    set btn [gcl::button -iconName $icon -tooltip "$tip" -styleClass "btn-tool" -onClicked [list toggle_tag $tag]]
    $toolbar add $btn
}

$toolbar add [gcl::separator -orientation vertical -margin 4]

# Heading Button (Atomic multi-tag user action)
set btn_h1 [gcl::button -text "H1" -tooltip "Apply Heading 1 (Atomic Batch)" -styleClass "btn-tool" -onClicked {
    set range [$tv selection range]
    if {$range eq ""} {
        set_status "Select text to format as Heading 1"
    } else {
        set start [lindex $range 0]
        set end [lindex $range 1]
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer [$tv pointer]]
        gtk_ffi::call gtk_text_buffer_begin_user_action void pointer $buf
        $tv tag add h1 $start $end
        gtk_ffi::call gtk_text_buffer_end_user_action void pointer $buf
        set_status "Applied Heading 1"
    }
}]
$toolbar add $btn_h1

# Highlight / Color Button
set btn_hl [gcl::button -text "Highlight" -tooltip "Highlight text in yellow" -styleClass "btn-tool" -onClicked {
    toggle_tag "highlight"
}]
$toolbar add $btn_hl

$toolbar add [gcl::separator -orientation vertical -margin 4]

# Clear Formatting Button
set btn_clear [gcl::button -iconName "edit-clear-symbolic" -tooltip "Clear formatting on selection" -styleClass "btn-tool" -onClicked {
    set range [$tv selection range]
    if {$range ne ""} {
        set start [lindex $range 0]
        set end [lindex $range 1]
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer [$tv pointer]]
        gtk_ffi::call gtk_text_buffer_begin_user_action void pointer $buf
        foreach t {bold italic underline strike h1 highlight} {
            $tv tag remove $t $start $end
        }
        gtk_ffi::call gtk_text_buffer_end_user_action void pointer $buf
        set_status "Cleared formatting"
    } else {
        set_status "Select text to clear formatting"
    }
}]
$toolbar add $btn_clear

# --- Editor View ---
set sw [gcl::scrolledWindow -hexpand 1 -vexpand 1]
set tv [gcl::text -wrapMode word -leftMargin 24 -rightMargin 24 -pixelsAboveLines 6 -pixelsBelowLines 4 -styleClass "editor"]
$sw add $tv
$main_box add $sw -expand 1

# --- Status Bar ---
set status_box [gcl::box -orientation horizontal -styleClass "status-bar"]
set status_lbl [gcl::label -text "Ready. Select text and click formatting buttons or use Undo/Redo." -halign start -hexpand 1]
$status_box add $status_lbl
$main_box add $status_box

# --- Tag Definitions ---
$tv tag create bold -weight 700
$tv tag create italic -style italic
$tv tag create underline -underline 1
$tv tag create strike -strikethrough 1
$tv tag create h1 -weight 800 -scale 1.5 -foreground "#1d4ed8"
$tv tag create highlight -background "#fef08a"

# --- Keyboard Shortcuts for Undo / Redo ---
# Bind Ctrl+Z and Ctrl+Shift+Z on the text widget controller
set key_ctrl [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::signal_connect $key_ctrl "key-pressed" {pointer uint uint uint} {
    # %2: keyval, %3: keycode, %4: state (GdkModifierType: 4 is Control, 5 is Control+Shift)
    # GDK_KEY_z = 122, GDK_KEY_Z = 90
    set keyval %2
    set state %4
    set is_ctrl [expr {($state & 4) != 0}]
    set is_shift [expr {($state & 1) != 0}]
    if {$is_ctrl && ($keyval == 122 || $keyval == 90)} {
        if {$is_shift} {
            $::tv redo
            set_status "Redone (Ctrl+Shift+Z)"
        } else {
            $::tv undo
            set_status "Undone (Ctrl+Z)"
        }
        return 1
    }
    return 0
} bool
gtk_ffi::call gtk_widget_add_controller void pointer [$tv pointer] pointer $key_ctrl

# --- Sample Content ---
$tv insert "0.0" "Gtk4Tcl Rich Text Editor with Full Undo/Redo\n\n"
$tv insert "end" "This demo demonstrates full Undo and Redo support for both typing and styling tags.\n\n"
$tv insert "end" "Try the following steps:\n"
$tv insert "end" "1. Select any text (e.g., this sentence) and click Bold, Italic, or Highlight.\n"
$tv insert "end" "2. Click the Undo button (or press Ctrl+Z) — the formatting is instantly removed!\n"
$tv insert "end" "3. Click the Redo button (or press Ctrl+Shift+Z) — the formatting is restored!\n"
$tv insert "end" "4. Type new words before or after formatted ranges; the boundaries adjust automatically via gravity marks.\n"
$tv insert "end" "5. Select a line and click 'H1' — undo will revert the entire heading style atomically.\n"

# Apply initial styling to headline
$tv tag add h1 "0.0" "0.45"

$win show
gcl::mainLoop
