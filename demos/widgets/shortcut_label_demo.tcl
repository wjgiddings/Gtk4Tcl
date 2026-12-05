set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: GtkShortcutLabel ---

set win [gcl::window -title "Keyboard Shortcuts Guide" -width 400 -height 300]
set main_box [gcl::box -orientation vertical -spacing 15 -margin 20]

$main_box add [gcl::label -text "Application Shortcuts" -cssClasses {title-2}]

set grd [gcl::grid -rowSpacing 10 -columnSpacing 20]
$main_box add $grd

# Add shortcut guides
set row 0
foreach {action keys} {
    "New Document"     "<Control>n"
    "Open File"        "<Control>o"
    "Save Document"    "<Control>s"
    "Print File"       "<Control>p"
    "Toggle Fullscreen" "F11"
    "Open Terminal"    "<Control><Shift>t"
} {
    set lbl [gcl::label -text $action -halign start]
    set scl [gcl::shortcutLabel -accelerator $keys -halign end]
    
    $grd attach $lbl 0 $row 1 1
    $grd attach $scl 1 $row 1 1
    incr row
}

$win configure -child $main_box
$win show
gcl::mainLoop
