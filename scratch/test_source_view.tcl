# Test sourceView widget creation and file loading
set auto_path [linsert $auto_path 0 [file normalize [pwd]]]
package require Gtk4Tcl

gcl::init

puts "1. Creating window..."
set win [gcl::window -title "SourceView Test" -width 600 -height 500]

puts "2. Creating scrolled window..."
set sw [gcl::scrolledWindow -hexpand 1 -vexpand 1]
$win add $sw

puts "3. Creating sourceView widget..."
if {[catch {
    set txt [gcl::sourceView -showLineNumbers 1 -autoIndent 1 -scheme "oblivion" -language "gcl" -editable 0]
} err]} {
    puts "Error creating sourceView: $err"
    exit 1
}
puts "sourceView created successfully. Command: $txt"
$sw add $txt

puts "4. Loading a file..."
set fpath [file join "demos" "widgets" "quick_rich_text.tcl"]
if {[catch {
    $txt load $fpath
} err]} {
    puts "Error loading file: $err"
    exit 1
}
puts "File loaded successfully!"

puts "5. Reading buffer content to verify it loaded..."
set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer [$txt pointer]]
set iter_start [gcl::malloc 80]
set iter_end [gcl::malloc 80]
gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf pointer $iter_start
gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $iter_end
set content [gtk_ffi::call gtk_text_buffer_get_text string pointer $buf pointer $iter_start pointer $iter_end bool 0]
gcl::free $iter_start
gcl::free $iter_end

puts "Loaded content length: [string length $content]"
if {[string length $content] > 0} {
    puts "First 100 characters of loaded content:\n[string range $content 0 100]"
} else {
    puts "WARNING: Content is empty!"
}

puts "6. Showing window..."
$win show

puts "7. Successful run!"
exit 0
