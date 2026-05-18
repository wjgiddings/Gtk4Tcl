#!/usr/bin/tclsh
set filename "src/Gtk4Tcl_Widgets.tcl"
set fp [open $filename r]
set line_no 1
set in_if 0
while {[gets $fp line] != -1} {
    # Simple check: does elseif exist on this line?
    if {[regexp {\melseif\M} $line]} {
        # Is there a } before it on the same line or previous?
        if {![regexp {\}\s*elseif} $line]} {
             puts "SUSPICIOUS at line $line_no: $line"
        }
    }
    incr line_no
}
close $fp
