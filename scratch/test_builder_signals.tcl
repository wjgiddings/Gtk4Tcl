#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl
gcl::init

# Define the handler
proc on_button_clicked {btn_ptr} {
    puts "SIGNAL_RECEIVED: Handler on_button_clicked called with btn_ptr=$btn_ptr"
    # Try to use the exposed ID to change label
    my_label configure -text "Signal Connection Successful!"
}

# Load UI with exposure and connection
puts "Loading UI..."
set wids [gcl::builder -file [file join [file dirname [info script]] builder_test.ui] -expose -connect]

puts "Exposed IDs: [dict keys $wids]"

# Show the window
main_window show

# Programmatically emit signal to test connection
after 1000 {
    puts "Emitting signal..."
    gcl::signalEmit btn_click "clicked"
}

# Auto-exit after test
after 2000 { exit }

gcl::mainLoop
