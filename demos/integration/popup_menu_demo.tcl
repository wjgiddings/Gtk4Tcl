# premium context menu demo for Gtk4Tcl
# demonstrating gcl::popover with meaningful, interactive actions

set auto_path [concat . $auto_path]
package require Gtk4Tcl

gcl::init

# create the main window
set win [gcl::window -title "Interactive Context Menu" -defaultSize {450 400}]

# main container
set mainBox [gcl::box -orientation vertical -spacing 20 -margin 40]
$win add $mainBox

# create a target label that will have the context menu
set target [gcl::label -text "Right-Click Me!" -cssClasses "premium-target"]
$mainBox add $target

# base styling
set base_style {
    .premium-target {
        padding: 60px;
        background: linear-gradient(135deg, #6e8efb, #a777e3);
        color: white;
        font-weight: bold;
        border-radius: 20px;
        font-size: 1.5rem;
        box-shadow: 0 10px 30px rgba(110, 142, 251, 0.4);
        transition: all 0.3s ease;
    }
}
$target configure -style $base_style

# 1. Create the Popover
set pop [gcl::popover -relativeTo $target]

# 2. Create the Menu Content
set menuBox [gcl::box -orientation vertical -spacing 2 -margin 10]
$pop configure -child $menuBox

# Helper to add stylized menu items
proc add_menu_item {box label icon {color "#333"} {cmd ""}} {
    if {$label eq "---"} {
        $box add [gcl::separator -margin 5]
        return
    }
    set btn [gcl::button -label " $label" -iconName $icon -cssClasses "flat" -halign start]
    $btn configure -style ".flat { color: $color; padding: 10px 15px; border-radius: 8px; }"
    $btn configure -onClicked "$::pop popdown; $cmd"
    $box add $btn
}

# --- Define Meaningful Actions ---

# Action: Change Color
proc change_color {} {
    set r1 [expr {int(rand()*255)}]; set g1 [expr {int(rand()*255)}]; set b1 [expr {int(rand()*255)}]
    set r2 [expr {int(rand()*255)}]; set g2 [expr {int(rand()*255)}]; set b2 [expr {int(rand()*255)}]
    set css ".premium-target { background: linear-gradient(135deg, rgb($r1,$g1,$b1), rgb($r2,$g2,$b2)); }"
    $::target configure -style $css
}

# Action: Change Text
proc change_text {} {
    set texts {"Hello World!" "Gtk4Tcl Rocks!" "Modern UI" "Interactive!" "Premium Design"}
    set new_text [lindex $texts [expr {int(rand()*[llength $texts])}]]
    $::target configure -text $new_text
}

# Action: Reset
proc reset_target {} {
    $::target configure -style $::base_style -text "Right-Click Me!"
}

# Action: Info Dialog
proc show_info {} {
    set type [$::target type]
    set ptr [$::target pointer]
    gcl::message_dialog -parent $::win -message "Widget Info:\nType: $type\nPointer: $ptr" -type info
}

# Populate the menu
add_menu_item $menuBox "Change Background" "applications-graphics-symbolic" "#6e8efb" "change_color"
add_menu_item $menuBox "Change Label Text" "accessories-text-editor-symbolic" "#a777e3" "change_text"
add_menu_item $menuBox "Reset Appearance" "view-refresh-symbolic" "#333" "reset_target"
add_menu_item $menuBox "---" ""

add_menu_item $menuBox "Inspect Widget" "dialog-information-symbolic" "#333" "show_info"
add_menu_item $menuBox "---" ""

add_menu_item $menuBox "Exit Demo" "application-exit-symbolic" "#d9534f" "exit"

# 3. Bind the Right-Click event
$target configure -onRightClick "$pop popup"

# Helper text
set help [gcl::label -text "The menu actions above directly modify the target's state."]
$mainBox add $help

$win show
gcl::mainLoop
