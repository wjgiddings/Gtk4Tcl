#!/usr/bin/tclsh
# Gtk4Tcl Demo: dialog (Simple Helper with Custom Child and Button Lists)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Dialog Helper Demo" -width 400 -height 400]
set main_box [gcl::box -orientation vertical -spacing 20 \
    -style "box { padding: 40px; }"]
$win add $main_box

$main_box add [gcl::label -text "<b>Dialog Helper Demonstration</b>" -useMarkup 1]

set status [gcl::label -text "Last response: —" -xalign 0]

# 1. Simple text dialog (backward-compatible)
set btn1 [gcl::button -text "Show Text Dialog" -onClicked {
    gcl::dialog -title "Message" -text "This is a simple message dialog."
}]
$main_box add $btn1

# 2. Dialog with custom child widget
set btn2 [gcl::button -text "Show Custom Child Dialog" -onClicked {
    set box [gcl::box -orientation horizontal -spacing 15]
    $box add [gcl::image -iconName "dialog-information" -pixelSize 48]

    set inner [gcl::box -orientation vertical -spacing 5]
    $inner add [gcl::label -text "<b>Custom Layout</b>" -useMarkup 1 -xalign 0]
    $inner add [gcl::label -text "This dialog uses the -child option to embed a complex layout including an image." -wrap 1 -xalign 0]
    $box add $inner

    gcl::dialog -title "Custom Child" -child $box
}]
$main_box add $btn2

# 3. Multi-button confirmation dialog (returns response ID)
set btn3 [gcl::button -text "Show Confirm Dialog" -onClicked [list apply {{status} {
    set r [gcl::dialog -title "Confirm Delete" \
        -text "Are you sure you want to delete this item?\nThis cannot be undone." \
        -buttons {"Cancel" -6  "Delete" -5} \
        -defaultResponse -6]
    if {$r == -5} {
        $status configure -text "Last response: Delete (-5) — item would be deleted"
    } else {
        $status configure -text "Last response: Cancel/Close ($r) — nothing happened"
    }
}} $status]]
$main_box add $btn3

# 4. Yes / No dialog with onResponse callback
set btn4 [gcl::button -text "Show Yes/No Dialog" -onClicked [list apply {{status} {
    gcl::dialog -title "Save Changes?" \
        -text "Do you want to save changes before closing?" \
        -buttons {"Don't Save" -2  "Cancel" -6  "Save" -5} \
        -defaultResponse -5 \
        -onResponse [list apply {{status r l} {
            $status configure -text "Last response: $l ($r)"
        }} $status]
}} $status]]
$main_box add $btn4

# 5. Non-modal dialog (proc returns window command, not blocked)
set btn5 [gcl::button -text "Show Non-Modal Dialog" -onClicked [list apply {{status} {
    set dlg [gcl::dialog -title "Background Task" \
        -text "This dialog is non-modal.\nThe main window is still interactive." \
        -buttons {"Dismiss" -7} -modal 0 \
        -onResponse [list apply {{status r} {
            $status configure -text "Non-modal dismissed (response $r)"
        }} $status]]
    $status configure -text "Non-modal dialog open: $dlg"
}} $status]]
$main_box add $btn5

$main_box add $status

$win show
gcl::mainLoop
