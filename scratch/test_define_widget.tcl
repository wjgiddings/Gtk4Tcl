#!/usr/bin/tclsh
set auto_path [linsert $auto_path 0 [pwd]]
package require Gtk4Tcl
gcl::init

gcl::defineWidget testRow {} {
    set b [gcl::box]
    return [list $b [dict create foo 1]]
}

set res [gcl::testRow]
puts "Result: '$res'"
puts "Length: [llength $res]"
exit
