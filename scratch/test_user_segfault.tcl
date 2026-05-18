package require Gtk4Tcl
gcl::init
set win [gcl::window -title "Maximize Test"]
# Using %w to refer to the parent window
set btn [gcl::button -text "Maximize Parent" -onClicked { 
    puts "Button clicked! Parent window: %w"
    %w maximize
} ]
$win add $btn
$win show
puts "Window shown. Waiting for button click..."
after 1000 {
    puts "Simulating click..."
    gtk_ffi::call g_signal_emit_by_name void pointer [$btn pointer] string "clicked"
}
after 2000 { exit }
gcl::mainLoop
