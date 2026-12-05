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

puts "GType for filelist: [gtk_ffi::gtype filelist]"
set target [gcl::dropTarget -gtype [gtk_ffi::gtype filelist] -actions copy]
$target attach $drop_box
$target configure -onDrop {
    set files {%1}
    puts "Files dropped: $files"
    if {[llength $files] > 0} {
        $log configure -text "Dropped [llength $files] files:\n[join $files \n]" -style "opacity: 1.0; color: #2ecc71;"
    } else {
        $log configure -text "No files found in drop payload. List is empty." -style "color: #e74c3c;"
    }
    return 1
}

$win show
gcl::mainLoop
