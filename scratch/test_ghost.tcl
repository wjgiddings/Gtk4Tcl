# Test Ghost Dispatcher
set dir [file normalize [file dirname [info script]]]
source [file join $dir .. src Gtk4Tcl.tcl]

puts "Testing Ghost Dispatcher..."

# Call gcl::glArea - should trigger loading of Gtk4Tcl_GL.tcl
if {[catch {set gla [gcl::glArea -widthRequest 100 -heightRequest 100]} err]} {
    puts "FAILED to create glArea: $err"
} else {
    puts "SUCCESS: Created glArea $gla"
}

# Call gcl::math::identity - should trigger loading (though already loaded by glArea)
if {[catch {set id [gcl::math::identity]} err]} {
    puts "FAILED to call math::identity: $err"
} else {
    puts "SUCCESS: math::identity returned $id"
}

# Check if GL constants are now available
if {[info exists ::GL_COLOR_BUFFER_BIT]} {
    puts "SUCCESS: GL_COLOR_BUFFER_BIT is $::GL_COLOR_BUFFER_BIT"
} else {
    puts "FAILED: GL_COLOR_BUFFER_BIT not found"
}

exit 0
