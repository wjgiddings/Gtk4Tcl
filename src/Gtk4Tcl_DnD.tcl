# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_DnD.tcl - High-level Drag and Drop API
namespace eval gcl::dnd {
    variable action_map {
        copy 1
        move 2
        link 4
        ask 8
        all 7
    }

    proc actions_to_int {actions} {
        variable action_map
        set res 0
        foreach a $actions {
            if {[dict exists $action_map $a]} {
                set res [expr {$res | [dict get $action_map $a]}]
            }
        }
        return $res
    }

    proc source {target args} {
        set filtered_args {}
        foreach {o v} $args {
            if {$o eq "-actions"} {
                lappend filtered_args $o [actions_to_int $v]
            } elseif {$o eq "-types"} {
                # Filter out -types as it's handled via signals or properties
            } else {
                lappend filtered_args $o $v
            }
        }
        set ds [gcl::dragSource {*}$filtered_args]
        $ds attach $target
        return $ds
    }

    proc target {target args} {
        set filtered_args {}
        set formats 0
        set gtype 0
        set actions 0
        set preload 0
        foreach {o v} $args {
            if {$o eq "-types"} {
                # MIME type list: create content formats and default gtype to string
                # so GtkDropTarget can deserialize the payload into a GValue.
                set formats [gtk_ffi::content_formats_new $v]
                if {$gtype == 0} {
                    set gtype [gtk_ffi::gtype string]
                }
            } elseif {$o eq "-formatTypes"} {
                set gtype [gtk_ffi::gtype [lindex $v 0]]
                # Also create formats for potential async usage or future-proofing
                set formats [gtk_ffi::content_formats_new_for_type $v]
            } elseif {$o eq "-gtype"} {
                set gtype [gtk_ffi::gtype $v]
            } elseif {$o eq "-actions"} {
                set actions [actions_to_int $v]
            } elseif {$o eq "-preload"} {
                set preload $v
            } else {
                lappend filtered_args $o $v
            }
        }
        
        # Pass construct-only properties to the constructor
        set dt [gcl::dropTarget -gtype $gtype -actions $actions -formats $formats -preload $preload {*}$filtered_args]
        $dt attach $target
        return $dt
    }
}
