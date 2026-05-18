set auto_path [linsert $auto_path 0 [file normalize [pwd]]]
package require Gtk4Tcl
gcl::init

set win [gcl::window -title "Test program" -width 400 -height 300]

puts "Creating GtkShortcutsWindow..."
set swin [gcl::shortcutsWindow -title "Keyboard Shortcuts Help"]
rename $swin .swin

# Intercept close-request to hide instead of destroy
gtk_ffi::signal_connect [.swin pointer] "close-request" {pointer} [list apply {{win} {
    puts "close-request intercepted!"
    gtk_ffi::call gtk_widget_set_visible void pointer $win bool 0
    return 1
}} [.swin pointer]] bool

puts "Creating Section..."
set sec_gtype [gtk_ffi::call gtk_shortcuts_section_get_type long]
set sec_ptr [gtk_ffi::call g_object_new pointer long $sec_gtype pointer 0]
gtk_ffi::call g_object_set void pointer $sec_ptr string "title" string "General Shortcuts" string "section-name" string "main" pointer 0

# Add section to window
gtk_ffi::call gtk_shortcuts_window_add_section void pointer [.swin pointer] pointer $sec_ptr

puts "Creating Group..."
set grp_gtype [gtk_ffi::call gtk_shortcuts_group_get_type long]
set grp_ptr [gtk_ffi::call g_object_new pointer long $grp_gtype pointer 0]
gtk_ffi::call g_object_set void pointer $grp_ptr string "title" string "Navigation" pointer 0

# Add group to section using gtk_widget_set_parent
gtk_ffi::call gtk_widget_set_parent void pointer $grp_ptr pointer $sec_ptr

puts "Creating Shortcut 1..."
set sc_gtype [gtk_ffi::call gtk_shortcuts_shortcut_get_type long]
set sc_ptr [gtk_ffi::call g_object_new pointer long $sc_gtype pointer 0]
gtk_ffi::call g_object_set void pointer $sc_ptr string "title" string "Close Application" string "accelerator" string "Escape" pointer 0

# Add shortcut to group
gtk_ffi::call gtk_widget_set_parent void pointer $sc_ptr pointer $grp_ptr

puts "Creating Shortcut 2..."
set sc_ptr2 [gtk_ffi::call g_object_new pointer long $sc_gtype pointer 0]
gtk_ffi::call g_object_set void pointer $sc_ptr2 string "title" string "Toggle Picker" string "accelerator" string "<Ctrl>p" pointer 0
gtk_ffi::call gtk_widget_set_parent void pointer $sc_ptr2 pointer $grp_ptr

set btn [gcl::button -text "Show Shortcuts" -onClicked {
    .swin present
}]
$win add $btn
$win show
gcl::mainLoop
