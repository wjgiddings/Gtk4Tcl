#REF: Gtk4Tcl.tcl
package provide Gtk4Tcl 0.9.0

# Require dependencies
set gcl_modulePath [file dirname [info script]]
if {[file exists [file join $gcl_modulePath gtk4tcl.so]]} {
    load [file join $gcl_modulePath gtk4tcl.so] Gtk4tcl
} else {
    package require gtk4tcl 1.0
}

# Source modules in the prescribed order
# Sourcing outside namespace eval to avoid nesting gcl::gcl
source [file join $gcl_modulePath Gtk4Tcl_Data.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Config.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Core.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Widgets.tcl]
source [file join $gcl_modulePath Gtk4Tcl_List.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Builder.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Theme.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Profile.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Lint.tcl]

# Auto-initialize on package load
gcl::init

# --- End of File ---
