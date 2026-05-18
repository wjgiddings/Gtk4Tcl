# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright 2026 William Giddings <gtk4tcl@gmail.com>
# 
# This program is free software; you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation; either version 3 of the License, or
# (at your option) any later version.
# 
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# 
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
# MA 02110-1301, USA.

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
                set formats [gtk_ffi::content_formats_new $v]
            } elseif {$o eq "-formatTypes"} {
                set gtype [gtk_ffi::gtype [lindex $v 0]]
                # Also create formats for potential async usage or future-proofing
                set formats [gtk_ffi::content_formats_new_for_type $v]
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
