# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_KeyFile.tcl - GLib KeyFile (INI) Support
# This module provides a high-level wrapper around GKeyFile.

namespace eval gcl {
    
    ## @brief Creates a new keyFile object.
    set commands(keyFile) {load save write get set groups keys hasGroup hasKey removeGroup removeKey free delete destroy class clear has remove comment setComment}
    
    proc _default_filename {} {
        set script [info script]
        if {$script ne ""} {
            set appName [file rootname [file tail $script]]
        } else {
            set appName "app"
        }
        return "${appName}.ini"
    }
    
    proc keyFile {args} {
        set ptr [gcl::normalize_ptr [gtk_ffi::call g_key_file_new pointer]]
        set id "keyFile$ptr"
        
        # Register as a pseudo-widget for command dispatch
        gcl::create_widget_command $id $ptr keyFile
        
        set default_file [gcl::_default_filename]
        set ::gcl::kf_file($ptr) $default_file
        
        if {[llength $args] > 0} {
            set cmd [lindex $args 0]
            if {$cmd eq "load"} {
                set file [lindex $args 1]
                if {$file eq ""} { set file $default_file }
                $id load $file
            } elseif {$cmd eq "new"} {
                # Gnocl keyFile new doesn't load a file immediately
            } else {
                # Could be positional/legacy load filename directly (e.g. keyFile prefs.ini)
                $id load $cmd
            }
        }
        
        return $id
    }

