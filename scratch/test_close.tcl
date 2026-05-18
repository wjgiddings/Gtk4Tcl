set auto_path [linsert $auto_path 0 [file normalize [pwd]]]
package require Gtk4Tcl
gcl::init
set win [gcl::window -title "Test Close" -width 400 -height 300]
set swin [gcl::shortcutsWindow]
rename $swin .swin

# Intercept close-request to hide instead of destroy
gtk_ffi::signal_connect [.swin pointer] "close-request" {pointer} [list apply {{win} {
    puts "close-request intercepted for shortcutsWindow!"
    gtk_ffi::call gtk_widget_set_visible void pointer $win bool 0
    return 1
}} [.swin pointer]]

set btn [gcl::button -text "Show Shortcuts" -onClicked {
    .swin present
}]
$win add $btn
$win show
gcl::mainLoop
