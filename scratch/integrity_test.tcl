#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
if {[catch {package require Gtk4Tcl} err]} {
    puts "CRITICAL ERROR: Package loading failed: $err"
    exit 1
}

gcl::init
puts "Package Gtk4Tcl $gcl::LIBRARY_VERSION loaded successfully."

# Test 1: Enum Mappings
set enums {natural_wrap_mode_map icon_size_map position_type_map}
foreach e $enums {
    if {[info exists ::gcl::$e]} {
        puts "PASS: Enum mapping '$e' exists."
    } else {
        puts "FAIL: Enum mapping '$e' is missing!"
    }
}

# Test 2: Widget Property Registration
set widgets {image label entry checkButton scale spinButton}
foreach w $widgets {
    if {[info exists gcl::options($w)]} {
        puts "PASS: Widget '$w' options registered."
    } else {
        puts "FAIL: Widget '$w' options missing!"
    }
}

# Test 3: Constructor Verification
foreach w {dropTarget dragSource} {
    if {[info commands gcl::$w] ne ""} {
        puts "PASS: Command 'gcl::$w' exists."
    } else {
        puts "FAIL: Command 'gcl::$w' missing!"
    }
}

puts "Integrity Check Complete."
