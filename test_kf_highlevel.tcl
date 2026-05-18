# test_kf_highlevel.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] src]]]
package require Gtk4Tcl
gcl::init

puts "Creating KeyFile..."
set kf [gcl::keyFile]
puts "Object: $kf"

puts "Setting values..."
$kf set Group1 Key1 "Hello Gtk4Tcl"
$kf set Group1 Key2 12345 int
$kf set Group2 Key1 3.14159 double
$kf set Group2 Key2 1 bool

puts "Saving to test.ini..."
$kf save test.ini

puts "Groups: [$kf groups]"
puts "Keys in Group1: [$kf keys Group1]"

puts "Getting values..."
puts "Key1: [$kf get Group1 Key1]"
puts "Key2: [$kf get Group1 Key2 int]"
puts "Key3: [$kf get Group2 Key1 double]"
puts "Key4: [$kf get Group2 Key2 bool]"

$kf free
puts "Done."
