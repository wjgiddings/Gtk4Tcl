# demos/integration/dnd_filelist_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "DnD FileList Demo" -width 400 -height 300 -onClose { exit }]
set box [gcl::box -orientation vertical -spacing 20 -style "padding: 20px;"]
$win add $box

$box add [gcl::label -text "<b>Drag files from your file manager here</b>" -useMarkup 1]

set drop_box [gcl::box -style "background: #2c3e50; border: 2px dashed #34495e; border-radius: 10px; min-height: 150px;"]
$box add $drop_box -expand 1 -fill 1

set log [gcl::label -text "Drop results will appear here" -style "opacity: 0.7;"]
$box add $log

# Setup the drop target
# In GTK4, for file drops, we use GdkFileList
set target [gcl::dropTargetAsync -formats {text/uri-list} -actions copy]
$target attach $drop_box

$target configure -onDrop {
    set drop %1
    puts "Drop received! Querying GdkFileList..."
    
    # GdkFileList is often the high-level type for text/uri-list
    gtk_ffi::drop_read_value_async $drop [gtk_ffi::gtype filelist] {
        set files %V
        puts "Files dropped: $files"
        if {[llength $files] > 0} {
            $log configure -text "Dropped [llength $files] files:\n[join $files \n]" -style "opacity: 1.0; color: #2ecc71;"
        } else {
            $log configure -text "No files found in drop payload." -style "color: #e74c3c;"
        }
        gtk_ffi::call gdk_drop_finish void pointer $drop int 1
    }
}

$win show
gcl::mainLoop
