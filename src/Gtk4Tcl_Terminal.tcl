# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

#REF: Gtk4Tcl_Terminal.tcl
# Modular Terminal extension for Gtk4Tcl (VTE)

namespace eval gcl {
    # --- Terminal Widget Constructor ---
    proc terminal {args} { 
        if {[gcl::is_windows]} {
            error "gcl::terminal is not supported on Windows (VTE requires Unix PTYs)."
        }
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
