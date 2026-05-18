#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

# Create a window with accessibility metadata
set win [gcl::window -title "Accessibility Audit Demo" -width 600 -height 500]
$win configure -accessibleLabel "Gtk4Tcl Accessibility Demo" \
               -accessibleDescription "A demonstration of keyboard navigation and ARIA metadata."

set box [gcl::box -orientation vertical -spacing 15 -margin 20]
$win add $box

# 1. Standard Button with ARIA override
set btn1 [gcl::button -text "Submit"]
$btn1 configure -accessibleLabel "Click here to submit your form" \
                -accessibleDescription "This button sends the data to the backend."
$box add $btn1

# 2. Icon-only button (Crucial for accessibility)
# We use a label here but we want the ARIA label to be descriptive
set btn2 [gcl::button -text " \u2705 "] ;# Checkmark icon
$btn2 configure -accessibleLabel "Accept Terms" \
                -accessibleDescription "By clicking this, you agree to the license agreement."
$box add $btn2

# 3. Focusable Canvas
set canv [gcl::canvas -width 560 -height 200]
$canv configure -accessibleLabel "Sales Chart" \
                -accessibleDescription "A bar chart showing sales performance for Q1."
$box add $canv

$canv create rect {50 50 200 150} -fill "blue" -outline "black"
$canv create text {60 70} -text "Focusable Canvas Item" -outline "white"

# 4. Entry with focus
set ent [gcl::entry]
$ent configure -accessibleLabel "Username" -accessibleDescription "Enter your system username."
$box add $ent

set lbl [gcl::label -text "Press TAB to navigate between widgets.\nCheck the console for property update verification."]
$box add $lbl

$win show
gcl::mainLoop
