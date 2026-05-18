#!/usr/bin/tclsh
# Gtk4Tcl Demo: Asset Management (gcl::assets)
# This demo demonstrates how to use the gcl::assets command to manage 
# and resolve paths for images, icons, and other project files.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Asset Management Demo" -width 500 -height 400]
set box [gcl::box -orientation vertical -spacing 20 -style "box { padding: 30px; }"]
$win add $box

# 1. Display the current asset configuration
set info_box [gcl::box -orientation vertical -spacing 5 -style "box { background: #f8f9fa; border: 1px solid #dee2e6; border-radius: 8px; padding: 15px; }"]
$info_box add [gcl::label -text "<b>Current Asset Mapping:</b>" -useMarkup 1]

set assets_dict [gcl::assets]
dict for {key path} $assets_dict {
    $info_box add [gcl::label -text "$key -> <small>$path</small>" -useMarkup 1 -style "label { color: #555; }"]
}
$box add $info_box

# 2. Demonstrate path resolution
set logo_path [gcl::assets pictures Gtk4Tcl_logo.png]
$box add [gcl::label -text "Resolved Logo Path:" -style "label { font-weight: bold; margin-top: 10px; }"]
$box add [gcl::label -text $logo_path -style "label { color: #6366f1; font-family: monospace; font-size: 11px; }"]

# 3. Use the resolved path to load an image
set img [gcl::image -file $logo_path -pixelSize 128 -halign 3]
$box add $img

# 4. Demonstrate setting a new category
set btn [gcl::button -text "Register New Asset Category" -style "button { background: #6366f1; color: white; border-radius: 20px; }"]
$btn configure -onClicked {
    gcl::assets set docs "/home/user/documents"
    puts "Updated Assets: [gcl::assets]"
    $btn configure -text "Category 'docs' Registered!" -sensitive 0
}
$box add $btn

$win show
gcl::mainLoop
