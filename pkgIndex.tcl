# Tcl package index file, version 1.1

if {[file exists [file join $dir src]]} {
    set path [file join $dir src]
} else {
    set path $dir
}

package ifneeded gtk4tcl 1.2.4 [list load [file join $path "gtk4tcl[info sharedlibextension]"] Gtk4tcl]
package ifneeded Gtk4Tcl 1.2.4 [list source [file join $path Gtk4Tcl.tcl]]
package ifneeded Gtk4Tcl::Debug 1.2.4 [list source [file join $path Gtk4Tcl_Debug.tcl]]
package ifneeded json_shell 1.0 [list source [file join $path packages json_shell_utils.tcl]]
package ifneeded spreadsheet_engine 1.0 [list source [file join $path packages spreadsheet_engine.tcl]]
