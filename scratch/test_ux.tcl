set auto_path [linsert $auto_path 0 [file normalize [pwd]]]
package require Gtk4Tcl
gcl::init

puts "1. Creating window..."
set win [gcl::window -title "Test" -width 300 -height 200]

puts "2. Creating editableLabel..."
if {[catch {
    set elbl [gcl::editableLabel -text "Hello"]
    puts "   Success: editableLabel created: $elbl"
} err]} {
    puts "   Error: $err"
}

puts "3. Creating emojiChooser..."
if {[catch {
    set emo [gcl::emojiChooser]
    puts "   Success: emojiChooser created: $emo"
    set btn [gcl::button -text "Test Button"]
    $win add $btn
    gtk_ffi::call gtk_widget_set_parent void pointer [$emo pointer] pointer [$btn pointer]
    puts "   Success: emojiChooser parented successfully!"
} err]} {
    puts "   Error: $err"
}

puts "4. Creating shortcutsWindow..."
if {[catch {
    set swin [gcl::shortcutsWindow]
    puts "   Success: shortcutsWindow created: $swin"
} err]} {
    puts "   Error: $err"
}

puts "Done testing."
exit 0
