#!/usr/bin/tclsh

# Set the auto_path so demos can find the local package
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set css {
    window { background-color: #1a1a1a; }
    .title { color: #ffffff; font-size: 24px; font-weight: bold; margin-bottom: 20px; }
}

set win [gcl::window -title "Canvas Drag and Drop" -width 600 -height 500 -style $css -onClose {exit}]
set vbox [gcl::box -orientation vertical -spacing 20 -style "padding: 30px;"]
$win add $vbox

$vbox add [gcl::label -text "Canvas Item-Based DnD" -styleClass "title"]

set can [gcl::canvas -width 500 -height 300 -style "background: #2d2d2d; border-radius: 12px; border: 2px solid #444;"]
$vbox add $can

# 1. Setup DnD for the Canvas
# Use the high-level API to enable DnD
$can dndSource {copy}
set dt [$can dndTarget {copy move} {text/plain}]

# Add debug logging for drag acceptance
$dt configure -onEnter { puts "DEBUG: Drag entered Canvas"; return 2 }
$dt configure -onMotion { return 2 }

# 2. Create Items
set rect [$can create rect 50 50 150 150 -fill "#e74c3c" -outline "#c0392b" -width 3 -tags {draggable}]
set oval [$can create oval 250 50 350 150 -fill "#3498db" -outline "#2980b9" -width 3 -tags {droppable}]

# 3. Add Labels inside items for clarity
$can create text 100 100 -text "DRAG ME" -fill "white" -font "Sans Bold 10"
$can create text 300 100 -text "DROP HERE" -fill "white" -font "Sans Bold 10" -tags {dropLabel}

# 4. Implement Item-Based Bindings

# Draggable Rect
$can bind $rect <Drag> {
    puts "DEBUG: Drag started from Rect %id"
    return [gtk_ffi::content_provider_new_for_bytes "text/plain" "Hello from Rect!"]
}

# Droppable Oval
$can bind $oval <Drop> {
    puts "DEBUG: Received '%v' on Oval %id"
    $can itemconfigure %id -fill "#2ecc71"
    # Update the label (heuristic: it's the 4th item or tagged)
    $can itemconfigure dropLabel -text "RECEIVED!"
    return 1
}

# General Canvas Drop (if nothing else hit)
$can bind all <Drop> {
    puts "DEBUG: Global Drop at %x %y val=%v"
    if {[string match "Hello from Rect*" {%v}]} {
        $can create oval [expr {%x - 20}] [expr {%y - 20}] [expr {%x + 20}] [expr {%y + 20}] -fill yellow -outline black
        return 1
    }
    return 0
}

$vbox add [gcl::label -text "Drag the RED square onto the BLUE circle." -style "color: #888;"]

$win show
gcl::mainLoop
