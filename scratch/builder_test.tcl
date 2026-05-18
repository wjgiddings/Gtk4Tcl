lappend auto_path [pwd]
package require Gtk4Tcl

# --- Signal Handlers ---

proc on_reset {args} {
    puts "Resetting UI..."
    intensity_scale set 0
    status_entry clear
    status_label configure -label "System Reset"
}

proc on_switch_toggle {ptr state args} {
    puts "Master Switch: $state"
    set sensitive [expr {$state ? 1 : 0}]
    intensity_scale configure -sensitive $sensitive
    status_entry configure -sensitive $sensitive
    
    if {$state} {
        busy_spinner start
        status_label configure -label "System Online"
    } else {
        busy_spinner stop
        status_label configure -label "System Offline"
    }
    # Return 0 to allow default handler if needed
    return 0
}

proc on_scale_changed {args} {
    set val [intensity_scale get]
    set fraction [expr {$val / 100.0}]
    progress_bar configure -fraction $fraction
    status_label configure -label "Intensity at [format %.0f $val]%"
}

proc on_entry_changed {args} {
    set text [status_entry get]
    if {$text eq ""} { set text "System Online" }
    status_label configure -label "Status: $text"
}

# --- Main Initialization ---

set ui_file "scratch/test.ui"
puts "Loading $ui_file with auto-connection..."

# -expose: Maps XML IDs (window, btn_refresh, intensity_scale, etc.) to Tcl commands
# -connect: Automatically connects XML <signal> tags to the procs defined above
gcl::builder -file $ui_file -expose -connect

# Initial UI setup using the exposed commands
busy_spinner start
window show

puts "Showcase ready. Widgets exposed as global commands: window, header, btn_refresh, intensity_scale, progress_bar, status_entry, status_label, busy_spinner."

# Start event loop
after 2000 { exit 0 }
gcl::mainLoop
