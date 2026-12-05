#!/usr/bin/tclsh

# Set the auto_path so demos can find the local package
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# Modern dark mode styling for the window and components
set css {
    window {
        background-color: #1e1e24;
    }
    .title {
        color: #ffffff;
        font-family: "Outfit", "Inter", sans-serif;
        font-size: 24px;
        font-weight: 800;
        margin-bottom: 4px;
    }
    .subtitle {
        color: #a0a0b0;
        font-family: "Inter", sans-serif;
        font-size: 14px;
        margin-bottom: 20px;
    }
    .status-label {
        color: #818cf8;
        font-family: "Inter", sans-serif;
        font-size: 15px;
        font-weight: 600;
    }
}

# Create Window and layout
set win [gcl::window -title "Canvas Drag & Drop Demo" -width 620 -height 560 -style $css -onClose {exit}]
set vbox [gcl::box -orientation vertical -spacing 10 -style "padding: 30px;"]
$win add $vbox

# Header
$vbox add [gcl::label -text "Canvas Drag & Drop" -styleClass "title"]
$vbox add [gcl::label -text "Drag colored shapes into the target receptacle to transfer data." -styleClass "subtitle"]

# Canvas setup
set can [gcl::canvas -width 560 -height 320 -style "background: #121214; border-radius: 16px; border: 2px solid #2d2d34;"]
$vbox add $can

# Enable drag/drop capabilities on the canvas
$can dndSource {copy}
set target [$can dndTarget {copy move} {text/plain}]

# Visual indicators of drag over status
$target configure -onEnter {
    # Optional: could trigger visual change when drag enters the canvas bounds
    return 2
}
$target configure -onMotion {
    return 2
}

# Define color palette
set colRed    "#ef4444" ;# Red source
set colOrange "#f97316" ;# Orange source
set colPurple "#a855f7" ;# Purple source
set colTarget "#1e293b" ;# Receptacle default (slate-800)
set colText   "#f8fafc"

# Create Receptacle (Target circle)
set receptacle [$can create oval 360 80 480 200 -fill $colTarget -outline "#38bdf8" -width 4 -tags {target}]
set targetText [$can create text 420 140 -text "DROP ZONE" -fill "#38bdf8" -font "Sans Bold 11" -tags {target_label}]

# Create visual guide using the new 'arrow' canvas item type
set guideArrow [$can create arrow 280 140 340 140 -outline "#64748b" -width 4 -arrowshape {14 10 3}]
set guideLabel [$can create text 310 120 -text "DRAG" -fill "#64748b" -font "Sans Bold 8"]

# Create Draggable Items (Sources)
set itemRed    [$can create rect 60 60 140 140 -fill $colRed -outline "#b91c1c" -width 2 -tags {draggable}]
set labelRed   [$can create text 100 100 -text "RED" -fill $colText -font "Sans Bold 10"]

set itemOrange [$can create rect 180 60 260 140 -fill $colOrange -outline "#c2410c" -width 2 -tags {draggable}]
set labelOrange [$can create text 220 100 -text "ORANGE" -fill $colText -font "Sans Bold 10"]

set itemPurple [$can create rect 120 180 200 260 -fill $colPurple -outline "#7e22ce" -width 2 -tags {draggable}]
set labelPurple [$can create text 160 220 -text "PURPLE" -fill $colText -font "Sans Bold 10"]

# Bindings for dragging the rects
$can bind $itemRed <Drag> {
    return [gtk_ffi::content_provider_new_for_bytes "text/plain" "Red Item dropped!"]
}
$can bind $itemOrange <Drag> {
    return [gtk_ffi::content_provider_new_for_bytes "text/plain" "Orange Item dropped!"]
}
$can bind $itemPurple <Drag> {
    return [gtk_ffi::content_provider_new_for_bytes "text/plain" "Purple Item dropped!"]
}

# Bindings for receiving the drop on the receptacle
$can bind $receptacle <Drop> {
    set dropVal "%v"
    
    # Visual transition: animate color change depending on the payload
    set newFill "#1e293b"
    if {[string match "*Red*" $dropVal]} {
        set newFill "#ef4444"
    } elseif {[string match "*Orange*" $dropVal]} {
        set newFill "#f97316"
    } elseif {[string match "*Purple*" $dropVal]} {
        set newFill "#a855f7"
    }
    
    # Update receptacle item styling and text
    $can itemconfigure %id -fill $newFill -outline "#10b981"
    $can itemconfigure target_label -text "RECEIVED!" -fill "#10b981"
    
    # Update status widget
    statusLabel configure -text "Success: $dropVal"
    
    # Reset target back to normal state after a delay
    after 1500 [list resetReceptacle $can %id]
    
    return 1
}

# Helper to reset target style
proc resetReceptacle {can targetId} {
    if {[info commands $can] ne ""} {
        $can itemconfigure $targetId -fill "#1e293b" -outline "#38bdf8"
        $can itemconfigure target_label -text "DROP ZONE" -fill "#38bdf8"
    }
}

# Status section
set statusBox [gcl::box -orientation horizontal -spacing 10 -style "margin-top: 10px;"]
$vbox add $statusBox
$statusBox add [gcl::label -text "Status:" -style "color: #64748b; font-family: Inter, sans-serif; font-size: 15px;"]

set statusLabel [gcl::label -text "Idle" -styleClass "status-label"]
$statusBox add $statusLabel
# Bind the global status command name for accessibility in callback namespace
interp alias {} statusLabel {} $statusLabel

$win show
gcl::mainLoop
