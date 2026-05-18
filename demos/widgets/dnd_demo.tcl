#!/usr/bin/tclsh
# Gtk4Tcl Drag and Drop Final Debug Demo
set auto_path [linsert $auto_path 0 .]
package require Gtk4Tcl 1.1.0
gcl::init

# --- UI Setup ---
set win [gcl::window -title "DnD Final Debug"]
$win defaultSize 600 400
set main_box [gcl::box -orientation vertical -spacing 30 -style "box { padding: 40px; }"]
$win configure -child $main_box

set content_box [gcl::box -orientation horizontal -spacing 50 -halign center]
$main_box add $content_box

# --- SOURCE ---
set src_btn [gcl::button -label "DRAG FROM HERE" -style "button { padding: 20px; font-weight: bold; }"]
$content_box add $src_btn

gcl::dnd::source $src_btn -actions copy -types {text/plain} -onPrepare {
    puts "DEBUG: onPrepare triggered"
    return [gtk_ffi::content_provider_new_for_string "Gtk4Tcl Working!"]
} -onDragBegin {
    puts "DEBUG: onDragBegin"
}

# --- TARGET ---
set dst_box [gcl::box -orientation vertical -spacing 10 -style "box { padding: 40px; border: 3px dashed #bdc3c7; background: #f8f9fa; border-radius: 10px; }"]
set dst_lbl [gcl::label -label "DROP ON ME" -style "label { font-size: 16px; font-weight: bold; color: #7f8c8d; }"]
$dst_box add $dst_lbl
$content_box add $dst_box

# Setup Drop Target with dual format support
gcl::dnd::target $dst_box -actions copy -formatTypes string -preload 1 -onEnter {
    puts "DEBUG: onEnter at %1, %2"
    $dst_box configure -style "box { padding: 40px; border: 3px solid #3498db; background: #ebf5fb; border-radius: 10px; }"
    return 1
} -onLeave {
    puts "DEBUG: onLeave"
    $dst_box configure -style "box { padding: 40px; border: 3px dashed #bdc3c7; background: #f8f9fa; border-radius: 10px; }"
} -onDrop {
    puts "DEBUG: onDrop! Received arg: '%1'"
    set val {%1}
    $dst_lbl configure -label "RECEIVED: $val"
    $dst_box configure -style "box { padding: 40px; border: 3px solid #27ae60; background: #eafaf1; border-radius: 10px; }"
    return 1
}

$win show
