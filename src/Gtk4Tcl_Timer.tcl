# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_Timer.tcl - GLib Monotonic Timer Support
# This module provides a high-level wrapper around GTimer.

namespace eval gcl {
    
    ## @brief Creates a new timer object.
    proc timer {args} {
        # Create a new GLib timer (calls g_timer_new)
        set ptr [gcl::normalize_ptr [gtk_ffi::call g_timer_new pointer]]
        if {$ptr == 0 || $ptr eq "0x0000000000000000"} {
            error "Timer Error: Failed to create GTimer"
        }
        set id "timer$ptr"
        
        # Register as a pseudo-widget for command dispatch
        gcl::create_widget_command $id $ptr timer
        
        return $id
    }

    ## @brief Internal dispatcher for timer commands
    proc timer_cmd {wid ptr cmd args} {
        ::switch -- $cmd {
            "start" {
                gtk_ffi::call g_timer_start void pointer $ptr
                return ""
            }
            "stop" {
                gtk_ffi::call g_timer_stop void pointer $ptr
                return ""
            }
            "continue" {
                gtk_ffi::call g_timer_continue void pointer $ptr
                return ""
            }
            "elapsed" {
                # g_timer_elapsed returns double (seconds)
                # signature: gdouble g_timer_elapsed(GTimer *timer, gulong *microseconds)
                return [gtk_ffi::call g_timer_elapsed double pointer $ptr pointer 0]
            }
            "free" - "delete" - "destroy" {
                gtk_ffi::call g_timer_destroy void pointer $ptr
                unset -nocomplain ::gcl::ptr_to_cmd($ptr)
                rename ::$wid ""
                return ""
            }
            "class" {
                return "timer"
            }
            "pointer" {
                return $ptr
            }
            default {
                error "Timer Command Error: Unknown sub-command '$cmd' for timer object"
            }
        }
    }
}
