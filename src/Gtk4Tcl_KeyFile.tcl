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

# Gtk4Tcl_KeyFile.tcl - GLib KeyFile (INI) Support
# This module provides a high-level wrapper around GKeyFile.

namespace eval gcl {
    
    ## @brief Creates a new keyFile object.
    set commands(keyFile) {load save get set groups keys hasGroup hasKey removeGroup removeKey free}
    proc keyFile {args} {
        set ptr [gtk_ffi::call g_key_file_new pointer]
        set id "keyFile$ptr"
        
        # Register as a pseudo-widget for command dispatch
        gcl::create_widget_command $id $ptr keyFile
        
        if {[llength $args] > 0} {
            set cmd [lindex $args 0]
            if {$cmd eq "load"} {
                $id load [lindex $args 1]
            }
        }
        
        return $id
    }

    ## @brief Internal dispatcher for keyFile commands
    proc keyFile_cmd {wid ptr cmd args} {
        ::switch -- $cmd {
            "load" {
                set file [lindex $args 0]
                set err [gcl::malloc 8]
                set res [gtk_ffi::call g_key_file_load_from_file bool pointer $ptr string $file int 0 pointer $err]
                if {!$res} {
                    set err_ptr [gtk_ffi::peek $err 0 pointer]
                    if {$err_ptr != 0} {
                        set msg [gtk_ffi::peek $err_ptr 8 string]
                        gcl::free $err
                        error "KeyFile Error: $msg"
                    }
                }
                gcl::free $err
                return $res
            }
            "save" - "write" {
                set file [lindex $args 0]
                set err [gcl::malloc 8]
                # g_key_file_save_to_file (GKeyFile *key_file, const gchar *filename, GError **error)
                set res [gtk_ffi::call g_key_file_save_to_file bool pointer $ptr string $file pointer $err]
                if {!$res} {
                    set err_ptr [gtk_ffi::peek $err 0 pointer]
                    if {$err_ptr != 0} {
                        set msg [gtk_ffi::peek $err_ptr 8 string]
                        gcl::free $err
                        error "KeyFile Save Error: $msg"
                    }
                }
                gcl::free $err
                return $res
            }
            "get" {
                # Usage: get group key ?type? OR get comment
                if {[llength $args] == 1 && [lindex $args 0] eq "comment"} {
                    set err [gcl::malloc 8]
                    set res [gtk_ffi::call g_key_file_get_comment string pointer $ptr pointer 0 pointer 0 pointer $err]
                    gcl::free $err
                    return $res
                }
                set group [lindex $args 0]
                set key [lindex $args 1]
                set type [expr {[llength $args] > 2 ? [lindex $args 2] : "string"}]
                set err [gcl::malloc 8]
                
                ::switch -- $type {
                    "int" - "integer" {
                        set res [gtk_ffi::call g_key_file_get_integer int pointer $ptr string $group string $key pointer $err]
                    }
                    "bool" - "boolean" {
                        set res [gtk_ffi::call g_key_file_get_boolean bool pointer $ptr string $group string $key pointer $err]
                    }
                    "double" - "float" {
                        set res [gtk_ffi::call g_key_file_get_double double pointer $ptr string $group string $key pointer $err]
                    }
                    default {
                        set res [gtk_ffi::call g_key_file_get_string string pointer $ptr string $group string $key pointer $err]
                    }
                }
                
                # Check error
                set err_ptr [gtk_ffi::peek $err 0 pointer]
                if {$err_ptr != 0} {
                    # Key or group not found is often not a hard error in config files, 
                    # but we should handle it. 
                    # For now, return empty if not found.
                    gcl::free $err
                    return ""
                }
                gcl::free $err
                return $res
            }
            "set" {
                # Usage: set group key value ?type? OR set comment -value val
                if {[lindex $args 0] eq "comment"} {
                    set val ""
                    foreach {o v} [lrange $args 1 end] { if {$o eq "-value"} { set val $v } }
                    set err [gcl::malloc 8]
                    gtk_ffi::call g_key_file_set_comment bool pointer $ptr pointer 0 pointer 0 string $val pointer $err
                    gcl::free $err
                    return ""
                }
                set group [lindex $args 0]
                set key [lindex $args 1]
                set val [lindex $args 2]
                set type [expr {[llength $args] > 3 ? [lindex $args 3] : "string"}]
                
                ::switch -- $type {
                    "int" - "integer" {
                        gtk_ffi::call g_key_file_set_integer void pointer $ptr string $group string $key int $val
                    }
                    "bool" - "boolean" {
                        gtk_ffi::call g_key_file_set_boolean void pointer $ptr string $group string $key bool $val
                    }
                    "double" - "float" {
                        gtk_ffi::call g_key_file_set_double void pointer $ptr string $group string $key double $val
                    }
                    default {
                        gtk_ffi::call g_key_file_set_string void pointer $ptr string $group string $key string $val
                    }
                }
                return ""
            }
            "groups" {
                set len_ptr [gcl::malloc 8]
                set res_ptr [gtk_ffi::call g_key_file_get_groups pointer pointer $ptr pointer $len_ptr]
                set len [gtk_ffi::peek $len_ptr 0 int64]
                set groups {}
                for {set i 0} {$i < $len} {incr i} {
                    lappend groups [gtk_ffi::get_strv_item $res_ptr $i]
                }
                # g_strfreev
                gtk_ffi::call g_strfreev void pointer $res_ptr
                gcl::free $len_ptr
                return $groups
            }
            "keys" {
                set group [lindex $args 0]
                set len_ptr [gcl::malloc 8]
                set err [gcl::malloc 8]
                set res_ptr [gtk_ffi::call g_key_file_get_keys pointer pointer $ptr string $group pointer $len_ptr pointer $err]
                
                set err_ptr [gtk_ffi::peek $err 0 pointer]
                if {$err_ptr != 0 || $res_ptr == 0} {
                    gcl::free $len_ptr; gcl::free $err
                    return {}
                }
                
                set len [gtk_ffi::peek $len_ptr 0 int64]
                set keys {}
                for {set i 0} {$i < $len} {incr i} {
                    lappend keys [gtk_ffi::get_strv_item $res_ptr $i]
                }
                gtk_ffi::call g_strfreev void pointer $res_ptr
                gcl::free $len_ptr; gcl::free $err
                return $keys
            }
            "comment" {
                set group [lindex $args 0]
                set key [lindex $args 1]
                set err [gcl::malloc 8]
                set res [gtk_ffi::call g_key_file_get_comment string pointer $ptr string $group string $key pointer $err]
                gcl::free $err
                return $res
            }
            "setComment" {
                set group [lindex $args 0]
                set key [lindex $args 1]
                set val [lindex $args 2]
                set err [gcl::malloc 8]
                gtk_ffi::call g_key_file_set_comment bool pointer $ptr string $group string $key string $val pointer $err
                gcl::free $err
                return ""
            }
            "hasGroup" {
                return [gtk_ffi::call g_key_file_has_group bool pointer $ptr string [lindex $args 0]]
            }
            "hasKey" {
                set group [lindex $args 0]; set key [lindex $args 1]
                set err [gcl::malloc 8]
                set res [gtk_ffi::call g_key_file_has_key bool pointer $ptr string $group string $key pointer $err]
                gcl::free $err
                return $res
            }
            "removeGroup" {
                set group [lindex $args 0]
                set err [gcl::malloc 8]
                gtk_ffi::call g_key_file_remove_group bool pointer $ptr string $group pointer $err
                gcl::free $err
                return ""
            }
            "removeKey" {
                set group [lindex $args 0]; set key [lindex $args 1]
                set err [gcl::malloc 8]
                gtk_ffi::call g_key_file_remove_key bool pointer $ptr string $group string $key pointer $err
                gcl::free $err
                return ""
            }
            "free" - "delete" - "destroy" {
                gtk_ffi::call g_key_file_unref void pointer $ptr
                rename ::$wid ""
                return ""
            }
            "pointer" {
                return $ptr
            }
        }
    }
}
