#!/usr/bin/tclsh
# Gtk4Tcl Demo: Unified fileDialog (GTK 4.10+)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Modern File Dialog" -width 400 -height 250]
set box [gcl::box -orientation vertical -spacing 20 -style "box { padding: 30px; }"]
$win add $box

$box add [gcl::label -text "GtkFileDialog (Blocking)" -style "label { font-weight: bold; font-size: 18px; }"]

set status [gcl::label -text "No file selected" -wrap 1]
$box add $status

set btn_box [gcl::box -orientation horizontal -spacing 10]

# --- Open File Demo ---
$btn_box add [gcl::button -text "Open..." -onClicked {
    set res [gcl::fileDialog \
        -parent $win \
        -title "Select a File" \
        -initialFolder [pwd] \
        -fileFilters { "Text Files" {*.txt} "All Files" {*} }]
    
    if {$res ne ""} {
        $status configure -text "Selected: [file tail $res]"
    } else {
        $status configure -text "Cancelled"
    }
}]

# --- Save File Demo ---
$btn_box add [gcl::button -text "Save As..." -onClicked {
    set res [gcl::fileDialog \
        -parent $win \
        -action save \
        -title "Save Report" \
        -initialName "new_document.txt" \
        -initialFolder [pwd]]
    
    if {$res ne ""} {
        $status configure -text "Save to: [file tail $res]"
    } else {
        $status configure -text "Cancelled"
    }
}]

# --- Folder Selection Demo ---
$btn_box add [gcl::button -text "Folder..." -onClicked {
    set res [gcl::fileDialog -parent $win -action selectFolder -title "Select Project Root"]
    if {$res ne ""} {
        $status configure -text "Folder: [file tail $res]"
    } else {
        $status configure -text "Cancelled"
    }
}]

# --- Folder Chooser Button Megawidget ---
set fcb_lbl [gcl::label -text "<b>folderChooserButton Megawidget</b>" -useMarkup 1 -style "margin-top: 15px;"]
$box add $fcb_lbl

set folder_btn [gcl::folderChooserButton -title "Select Storage Path" -onChanged [list apply {{status path} {
    $status configure -text "Chosen Folder: $path"
}} $status]]
$box add $folder_btn -expand 0 -fill 0 -align center

$box add $btn_box -expand 0 -fill 0 -align center

$win show
gcl::mainLoop
