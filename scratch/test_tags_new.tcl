# set auto_path [linsert $auto_path 0 [file join [pwd] src]]
# package require Gtk4Tcl

# Alternatively, just source the files for testing if not installed
source src/Gtk4Tcl.tcl

# Create a text widget
set win [gcl::window -title "Tag Test" -defaultSize {400 300}]
set scr [gcl::scrolledWindow -parent $win]
set txt [gcl::text -parent $scr -markup 1]

# Add some text
$txt tag create bold -weight bold
$txt tag create red -foreground red
$txt tag create blue -foreground blue

$txt insert "Hello " end
$txt insert "World" end
$txt tag apply 0.6 0.11 {bold red}
$txt insert "!\n" end

# Test tag get
set tags [$txt tag get 0.7]
puts "Tags at 0.7: $tags"

# Test tag remove (multi)
$txt tag remove 0.6 0.11 {red}
set tags_after [$txt tag get 0.7]
puts "Tags after removing 'red': $tags_after"

# Test tag apply (without -tags)
$txt tag apply 0.0 0.5 {blue bold}
puts "Tags at 0.1: [$txt tag get 0.1]"

# Test tag clear
puts "Tag names before clear: [$txt tag names]"
$txt tag clear
puts "Tag names after clear: [$txt tag names]"

# Exit after test
after 1000 { exit }
# gtk::main # Not needed for simple test if we exit
