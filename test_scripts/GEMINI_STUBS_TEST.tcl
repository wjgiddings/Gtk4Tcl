#REF: Gtk4Tcl_Stubs.tcl
#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

package require Gtk4Tcl

# Initialize the Gtk4Tcl toolkit
::gcl::init

# Create the main top-level window
set win [::gcl::window -title "Gtk4Tcl Simple Entry" -defaultSize {400 150}]

# Create a vertical layout container
set box [::gcl::box -orientation $::gcl::const::ORIENTATION_VERTICAL -spacing 12 -margin 15]

# Create a text entry field with a placeholder
set myEntry [::gcl::entry -placeholder "Type something here..."]

# Create a button that fetches the current content of the entry widget
set myButton [::gcl::button -label "Submit" -onClicked {
    set current_text [$myEntry get]
    puts "User entered: $current_text"
}]

# Pack the widgets into the vertical layout container
$box add $myEntry
$box add $myButton

# Assign the container box as the child of the main window
$win configure -child $box

# ==========================================================================
# FINALIZATION & PREVIEW
# ==========================================================================
$win show
::gcl::mainLoop
