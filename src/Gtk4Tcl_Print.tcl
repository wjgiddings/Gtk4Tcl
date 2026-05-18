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

# Gtk4Tcl_Print.tcl - Native Printing Support for Gtk4Tcl
# This module provides a high-level wrapper around GtkPrintOperation and GtkPrintContext.

namespace eval gcl {
    variable print_ops {}

    ## @brief Creates a new print operation object.
    proc print_operation {args} {
        set op [gtk_ffi::call gtk_print_operation_new pointer]
        set id "printOp$op"
        
        # Initialize default settings
        set settings [gtk_ffi::call gtk_print_settings_new pointer]
        gtk_ffi::call gtk_print_settings_set_printer void pointer $settings string "Print to File"
        gtk_ffi::call gtk_print_operation_set_print_settings void pointer $op pointer $settings
        
        # Configure robustness flags
        gtk_ffi::call gtk_print_operation_set_use_full_page void pointer $op bool 1
        gtk_ffi::call gtk_print_operation_set_embed_page_setup void pointer $op bool 1
        gtk_ffi::call gtk_print_operation_set_allow_async void pointer $op bool 0
        
        # Register as a pseudo-widget for command dispatch
        gcl::create_widget_command $id $op printOperation
        
        if {[llength $args] > 0} {
            $id configure {*}$args
        }
        
        return $id
    }

    ## @brief Runs the print operation.
    # @param wid The printOperation command.
    # @param action One of: print_dialog, print, preview, export.
    # @param parent_win Optional parent window command.
    proc print_operation_run {wid action {parent_win ""}} {
        set ptr [gcl::get_ptr $wid]
        set parent_ptr 0
        if {$parent_win ne ""} { set parent_ptr [gcl::get_ptr $parent_win] }
        
        set action_map {print_dialog 0 print 1 preview 2 export 3 dialog 0}
        set action_val 0
        if {[dict exists $action_map $action]} {
            set action_val [dict get $action_map $action]
        }
        
        set error [gcl::malloc 8]
        set res [gtk_ffi::call gtk_print_operation_run int pointer $ptr int $action_val pointer $parent_ptr pointer 0]
        
        # Check result (GTK_PRINT_OPERATION_RESULT_ERROR = 0, APPLY = 1, CANCEL = 2, IN_PROGRESS = 3)
        if {$res == 0} {
            set err_ptr [gtk_ffi::peek $error 0 pointer]
            if {$err_ptr != 0} {
                set msg [gtk_ffi::peek $err_ptr 8 string] ;# GError->message
                puts stderr "Print Error: $msg"
            }
        }
        gcl::free $error
        return $res
    }
}

namespace eval gcl {
    variable _print_sig_map
    set _print_sig_map(begin-print) {pointer}
    set _print_sig_map(draw-page) {pointer int}
    set _print_sig_map(end-print) {pointer}

    ## @brief Internal dispatcher for print signals
    proc print_signal_callback {ptr script args} {
        set op_ptr $ptr
        set ctx_ptr [lindex $args 0]
        
        # Get Cairo context from PrintContext
        set cr [gtk_ffi::call gtk_print_context_get_cairo_context pointer pointer $ctx_ptr]
        
        if {$cr == 0} {
            puts stderr "Error: Received NULL Cairo context for printing."
            return
        }
        
        # Prepare substitutions
        set map [list %0 $op_ptr %1 $ctx_ptr %2 $cr]
        if {[llength $args] > 1} {
            lappend map %p [lindex $args 1] ;# page_nr
        }
        
        set final_script [string map $map $script]
        if {[catch {uplevel #0 $final_script} res]} {
            puts stderr "Print Signal Error: $res"
        }
        return $res
    }
}
