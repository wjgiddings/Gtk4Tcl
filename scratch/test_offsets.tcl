source src/Gtk4Tcl.tcl

set win [gcl::window -title "Offset Test"]
set txt [gcl::text -parent $win]

$txt insert "The quick brown fox jumps over the lazy dog."

# Move cursor to 'brown' (inside)
$txt setCursor 0.11

puts "Cursor at: [$txt index insert]"
puts "wordStart: [$txt index wordStart]"
puts "wordEnd: [$txt index wordEnd]"
puts "lineStart: [$txt index lineStart]"
puts "lineEnd: [$txt index lineEnd]"

# Select 'quick'
$txt select set 0.4 0.9
puts "selectionStart: [$txt index selectionStart]"
puts "selectionEnd: [$txt index selectionEnd]"

exit
