# Gtk4Tcl_Debug.tcl - Introspection and debugging subsystem for Gtk4Tcl
# Copyright 2026 William Giddings <gtk4tcl@gmail.com>

package provide Gtk4Tcl::Debug 1.2.4

namespace eval ::gtk4tcl::debug {
    # Variable to enable/disable FFI tracing
    variable verbose 0

    ## @brief Check if the handle (Tcl widget name or raw pointer) is a valid GObject.
    proc is_valid {handle} {
        set ptr [::gcl::get_ptr $handle]
        if {![string is entier -strict $ptr]} {
            # Attempt to parse hexadecimal strings
            if {[string match -nocase "0x*" $ptr]} {
                set ptr [expr {$ptr}]
            } else {
                return 0
            }
        }
        return [::gtk_ffi::is_valid_gobject $ptr]
    }

    ## @brief Retrieve the GObject type name for a handle.
    proc typeof {handle} {
        if {![is_valid $handle]} {
            return ""
        }
        set ptr [::gcl::get_ptr $handle]
        if {[string match -nocase "0x*" $ptr]} { set ptr [expr {$ptr}] }
        return [::gtk_ffi::get_type_name $ptr]
    }

    ## @brief List all properties, their types, flags, and current values.
    proc properties {handle} {
        if {![is_valid $handle]} {
            error "invalid or destroyed object handle: $handle"
        }
        set ptr [::gcl::get_ptr $handle]
        if {[string match -nocase "0x*" $ptr]} { set ptr [expr {$ptr}] }
        return [::gtk_ffi::get_properties $ptr]
    }

    ## @brief List all signals for a given handle.
    proc signals {handle} {
        if {![is_valid $handle]} {
            error "invalid or destroyed object handle: $handle"
        }
        set ptr [::gcl::get_ptr $handle]
        if {[string match -nocase "0x*" $ptr]} { set ptr [expr {$ptr}] }
        return [::gtk_ffi::get_signals $ptr]
    }

    ## @brief Inspect raw layout of a structured value like GdkRGBA or GtkAllocation.
    proc inspect_struct {handle struct_type} {
        set ptr [::gcl::get_ptr $handle]
        if {![string is entier -strict $ptr]} {
            if {[string match -nocase "0x*" $ptr]} {
                set ptr [expr {$ptr}]
            } else {
                error "invalid struct pointer: $handle"
            }
        }
        return [::gtk_ffi::inspect_struct $ptr $struct_type]
    }

    ## @brief Enables or disables the GTK interactive debugger (Inspector).
    ## @param enable Optional boolean to set the debugger state. Defaults to 1 (enable).
    proc interactive {{enable 1}} {
        if {![string is boolean -strict $enable]} {
            error "expected boolean value but got \"$enable\""
        }
        set val [expr {$enable ? 1 : 0}]
        ::gtk_ffi::call gtk_window_set_interactive_debugging void bool $val
    }
}
