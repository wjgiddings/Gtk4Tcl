set files [glob -nocomplain "demos/games/*.tcl" "demos/graphics/*.tcl" "demos/list/*.tcl" "demos/integration/*.tcl"]
foreach f $files {
    set fd [open $f r]
    set data [read $fd]
    close $fd
    set new_data $data
    
    # Standard replacement
    set count [regsub {source \[file normalize \[file join \[file dirname \[info script\]\] \.\./\.\./src/Gtk4Tcl\.tcl\]\]} $data "set auto_path \[linsert \$auto_path 0 \[file normalize \[file join \[file dirname \[info script\]\] .. ..\]\]\]\npackage require Gtk4Tcl" new_data]
    
    if {$count == 0} {
        # Try flowbox model
        set count [regsub {source \[file join \$dir \.\. src Gtk4Tcl\.tcl\]} $data "set auto_path \[linsert \$auto_path 0 \[file normalize \[file join \$dir ..\]\]\]\npackage require Gtk4Tcl" new_data]
    }
    
    if {$count > 0} {
        set fd [open $f w]
        puts -nonewline $fd $new_data
        close $fd
        puts "Fixed $f"
    }
}
