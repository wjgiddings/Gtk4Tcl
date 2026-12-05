set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: GtkWindowHandle & GtkWindowControls ---

# We hide default window title decorations to show off Client-Side Decorations (CSD)
set win [gcl::window -title "Custom CSD Titlebar Demo" -width 500 -height 350 -decorated 0]

set main_box [gcl::vBox -spacing 0]

# 1. Custom Titlebar using WindowHandle & WindowControls
set wh [gcl::windowHandle]
set tb_box [gcl::box -orientation horizontal -spacing 10 -style "background-color: #1e1e2e; padding: 8px;"]

# Title text
set title_lbl [gcl::label -text "My Custom Titlebar App" -style "color: #cdd6f4; font-weight: bold;"]
$tb_box add $title_lbl -expand 1 -fill 0

# Close/Minimize/Maximize Controls
set wct [gcl::windowControls -decoration "menu:minimize,maximize,close"]
$tb_box add $wct -expand 0 -fill 0

$wh configure -child $tb_box
$main_box add $wh -expand 0 -fill 1

# 2. Main Client Area
set client_area [gcl::box -orientation vertical -spacing 10 -margin 20 -style "background-color: #313244;"]
$client_area add [gcl::label -text "Client Side Decorations (CSD)" -style "color: #a6e3a1; font-size: 18px; font-weight: bold;"]
$client_area add [gcl::label -text "Click and drag the dark titlebar at the top to move the window.\nThe controls button layout on the right mimics the system style." -style "color: #cdd6f4;"]

set close_btn [gcl::button -text "Close Application" -cssClasses {destructive-action} -onClicked { $win destroy }]
$client_area add $close_btn

$main_box add $client_area -expand 1 -fill 1

$win configure -child $main_box
$win show
gcl::mainLoop
