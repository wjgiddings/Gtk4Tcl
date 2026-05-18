#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

set auto_path [linsert $auto_path 0 [pwd]]
package require Gtk4Tcl

puts "Starting Profiler Monitor..."
gcl::profile::start_monitor 500

puts "Creating some widgets..."
set w [gcl::window -title "Profiler Test"]
set b [gcl::box -orientation vertical]
$w configure -child $b

for {set i 0} {$i < 10} {incr i} {
    $b add [gcl::label -text "Label $i"]
}

# Manual malloc test
set p [gcl::malloc 1024 "test_buffer"]
puts "Allocated 1024 bytes at $p"

update
gcl::profile::snapshot
set h [gcl::profile::get_history]
puts "Current Stats: [lindex $h end]"

puts "Freeing manual buffer..."
gcl::free $p

puts "Destroying window..."
$w destroy

update
gcl::profile::snapshot
set h [gcl::profile::get_history]
puts "Final Stats: [lindex $h end]"

gcl::profile::stop_monitor
exit
