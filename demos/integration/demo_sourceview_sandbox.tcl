#REF: demo_sourceview_sandbox.tcl
#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

# Load Gtk4Tcl
lappend auto_path .
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

# Initialize
gcl::init

# Create Window
set win [gcl::window -title "GtkSourceView Sandbox" -width 800 -height 600]

# Create Box
set box [gcl::vBox -spacing 5]
$win add $box

# Create ScrolledWindow
set scr [gcl::scrolledWindow -hexpand 1 -vexpand 1]
$box add $scr

# Create SourceView
set src [gcl::sourceView -showLineNumbers 1 -highlightCurrentLine 1 -autoIndent 1 -monospace 1 -hexpand 1 -vexpand 1]
$scr add $src

# Load Tcl Language
if {[$src loadLanguage "tcl"]} {
    puts "Tcl syntax highlighting loaded."
} else {
    puts "Warning: Tcl language definition not found."
}

# Add some sample Tcl code
$src set {
# Gtk4Tcl SourceView Demo
package require Gtk4Tcl

proc hello {} {
    puts "Hello, GtkSourceView!"
    set x 10
    if {$x > 5} {
        puts "x is large"
    }
}

hello
}

# Status Label
set lbl [gcl::label -text "SourceView Active - Tcl Highlighting Enabled"]
$box add $lbl

# Show Window
$win show

# Main Loop
gcl::mainLoop

puts "FINALIZATION & PREVIEW"
