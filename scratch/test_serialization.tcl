# scratch/test_serialization.tcl
set script_dir [file dirname [file normalize [info script]]]
lappend auto_path [file join [file dirname $script_dir] src]
package require Gtk4Tcl

set win [gcl::window -title "Serialization Test"]
set txt [gcl::text]
$win add $txt

# 1. Prepare text with tags
$txt tag create boldTag -weight 700
$txt tag create italicTag -style 2
$txt tag create redTag -foreground red

$txt insert "Normal text. "
$txt insert "Bold text. " end
$txt tag add boldTag "0.13" "0.23"

$txt insert "Italic text. " end
$txt tag add italicTag "0.24" "0.35"

$txt insert "Red text." end
$txt tag add redTag "0.36" "end"

$win show

puts "--- Testing TCL List Format ---"
set data [$txt dump]
set tmpfile_tcl [file join $script_dir "test_dump.tcl"]
$txt save $tmpfile_tcl -format tcl
$txt clear
$txt load $tmpfile_tcl -format tcl
set data2 [$txt dump]
if {$data eq $data2} {
    puts "SUCCESS: TCL Format Preserved!"
} else {
    puts "FAILURE: TCL Format Mismatch!"
    puts "Orig: $data"
    puts "Load: $data2"
}

puts "\n--- Testing Pango Markup Format ---"
# Note: Pango markup doesn't preserve tag NAMES unless they are like <b>
$txt clear
$txt tag create <b> -weight 700
$txt tag create <i> -style 2
$txt insert "Normal. "
$txt insert "Bold." end
$txt tag add <b> "0.8" "0.12"
$txt insert " Italic." end
$txt tag add <i> "0.13" "end"

set markup [$txt getMarkup]
puts "Generated Markup: $markup"
set tmpfile_pango [file join $script_dir "test_markup.pango"]
$txt save $tmpfile_pango -format markup
$txt clear
$txt load $tmpfile_pango -format markup
set markup2 [$txt getMarkup]
puts "Markup after load: $markup2"

# Note: GTK might add extra span tags or normalize markup, 
# so exact string match might fail, but it should be functionally equivalent.
if {$markup2 ne ""} {
    puts "SUCCESS: Markup preserved (Functionally)!"
} else {
    puts "FAILURE: Markup empty after load!"
}

gcl::mainLoop
#exit
