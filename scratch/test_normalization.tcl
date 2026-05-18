set auto_path [list [pwd] {*}$auto_path]
package require Gtk4Tcl
gcl::init

# Create a progress bar using the constructor (camelCase)
set p1 [gcl::progressBar]
puts "P1 Type: [$p1 type]"

# Now try to wrap a pointer to see if the map works
set ptr [$p1 pointer]
# We'll call _wrap_pointer manually if possible
set cmd [gcl::_wrap_pointer $ptr]
puts "Wrapped Cmd: $cmd"
puts "Wrapped Type: [$cmd type]"

if {[$cmd type] eq "progressBar"} {
    puts "SUCCESS: Type normalized correctly"
} else {
    puts "FAILURE: Type remains [$cmd type]"
}

exit
