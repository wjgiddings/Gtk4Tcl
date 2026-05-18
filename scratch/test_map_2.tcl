set typeName "GtkProgressBar"
set gclType [string tolower [string range $typeName 3 end]]
set map { textview text checkbutton checkButton togglebutton toggleButton combobox comboBox spinbutton spinButton progressbar progressBar scrolledwindow scrolledWindow colorbutton colorButton fontbutton fontButton linkbutton linkButton headerbar headerBar actionbar actionBar infobar infoBar searchbar searchBar searchentry search Entry passwordentry passwordEntry levelbar levelBar stackswitcher stackSwitcher flowbox flowBox listbox listBox aspectframe aspectFrame popovermenubar menuBar }
puts "gclType: $gclType"
puts "Exists: [dict exists $map $gclType]"
if {[dict exists $map $gclType]} { 
    set res [dict get $map $gclType]
    puts "Result: $res"
}
