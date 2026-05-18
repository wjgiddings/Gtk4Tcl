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

# Gtk4Tcl_Spell.tcl - Spellchecking extension for Gtk4Tcl using libspelling-1
# This replaces the manual Enchant implementation with native libspelling support.

namespace eval gcl {
    variable spelling_lib_loaded 0
    variable spelling_checker 0
    array set spelling_adapter {}

    # --- Load libspelling-1 ---
    foreach lib {libspelling-1.so.1 libspelling-1.so} {
        if {![catch {gtk_ffi::dlopen $lib}]} { 
            set spelling_lib_loaded 1
            # Initialize libspelling
            if {[catch {gtk_ffi::call spelling_init void}]} {
                # spelling_init might not be required in all versions
            }
            break 
        }
    }
    
    if {!$spelling_lib_loaded} { 
        puts "WARNING: Could not find libspelling-1. Please ensure it is installed." 
        return
    }

    ## @brief Initializes the spell checker.
    proc spell_init {{lang ""}} {
        variable spelling_checker
        if {$spelling_checker == 0} {
            set spelling_checker [gtk_ffi::call spelling_checker_get_default pointer]
        }
        if {$lang ne ""} {
            gtk_ffi::call spelling_checker_set_language void pointer $spelling_checker string $lang
        }
        return [expr {$spelling_checker != 0}]
    }

    ## @brief Sets the underline style for the spellchecker.
    # @param style One of: none(0), single(1), double(2), wavy(4)
    proc set_spell_underline {wid style} {
        variable spelling_adapter
        variable spell_underline_style
        
        set map {none 0 single 1 double 2 wavy 4 error 4}
        if {[dict exists $map $style]} {
            set val [dict get $map $style]
        } else {
            set val $style
        }
        set spell_underline_style($wid) $val
        
        if {[info exists spelling_adapter($wid)]} {
            set tag [gtk_ffi::call spelling_text_buffer_adapter_get_tag pointer pointer $spelling_adapter($wid)]
            if {$tag != 0} {
                gtk_ffi::set_property $tag "underline" int $val
            }
        }
    }

    ## @brief Enables spell checking for a GtkTextView (or GtkSourceView).
    proc enable_spellchecking {wid {bool 1}} {
        variable spelling_checker
        variable spelling_adapter
        variable spell_underline_style
        
        if {$spelling_checker == 0} { spell_init }
        if {![info exists spell_underline_style($wid)]} { set spell_underline_style($wid) 4 }
        
        set ptr [gcl::get_ptr $wid]
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        
        if {!$bool} {
            if {[info exists spelling_adapter($wid)]} {
                gtk_ffi::call spelling_text_buffer_adapter_set_enabled void pointer $spelling_adapter($wid) bool 0
                # We don't unref here to avoid complexity, just disable
            }
            return
        }
        
        if {![info exists spelling_adapter($wid)]} {
            # Create new adapter
            # Note: libspelling expects GtkSourceBuffer, but usually works with GtkTextBuffer
            set adapter [gtk_ffi::call spelling_text_buffer_adapter_new pointer pointer $buf pointer $spelling_checker]
            set spelling_adapter($wid) $adapter
            
            # Setup suggestions menu
            set menu [gtk_ffi::call spelling_text_buffer_adapter_get_menu_model pointer pointer $adapter]
            gtk_ffi::call gtk_text_view_set_extra_menu void pointer $ptr pointer $menu
            
            # Insert action group for "spelling" actions
            gtk_ffi::call gtk_widget_insert_action_group void pointer $ptr string "spelling" pointer $adapter
            
            # Customize the error tag style (ensure wavy underline)
            set tag [gtk_ffi::call spelling_text_buffer_adapter_get_tag pointer pointer $adapter]
            if {$tag != 0} {
                gtk_ffi::set_property $tag "underline" int $spell_underline_style($wid)
                gtk_ffi::set_property $tag "underline-set" bool 1
                gtk_ffi::set_property $tag "underline-rgba" rgba "red"
            }
        }
        
        gtk_ffi::call spelling_text_buffer_adapter_set_enabled void pointer $spelling_adapter($wid) bool 1
    }

    ## @brief Returns the currently active language.
    proc get_spell_lang {} {
        variable spelling_checker
        if {$spelling_checker == 0} { return "" }
        return [gtk_ffi::call spelling_checker_get_language string pointer $spelling_checker]
    }

    ## @brief Placeholder for manual word check (libspelling handles this automatically in the view)
    proc spell_check_word {word} {
        variable spelling_checker
        if {$spelling_checker == 0} { spell_init }
        return [gtk_ffi::call spelling_checker_check_word bool pointer $spelling_checker string $word]
    }

    ## @brief Placeholder for manual suggestions
    proc spell_suggest {word} {
        variable spelling_checker
        if {$spelling_checker == 0} { spell_init }
        set strv [gtk_ffi::call spelling_checker_list_corrections pointer pointer $spelling_checker string $word]
        if {$strv == 0} { return {} }
        
        set res {}
        set i 0
        while {1} {
            set item [gtk_ffi::get_strv_item $strv $i]
            if {$item eq ""} { break }
            lappend res $item
            incr i
        }
        # In libspelling, corrections list might need freeing with g_strfreev
        gtk_ffi::call g_strfreev void pointer $strv
        return $res
    }
}
