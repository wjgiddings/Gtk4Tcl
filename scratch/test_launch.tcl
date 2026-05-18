# Test launching quick_rich_text.tcl from Gtk4Tcl_Dashboard in the same process
set auto_path [linsert $auto_path 0 [file normalize [pwd]]]
package require Gtk4Tcl

# Register callbacks BEFORE sourcing the dashboard so they exist in the event loop!
after 1000 {
    puts "--- PROGRAMMATIC TRIGGER: Launching widgets/quick_rich_text.tcl ---"
    flush stdout
    launch_demo widgets/quick_rich_text.tcl
}

after 3000 {
    puts "--- PROGRAMMATIC EXIT ---"
    flush stdout
    ::gcl::real_exit 0
}

# Now source the dashboard, which will block and run the event loop
source Gtk4Tcl_Dashboard.tcl
