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

#REF: Gtk4Tcl_Terminal.tcl
# Modular Terminal extension for Gtk4Tcl (VTE)

namespace eval gcl {
    # --- Terminal Widget Constructor ---
    proc terminal {args} { 
        # Ensure VTE library is loaded
        _ensure_vte_loaded
        
        set ptr [gtk_ffi::call vte_terminal_new pointer]
        set cmd [gcl::new_id term]
        gcl::create_widget_command $cmd $ptr terminal
        $cmd configure {*}$args
        return $cmd 
    }

    # --- Internal Helpers ---

    ## @brief Ensures VTE library is loaded.
    proc _ensure_vte_loaded {} {
        if {[info exists ::gtk_ffi::vte_loaded]} return
        
        # Load VTE library (Try GTK4 version first)
        set found 0
        foreach lib {libvte-2.91-gtk4.so.0 libvte-2.91-gtk4.so libvte-2.91.so.0} {
            if {![catch {gtk_ffi::dlopen $lib}]} { 
                set found 1
                break 
            }
        }

        if {!$found} {
            error "Gtk4Tcl Error: VTE library not found. Please install libvte-2.91-gtk4-0."
        }
        
        set ::gtk_ffi::vte_loaded 1
    }

    ## @brief Implementation of terminal-specific subcommands.
    proc terminal_cmd {cmd ptr sub args} {
        ::switch -- $sub {
            "spawn" {
                # spawn ?workingDir? ?argv? ?env?
                set workingDir [expr {[llength $args] > 0 ? [lindex $args 0] : ""}]
                set argv_list [expr {[llength $args] > 1 ? [lindex $args 1] : "/bin/bash"}]
                
                # Note: Handling argv/envv in raw FFI is tricky without a C-side helper.
                # We'll use a specialized helper if available in the C bridge.
                if {[catch {gtk_ffi::terminal_spawn $ptr $workingDir $argv_list} err]} {
                     puts "Terminal Error: Async spawn failed - $err"
                }
            }
            "feed" {
                set text [lindex $args 0]
                gtk_ffi::call vte_terminal_feed void pointer $ptr string $text int [string length $text]
            }
            "copy" {
                gtk_ffi::call vte_terminal_copy_clipboard void pointer $ptr
            }
            "paste" {
                gtk_ffi::call vte_terminal_paste_clipboard void pointer $ptr
            }
            "selectAll" {
                gtk_ffi::call vte_terminal_select_all void pointer $ptr
            }
        }
    }
}
