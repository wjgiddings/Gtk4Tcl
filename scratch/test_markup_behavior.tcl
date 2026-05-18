# scratch/test_markup_behavior.tcl
lappend auto_path [file join [pwd] src]
package require Gtk4Tcl

set win [gcl::window -title "Markup Behavior Test"]
set txt [gcl::text -useMarkup 1]
$win add $txt

puts "--- Case 1: Plain Text Insertion (with -useMarkup 1) ---"
$txt insert "<b><i>literal string</i></b>\n"
set dump1 [$txt dump]
set markup1 [$txt getMarkup]
puts "Dump: $dump1"
puts "Markup: $markup1"

puts "\n--- Case 2: Markup Insertion via insertMarkup ---"
$txt insertMarkup "<u><s>underlined and struck</s></u>\n"
set dump2 [$txt dump]
set markup2 [$txt getMarkup]
puts "Dump: $dump2"
puts "Markup: $markup2"

puts "\n--- Case 3: Mixed content ---"
$txt insert "Normal <b>Bold</b> Normal\n"
set markup3 [$txt getMarkup]
puts "Markup: $markup3"

$win show
gcl::mainLoop
