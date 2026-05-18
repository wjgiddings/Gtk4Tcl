set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: Modern Widgets (Stage 9.2) ---

proc on_dropdown_changed {widget} {
    set selected [$widget cget -selected]
    puts "DropDown Selection Changed: Index $selected"
}

set win [gcl::window -title "Modern Widgets Demo" -width 600 -height 400]

# 1. GtkCenterBox
set cbx [gcl::centerBox]

set btn_start [gcl::button -text "Start" -cssClasses {suggested-action}]
set btn_end [gcl::button -text "End" -cssClasses {destructive-action}]

# 2. GtkDropDown
set strings { "Option A" "Option B" "Option C" "Option D" }
set drp [gcl::dropDown -model $strings -enableSearch 1 -onChanged "on_dropdown_changed %W"]

$cbx add $btn_start -side start
$cbx add $drp -side center
$cbx add $btn_end -side end

# 3. Main Layout
set main_box [gcl::vBox -spacing 20]
$main_box add $cbx

set lbl [gcl::label -text "Modern GTK4 Widgets implemented in Gtk4Tcl Stage 9.2" -cssClasses {title-1}]
$main_box add $lbl

$win configure -child $main_box
$win show

gcl::mainLoop
