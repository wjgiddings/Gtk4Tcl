#!/usr/bin/tclsh
# Gtk4Tcl Demo: linkButton (Modern Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Premium Global CSS Stylesheet ---
set css {
    window { background-color: #0f172a; }
    .box-container { background-color: #0f172a; }
    .title-label { color: #f8fafc; font-size: 14px; font-weight: bold; }
    .info-label { color: #94a3b8; font-size: 12px; line-height: 1.5; }
    
    .link-standard {
        color: #38bdf8;
        background: transparent;
        border: none;
        padding: 4px 0;
    }
    .link-standard:hover {
        color: #7dd3fc;
        text-decoration: underline;
    }
    
    .link-premium {
        color: #38bdf8;
        background-color: #1e293b;
        border: 1px solid #334155;
        border-radius: 8px;
        padding: 10px 18px;
        font-weight: bold;
    }
    .link-premium:hover {
        color: #ffffff;
        background-color: #38bdf8;
        border-color: #38bdf8;
    }
    .link-premium:active {
        background-color: #0ea5e9;
        border-color: #0ea5e9;
    }
}

gcl::apply_global_css $css

set win [gcl::window -title "Modern Link Buttons" -width 400 -height 320]
set box [gcl::box -orientation vertical -spacing 20 -margin 30 -classes "box-container"]
$win add $box

# 1. Standard Link
$box add [gcl::label -text "Standard Web Link" -classes "title-label" -halign start]
set lnk1 [gcl::linkButton -uri "https://www.gtk.org" -text "Official GTK Website" -halign start -classes "link-standard"]
$box add $lnk1

# 2. Premium Styled Link
$box add [gcl::label -text "Premium Action Link" -classes "title-label" -halign start -marginTop 10]
set lnk2 [gcl::linkButton -uri "https://github.com/wjgiddings/Gtk4Tcl" -text "Gtk4Tcl Source Code" -halign start -classes "link-premium"]
$box add $lnk2

set info [gcl::label -text "Modern links can look like buttons while retaining semantic hyperlink behavior." -wrap 1 -classes "info-label" -marginTop 20]
$box add $info

$win show
gcl::mainLoop
