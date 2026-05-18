#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl
gcl::init

namespace eval my_ns {
    proc on_button_clicked {btn} {
        puts "SIGNAL_RECEIVED (NAMESPACE): btn=$btn"
        if {[$btn type] eq "button"} {
            puts "SUCCESS: Namespace handler called correctly!"
        }
    }
}

# Load UI with namespace prefix
puts "Loading UI with prefix '::my_ns::'..."
gcl::builder -file [file join [file dirname [info script]] builder_test.ui] -expose -connect ::my_ns::

# Show the window
main_window show

# Programmatically emit signal
after 500 { gcl::signalEmit btn_click "clicked" }
after 1000 { exit }

gcl::mainLoop
