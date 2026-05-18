package require Gtk4Tcl

set txt [gcl::text -useMarkup 1]

set win [gcl::window -title ABC]
$win add $txt
$win show

$txt insertMarkup "<h1>Header 1</h1>\n"
$txt insertMarkup "<h2>Header 2</h2>\n"
$txt insertMarkup "<h3>Header 3</h3>\n"
$txt insertMarkup "<h4>Header 4</h4>\n"


$txt insert "ABCSD AAAsass\n" 2.0 

puts [$txt getMarkup]
