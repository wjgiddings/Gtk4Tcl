# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

#REF: Gtk4Tcl_Source.tcl
# Modular SourceView extension for Gtk4Tcl
puts "LOADING SOURCE MODULE FROM: [info script]"

namespace eval gcl {
    # --- SourceView Widget Constructor ---
    proc sourceView {args} {
        # Support for introspection if needed
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect sourceView {*}$args] }
        
        set ptr [gtk_ffi::call gtk_source_view_new pointer]
        set cmd [gcl::new_id src]
        gcl::create_widget_command $cmd $ptr sourceView

        # --- Interactive Marks Gutter ---
        set gutter [gtk_ffi::call gtk_source_view_get_gutter pointer pointer $ptr int 3]
        set gesture [gtk_ffi::call gtk_gesture_click_new pointer]
        gtk_ffi::call gtk_widget_add_controller void pointer $gutter pointer $gesture
        
        set activate_cb [list apply {{cmd ptr gutter gesture n_press x y} {
            set target [gtk_ffi::call gtk_widget_pick pointer pointer $gutter double $x double $y int 0]
            if {$target == 0} return
            set target_name [gtk_ffi::call gtk_widget_get_name string pointer $target]
            if {$target_name ne "GtkSourceGutterRendererMarks"} return
            
            if {![info exists ::gcl::sourceview_on_mark_clicked($ptr)]} return
            set script $::gcl::sourceview_on_mark_clicked($ptr)
            if {$script eq ""} return
            
            set ix [expr {int($x)}]
            set iy [expr {int($y)}]
            set buf_x_ptr [gcl::malloc 4]
            set buf_y_ptr [gcl::malloc 4]
            gtk_ffi::call gtk_text_view_window_to_buffer_coords void pointer $ptr int 3 int $ix int $iy pointer $buf_x_ptr pointer $buf_y_ptr
            set buf_y [gcl::peek $buf_y_ptr 0 int]
            set iter [gcl::malloc 80]
            gtk_ffi::call gtk_text_view_get_iter_at_location bool pointer $ptr pointer $iter int 0 int $buf_y
            set line [gtk_ffi::call gtk_text_iter_get_line int pointer $iter]
            incr line
            
            catch { eval $script [list $line] }
            
            gcl::free $buf_x_ptr
            gcl::free $buf_y_ptr
            gcl::free $iter
        }} $cmd $ptr $gutter]
        gtk_ffi::signal_connect $gesture "pressed" {pointer int double double} $activate_cb
        # --------------------------------
        
        # --- Keyboard Navigation for Marks ---
        set key_ctrl [gtk_ffi::call gtk_event_controller_key_new pointer]
        gtk_ffi::call gtk_event_controller_set_propagation_phase void pointer $key_ctrl int 1
        gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $key_ctrl
        set key_cb [list apply {{ptr controller keyval keycode state} {
            if {($state & 4) != 0} {
                if {$keyval == 46 || $keyval == 44} {
                    if {$keyval == 46} {
                        ::gcl::sourceView_mark_cmd "" $ptr next
                    } else {
                        ::gcl::sourceView_mark_cmd "" $ptr prev
                    }
                    return 1
                }
            }
            return 0
        }} $ptr]
        gtk_ffi::signal_connect $key_ctrl "key-pressed" {pointer uint uint uint} $key_cb
        # -----------------------------------
        $cmd configure {*}$args
        return $cmd
    }

    # --- SourceMap Widget Constructor ---
    proc sourceMap {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect sourceMap {*}$args] }
        
        set ptr [gtk_ffi::call gtk_source_map_new pointer]
        set cmd [gcl::new_id smap]
        gcl::create_widget_command $cmd $ptr sourceMap
        $cmd configure {*}$args
        return $cmd
    }

    # --- gutterRendererText Constructor ---
    proc gutterRendererText {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect gutterRendererText {*}$args] }
        set ptr [gtk_ffi::call gtk_source_gutter_renderer_text_new pointer]
        set cmd [gcl::new_id gutxt]
        gcl::create_widget_command $cmd $ptr gutterRendererText
        $cmd configure {*}$args
        return $cmd
    }

    # --- gutterRendererPixbuf Constructor ---
    proc gutterRendererPixbuf {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect gutterRendererPixbuf {*}$args] }
        set ptr [gtk_ffi::call gtk_source_gutter_renderer_pixbuf_new pointer]
        set cmd [gcl::new_id gupix]
        gcl::create_widget_command $cmd $ptr gutterRendererPixbuf
        $cmd configure {*}$args
        return $cmd
    }


    # --- GtkSourceSearchSettings Constructor ---
    proc sourceSearchSettings {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect sourceSearchSettings {*}$args] }
        
        set ptr [gtk_ffi::call gtk_source_search_settings_new pointer]
        set cmd [gcl::new_id sset]
        gcl::create_widget_command $cmd $ptr sourceSearchSettings
        $cmd configure {*}$args
        return $cmd
    }

    # --- GtkSourceSearchContext Constructor ---
    proc sourceSearchContext {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect sourceSearchContext {*}$args] }
        
        set buf_cmd ""
        set settings_cmd ""
        foreach {opt val} $args {
            if {$opt eq "-buffer"} { set buf_cmd $val }
            if {$opt eq "-settings"} { set settings_cmd $val }
        }
        if {$buf_cmd eq ""} {
            error "sourceSearchContext requires -buffer option"
        }
        
        set buf_ptr [gcl::get_ptr $buf_cmd]
        if {[info commands $buf_cmd] ne ""} {
            set type [$buf_cmd type]
            if {$type eq "sourceView" || $type eq "text"} {
                set buf_ptr [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $buf_ptr]
            }
        }
        
        set settings_ptr 0
        if {$settings_cmd ne ""} {
            set settings_ptr [gcl::get_ptr $settings_cmd]
        }
        
        set ptr [gtk_ffi::call gtk_source_search_context_new pointer pointer $buf_ptr pointer $settings_ptr]
        set cmd [gcl::new_id sctx]
        gcl::create_widget_command $cmd $ptr sourceSearchContext
        
        set conf_args {}
        foreach {opt val} $args {
            if {$opt ne "-buffer" && $opt ne "-settings"} {
                lappend conf_args $opt $val
            }
        }
        if {[llength $conf_args] > 0} {
            $cmd configure {*}$conf_args
        }
        return $cmd
    }

    # --- GtkSourceSearchContext Command Dispatcher ---
    proc sourceSearchContext_cmd {cmd ptr sub args} {
        ::switch -exact -- $sub {
            forward {
                set start_pos [lindex $args 0]
                set buf [gtk_ffi::call gtk_source_search_context_get_buffer pointer pointer $ptr]
                set iter_start [gcl::malloc 80]
                set iter_match_start [gcl::malloc 80]
                set iter_match_end [gcl::malloc 80]
                set wrapped_ptr [gcl::malloc 4]
                gcl::poke $wrapped_ptr 0 int 0
                set res ""
                if {[gcl::posToIter $buf $start_pos $iter_start]} {
                    set found [gtk_ffi::call gtk_source_search_context_forward bool pointer $ptr pointer $iter_start pointer $iter_match_start pointer $iter_match_end pointer $wrapped_ptr]
                    if {$found} {
                        set line1 [gtk_ffi::call gtk_text_iter_get_line int pointer $iter_match_start]
                        set offset1 [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter_match_start]
                        set line2 [gtk_ffi::call gtk_text_iter_get_line int pointer $iter_match_end]
                        set offset2 [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter_match_end]
                        set wrapped [gcl::peek $wrapped_ptr 0 int]
                        set res [list "$line1.$offset1" "$line2.$offset2" $wrapped]
                    }
                }
                gcl::free $iter_start
                gcl::free $iter_match_start
                gcl::free $iter_match_end
                gcl::free $wrapped_ptr
                return $res
            }
            backward {
                set start_pos [lindex $args 0]
                set buf [gtk_ffi::call gtk_source_search_context_get_buffer pointer pointer $ptr]
                set iter_start [gcl::malloc 80]
                set iter_match_start [gcl::malloc 80]
                set iter_match_end [gcl::malloc 80]
                set wrapped_ptr [gcl::malloc 4]
                gcl::poke $wrapped_ptr 0 int 0
                set res ""
                if {[gcl::posToIter $buf $start_pos $iter_start]} {
                    set found [gtk_ffi::call gtk_source_search_context_backward bool pointer $ptr pointer $iter_start pointer $iter_match_start pointer $iter_match_end pointer $wrapped_ptr]
                    if {$found} {
                        set line1 [gtk_ffi::call gtk_text_iter_get_line int pointer $iter_match_start]
                        set offset1 [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter_match_start]
                        set line2 [gtk_ffi::call gtk_text_iter_get_line int pointer $iter_match_end]
                        set offset2 [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter_match_end]
                        set wrapped [gcl::peek $wrapped_ptr 0 int]
                        set res [list "$line1.$offset1" "$line2.$offset2" $wrapped]
                    }
                }
                gcl::free $iter_start
                gcl::free $iter_match_start
                gcl::free $iter_match_end
                gcl::free $wrapped_ptr
                return $res
            }
            replace {
                set start_pos [lindex $args 0]
                set end_pos [lindex $args 1]
                set replacement [lindex $args 2]
                set buf [gtk_ffi::call gtk_source_search_context_get_buffer pointer pointer $ptr]
                set iter_start [gcl::malloc 80]
                set iter_end [gcl::malloc 80]
                set err [gcl::malloc 8]
                gcl::poke $err 0 pointer 0
                set success 0
                if {[gcl::posToIter $buf $start_pos $iter_start] && [gcl::posToIter $buf $end_pos $iter_end]} {
                    set success [gtk_ffi::call gtk_source_search_context_replace bool pointer $ptr pointer $iter_start pointer $iter_end string $replacement int [string length $replacement] pointer $err]
                }
                gcl::free $iter_start
                gcl::free $iter_end
                gcl::free $err
                return $success
            }
            replace_all - replaceAll {
                set replacement [lindex $args 0]
                set err [gcl::malloc 8]
                gcl::poke $err 0 pointer 0
                set count [gtk_ffi::call gtk_source_search_context_replace_all int pointer $ptr string $replacement int [string length $replacement] pointer $err]
                gcl::free $err
                return $count
            }
            getOccurrencesCount {
                return [gtk_ffi::call gtk_source_search_context_get_occurrences_count int pointer $ptr]
            }
            getOccurrencePosition {
                set start_pos [lindex $args 0]
                set end_pos [lindex $args 1]
                set buf [gtk_ffi::call gtk_source_search_context_get_buffer pointer pointer $ptr]
                set iter_start [gcl::malloc 80]
                set iter_end [gcl::malloc 80]
                set pos -1
                if {[gcl::posToIter $buf $start_pos $iter_start] && [gcl::posToIter $buf $end_pos $iter_end]} {
                    set pos [gtk_ffi::call gtk_source_search_context_get_occurrence_position int pointer $ptr pointer $iter_start pointer $iter_end]
                }
                gcl::free $iter_start
                gcl::free $iter_end
                return $pos
            }
            default {
                error "Unknown sourceSearchContext subcommand: $sub"
            }
        }
    }

    # --- GtkSourceView Custom Search Interface ---
    proc sourceView_search_cmd {cmd ptr subcmd args} {
        if {![info exists ::gcl::source_search_context($ptr)]} {
            set sset [gcl::sourceSearchSettings]
            set sctx [gcl::sourceSearchContext -buffer $cmd -settings $sset -highlight 1]
            set ::gcl::source_search_settings($ptr) $sset
            set ::gcl::source_search_context($ptr) $sctx
        }
        set sset $::gcl::source_search_settings($ptr)
        set sctx $::gcl::source_search_context($ptr)
        
        ::switch -exact -- $subcmd {
            settings {
                return $sset
            }
            context {
                return $sctx
            }
            configure {
                set settings_opts {}
                set context_opts {}
                foreach {opt val} $args {
                    if {$opt eq "-highlight"} {
                        lappend context_opts $opt $val
                    } else {
                        lappend settings_opts $opt $val
                    }
                }
                if {[llength $settings_opts] > 0} {
                    $sset configure {*}$settings_opts
                }
                if {[llength $context_opts] > 0} {
                    $sctx configure {*}$context_opts
                }
                return ""
            }
            cget {
                set opt [lindex $args 0]
                if {$opt eq "-highlight"} {
                    return [$sctx cget -highlight]
                } else {
                    return [$sset cget $opt]
                }
            }
            forward {
                return [$sctx forward {*}$args]
            }
            backward {
                return [$sctx backward {*}$args]
            }
            replace {
                return [$sctx replace {*}$args]
            }
            replace_all - replaceAll {
                return [$sctx replace_all {*}$args]
            }
            count {
                return [$sctx getOccurrencesCount]
            }
            position {
                return [$sctx getOccurrencePosition {*}$args]
            }
            default {
                error "Unknown sourceView search subcommand: $subcmd"
            }
        }
    }

    # --- sourceFile Constructor ---
    proc sourceFile {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect sourceFile {*}$args] }
        set ptr [gtk_ffi::call gtk_source_file_new pointer]
        set cmd [gcl::new_id sfile]
        gcl::create_widget_command $cmd $ptr sourceFile
        $cmd configure {*}$args
        return $cmd
    }

    # --- sourceFile Command Dispatcher ---
    proc sourceFile_cmd {cmd ptr sub args} {
        ::switch -exact -- $sub {
            configure {
                foreach {opt val} $args {
                    if {$opt eq "-path"} {
                        set gfile [gtk_ffi::call g_file_new_for_path pointer string $val]
                        if {$gfile != 0} {
                            gtk_ffi::call gtk_source_file_set_location void pointer $ptr pointer $gfile
                            gtk_ffi::call g_object_unref void pointer $gfile
                        }
                        set ::gcl::source_file_path($ptr) $val
                    }
                }
                return ""
            }
            cget {
                set opt [lindex $args 0]
                if {$opt eq "-path"} {
                    if {[info exists ::gcl::source_file_path($ptr)]} {
                        return $::gcl::source_file_path($ptr)
                    }
                    return ""
                }
                error "Unknown option '$opt'"
            }
            encoding {
                set enc [gtk_ffi::call gtk_source_file_get_encoding pointer pointer $ptr]
                if {$enc != 0} {
                    set name [gtk_ffi::call gtk_source_encoding_get_charset string pointer $enc]
                    return $name
                }
                return ""
            }
            newline {
                set nl [gtk_ffi::call gtk_source_file_get_newline_type int pointer $ptr]
                ::switch -- $nl {
                    0 { return "lf" }
                    1 { return "cr" }
                    2 { return "crlf" }
                }
                return "lf"
            }
            default {
                error "Unknown sourceFile subcommand: $sub"
            }
        }
    }

    # --- sourceFileLoader Constructor ---
    proc sourceFileLoader {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect sourceFileLoader {*}$args] }
        set buf_cmd ""
        set file_cmd ""
        foreach {opt val} $args {
            if {$opt eq "-buffer"} { set buf_cmd $val }
            if {$opt eq "-file"} { set file_cmd $val }
        }
        if {$buf_cmd eq "" || $file_cmd eq ""} {
            error "sourceFileLoader requires both -buffer and -file options"
        }
        set buf_ptr [gcl::get_ptr $buf_cmd]
        set cmd_name $buf_cmd
        if {![string match "::*" $cmd_name] && [info commands "::$cmd_name"] ne ""} {
            set cmd_name "::$cmd_name"
        }
        if {[info commands $cmd_name] ne ""} {
            set type [$cmd_name type]
            if {$type eq "sourceView" || $type eq "text"} {
                set buf_ptr [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $buf_ptr]
            }
        }
        set file_ptr [gcl::get_ptr $file_cmd]
        set ptr [gtk_ffi::call gtk_source_file_loader_new pointer pointer $buf_ptr pointer $file_ptr]
        set cmd [gcl::new_id sload]
        gcl::create_widget_command $cmd $ptr sourceFileLoader
        set ::gcl::source_loader_buf($ptr) $buf_cmd
        set ::gcl::source_loader_file($ptr) $file_cmd
        return $cmd
    }

    # --- sourceFileLoader Command Dispatcher ---
    proc sourceFileLoader_cmd {cmd ptr sub args} {
        ::switch -exact -- $sub {
            configure {
                return ""
            }
            cget {
                set opt [lindex $args 0]
                if {$opt eq "-buffer"} { return $::gcl::source_loader_buf($ptr) }
                if {$opt eq "-file"} { return $::gcl::source_loader_file($ptr) }
                error "Unknown option '$opt'"
            }
            load {
                set script ""
                foreach {opt val} $args {
                    if {$opt eq "-onCompleted"} { set script $val }
                }
                if {$script eq ""} { error "load requires -onCompleted script option" }
                set cb_ptr [gtk_ffi::get_async_cb]
                set wrapper_script [list apply {{loader_ptr user_script source_ptr res_ptr} {
                    set err [gcl::malloc 8]
                    gcl::poke $err 0 pointer 0
                    set ok [gtk_ffi::call gtk_source_file_loader_load_finish bool pointer $loader_ptr pointer $res_ptr pointer $err]
                    set msg ""
                    set status "ok"
                    if {!$ok} {
                        set status "error"
                        set gerr [gcl::peek $err 0 pointer]
                        if {$gerr != 0} {
                            set msg_ptr [gcl::peek $gerr 8 pointer]
                            if {$msg_ptr != 0} {
                                set msg [gtk_ffi::call g_strdup string pointer $msg_ptr]
                            }
                            gtk_ffi::call g_error_free void pointer $gerr
                        }
                    }
                    gcl::free $err
                    eval $user_script [list $status $msg]
                }} $ptr $script]
                set data_ptr [gtk_ffi::new_async_data $wrapper_script]
                gtk_ffi::call gtk_source_file_loader_load_async void pointer $ptr int 0 pointer 0 pointer 0 pointer 0 pointer 0 pointer $cb_ptr pointer $data_ptr
                return ""
            }
            default {
                error "Unknown sourceFileLoader subcommand: $sub"
            }
        }
    }

    # --- sourceFileSaver Constructor ---
    proc sourceFileSaver {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect sourceFileSaver {*}$args] }
        set buf_cmd ""
        set file_cmd ""
        foreach {opt val} $args {
            if {$opt eq "-buffer"} { set buf_cmd $val }
            if {$opt eq "-file"} { set file_cmd $val }
        }
        if {$buf_cmd eq "" || $file_cmd eq ""} {
            error "sourceFileSaver requires both -buffer and -file options"
        }
        set buf_ptr [gcl::get_ptr $buf_cmd]
        set cmd_name $buf_cmd
        if {![string match "::*" $cmd_name] && [info commands "::$cmd_name"] ne ""} {
            set cmd_name "::$cmd_name"
        }
        if {[info commands $cmd_name] ne ""} {
            set type [$cmd_name type]
            if {$type eq "sourceView" || $type eq "text"} {
                set buf_ptr [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $buf_ptr]
            }
        }
        set file_ptr [gcl::get_ptr $file_cmd]
        set ptr [gtk_ffi::call gtk_source_file_saver_new pointer pointer $buf_ptr pointer $file_ptr]
        set cmd [gcl::new_id ssave]
        gcl::create_widget_command $cmd $ptr sourceFileSaver
        set ::gcl::source_saver_buf($ptr) $buf_cmd
        set ::gcl::source_saver_file($ptr) $file_cmd
        set conf_args {}
        foreach {opt val} $args {
            if {$opt ne "-buffer" && $opt ne "-file"} { lappend conf_args $opt $val }
        }
        if {[llength $conf_args] > 0} { $cmd configure {*}$conf_args }
        return $cmd
    }

    # --- sourceFileSaver Command Dispatcher ---
    proc sourceFileSaver_cmd {cmd ptr sub args} {
        ::switch -exact -- $sub {
            configure {
                foreach {opt val} $args {
                    if {$opt eq "-encoding"} {
                        gtk_ffi::call gtk_source_file_saver_set_encoding void pointer $ptr pointer $val
                    } elseif {$opt eq "-newlineType"} {
                        gtk_ffi::call gtk_source_file_saver_set_newline_type void pointer $ptr int $val
                    } elseif {$opt eq "-flags"} {
                        gtk_ffi::call gtk_source_file_saver_set_flags void pointer $ptr int $val
                    }
                }
                return ""
            }
            cget {
                set opt [lindex $args 0]
                if {$opt eq "-buffer"} { return $::gcl::source_saver_buf($ptr) }
                if {$opt eq "-file"} { return $::gcl::source_saver_file($ptr) }
                if {$opt eq "-encoding"} { return [gtk_ffi::call gtk_source_file_saver_get_encoding pointer pointer $ptr] }
                if {$opt eq "-newlineType"} { return [gtk_ffi::call gtk_source_file_saver_get_newline_type int pointer $ptr] }
                if {$opt eq "-flags"} { return [gtk_ffi::call gtk_source_file_saver_get_flags int pointer $ptr] }
                error "Unknown option '$opt'"
            }
            save {
                set script ""
                foreach {opt val} $args {
                    if {$opt eq "-onCompleted"} { set script $val }
                }
                if {$script eq ""} { error "save requires -onCompleted script option" }
                set cb_ptr [gtk_ffi::get_async_cb]
                set wrapper_script [list apply {{saver_ptr user_script source_ptr res_ptr} {
                    set err [gcl::malloc 8]
                    gcl::poke $err 0 pointer 0
                    set ok [gtk_ffi::call gtk_source_file_saver_save_finish bool pointer $saver_ptr pointer $res_ptr pointer $err]
                    set msg ""
                    set status "ok"
                    if {!$ok} {
                        set status "error"
                        set gerr [gcl::peek $err 0 pointer]
                        if {$gerr != 0} {
                            set msg_ptr [gcl::peek $gerr 8 pointer]
                            if {$msg_ptr != 0} {
                                set msg [gtk_ffi::call g_strdup string pointer $msg_ptr]
                            }
                            gtk_ffi::call g_error_free void pointer $gerr
                        }
                    }
                    gcl::free $err
                    eval $user_script [list $status $msg]
                }} $ptr $script]
                set data_ptr [gtk_ffi::new_async_data $wrapper_script]
                gtk_ffi::call gtk_source_file_saver_save_async void pointer $ptr int 0 pointer 0 pointer 0 pointer 0 pointer 0 pointer $cb_ptr pointer $data_ptr
                return ""
            }
            default {
                error "Unknown sourceFileSaver subcommand: $sub"
            }
        }
    }

    # --- sourceView Load/Save Command Helpers ---
    proc sourceView_load_cmd {cmd ptr args} {
        set filename ""
        set script ""
        set idx 0
        while {$idx < [llength $args]} {
            set a [lindex $args $idx]
            if {$a eq "-onCompleted"} {
                set script [lindex $args [incr idx]]
            } else {
                set filename $a
            }
            incr idx
        }
        if {$filename eq ""} { error "load requires a filename" }
        set sfile [gcl::sourceFile -path $filename]
        set sloader [gcl::sourceFileLoader -buffer $cmd -file $sfile]
        if {$script ne ""} {
            $sloader load -onCompleted [list apply {{sfile sloader script status msg} {
                set enc ""
                set nl ""
                if {$status eq "ok"} {
                    set enc [$sfile encoding]
                    set nl [$sfile newline]
                }
                $sfile destroy
                $sloader destroy
                eval $script [list $status $enc $nl $msg]
            }} $sfile $sloader $script]
            return ""
        } else {
            set done_var ::gcl::load_done_[gcl::new_id tmp]
            set $done_var ""
            $sloader load -onCompleted [list apply {{sfile sloader done_var status msg} {
                set enc ""
                set nl ""
                if {$status eq "ok"} {
                    set enc [$sfile encoding]
                    set nl [$sfile newline]
                }
                $sfile destroy
                $sloader destroy
                set $done_var [list $status $enc $nl $msg]
            }} $sfile $sloader $done_var]
            vwait $done_var
            set res [set $done_var]
            unset $done_var
            lassign $res status enc nl msg
            if {$status ne "ok"} { error "Failed to load file '$filename': $msg" }
            return [list $enc $nl]
        }
    }

    proc sourceView_save_cmd {cmd ptr args} {
        set filename ""
        set script ""
        set encoding ""
        set newline "lf"
        set flags 0
        set idx 0
        while {$idx < [llength $args]} {
            set a [lindex $args $idx]
            if {$a eq "-onCompleted"} {
                set script [lindex $args [incr idx]]
            } elseif {$a eq "-encoding"} {
                set encoding [lindex $args [incr idx]]
            } elseif {$a eq "-newlineType"} {
                set newline [lindex $args [incr idx]]
            } elseif {$a eq "-flags"} {
                set flags [lindex $args [incr idx]]
            } else {
                set filename $a
            }
            incr idx
        }
        if {$filename eq ""} { error "save requires a filename" }
        set sfile [gcl::sourceFile -path $filename]
        set ssaver [gcl::sourceFileSaver -buffer $cmd -file $sfile]
        if {$encoding ne ""} {
            set enc_ptr [gtk_ffi::call gtk_source_encoding_get_from_charset pointer string $encoding]
            if {$enc_ptr != 0} { $ssaver configure -encoding $enc_ptr }
        }
        set nl_val 0
        ::switch -- [string tolower $newline] {
            lf { set nl_val 0 }
            cr { set nl_val 1 }
            crlf { set nl_val 2 }
        }
        $ssaver configure -newlineType $nl_val
        if {$flags != 0} { $ssaver configure -flags $flags }
        if {$script ne ""} {
            $ssaver save -onCompleted [list apply {{sfile ssaver script status msg} {
                $sfile destroy
                $ssaver destroy
                eval $script [list $status $msg]
            }} $sfile $ssaver $script]
            return ""
        } else {
            set done_var ::gcl::save_done_[gcl::new_id tmp]
            set $done_var ""
            $ssaver save -onCompleted [list apply {{sfile ssaver done_var status msg} {
                $sfile destroy
                $ssaver destroy
                set $done_var [list $status $msg]
            }} $sfile $ssaver $done_var]
            vwait $done_var
            set res [set $done_var]
            unset $done_var
            lassign $res status msg
            if {$status ne "ok"} { error "Failed to save file '$filename': $msg" }
            return 1
        }
    }

    # --- GtkSourceHoverProvider Constructor ---
    proc sourceHoverProvider {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect sourceHoverProvider {*}$args] }
        
        set script ""
        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -script { set script $val }
            }
        }
        if {$script eq ""} {
            error "sourceHoverProvider requires -script option"
        }
        
        set ptr [gtk_ffi::source_hover_provider_new $script]
        set cmd [gcl::new_id shp]
        gcl::create_widget_command $cmd $ptr sourceHoverProvider
        return $cmd
    }

    # --- GtkSourceCompletionProposal Constructor ---
    proc completionProposal {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect completionProposal {*}$args] }
        
        set label ""
        set text ""
        set markup ""
        set comment ""
        set iconName ""
        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -label { set label $val }
                -text { set text $val }
                -markup { set markup $val }
                -comment { set comment $val }
                -iconName { set iconName $val }
            }
        }
        if {$label eq ""} { error "completionProposal requires -label option" }
        if {$text eq ""} { set text $label }
        
        set ptr [gtk_ffi::completion_proposal_new $label $text $markup $comment $iconName]
        set cmd [gcl::new_id prop]
        gcl::create_widget_command $cmd $ptr completionProposal
        return $cmd
    }

    # --- GtkSourceCompletionProvider Constructor ---
    proc completionProvider {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect completionProvider {*}$args] }
        
        set title ""
        set priority 0
        set onPopulate ""
        set onActivate ""
        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -title { set title $val }
                -priority { set priority $val }
                -onPopulate { set onPopulate $val }
                -onActivate { set onActivate $val }
            }
        }
        if {$title eq ""} { error "completionProvider requires -title option" }
        if {$onPopulate eq ""} { error "completionProvider requires -onPopulate option" }
        
        if {$onActivate ne ""} {
            set ptr [gtk_ffi::completion_provider_new $title $priority $onPopulate $onActivate]
        } else {
            set ptr [gtk_ffi::completion_provider_new $title $priority $onPopulate]
        }
        set cmd [gcl::new_id cprov]
        gcl::create_widget_command $cmd $ptr completionProvider
        return $cmd
    }

    # --- GtkSourceSnippet Constructor ---
    proc sourceSnippet {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect sourceSnippet {*}$args] }
        
        set trigger ""
        set languageId ""
        set parsed ""
        set name ""
        set desc ""
        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -trigger { set trigger $val }
                -languageId { set languageId $val }
                -parsed { set parsed $val }
                -name { set name $val }
                -description { set desc $val }
            }
        }
        
        if {$parsed ne ""} {
            set ptr [gtk_ffi::call gtk_source_snippet_new_parsed pointer string $parsed pointer 0]
        } else {
            set ptr [gtk_ffi::call gtk_source_snippet_new pointer string $trigger string $languageId]
        }
        if {$ptr == 0} {
            error "Failed to create sourceSnippet"
        }
        if {$name ne ""} {
            gtk_ffi::call gtk_source_snippet_set_name void pointer $ptr string $name
        }
        if {$desc ne ""} {
            gtk_ffi::call gtk_source_snippet_set_description void pointer $ptr string $desc
        }
        
        set cmd [gcl::new_id snip]
        gcl::create_widget_command $cmd $ptr sourceSnippet
        return $cmd
    }

    # --- Smart Punctuation and Auto-Close Pairs Handler ---
    proc _sourceview_on_key_press {ptr controller keyval keycode state} {
        if {![info exists ::gcl::auto_close_pairs($ptr)] || !$::gcl::auto_close_pairs($ptr)} {
            return 0
        }
        if {[expr {$state & 12}] != 0} {
            return 0
        }

        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
        set iter [gcl::malloc 80]
        gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark

        set next_char_code [gtk_ffi::call gtk_text_iter_get_char int pointer $iter]
        
        set is_closing_key 0
        set expected_close_code 0
        ::switch -exact -- $keyval {
            41  { set is_closing_key 1; set expected_close_code 41 }
            93  { set is_closing_key 1; set expected_close_code 93 }
            125 { set is_closing_key 1; set expected_close_code 125 }
            34  { set is_closing_key 1; set expected_close_code 34 }
            39  { set is_closing_key 1; set expected_close_code 39 }
        }
        if {$is_closing_key && $next_char_code == $expected_close_code} {
            gtk_ffi::call gtk_text_iter_forward_char bool pointer $iter
            gtk_ffi::call gtk_text_buffer_place_cursor void pointer $buf pointer $iter
            gcl::free $iter
            return 1
        }

        if {$keyval == 65288} {
            set prev_iter [gcl::malloc 80]
            gtk_ffi::call gtk_text_iter_assign void pointer $prev_iter pointer $iter
            set has_prev [gtk_ffi::call gtk_text_iter_backward_char bool pointer $prev_iter]
            if {$has_prev} {
                set prev_char_code [gtk_ffi::call gtk_text_iter_get_char int pointer $prev_iter]
                set is_pair 0
                if {($prev_char_code == 40 && $next_char_code == 41) ||
                    ($prev_char_code == 91 && $next_char_code == 93) ||
                    ($prev_char_code == 123 && $next_char_code == 125) ||
                    ($prev_char_code == 34 && $next_char_code == 34) ||
                    ($prev_char_code == 39 && $next_char_code == 39)} {
                    set is_pair 1
                }
                if {$is_pair} {
                    set next_iter [gcl::malloc 80]
                    gtk_ffi::call gtk_text_iter_assign void pointer $next_iter pointer $iter
                    gtk_ffi::call gtk_text_iter_forward_char bool pointer $next_iter
                    gtk_ffi::call gtk_text_buffer_delete void pointer $buf pointer $prev_iter pointer $next_iter
                    gcl::free $prev_iter
                    gcl::free $next_iter
                    gcl::free $iter
                    return 1
                }
            }
            gcl::free $prev_iter
        }

        set auto_close_str ""
        ::switch -exact -- $keyval {
            40  { set auto_close_str "()" }
            91  { set auto_close_str "\[\]" }
            123 { set auto_close_str "{}" }
            34  { set auto_close_str "\"\"" }
            39  {
                set prev_iter [gcl::malloc 80]
                gtk_ffi::call gtk_text_iter_assign void pointer $prev_iter pointer $iter
                set has_prev [gtk_ffi::call gtk_text_iter_backward_char bool pointer $prev_iter]
                set is_word_char 0
                if {$has_prev} {
                    set prev_char_code [gtk_ffi::call gtk_text_iter_get_char int pointer $prev_iter]
                    if {($prev_char_code >= 97 && $prev_char_code <= 122) ||
                        ($prev_char_code >= 65 && $prev_char_code <= 90) ||
                        ($prev_char_code >= 48 && $prev_char_code <= 57) ||
                        $prev_char_code == 95} {
                        set is_word_char 1
                    }
                }
                gcl::free $prev_iter
                if {!$is_word_char} {
                    set auto_close_str "''"
                }
            }
        }

        if {$auto_close_str ne ""} {
            gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $auto_close_str int 2
            gtk_ffi::call gtk_text_iter_backward_char bool pointer $iter
            gtk_ffi::call gtk_text_buffer_place_cursor void pointer $buf pointer $iter
            gcl::free $iter
            return 1
        }

        gcl::free $iter
        return 0
    }

    # --- GtkSourceView Marks API ---

    #DEF: sourceView mark add line category ?icon_name?
    # Adds a source mark (like a bookmark or breakpoint) to the specified line.
    # If icon_name is provided, configures the category to use that icon (e.g. "bookmark-new-symbolic").
    #DEF: sourceView mark remove line category
    # Removes a source mark of the specified category from a given line.
    #DEF: sourceView mark toggle line category ?icon_name?
    # Toggles a mark of category on/off at line.
    #DEF: sourceView mark has line category
    # Returns 1 if line has mark of category, 0 otherwise.
    proc sourceView_mark_cmd {cmd ptr subcmd args} {
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        ::switch -exact -- $subcmd {
            add {
                set line [lindex $args 0]
                set category [lindex $args 1]
                gtk_ffi::call gtk_source_view_set_show_line_marks void pointer $ptr int 0
                if {[llength $args] > 2} {
                    set icon [lindex $args 2]
                    set attrs [gtk_ffi::call gtk_source_mark_attributes_new pointer]
                    if {[file exists $icon]} {
                        set pixbuf [gtk_ffi::call gdk_pixbuf_new_from_file_at_size pointer string [file normalize $icon] int 16 int 16 pointer 0]
                        if {$pixbuf != 0} {
                            gtk_ffi::call gtk_source_mark_attributes_set_pixbuf void pointer $attrs pointer $pixbuf
                            gtk_ffi::call g_object_unref void pointer $pixbuf
                        }
                    } else {
                        gtk_ffi::call gtk_source_mark_attributes_set_icon_name void pointer $attrs string $icon
                    }
                    gtk_ffi::call gtk_source_view_set_mark_attributes void pointer $ptr string $category pointer $attrs int 100
                }
                set iter [gcl::malloc 80]
                gtk_ffi::call gtk_text_buffer_get_iter_at_line void pointer $buf pointer $iter int $line
                gtk_ffi::call gtk_source_buffer_create_source_mark pointer pointer $buf pointer 0 string $category pointer $iter
                gcl::free $iter
            }
            remove {
                set line [lindex $args 0]
                set category [lindex $args 1]
                set iter [gcl::malloc 80]
                set iter2 [gcl::malloc 80]
                gtk_ffi::call gtk_text_buffer_get_iter_at_line void pointer $buf pointer $iter int $line
                gtk_ffi::call gtk_text_buffer_get_iter_at_line void pointer $buf pointer $iter2 int $line
                gtk_ffi::call gtk_text_iter_forward_to_line_end bool pointer $iter2
                gtk_ffi::call gtk_source_buffer_remove_source_marks void pointer $buf pointer $iter pointer $iter2 string $category
                gcl::free $iter
                gcl::free $iter2
            }
            has {
                set line [lindex $args 0]
                set category [lindex $args 1]
                set marks [gtk_ffi::call gtk_source_buffer_get_source_marks_at_line pointer pointer $buf int $line string $category]
                if {$marks != 0} {
                    gtk_ffi::call g_slist_free void pointer $marks
                    return 1
                }
                return 0
            }
            toggle {
                set line [lindex $args 0]
                set category [lindex $args 1]
                set icon [expr {[llength $args] > 2 ? [lindex $args 2] : ""}]
                if {[sourceView_mark_cmd $cmd $ptr has $line $category]} {
                    sourceView_mark_cmd $cmd $ptr remove $line $category
                } else {
                    if {$icon ne ""} {
                        sourceView_mark_cmd $cmd $ptr add $line $category $icon
                    } else {
                        sourceView_mark_cmd $cmd $ptr add $line $category
                    }
                }
            }
            next {
                set category [expr {[llength $args] > 0 ? [lindex $args 0] : ""}]
                set cursor_mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
                set iter [gcl::malloc 80]
                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $cursor_mark
                set cat_arg [expr {$category eq "" ? "pointer" : "string"}]
                set cat_val [expr {$category eq "" ? 0 : $category}]
                set final_found 0
                while {1} {
                    set found [gtk_ffi::call gtk_source_buffer_forward_iter_to_source_mark bool pointer $buf pointer $iter $cat_arg $cat_val]
                    if {!$found} break
                    if {$category ne ""} {
                        set final_found 1
                        break
                    }
                    # Validate that this iter has a non-fold mark
                    set marks [gtk_ffi::call gtk_source_buffer_get_source_marks_at_iter pointer pointer $buf pointer $iter pointer 0]
                    set head $marks
                    set valid 0
                    while {$head != 0} {
                        set mark_obj [gcl::peek $head 0 pointer]
                        set cat [gtk_ffi::call gtk_source_mark_get_category string pointer $mark_obj]
                        if {$cat ne "fold-open" && $cat ne "fold-closed"} {
                            set valid 1
                            break
                        }
                        set head [gcl::peek $head 8 pointer]
                    }
                    if {$marks != 0} { gtk_ffi::call g_slist_free void pointer $marks }
                    if {$valid} {
                        set final_found 1
                        break
                    }
                }
                if {$final_found} {
                    gtk_ffi::call gtk_text_buffer_place_cursor void pointer $buf pointer $iter
                    gtk_ffi::call gtk_text_view_scroll_to_mark void pointer $ptr pointer $cursor_mark double 0.0 bool 1 double 0.0 double 0.5
                }
                gcl::free $iter
            }
            prev {
                set category [expr {[llength $args] > 0 ? [lindex $args 0] : ""}]
                set cursor_mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
                set iter [gcl::malloc 80]
                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $cursor_mark
                set cat_arg [expr {$category eq "" ? "pointer" : "string"}]
                set cat_val [expr {$category eq "" ? 0 : $category}]
                set final_found 0
                while {1} {
                    set found [gtk_ffi::call gtk_source_buffer_backward_iter_to_source_mark bool pointer $buf pointer $iter $cat_arg $cat_val]
                    if {!$found} break
                    if {$category ne ""} {
                        set final_found 1
                        break
                    }
                    # Validate that this iter has a non-fold mark
                    set marks [gtk_ffi::call gtk_source_buffer_get_source_marks_at_iter pointer pointer $buf pointer $iter pointer 0]
                    set head $marks
                    set valid 0
                    while {$head != 0} {
                        set mark_obj [gcl::peek $head 0 pointer]
                        set cat [gtk_ffi::call gtk_source_mark_get_category string pointer $mark_obj]
                        if {$cat ne "fold-open" && $cat ne "fold-closed"} {
                            set valid 1
                            break
                        }
                        set head [gcl::peek $head 8 pointer]
                    }
                    if {$marks != 0} { gtk_ffi::call g_slist_free void pointer $marks }
                    if {$valid} {
                        set final_found 1
                        break
                    }
                }
                if {$final_found} {
                    gtk_ffi::call gtk_text_buffer_place_cursor void pointer $buf pointer $iter
                    gtk_ffi::call gtk_text_view_scroll_to_mark void pointer $ptr pointer $cursor_mark double 0.0 bool 1 double 0.0 double 0.5
                }
                gcl::free $iter
            }
            on_clicked {
                set script [lindex $args 0]
                set ::gcl::sourceview_on_mark_clicked($ptr) $script
            }
            default {
                error "Unknown sourceView mark subcommand: $subcmd"
            }
        }
    }

    # --- GtkSourceView Custom Fold Engine ---

    #DEF: sourceView fold enable
    # Initialize the code folding engine on the sourceView widget.
    # This enables clicking on the left gutter to fold and unfold code blocks (e.g. brace blocks).
    proc sourceView_fold_cmd {cmd ptr subcmd args} {
        ::switch -exact -- $subcmd {
            enable {
                return [gcl::fold_engine::init $cmd $ptr]
            }
            open_all {
                return [gcl::fold_engine::open_all $cmd $ptr]
            }
            close_all {
                return [gcl::fold_engine::close_all $cmd $ptr]
            }
            default {
                error "Unknown sourceView fold subcommand: $subcmd"
            }
        }
    }
    
    namespace eval fold_engine {
        variable DIR [file dirname [info script]]

        proc init {cmd ptr} {
            set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
            
            # Disable built-in line numbers to prevent garbled fold indicators
            gtk_ffi::call gtk_source_view_set_show_line_numbers void pointer $ptr bool 0
            
            # Load the custom C gutter renderer plugin
            if {![info exists ::gcl::fold_engine::plugin_loaded]} {
                set lib_name "libgclgutter[info sharedlibextension]"
                set so_path [file join $::gcl::fold_engine::DIR $lib_name]
                if {![catch {gtk_ffi::dlopen $so_path}]} {
                    set ::gcl::fold_engine::plugin_loaded 1
                } else {
                    puts "Warning: Could not load $lib_name"
                }
            }

            if {[info exists ::gcl::fold_engine::plugin_loaded]} {
                # Only insert if it hasn't been inserted yet for this view
                if {![info exists ::gcl::fold_engine::renderer($ptr)]} {
                    set gutter [gtk_ffi::call gtk_source_view_get_gutter pointer pointer $ptr int 3]
                    set renderer [gtk_ffi::call gcl_gutter_renderer_new pointer]
                    gtk_ffi::call gtk_source_gutter_insert int pointer $gutter pointer $renderer int -50
                    set ::gcl::fold_engine::renderer($ptr) $renderer

                    # Insert custom C marks renderer for bookmarks/breakpoints (Column 2)
                    set marks_renderer [gtk_ffi::call gcl_marks_gutter_renderer_new pointer]
                    gtk_ffi::call gtk_source_gutter_insert int pointer $gutter pointer $marks_renderer int -35
                    set ::gcl::fold_engine::marks_renderer($ptr) $marks_renderer

                    # Insert custom C fold renderer for fold -/+ indicators (Column 3)
                    set fold_renderer [gtk_ffi::call gcl_fold_gutter_renderer_new pointer]
                    gtk_ffi::call gtk_source_gutter_insert int pointer $gutter pointer $fold_renderer int -20
                    set ::gcl::fold_engine::fold_renderer($ptr) $fold_renderer
                }
            }

            # Apply Scintilla-style distinct gutter colors via GTK CSS Provider
            # Symmetric padding (padding-left: 10px, padding-right: 10px) balances fold icons in gutter column.
            if {![info exists ::gcl::fold_engine::css_loaded]} {
                set css_provider [gtk_ffi::call gtk_css_provider_new pointer]
                set css_data "
                .gcl-line-numbers, gutterrenderer.line-numbers {
                    background-color: #1e1e1e;
                    color: #858585;
                    padding-right: 8px;
                    margin-right: 0px;
                }
                gutterrenderer.marks, .gcl-marks {
                    background-color: #232323;
                    color: #cccccc;
                    padding-left: 4px;
                    padding-right: 4px;
                }
                gutterrenderer.fold, .gcl-fold {
                    background-color: #1e1e1e;
                    color: #cccccc;
                    padding-left: 4px;
                    padding-right: 4px;
                }
                gutterrenderer.marks image, .gcl-marks image, gutterrenderer.marks widget, .gcl-marks widget {
                    min-width: 16px;
                    min-height: 16px;
                    -gtk-icon-transform: scale(1.4);
                }
                "
                gtk_ffi::call gtk_css_provider_load_from_data void pointer $css_provider string $css_data ssize -1
                set display [gtk_ffi::call gdk_display_get_default pointer]
                gtk_ffi::call gtk_style_context_add_provider_for_display void pointer $display pointer $css_provider int 800
                set ::gcl::fold_engine::css_loaded 1
            }

            set tag_table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer $buf]
            set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $tag_table string "gcl_fold_hidden"]
            if {$tag == 0} {
                set tag [gtk_ffi::call gtk_text_buffer_create_tag pointer pointer $buf string "gcl_fold_hidden" string "invisible" bool 1 pointer 0]
            }

            # Disable GTK built-in line marks renderer to avoid redundant 3rd column
            gtk_ffi::call gtk_source_view_set_show_line_marks void pointer $ptr int 0
            
            # Configure mark attributes for visual UI (higher priority integer takes precedence)
            set attrs_open [gtk_ffi::call gtk_source_mark_attributes_new pointer]
            gtk_ffi::call gtk_source_mark_attributes_set_icon_name void pointer $attrs_open string "list-remove-symbolic"
            gtk_ffi::call gtk_source_view_set_mark_attributes void pointer $ptr string "fold-open" pointer $attrs_open int 10
            
            set attrs_closed [gtk_ffi::call gtk_source_mark_attributes_new pointer]
            gtk_ffi::call gtk_source_mark_attributes_set_icon_name void pointer $attrs_closed string "list-add-symbolic"
            gtk_ffi::call gtk_source_view_set_mark_attributes void pointer $ptr string "fold-closed" pointer $attrs_closed int 10

            set attrs_bookmark [gtk_ffi::call gtk_source_mark_attributes_new pointer]
            gtk_ffi::call gtk_source_mark_attributes_set_icon_name void pointer $attrs_bookmark string "emblem-favorite-symbolic"
            gtk_ffi::call gtk_source_view_set_mark_attributes void pointer $ptr string "bookmark" pointer $attrs_bookmark int 100

            set attrs_breakpoint [gtk_ffi::call gtk_source_mark_attributes_new pointer]
            gtk_ffi::call gtk_source_mark_attributes_set_icon_name void pointer $attrs_breakpoint string "media-record-symbolic"
            gtk_ffi::call gtk_source_view_set_mark_attributes void pointer $ptr string "breakpoint" pointer $attrs_breakpoint int 90



            # Attach gesture to the main SourceView widget ($ptr) with CAPTURE phase (enum 1)
            set gesture [gtk_ffi::call gtk_gesture_click_new pointer]
            gtk_ffi::call gtk_event_controller_set_propagation_phase void pointer $gesture int 1
            gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $gesture
            gtk_ffi::signal_connect $gesture "pressed" {pointer int double double} [list ::gcl::fold_engine::on_gutter_pressed $cmd $ptr]
            puts "CONSOLE: Gesture $gesture added to SourceView $ptr"
            
            # Bind to buffer changes to dynamically update fold marks
            set signal_id [gtk_ffi::signal_connect $buf "changed" {} [list ::gcl::fold_engine::update_marks_deferred $cmd $ptr]]
            
            # Initial scan
            update_marks $cmd $ptr
        }

        proc update_marks_deferred {cmd ptr args} {
            if {[info exists ::gcl::fold_timer($ptr)]} {
                after cancel $::gcl::fold_timer($ptr)
            }
            set ::gcl::fold_timer($ptr) [after 200 [list ::gcl::fold_engine::update_marks $cmd $ptr]]
        }

        proc update_marks {cmd ptr} {
            set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
            
            set start_iter [gcl::malloc 80]
            set end_iter [gcl::malloc 80]
            gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf pointer $start_iter
            gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $end_iter
            
            # Remove existing fold marks
            gtk_ffi::call gtk_source_buffer_remove_source_marks void pointer $buf pointer $start_iter pointer $end_iter string "fold-open"
            gtk_ffi::call gtk_source_buffer_remove_source_marks void pointer $buf pointer $start_iter pointer $end_iter string "fold-closed"
            
            set text [gtk_ffi::call gtk_text_buffer_get_text string pointer $buf pointer $start_iter pointer $end_iter bool 1]
            set lines [split $text "\n"]
            
            set line 0
            foreach l $lines {
                set open_count [regexp -all \{ $l]
                set close_count [regexp -all \} $l]
                if {$open_count > $close_count} {
                    gtk_ffi::call gtk_text_buffer_get_iter_at_line void pointer $buf pointer $start_iter int $line
                    
                    set check_iter [gcl::malloc 80]
                    gtk_ffi::call gtk_text_iter_assign void pointer $check_iter pointer $start_iter
                    gtk_ffi::call gtk_text_iter_forward_to_line_end bool pointer $check_iter
                    
                    set tag_table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer $buf]
                    set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $tag_table string "gcl_fold_hidden"]
                    
                    if {$tag != 0} {
                        set is_hidden [gtk_ffi::call gtk_text_iter_has_tag bool pointer $start_iter pointer $tag]
                        if {$is_hidden} {
                            gcl::free $check_iter
                            incr line
                            continue
                        }
                    }

                    set is_folded 0
                    if {$tag != 0} {
                        set is_folded [gtk_ffi::call gtk_text_iter_has_tag bool pointer $check_iter pointer $tag]
                    }
                    gcl::free $check_iter
                    
                    if {$is_folded} {
                        gtk_ffi::call gtk_source_buffer_create_source_mark pointer pointer $buf pointer 0 string "fold-closed" pointer $start_iter
                    } else {
                        gtk_ffi::call gtk_source_buffer_create_source_mark pointer pointer $buf pointer 0 string "fold-open" pointer $start_iter
                    }
                }
                incr line
            }
            gcl::free $start_iter
            gcl::free $end_iter
        }

        proc open_all {cmd ptr} {
            set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
            set start_iter [gcl::malloc 80]
            set end_iter [gcl::malloc 80]
            gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf pointer $start_iter
            gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $end_iter
            gtk_ffi::call gtk_text_buffer_remove_tag_by_name void pointer $buf string "gcl_fold_hidden" pointer $start_iter pointer $end_iter
            gcl::free $start_iter
            gcl::free $end_iter
            # Refresh gutter indicators
            update_marks $cmd $ptr
        }

        proc close_all {cmd ptr} {
            set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
            set total_lines [gtk_ffi::call gtk_text_buffer_get_line_count int pointer $buf]

            # First pass: collect all top-level foldable blocks
            set line 0
            while {$line < $total_lines} {
                set end_line [scan_block $buf $line]
                if {$end_line > $line} {
                    set start_tag_iter [gcl::malloc 80]
                    set end_tag_iter [gcl::malloc 80]
                    gtk_ffi::call gtk_text_buffer_get_iter_at_line void pointer $buf pointer $start_tag_iter int $line
                    gtk_ffi::call gtk_text_iter_forward_to_line_end bool pointer $start_tag_iter
                    gtk_ffi::call gtk_text_buffer_get_iter_at_line void pointer $buf pointer $end_tag_iter int $end_line

                    gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string "gcl_fold_hidden" pointer $start_tag_iter pointer $end_tag_iter
                    gcl::free $start_tag_iter
                    gcl::free $end_tag_iter
                    # Skip past this block so nested blocks are hidden inside it
                    set line $end_line
                } else {
                    incr line
                }
            }
            # Refresh gutter indicators
            update_marks $cmd $ptr
        }

        proc destroy_popover {popover} {
            gtk_ffi::call gtk_widget_unparent void pointer $popover
        }

        proc on_gutter_pressed {cmd ptr gesture n_press x y} {
            # Restrict gutter click activation to Bookmarks (36px..60px) and Fold indicators (60px..84px)
            if {$x < 36.0 || $x > 84.0} {
                return
            }
            set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
            
            set by [expr {int($y)}]
            
            # Map window Y coordinate from left gutter window (enum 3 = GTK_TEXT_WINDOW_LEFT) to buffer Y coordinate
            set buffer_y_ptr [gcl::malloc 4]
            gtk_ffi::call gtk_text_view_window_to_buffer_coords void pointer $ptr int 3 int 0 int $by pointer 0 pointer $buffer_y_ptr
            set buffer_y [gcl::peek $buffer_y_ptr 0 int]
            gcl::free $buffer_y_ptr

            set iter [gcl::malloc 80]
            gtk_ffi::call gtk_text_view_get_line_at_y void pointer $ptr pointer $iter int $buffer_y pointer 0
            set line [gtk_ffi::call gtk_text_iter_get_line int pointer $iter]
            
            if {$line >= 0} {
                if {$x >= 36.0 && $x <= 60.0} {
                    # Clicked in Bookmarks Gutter Column (36..60px)
                    sourceView_mark_cmd $cmd $ptr toggle $line "bookmark" "emblem-favorite-symbolic"
                } elseif {$x > 60.0 && $x <= 84.0} {
                    # Clicked in Fold Gutter Column (60..84px)
                    set m1 [gtk_ffi::call gtk_source_buffer_get_source_marks_at_line pointer pointer $buf int $line string "fold-open"]
                    set m2 [gtk_ffi::call gtk_source_buffer_get_source_marks_at_line pointer pointer $buf int $line string "fold-closed"]
                    if {$m1 != 0 || $m2 != 0} {
                        if {$m1 != 0} { gtk_ffi::call g_slist_free void pointer $m1 }
                        if {$m2 != 0} { gtk_ffi::call g_slist_free void pointer $m2 }
                        toggle_fold $cmd $ptr $line
                    }
                }
            }
            
            gcl::free $iter
        }

        proc toggle_fold {cmd ptr line} {
            if {[catch {
                set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                
                set start_iter [gcl::malloc 80]
                gtk_ffi::call gtk_text_buffer_get_iter_at_line void pointer $buf pointer $start_iter int $line
                
                set start_tag_iter [gcl::malloc 80]
                gtk_ffi::call gtk_text_iter_assign void pointer $start_tag_iter pointer $start_iter
                gtk_ffi::call gtk_text_iter_forward_to_line_end bool pointer $start_tag_iter
                
                set tag_table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer $buf]
                set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $tag_table string "gcl_fold_hidden"]
                
                set is_folded 0
                if {$tag != 0} {
                    set is_folded [gtk_ffi::call gtk_text_iter_has_tag bool pointer $start_tag_iter pointer $tag]
                }
                
                set end_line [scan_block $buf $line]
                puts "toggle_fold: line $line, end_line $end_line"
                if {$end_line <= $line} {
                    puts "toggle_fold: aborting because end_line <= line"
                    return
                }

                set total_lines [gtk_ffi::call gtk_text_buffer_get_line_count int pointer $buf]
                set target_end_line [expr {$end_line + 1}]
                if {$target_end_line >= $total_lines} {
                    set target_end_line [expr {$total_lines - 1}]
                }

                set end_tag_iter [gcl::malloc 80]
                if {$target_end_line == [expr {$total_lines - 1}]} {
                    gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $end_tag_iter
                } else {
                    gtk_ffi::call gtk_text_buffer_get_iter_at_line void pointer $buf pointer $end_tag_iter int $target_end_line
                }
                
                if {$is_folded} {
                    puts "toggle_fold: unfolding"
                    gtk_ffi::call gtk_text_buffer_remove_tag_by_name void pointer $buf string "gcl_fold_hidden" pointer $start_tag_iter pointer $end_tag_iter
                } else {
                    puts "toggle_fold: folding"
                    gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string "gcl_fold_hidden" pointer $start_tag_iter pointer $end_tag_iter
                }
                gcl::free $start_iter
                gcl::free $start_tag_iter
                gcl::free $end_tag_iter
                
                update_marks $cmd $ptr
            } err]} {
                puts "ERROR in toggle_fold: $err"
            }
        }

        proc scan_block {buf start_line} {
            set line $start_line
            set num_lines [gtk_ffi::call gtk_text_buffer_get_line_count int pointer $buf]
            set depth 0
            set iter [gcl::malloc 80]
            set end_iter [gcl::malloc 80]
            
            while {$line < $num_lines} {
                gtk_ffi::call gtk_text_buffer_get_iter_at_line void pointer $buf pointer $iter int $line
                gtk_ffi::call gtk_text_iter_assign void pointer $end_iter pointer $iter
                gtk_ffi::call gtk_text_iter_forward_to_line_end bool pointer $end_iter
                
                set line_text [gtk_ffi::call gtk_text_buffer_get_text string pointer $buf pointer $iter pointer $end_iter bool 1]
                
                set opens [regexp -all \{ $line_text]
                set closes [regexp -all \} $line_text]
                
                incr depth $opens
                incr depth -$closes
                
                if {$depth <= 0 && $line > $start_line} {
                    gcl::free $iter
                    gcl::free $end_iter
                    return $line
                }
                incr line
            }
            gcl::free $iter
            gcl::free $end_iter
            return $start_line
        }
    }
}
