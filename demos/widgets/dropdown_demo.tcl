#!/usr/bin/tclsh
# demos/widgets/dropdown_demo.tcl
# Premium demonstration of GtkDropDown with modern CSS and search integration.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Premium DropDown Demo" -width 400 -height 300]

# Modern Dark Theme CSS
gcl::apply_css $win "
    window { background-color: #1e1e2e; }
    label { color: #cdd6f4; font-family: 'Outfit', sans-serif; font-size: 14px; }
    dropdown { 
        background-color: #313244; 
        color: #cdd6f4; 
        border-radius: 8px;
        padding: 8px;
        border: 1px solid #45475a;
        transition: all 0.2s ease;
    }
    dropdown:hover {
        border-color: #89b4fa;
        background-color: #45475a;
    }
    popover {
        background-color: #1e1e2e;
        border: 1px solid #45475a;
        border-radius: 12px;
        padding: 4px;
    }
    listview {
        background-color: transparent;
    }
    listitem {
        padding: 8px 12px;
        border-radius: 6px;
        color: #cdd6f4;
    }
    listitem:selected {
        background-color: #89b4fa;
        color: #1e1e2e;
    }
"

set box [gcl::box -orientation vertical -spacing 20 -margin 30]
$win add $box

$box add [gcl::label -text "<b>Select Fruit Category</b>" -useMarkup 1]

set items {Apple Banana Cherry Date Elderberry Fig Grape Honeydew Kiwi Lemon Mango Nectarine Orange Papaya Quince Raspberry Strawberry Tangerine Ugli}

set drp [gcl::dropDown -model $items -enableSearch 1 -onChanged {
    set sel [%W get_selected_string]
    puts "User selected: $sel"
    $lbl_status configure -text "Selection: <span color='#89b4fa'>$sel</span>"
}]

$box add $drp

set lbl_status [gcl::label -text "Selection: <i>None</i>" -useMarkup 1]
$box add $lbl_status

$box add [gcl::button -text "Reset Selection" -onClicked {
    $drp configure -selected 0
}]

$win show
gcl::mainLoop
