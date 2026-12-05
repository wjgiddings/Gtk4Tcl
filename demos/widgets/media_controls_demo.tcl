set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: GtkMediaControls & GtkVideo ---

set win [gcl::window -title "GtkMediaControls Demo" -width 600 -height 450]
set main_box [gcl::vBox -spacing 10 -margin 15]

# Find a local video recording to load
set script_dir [file dirname [info script]]
set video_path [file normalize [file join $script_dir .. recordings recording_1781367729.mp4]]

if {![file exists $video_path]} {
    puts "Warning: Sample video not found at $video_path. Loading fallback title..."
}

# 1. Create a GtkVideo widget and load the video
set vid [gcl::video -file $video_path -autoplay 1]
$main_box add $vid -expand 1 -fill 1

# 2. Retrieve GtkVideo's underlying GtkMediaStream pointer
set video_ptr [$vid pointer]
set stream_ptr [gtk_ffi::call gtk_video_get_media_stream pointer pointer $video_ptr]

if {$stream_ptr != 0} {
    # 3. Create MediaControls and bind to the stream
    set mct [gcl::mediaControls -mediaStream $stream_ptr]
    $main_box add $mct -expand 0 -fill 0
    puts "✓ Bound GtkMediaControls to GtkMediaStream ($stream_ptr)"
} else {
    $main_box add [gcl::label -text "Failed to retrieve Media Stream pointer" -style "color: red;"]
}

$win configure -child $main_box
$win show
gcl::mainLoop
