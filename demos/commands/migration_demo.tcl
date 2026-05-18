#!/usr/bin/tclsh
# Gtk4Tcl Demo: Migration & Future-Proofing
# Demonstrates linting and deprecation tracking.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

puts ">>> Running Environment Audit..."
gcl::lint

puts "\n>>> Demonstrating Deprecation Warning..."
set win [gcl::window -title "Migration Demo"]
set box [gcl::box -orientation vertical -spacing 10]
$win add $box

# Using a deprecated option '-stock'
set img [gcl::image -stock "gtk-apply"]
$box add $img

puts "\n>>> Checking internal deprecation list: $::gcl::deprecation_list"

# gcl::version -all
$win show
gcl::mainLoop
