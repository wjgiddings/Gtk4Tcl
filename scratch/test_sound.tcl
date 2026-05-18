source [file normalize [file join [file dirname [info script]] ../src/Gtk4Tcl.tcl]]
gcl::init
# Play a short 440Hz sine wave (0.1s)
set pipeline [gtk_ffi::call gst_parse_launch pointer string "audiotestsrc wave=sine freq=440 num-buffers=10 ! audioconvert ! autoaudiosink" pointer 0]
if {$pipeline != 0} {
    puts "Playing beep..."
    gtk_ffi::call gst_element_set_state int pointer $pipeline int 4 ;# GST_STATE_PLAYING
    after 200 {
        gtk_ffi::call gst_element_set_state int pointer $pipeline int 1 ;# GST_STATE_NULL
        gtk_ffi::call g_object_unref void pointer $pipeline
        puts "Done."
        exit
    }
} else {
    puts "Failed to create pipeline"
    exit
}
vwait forever
