#!/usr/bin/tclsh
# Gtk4Tcl Clipboard & Selection Demo
# Demonstrates gcl::clipboard and gcl::selection commands.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# ---------------------------------------------------------
# Event Handlers
# ---------------------------------------------------------

# System Clipboard Event Handlers
proc copy_to_clipboard {} {
    global entry_input
    set text [$entry_input get]
    if {$text ne ""} {
        gcl::clipboard set $text
        show_status "Copied \"$text\" to standard clipboard."
    } else {
        show_status "Error: Input text is empty!"
    }
}

proc paste_from_clipboard {} {
    global lbl_paste_result
    set text [gcl::clipboard get]
    if {$text ne ""} {
        $lbl_paste_result configure -text "Pasted Text: \"$text\""
        show_status "Pasted from standard clipboard."
    } else {
        $lbl_paste_result configure -text "Pasted Text: <Empty or Non-Text>"
        show_status "Standard clipboard is empty."
    }
}

proc copy_primary_selection {} {
    set text [gcl::selection get]
    if {$text ne ""} {
        show_status "Successfully fetched active on-screen highlight: \"$text\""
    } else {
        show_status "No active primary highlighted selection found."
    }
}

proc clear_clipboard {} {
    gcl::clipboard clear
    show_status "Cleared standard clipboard."
}

# Primary Selection Event Handlers
proc on_highlight_detected {text} {
    global lbl_highlight_status
    if {$text ne ""} {
        $lbl_highlight_status configure -text "Last Highlighted Text: \"$text\""
    }
}

proc start_highlight_monitor {} {
    gcl::selection monitor on_highlight_detected
    show_status "Primary Selection Monitor started. Highlight any text on screen!"
}

proc stop_highlight_monitor {} {
    gcl::selection cancel
    show_status "Primary Selection Monitor stopped."
}

proc show_status {msg} {
    global lbl_status
    $lbl_status configure -text "Status: $msg"
}

# ---------------------------------------------------------
# GUI Layout Design
# ---------------------------------------------------------

set win [gcl::window -title "Gtk4Tcl Clipboard & Selection System" -defaultSize {500 450}]
set outer_box [gcl::box -orientation vertical -spacing 10 -margin 15]

# Header Title Block
set lbl_title [gcl::label -text "Clipboard & Selection Hub" -style "label { font-size: 18px; font-weight: bold; color: #2c3e50; }"]
$outer_box add $lbl_title

# Notebook Tabs
set notebook [gcl::notebook]
$outer_box add $notebook -expand 1 -fill 1

# Tab 1: Standard System Clipboard (CLIPBOARD)
set tab1_box [gcl::box -orientation vertical -spacing 15 -margin 15]
set lbl_tab1_desc [gcl::label -text "Manage standard clipboard contents (Ctrl+C / Ctrl+V):" -halign start]
$tab1_box add $lbl_tab1_desc

# Input field
set input_row [gcl::box -orientation horizontal -spacing 10]
set lbl_input [gcl::label -text "Text to Copy:"]
global entry_input
set entry_input [gcl::entry]
$entry_input set "Hello from Gtk4Tcl Clipboard!"
$input_row add $lbl_input
$input_row add $entry_input -expand 1 -fill 1
$tab1_box add $input_row

# Clipboard Action Buttons
set btn_row [gcl::box -orientation horizontal -spacing 10 -halign center]
set btn_copy [gcl::button -text "Copy Text" -onClicked copy_to_clipboard]
set btn_paste [gcl::button -text "Paste Text" -onClicked paste_from_clipboard]
set btn_clear [gcl::button -text "Clear Clipboard" -onClicked clear_clipboard]
$btn_row add $btn_copy
$btn_row add $btn_paste
$btn_row add $btn_clear
$tab1_box add $btn_row

# Clipboard Paste Result
global lbl_paste_result
set lbl_paste_result [gcl::label -text "Pasted Text: <Click Paste Text>" -style "label { color: #16a085; font-weight: bold; }"]
$tab1_box add $lbl_paste_result

$notebook addPage $tab1_box "System Clipboard"

# Tab 2: Selection / Watcher (PRIMARY)
set tab2_box [gcl::box -orientation vertical -spacing 15 -margin 15]
set lbl_tab2_desc [gcl::label -text "Monitor on-screen primary highlights (automatically tracked on text selection):" -halign start]
$tab2_box add $lbl_tab2_desc

# Selection Action Buttons
set monitor_btn_row [gcl::box -orientation horizontal -spacing 10 -halign center]
set btn_start_monitor [gcl::button -text "Start Selection Watcher" -onClicked start_highlight_monitor]
set btn_stop_monitor [gcl::button -text "Stop Selection Watcher" -onClicked stop_highlight_monitor]
set btn_get_selection [gcl::button -text "Get Selection" -onClicked copy_primary_selection]
$monitor_btn_row add $btn_start_monitor
$monitor_btn_row add $btn_stop_monitor
$monitor_btn_row add $btn_get_selection
$tab2_box add $monitor_btn_row

# Display current highlight
global lbl_highlight_status
set lbl_highlight_status [gcl::label -text "Last Highlighted Text: <Watcher Stopped>" -wrap 1 -style "label { color: #2980b9; font-weight: bold; }"]
$tab2_box add $lbl_highlight_status

# Test editor built directly into the tab for quick highlight testing
set lbl_test_editor_desc [gcl::label -text "Quick Test Area: Highlight any text here to test the primary watcher instantly!" -halign start -style "label { font-size: 11px; color: #7f8c8d; }"]
set test_text [gcl::text -heightRequest 100]
$test_text insert "Double-click words or select rows in this test text box to test the Primary Selection Monitor!"
$tab2_box add $lbl_test_editor_desc
$tab2_box add $test_text -expand 1 -fill 1

$notebook addPage $tab2_box "Selection Watcher"

# Footer Status Indicator
global lbl_status
set lbl_status [gcl::label -text "Status: Ready." -halign start -style "label { font-size: 12px; color: #7f8c8d; }"]
$outer_box add $lbl_status

$win configure -child $outer_box
$win show

gcl::mainLoop
