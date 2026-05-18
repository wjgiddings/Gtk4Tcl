package require gtk4tcl
gtk_ffi::call gtk_init void
set btn [gtk_ffi::call gtk_button_new_with_label pointer string "Hello"]
set win [gtk_ffi::call gtk_window_new pointer]
puts "Calling set_child... win:$win btn:$btn"
gtk_ffi::call gtk_window_set_child void pointer $win pointer $btn
puts "Done"
gtk_ffi::call gtk_window_present void pointer $win
# Simple loop
while {1} {
    gtk_ffi::call g_main_context_iteration int pointer 0 int 0
}
