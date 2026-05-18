#!/usr/bin/env tclsh
# GclDevel_Gtk4Tcl_BUILDER_SHOWCASE.tcl
# Showcase for GtkBuilder signal auto-connection and ID exposure.

set scriptDir [file dirname [file normalize [info script]]]
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Signal Handlers ---
# These are automatically connected to the XML <signal handler="..."> attributes
# because of the -connect flag in gcl::builder.

proc on_reset {args} {
    puts "Resetting UI..."
    intensity_scale set 0
    status_entry clear
    status_label configure -text "System Reset"
}

proc on_switch_toggle {ptr state args} {
    puts "Master Switch: $state"
    set sensitive [expr {$state ? 1 : 0}]
    intensity_scale configure -sensitive $sensitive
    status_entry configure -sensitive $sensitive
    
    if {$state} {
        busy_spinner start
        status_label configure -text "System Online"
    } else {
        busy_spinner stop
        status_label configure -text "System Offline"
    }
    return 0
}

proc on_scale_changed {args} {
    set val [intensity_scale get]
    set fraction [expr {$val / 100.0}]
    progress_bar configure -fraction $fraction
    status_label configure -text "Intensity at [format %.0f $val]%"
}

proc on_entry_changed {args} {
    set text [status_entry get]
    if {$text eq ""} { set text "System Online" }
    status_label configure -text "Status: $text"
}

# --- Main Initialization ---

set baseDir [file dirname [file normalize [info script]]]
set ui_file [file join $baseDir .. assets showcase.ui]
if {![file exists $ui_file]} {
    puts "Error: UI file not found at $ui_file"
    exit 1
}

# -expose: Maps XML IDs (window, intensity_scale, etc.) to Tcl commands in global namespace
# -connect: Automatically connects XML signals to matching Tcl procs
gcl::builder -file $ui_file -expose -connect

# Initial UI state using the newly created Tcl commands (exposed from XML IDs)
busy_spinner start
window show

puts "Gtk4Tcl Builder Showcase Ready."
puts "Interaction: Master Switch toggles availability; Scale controls Progress; Entry updates Status."

gcl::mainLoop
