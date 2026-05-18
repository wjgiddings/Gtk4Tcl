# Diagnostic test for full rich text showcase
lappend auto_path .
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

puts "1. Creating window..."
set win [gcl::window -title "Test" -width 500 -height 400]

puts "2. Creating box..."
set box [gcl::box -orientation vertical -spacing 10 -margin 15]
$win add $box

puts "3. Creating label with custom style..."
set lbl [gcl::label -text "<b>Rich Text Showcase</b>" -useMarkup 1 -style "label { font-size: 1.5em; }"]
$box add $lbl

puts "4. Creating scrolled window with custom style..."
set sw [gcl::scrolledWindow -hexpand 1 -vexpand 1 -style "scrolledwindow { border: 1px solid #ccc; border-radius: 5px; }"]
$box add $sw

puts "5. Creating text widget..."
set tv [gcl::text -wrapMode word -leftMargin 15 -rightMargin 15 -pixelsAboveLines 5]
$sw add $tv

puts "6. Creating tags..."
$tv tag create "title" -scale 1.8 -weight bold -foreground "#2c3e50"
$tv tag create "accent" -foreground "#e74c3c" -weight bold
$tv tag create "italic" -style italic
$tv tag create "underline" -underline 1
$tv tag create "strike" -strikethrough 1
$tv tag create "center" -justification center
$tv tag create "code" -font "monospace" -background "#f8f9fa" -pixelsAboveLines 10 -pixelsBelowLines 10
puts "Tags created successfully."

puts "7. Inserting text with tags..."
$tv insert "Welcome to Gtk4Tcl 0.9.0 Beta!\n\n" "title"
$tv insert "This demo showcases "
$tv insert "Rich Text Tags" "accent"
$tv insert " which are now fully stable.\n\n"

$tv insert "Typography Features:\n" "accent"
$tv insert "- Italicized text for emphasis.\n" "italic"
$tv insert "- Underlined text for links or importance.\n" "underline"
$tv insert "- Strikethrough text for deletions.\n" "strike"
$tv insert "\n"

$tv insert "Centered Content Example:\n" "center"
$tv insert "This line is centered using the -justification tag property.\n\n" "center"

$tv insert "Code Snippet Example:\n" "accent"
$tv insert "  set win [gcl::window -title \"Hello\"]\n  $win show\n" "code"

$tv insert "\nAll properties like -leftMargin, -pixelsAboveLines, and -scale are now correctly handled via the GtkTextTag API."
puts "Text inserted successfully."

puts "8. Creating footer button..."
$box add [gcl::button -text "Close Application" -onClicked { exit }]

puts "9. Showing window..."
$win show

puts "10. Successful run!"
exit 0
