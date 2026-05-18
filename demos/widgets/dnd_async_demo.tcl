# dnd_async_demo.tcl - Demonstrating Asynchronous Drag and Drop
package require Gtk4Tcl
gcl::init

set win [gcl::window -title "Gtk4Tcl Async DnD" -width 500 -height 400]
set box [gcl::box -orientation vertical -spacing 20 -margin 30]
$win configure -child $box

set title [gcl::label -label "Asynchronous Drag and Drop" -style "label { font-size: 18pt; font-weight: bold; margin-bottom: 10px; }"]
$box add $title

# Source
set src_box [gcl::box -style "box { padding: 20px; background: #34495e; border-radius: 8px; }"]
set src_btn [gcl::button -label "DRAG THIS TEXT" -style "button { font-weight: bold; padding: 10px 20px; }"]
$src_box add $src_btn
$box add $src_box

gcl::dnd::source $src_btn -actions copy -onPrepare {
    return [gtk_ffi::content_provider_new_for_string "Hello from the Async World!"]
}

# Target
set dst_box [gcl::box -style "box { padding: 50px; border: 3px dashed #7f8c8d; background: #ecf0f1; border-radius: 12px; }"]
set dst_lbl [gcl::label -label "DROP ZONE" -style "label { font-size: 14pt; color: #7f8c8d; }"]
$dst_box add $dst_lbl
$box add $dst_box

# Create Async Target
set target_formats [gtk_ffi::content_formats_new {text/plain}]
set target [gcl::dropTargetAsync -formats $target_formats -actions copy]
$target attach $dst_box

set g_type_string [gtk_ffi::gtype string]

$target configure -onDragEnter {
    $dst_box configure -style "box { padding: 50px; border: 3px solid #2980b9; background: #d6eaf8; border-radius: 12px; }"
    return 1 ;# COPY
} -onDragLeave {
    $dst_box configure -style "box { padding: 50px; border: 3px dashed #7f8c8d; background: #ecf0f1; border-radius: 12px; }"
} -onDrop {
    set drop %1
    puts "DEBUG: Drop received! GdkDrop pointer: $drop"
    
    # Start asynchronous read
    gtk_ffi::drop_read_value_async $drop $g_type_string {
        set val {%V}
        puts "DEBUG: Async read completed: $val"
        $dst_lbl configure -label "RECEIVED: $val"
        $dst_box configure -style "box { padding: 50px; border: 3px solid #27ae60; background: #eafaf1; border-radius: 12px; }"
        
        # Conclude the drop operation
        gtk_ffi::call gdk_drop_finish void pointer $drop int 1
    }
    return 1
}

$win show
gcl::mainLoop
