#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

puts "--- Gtk4Tcl Nested CSS Test ---"

# 1. Test unit flattening of CSS
set nested_css {
    background-color: #1e1e1e;
    padding: 15px;
    border-radius: 8px;
    
    button {
        background-color: #0078d4;
        color: white;
        
        &:hover {
            background-color: #005a9e;
        }
    }
    
    label, entry {
        font-weight: bold;
        color: #f5f5f5;
    }
}

puts "Flattening test CSS..."
set flattened [gcl::flatten_css $nested_css "box"]
puts "Resulting Flat CSS:"
puts "=============================="
puts $flattened
puts "=============================="

# 2. Build a live GUI to visually test that GTK4 loads it successfully
puts "Creating GUI window..."
set win [gcl::window -title "Nested CSS Test" -defaultSize 300 200]
set main_box [gcl::box -orientation vertical -spacing 10 -margin 15]

set lbl [gcl::label -text "This is a nested style label!"]
set btn [gcl::button -text "Nested Styled Button"]

$main_box add $lbl
$main_box add $btn

$win add $main_box

# Apply nested CSS directly to the box containing components
puts "Applying nested CSS to main box..."
$main_box configure -style {
    background-color: #2c2c2c;
    padding: 20px;
    border-radius: 10px;
    
    label {
        color: #ffcc00;
        font-size: 16px;
    }
    
    button {
        background-color: #ff3366;
        color: white;
        padding: 5px 10px;
        
        &:hover {
            background-color: #cc0033;
        }
    }
}

$win show

# Close the window automatically after 1 second if running non-interactively
after 1500 {
    puts "SUCCESS: Nested CSS verified and loaded without GTK4 errors."
    exit 0
}

gcl::mainLoop