    ## @brief Internal dispatcher for keyFile commands
    proc keyFile_cmd {wid ptr cmd args} {
        ::switch -- $cmd {
            "load" {
                set file [lindex $args 0]
                if {$file eq ""} {
                    set file $::gcl::kf_file($ptr)
                } else {
                    set ::gcl::kf_file($ptr) $file
                }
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
                if {$file eq ""} {
                    set file $::gcl::kf_file($ptr)
                }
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
                set gnocl_subcommands {double integer boolean string value comment groups keys startgroup}
                set first [lindex $args 0]
                
                if {[llength $args] == 0} {
                    # No subcommand or options -> return the entire keyfile data as a string
                    # g_key_file_to_data (GKeyFile *key_file, gsize *length, GError **error)
                    set len_ptr [gcl::malloc 8]
                    set err [gcl::malloc 8]
                    set data [gtk_ffi::call g_key_file_to_data string pointer $ptr pointer $len_ptr pointer $err]
                    gcl::free $len_ptr
                    gcl::free $err
                    return $data
                }
                
                # Check if first arg is a Gnocl subcommand or starts with '-' (option)
                if {[lsearch -exact $gnocl_subcommands $first] != -1 || [string match "-*" $first]} {
                    # Gnocl syntax!
                    if {[string match "-*" $first]} {
                        set subcmd "value"
                        set opts $args
                    } else {
                        set subcmd $first
                        set opts [lrange $args 1 end]
                    }
                    
                    set group ""
                    set key ""
                    set locale ""
                    set list_sep ""
                    
                    foreach {opt val} $opts {
                        ::switch -- $opt {
                            "-group" { set group $val }
                            "-key" { set key $val }
                            "-locale" { set locale $val }
                            "-list" { set list_sep $val }
                        }
                    }
                    
                    ::switch -- $subcmd {
                        "groups" {
                            return [$wid groups]
                        }
                        "keys" {
                            return [$wid keys $group]
                        }
                        "startgroup" {
                            set grps [$wid groups]
                            return [lindex $grps 0]
                        }
                        "comment" {
                            set err [gcl::malloc 8]
                            set cmd_args [list g_key_file_get_comment string pointer $ptr]
                            if {$group eq ""} { lappend cmd_args pointer 0 } else { lappend cmd_args string $group }
                            if {$key eq ""} { lappend cmd_args pointer 0 } else { lappend cmd_args string $key }
                            lappend cmd_args pointer $err
                            set res [gtk_ffi::call {*}$cmd_args]
                            gcl::free $err
                            return $res
                        }
                        "integer" - "boolean" - "double" - "string" - "value" {
                            set err [gcl::malloc 8]
                            if {$locale ne "" && ($subcmd eq "string" || $subcmd eq "value")} {
                                set res [gtk_ffi::call g_key_file_get_locale_string string pointer $ptr string $group string $key string $locale pointer $err]
                            } else {
                                ::switch -- $subcmd {
                                    "integer" {
                                        set res [gtk_ffi::call g_key_file_get_integer int pointer $ptr string $group string $key pointer $err]
                                    }
                                    "boolean" {
                                        set res [gtk_ffi::call g_key_file_get_boolean bool pointer $ptr string $group string $key pointer $err]
                                    }
                                    "double" {
                                        set res [gtk_ffi::call g_key_file_get_double double pointer $ptr string $group string $key pointer $err]
                                    }
                                    default {
                                        set res [gtk_ffi::call g_key_file_get_string string pointer $ptr string $group string $key pointer $err]
                                    }
                                }
                            }
                            
                            set err_ptr [gtk_ffi::peek $err 0 pointer]
                            if {$err_ptr != 0} {
                                gcl::free $err
                                return ""
                            }
                            gcl::free $err
                            
                            if {$list_sep ne ""} {
                                return [split $res $list_sep]
                            }
                            return $res
                        }
                    }
                } else {
                    # Gtk4Tcl positional syntax!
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
                    
                    set err_ptr [gtk_ffi::peek $err 0 pointer]
                    if {$err_ptr != 0} {
                        gcl::free $err
                        return ""
                    }
                    gcl::free $err
                    return $res
                }
            }
            "set" {
                set gnocl_subcommands {double integer boolean string value comment separator}
                set first [lindex $args 0]
                
                if {[lsearch -exact $gnocl_subcommands $first] != -1} {
                    # Gnocl syntax!
                    set subcmd $first
                    set opts [lrange $args 1 end]
                    
                    set group ""
                    set key ""
                    set locale ""
                    set list_sep ""
                    set val ""
                    
                    foreach {opt v} $opts {
                        ::switch -- $opt {
                            "-group" { set group $v }
                            "-key" { set key $v }
                            "-locale" { set locale $v }
                            "-list" { set list_sep $v }
                            "-value" { set val $v }
                        }
                    }
                    
                    ::switch -- $subcmd {
                        "comment" {
                            set err [gcl::malloc 8]
                            set cmd_args [list g_key_file_set_comment bool pointer $ptr]
                            if {$group eq ""} { lappend cmd_args pointer 0 } else { lappend cmd_args string $group }
                            if {$key eq ""} { lappend cmd_args pointer 0 } else { lappend cmd_args string $key }
                            lappend cmd_args string $val pointer $err
                            gtk_ffi::call {*}$cmd_args
                            gcl::free $err
                            return ""
                        }
                        "separator" {
                            return ""
                        }
                        "integer" - "boolean" - "double" - "string" - "value" {
                            if {$locale ne "" && ($subcmd eq "string" || $subcmd eq "value")} {
                                gtk_ffi::call g_key_file_set_locale_string void pointer $ptr string $group string $key string $locale string $val
                            } else {
                                ::switch -- $subcmd {
                                    "integer" {
                                        gtk_ffi::call g_key_file_set_integer void pointer $ptr string $group string $key int $val
                                    }
                                    "boolean" {
                                        set bool_val 0
                                        if {$val eq "true" || $val == 1 || $val eq "yes" || $val eq "on"} { set bool_val 1 }
                                        gtk_ffi::call g_key_file_set_boolean void pointer $ptr string $group string $key bool $bool_val
                                    }
                                    "double" {
                                        gtk_ffi::call g_key_file_set_double void pointer $ptr string $group string $key double $val
                                    }
                                    default {
                                        if {$list_sep ne "" && [llength $val] > 1} {
                                            set val [join $val $list_sep]
                                        }
                                        gtk_ffi::call g_key_file_set_string void pointer $ptr string $group string $key string $val
                                    }
                                }
                            }
                            return ""
                        }
                    }
                } else {
                    # Gtk4Tcl positional syntax!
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
                            set bool_val 0
                            if {$val eq "true" || $val == 1 || $val eq "yes" || $val eq "on"} { set bool_val 1 }
                            gtk_ffi::call g_key_file_set_boolean void pointer $ptr string $group string $key bool $bool_val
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
            "has" {
                set group ""
                set key ""
                foreach {opt val} $args {
                    ::switch -- $opt {
                        "-group" { set group $val }
                        "-key" { set key $val }
                    }
                }
                if {$group ne "" && $key ne ""} {
                    set err [gcl::malloc 8]
                    set res [gtk_ffi::call g_key_file_has_key bool pointer $ptr string $group string $key pointer $err]
                    gcl::free $err
                    return $res
                } elseif {$group ne ""} {
                    return [gtk_ffi::call g_key_file_has_group bool pointer $ptr string $group]
                }
                return 0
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
            "remove" {
                set subcmd [lindex $args 0]
                set opts [lrange $args 1 end]
                
                if {$subcmd eq "group"} {
                    set group [lindex $opts 0]
                    set key ""
                    foreach {opt val} [lrange $opts 1 end] {
                        if {$opt eq "-key"} { set key $val }
                    }
                    set err [gcl::malloc 8]
                    if {$key ne ""} {
                        gtk_ffi::call g_key_file_remove_key bool pointer $ptr string $group string $key pointer $err
                    } else {
                        gtk_ffi::call g_key_file_remove_group bool pointer $ptr string $group pointer $err
                    }
                    gcl::free $err
                    return ""
                } elseif {$subcmd eq "comment"} {
                    set group [lindex $opts 0]
                    set key ""
                    foreach {opt val} [lrange $opts 1 end] {
                        if {$opt eq "-key"} { set key $val }
                    }
                    set err [gcl::malloc 8]
                    set cmd_args [list g_key_file_set_comment bool pointer $ptr]
                    if {$group eq ""} { lappend cmd_args pointer 0 } else { lappend cmd_args string $group }
                    if {$key eq ""} { lappend cmd_args pointer 0 } else { lappend cmd_args string $key }
                    lappend cmd_args pointer 0 pointer $err
                    gtk_ffi::call {*}$cmd_args
                    gcl::free $err
                    return ""
                }
                return ""
            }
            "class" {
                return "keyfile"
            }
            "clear" {
                gtk_ffi::call g_key_file_unref void pointer $ptr
                set new_ptr [gcl::normalize_ptr [gtk_ffi::call g_key_file_new pointer]]
                if {[info exists ::gcl::kf_file($ptr)]} {
                    set ::gcl::kf_file($new_ptr) $::gcl::kf_file($ptr)
                    unset ::gcl::kf_file($ptr)
                }
                unset -nocomplain ::gcl::ptr_to_cmd($ptr)
                rename ::$wid ""
                gcl::create_widget_command $wid $new_ptr keyFile
                return ""
            }
            "free" - "delete" - "destroy" {
                gtk_ffi::call g_key_file_unref void pointer $ptr
                unset -nocomplain ::gcl::ptr_to_cmd($ptr)
                unset -nocomplain ::gcl::kf_file($ptr)
                rename ::$wid ""
                return ""
            }
            "pointer" {
                return $ptr
            }
        }
    }
}
