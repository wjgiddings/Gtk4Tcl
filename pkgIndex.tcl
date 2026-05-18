# Tcl package index file, version 1.1

if {[file exists [file join $dir src]]} {
    set path [file join $dir src]
} else {
    set path $dir
}

package ifneeded gtk4tcl 1.1.0 [list load [file join $path gtk4tcl.so] Gtk4tcl]
package ifneeded Gtk4Tcl 1.1.0 [list source [file join $path Gtk4Tcl.tcl]]
