#!/usr/bin/tclsh
# Gtk4Tcl Demo: linkButton (Modern Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Modern Link Buttons" -width 400 -height 350]
set box [gcl::box -orientation vertical -spacing 30 -margin 40 \
    -style "box { background-color: #f8f9fa; }"]
$win add $box

# 1. Standard Link
$box add [gcl::label -text "<b>Standard Web Link</b>" -useMarkup 1 -halign start]
set lnk1 [gcl::linkButton -uri "https://www.gtk.org" -text "Official GTK Website" -halign start]
$box add $lnk1

# 2. Premium Styled Link
$box add [gcl::label -text "<b>Premium Action Link</b>" -useMarkup 1 -halign start -marginTop 20]
set lnk2 [gcl::linkButton -uri "https://github.com/wjgiddings/Gtk4Tcl" -text "Gtk4Tcl Source Code" -halign start \
    -style "
    linkbutton {
        color: #007bff;
        background-color: white;
        border: 1px solid #dee2e6;
        border-radius: 10px;
        padding: 12px 20px;
        font-weight: 600;
        box-shadow: 0 2px 5px rgba(0,0,0,0.05);
        transition: all 0.2s ease;
    }
    linkbutton:hover {
        color: #0056b3;
        background-color: #e9ecef;
        border-color: #adb5bd;
        text-decoration: none;
        box-shadow: 0 4px 12px rgba(0,0,0,0.1);
    }
    linkbutton:active {
        background-color: #dee2e6;
        box-shadow: inset 0 2px 4px rgba(0,0,0,0.1);
        transform: translateY(1px);
    }
    /* Visited state simulation (GTK handles this internally via :visited) */
    linkbutton:visited {
        color: #6610f2;
    }
    "]
$box add $lnk2

set info [gcl::label -text "Modern links can look like buttons while retaining semantic hyperlink behavior." -wrap 1 -marginTop 20]
$box add $info

$win show
gcl::mainLoop
