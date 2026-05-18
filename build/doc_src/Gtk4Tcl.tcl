// Gtk4Tcl - A modern GTK4 bridge for Tcl.
// Copyright 2026 William Giddings <gtk4tcl@gmail.com>
// 
// This program is free software; you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation; either version 3 of the License, or
// (at your option) any later version.
// 
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
// 
// You should have received a copy of the GNU General Public License
// along with this program; if not, write to the Free Software
// Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
// MA 02110-1301, USA.
//REF: Gtk4Tcl.tcl
package provide Gtk4Tcl 1.1.0
// Require dependencies
set gcl_modulePath [file dirname [info script]]
if {[file exists [file join $gcl_modulePath gtk4tcl.so]]} {
    load [file join $gcl_modulePath gtk4tcl.so] Gtk4tcl
} else {
    package require gtk4tcl 1.0
}
// Source modules in the prescribed order
// Sourcing outside namespace eval to avoid nesting gcl::gcl
source [file join $gcl_modulePath Gtk4Tcl_Data.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Config.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Core.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Widgets.tcl]
source [file join $gcl_modulePath Gtk4Tcl_DnD.tcl]
source [file join $gcl_modulePath Gtk4Tcl_List.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Builder.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Theme.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Profile.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Lint.tcl]
// Auto-initialize on package load
gcl::init
// --- End of File ---

