#!/usr/bin/tclsh
# Gtk4Tcl Demo: stack (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Stack Styling Comparison" -width 600 -height 340]
set outer [gcl::box -orientation horizontal -spacing 20 \
    -style "box { padding: 20px; }"]
$win add $outer

# ── 1. Standard Stack ──────────────────────────────────────────────────────
set col1 [gcl::box -orientation vertical -spacing 8]
$col1 add [gcl::label -text "<b>Standard Stack</b>" -useMarkup 1]

# Nav buttons at the top
set nav1 [gcl::box -orientation horizontal -spacing 4]
set st1 [gcl::stack -transitionType 1]   ;# 1 = crossfade

# Build pages
$st1 add [gcl::label -text "Welcome to Page One!" -wrap 1] -name page1 -title "Page 1"
$st1 add [gcl::label -text "This is Page Two content." -wrap 1] -name page2 -title "Page 2"
$st1 add [gcl::label -text "And here is Page Three." -wrap 1] -name page3 -title "Page 3"

$nav1 add [gcl::button -text "1" -onClicked { $st1 configure -visibleChild page1 }]
$nav1 add [gcl::button -text "2" -onClicked { $st1 configure -visibleChild page2 }]
$nav1 add [gcl::button -text "3" -onClicked { $st1 configure -visibleChild page3 }]

$col1 add $nav1
$col1 add $st1 -expand 1 -fill 1

# ── 2. CSS-Styled Stack ────────────────────────────────────────────────────
set col2 [gcl::box -orientation vertical -spacing 8]
$col2 add [gcl::label -text "<b>CSS Styled Stack</b>" -useMarkup 1]

set nav2 [gcl::box -orientation horizontal -spacing 4]
set st2 [gcl::stack -transitionType 1 \
    -style "
    stack {
        background-color: #0d1117;
        border-radius: 12px;
        padding: 20px;
        border: 1px solid #30363d;
        color: #c9d1d9;
    }"]

$st2 add [gcl::label -text "<span color='#58a6ff'><b>Dashboard\n\nWelcome back, user.</b></span>" \
    -useMarkup 1 -wrap 1] -name dash -title "Dashboard"
$st2 add [gcl::label -text "<span color='#3fb950'><b>Settings\n\nConfigure your preferences here.</b></span>" \
    -useMarkup 1 -wrap 1] -name settings -title "Settings"
$st2 add [gcl::label -text "<span color='#f78166'><b>About\n\nGtk4Tcl Stack Demo v0.1</b></span>" \
    -useMarkup 1 -wrap 1] -name about -title "About"

$nav2 add [gcl::button -text "Dashboard" \
    -onClicked { $st2 configure -visibleChild dash } \
    -style "button { background: #21262d; color: #58a6ff; border: 1px solid #30363d; border-radius: 6px; }"]
$nav2 add [gcl::button -text "Settings" \
    -onClicked { $st2 configure -visibleChild settings } \
    -style "button { background: #21262d; color: #3fb950; border: 1px solid #30363d; border-radius: 6px; }"]
$nav2 add [gcl::button -text "About" \
    -onClicked { $st2 configure -visibleChild about } \
    -style "button { background: #21262d; color: #f78166; border: 1px solid #30363d; border-radius: 6px; }"]

$col2 add $nav2
$col2 add $st2 -expand 1 -fill 1

$outer add $col1 -expand 1 -fill 1
$outer add $col2 -expand 1 -fill 1

$win show
gcl::mainLoop
