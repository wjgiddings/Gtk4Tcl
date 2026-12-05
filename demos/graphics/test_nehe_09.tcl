package require Gtk4Tcl
gcl::init

# override glArea to prevent GUI and manually call on_realize and on_render
namespace eval gcl {
    rename glArea real_glArea
    proc glArea {args} {
        return "glarea"
    }
}
source glarea_nehe_09.tcl

# We need to stub make_current and other area methods
proc glarea {cmd args} {
    if {$cmd eq "make_current"} { return }
}

puts "Running on_realize..."
# We can't really call on_realize because it calls real GL functions that require a context.
# But if the error was a syntax or evaluation error... wait, we need to know the error!
