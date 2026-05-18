#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl
gcl::init

# Test Case 1: Prefixed handlers
proc my_app_on_button_clicked {btn} {
    puts "SIGNAL_RECEIVED (PREFIXED): btn=$btn type=[$btn type]"
    # Note: btn should now be a GCL command name like 'gcl_btn1', not a raw pointer!
    
    if {[$btn type] eq "button"} {
        puts "SUCCESS: Marshalling resolved pointer to GCL command '$btn'"
        my_label configure -text "Command Received: $btn"
    } else {
        puts "FAILURE: Marshalling returned raw pointer or incorrect type"
    }
}

# Load UI with exposure and connection with prefix 'my_app_'
puts "Loading UI with prefix 'my_app_'..."
set wids [gcl::builder -file [file join [file dirname [info script]] builder_test.ui] -expose -connect my_app_]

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
