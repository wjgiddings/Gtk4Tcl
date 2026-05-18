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

#REF: Gtk4Tcl_Widgets.tcl
# puts "LOADING WIDGETS FROM: [info script]"
namespace eval gcl {
    ## @brief Creates a new Tcl command bound to a GTK widget pointer.
    ## @brief Creates a new Tcl command bound to a GTK widget pointer.
    proc create_widget_command {cmd ptr type} {
        variable ptr_to_cmd; set ptr [expr {$ptr}]; set ptr_to_cmd($ptr) $cmd
        variable ptr_to_type; set ptr_to_type($ptr) $type
        variable type_to_cmds; lappend type_to_cmds($type) $cmd
        variable commands; variable subCommands
        if {[is_widget_type $type] && [lsearch -exact {window dialog shortcutsWindow popover popoverMenu emojiChooser menuButton infoBar} $type] == -1} { 
            gtk_ffi::call gtk_widget_set_visible void pointer $ptr bool 1 
        }
        
        proc ::$cmd {sub args} [subst -nocommands {
            return [::gcl::widget_command $cmd $ptr $type \$sub {*}\$args]
        }]
        trace add command ::$cmd rename [list gcl::_track_rename $ptr]
    }

    ## @brief Standard widget command dispatcher.

    proc widget_command {cmd ptr type sub args} {
        variable ptr_to_cmd; set ptr [expr {$ptr}]; set cmd_name $ptr_to_cmd($ptr)
        set ::gcl::ptr_to_type($ptr) $type
        set is_valid 0
        variable commands; variable subCommands
        if {[lsearch -exact $commands(universal) $sub] != -1} { set is_valid 1 }
        if {[info exists commands($type)] && [lsearch -exact $commands($type) $sub] != -1} { set is_valid 1 }
        if {!$is_valid} { error "Unknown command '$sub' for widget type '$type'. Valid commands: [lsort [concat $commands(universal) [expr {[info exists commands($type)] ? $commands($type) : ""}]]]" }
        if {[info exists subCommands($type,$sub)]} { set sub_sub [lindex $args 0]; if {[lsearch -exact $subCommands($type,$sub) $sub_sub] == -1} { error "Unknown sub-command '$sub_sub' for '$type $sub'. Valid: $subCommands($type,$sub)" } }

        ::switch -- $sub {
            pointer { return $ptr }
            type { return $type }
            configure { gcl::configure_widget $cmd $ptr $type $args }
            signal_connect {
                set sig [lindex $args 0]; set types [lindex $args 1]; set script [lindex $args 2]
                set id [gtk_ffi::signal_connect $ptr $sig $types [list gcl::signal_callback $ptr $script]]
                set ::gcl::active_signals($ptr,$id) [list $sig $script]
                return $id
            }
            popup { gtk_ffi::call gtk_popover_popup void pointer $ptr }
            popdown { gtk_ffi::call gtk_popover_popdown void pointer $ptr }
            groups { if {$type eq "keyFile"} { return [gcl::keyFile_cmd $cmd $ptr groups {*}$args] } }
            keys { if {$type eq "keyFile"} { return [gcl::keyFile_cmd $cmd $ptr keys {*}$args] } }
            load {
                if {$type eq "keyFile"} {
                    return [gcl::keyFile_cmd $cmd $ptr load {*}$args]
                } elseif {[gcl::is_text_widget $type]} {
                    set filename ""; set format "text"; set idx 0; while {$idx < [llength $args]} { set a [lindex $args $idx]; if {$a eq "-format"} { set format [lindex $args [incr idx]] } else { set filename $a }; incr idx }; if {$filename eq ""} { error "load requires a filename" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set fp [open $filename r]; set text [read $fp]; close $fp; if {$format eq "markup"} { gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string "" int 0; set iter [gcl::malloc 80]; gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf pointer $iter; gtk_ffi::call gtk_text_buffer_insert_markup void pointer $buf pointer $iter string $text int -1; gcl::free $iter } elseif {$format eq "tcl"} { gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string "" int 0; foreach item $text { set txt [lindex $item 0]; set tags [lindex $item 1]; set iter [gcl::malloc 80]; gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $iter; set start_mark [gtk_ffi::call gtk_text_buffer_create_mark pointer pointer $buf string "tmpsmark" pointer $iter bool 1]; gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $txt int -1; set end_iter [gcl::malloc 80]; gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $end_iter; set start_iter [gcl::malloc 80]; gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $start_iter pointer $start_mark; foreach t $tags { gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string $t pointer $start_iter pointer $end_iter }; gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer $start_mark; gcl::free $iter; gcl::free $end_iter; gcl::free $start_iter } } else { gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string $text int -1 }
                } else {
                    error "Command 'load' only supported for keyFile or text/sourceView widgets"
                }
            }
            hasGroup { if {$type eq "keyFile"} { return [gcl::keyFile_cmd $cmd $ptr hasGroup {*}$args] } }
            hasKey { if {$type eq "keyFile"} { return [gcl::keyFile_cmd $cmd $ptr hasKey {*}$args] } }
            removeGroup { if {$type eq "keyFile"} { return [gcl::keyFile_cmd $cmd $ptr removeGroup {*}$args] } }
            removeKey { if {$type eq "keyFile"} { return [gcl::keyFile_cmd $cmd $ptr removeKey {*}$args] } }
            free { if {$type eq "keyFile"} { return [gcl::keyFile_cmd $cmd $ptr free {*}$args] } }
            open {
                if {$type ne "fileDialog"} { error "Command 'open' only for fileDialog" }
                set parent 0; set callback ""; foreach {o v} $args { if {$o eq "-parent"} { set parent [gcl::get_ptr $v] }; if {$o eq "-callback"} { set callback $v } }
                set cb_ptr [gtk_ffi::get_async_cb]; set data_ptr [gtk_ffi::new_async_data [list gcl::file_dialog_complete $callback "open"]]; gtk_ffi::call gtk_file_dialog_open void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr
            }
            save {
                if {$type eq "fileDialog"} {
                    set parent 0; set callback ""; foreach {o v} $args { if {$o eq "-parent"} { set parent [gcl::get_ptr $v] }; if {$o eq "-callback"} { set callback $v } }
                    set cb_ptr [gtk_ffi::get_async_cb]; set data_ptr [gtk_ffi::new_async_data [list gcl::file_dialog_complete $callback "save"]]; gtk_ffi::call gtk_file_dialog_save void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr
                } elseif {[gcl::is_text_widget $type]} {
                    set filename ""; set format "text"; set idx 0; while {$idx < [llength $args]} { set a [lindex $args $idx]; if {$a eq "-format"} { set format [lindex $args [incr $idx]] } else { set filename $a }; incr $idx }
                    if {$filename eq ""} { error "save requires a filename" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    if {$format eq "markup"} { set iter_start [gcl::malloc 80]; set iter_end [gcl::malloc 80]; gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf pointer $iter_start; gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $iter_end; set text [gtk_ffi::get_markup $buf $iter_start $iter_end]; gcl::free $iter_start; gcl::free $iter_end } elseif {$format eq "tcl"} { set text [gtk_ffi::dump $buf] } else { set iter_start [gcl::malloc 80]; set iter_end [gcl::malloc 80]; gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf pointer $iter_start; gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $iter_end; set text [gtk_ffi::call gtk_text_buffer_get_text string pointer $buf pointer $iter_start pointer $iter_end bool 0]; gcl::free $iter_start; gcl::free $iter_end }
                    set fp [open $filename w]; puts -nonewline $fp $text; close $fp
                } elseif {$type eq "keyFile"} {
                    return [gcl::keyFile_cmd $cmd $ptr save {*}$args]
                } else { error "Command 'save' not supported for widget type '$type'" }
            }
            write {
                if {$type eq "keyFile"} {
                    return [gcl::keyFile_cmd $cmd $ptr write {*}$args]
                } else { error "Command 'write' not supported for widget type '$type'" }
            }
            run {
                if {$type eq "printOperation"} { return [gcl::print_operation_run $cmd {*}$args] }
                error "Command 'run' not supported for widget type '$type'"
            }
            getSelection {
                if {$type eq "selectionModel"} { return [gcl::_get_selection $ptr] }
                error "Command 'getSelection' only for selectionModel"
            }
            getSelectedData {
                if {$type eq "selectionModel"} { return [gcl::_get_selected_data $ptr] }
                error "Command 'getSelectedData' only for selectionModel"
            }
            setSelection {
                if {$type eq "selectionModel"} { gcl::_set_selection $ptr [lindex $args 0]; return }
                error "Command 'setSelection' only for selectionModel"
            }
            start { if {"$type" eq "spinner"} { gtk_ffi::call gtk_spinner_start void pointer $ptr } }
            pulse { if {"$type" eq "progressBar"} { gtk_ffi::call gtk_progress_bar_pulse void pointer $ptr } }
            
            addMessageHandler {
                if {"$type" ne "webView"} { error "addMessageHandler only supported on webView" }
                return [gcl::add_message_handler $ptr {*}$args]
            }
            evaluate {
                if {"$type" ne "webView"} { error "evaluate only supported on webView" }
                return [gcl::evaluate_javascript $ptr {*}$args]
            }
            spawn - feed - selectAll {
                if {"$type" ne "terminal"} { error "$sub only supported on terminal" }
                return [gcl::terminal_cmd $cmd $ptr $sub {*}$args]
            }

            tick {
                set script [lindex $args 0]
                gtk_ffi::add_tick_callback $ptr [list gcl::signal_callback $ptr "eval {$script}; return 1"]
            }
            get {
                if {"$type" eq "scale"} { return [gtk_ffi::call gtk_range_get_value double pointer $ptr] }
                if {"$type" eq "switch"} { return [gtk_ffi::get_property $ptr "active" bool] }
                if {"$type" eq "entry"} { return [gtk_ffi::get_property $ptr "text" string] }
                if {"$type" eq "text" || "$type" eq "sourceView"} {
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    return [gtk_ffi::get_text $buf]
                }
                if {"$type" eq "keyFile"} { return [gcl::keyFile_cmd $cmd $ptr get {*}$args] }
                if {"$type" eq "dropDown"} {
                    set idx [gtk_ffi::call gtk_drop_down_get_selected int pointer $ptr]
                    if {$idx == -1 || $idx == 4294967295} { return "" }
                    set model [gtk_ffi::call gtk_drop_down_get_model pointer pointer $ptr]
                    if {$model == 0} { return "" }
                    set item [gtk_ffi::call g_list_model_get_item pointer pointer $model int $idx]
                    if {$item != 0} {
                        set str [gtk_ffi::call gtk_string_object_get_string string pointer $item]
                        gtk_ffi::call g_object_unref void pointer $item
                        return $str
                    }
                    return ""
                }
            }
            set {
                if {"$type" eq "scale"} { gtk_ffi::call gtk_range_set_value void pointer $ptr double [lindex $args 0] }
                if {"$type" eq "switch"} { gtk_ffi::set_property $ptr "active" bool [lindex $args 0] }
                if {"$type" eq "entry"} { gtk_ffi::set_property $ptr "text" string [lindex $args 0] }
                if {"$type" eq "text" || "$type" eq "sourceView"} {
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string [lindex $args 0] int -1
                }
                if {"$type" eq "keyFile"} { gcl::keyFile_cmd $cmd $ptr set {*}$args }
            }
            addColumn {
                if {"$type" ne "columnView"} { error "addColumn only supported on columnView" }
                set title [lindex $args 0]; set opts [lrange $args 1 end]
                set setup_script ""; set bind_script ""; set teardown_script ""; set resizable 0; set fixed_width -1; set expand 0; set sorter ""; set data_idx -1; set sort_type ""
                foreach {o v} $opts {
                    ::switch -- $o {
                        -setup { set setup_script $v }
                        -bind { set bind_script $v }
                        -teardown { set teardown_script $v }
                        -resizable { set resizable $v }
                        -fixedWidth { set fixed_width $v }
                        -expand { set expand $v }
                        -sorter { set sorter $v }
                        -dataIndex { set data_idx $v }
                        -sort { set sort_type $v }
                    }
                }
                
                if {$sorter eq "" && $sort_type ne "" && $data_idx != -1} {
                    if {$sort_type eq "string"} { set sorter [gcl::stringSorter $data_idx] }
                    if {$sort_type eq "numeric"} { set sorter [gcl::numericSorter $data_idx] }
                }
                
                set factory [gtk_ffi::call gtk_signal_list_item_factory_new pointer]
                gtk_ffi::signal_connect $factory "setup" {pointer} [list gcl::_cv_setup $setup_script]
                gtk_ffi::signal_connect $factory "bind" {pointer} [list gcl::_cv_bind $cmd_name $bind_script]
                if {$teardown_script ne ""} {
                    gtk_ffi::signal_connect $factory "teardown" {pointer} [list gcl::_cv_teardown $teardown_script]
                }
                
                set col [gtk_ffi::call gtk_column_view_column_new pointer string $title pointer $factory]
                gtk_ffi::call gtk_column_view_column_set_resizable void pointer $col bool $resizable
                if {$fixed_width != -1} { gtk_ffi::call gtk_column_view_column_set_fixed_width void pointer $col int $fixed_width }
                gtk_ffi::call gtk_column_view_column_set_expand void pointer $col bool $expand
                
                if {$sorter ne ""} {
                    set s_ptr [gcl::get_ptr $sorter]
                    gtk_ffi::call gtk_column_view_column_set_sorter void pointer $col pointer $s_ptr
                }

                gtk_ffi::call gtk_column_view_append_column void pointer $ptr pointer $col
                
                set col_cmd [gcl::new_id cvc]
                gcl::create_widget_command $col_cmd $col columnViewColumn
                return $col_cmd
            }
            enableSorting {
                if {"$type" ne "columnView"} { error "enableSorting only supported on columnView" }
                set model_cmd [$cmd_name cget -model]
                set s_ptr [gtk_ffi::call gtk_column_view_get_sorter pointer pointer $ptr]
                # Create a SortListModel wrapping the current model and view's multi-sorter
                set sm_cmd [gcl::sortListModel $model_cmd $s_ptr]
                $cmd_name configure -model $sm_cmd
                return $sm_cmd
            }
            setFactory {
                set opts $args
                set setup_script ""; set bind_script ""; set teardown_script ""
                foreach {o v} $opts {
                    if {$o eq "-setup"} { set setup_script $v }
                    if {$o eq "-bind"} { set bind_script $v }
                    if {$o eq "-teardown"} { set teardown_script $v }
                }
                set factory [gtk_ffi::call gtk_signal_list_item_factory_new pointer]
                gtk_ffi::signal_connect $factory "setup" {pointer} [list gcl::_cv_setup $setup_script]
                gtk_ffi::signal_connect $factory "bind" {pointer} [list gcl::_cv_bind $cmd_name $bind_script]
                if {$teardown_script ne ""} {
                    gtk_ffi::signal_connect $factory "teardown" {pointer} [list gcl::_cv_teardown $teardown_script]
                }
                if {$type eq "listView"} {
                    gtk_ffi::call gtk_list_view_set_factory void pointer $ptr pointer $factory
                } elseif {$type eq "gridView"} {
                    gtk_ffi::call gtk_grid_view_set_factory void pointer $ptr pointer $factory
                } else {
                    gtk_ffi::call gtk_column_view_set_factory void pointer $ptr pointer $factory
                }
                return $factory
            }
            scrollTo {
                set idx [lindex $args 0]
                if {$type eq "listView"} {
                    gtk_ffi::call gtk_list_view_scroll_to void pointer $ptr int $idx int 0 pointer 0
                } elseif {$type eq "gridView"} {
                    gtk_ffi::call gtk_grid_view_scroll_to void pointer $ptr int $idx int 0 pointer 0
                } elseif {$type eq "columnView"} {
                    gtk_ffi::call gtk_column_view_scroll_to void pointer $ptr int $idx int 0 pointer 0
                }
            }
            getSorter {
                if {"$type" ne "columnView"} { error "getSorter only supported on columnView" }
                set s_ptr [gtk_ffi::call gtk_column_view_get_sorter pointer pointer $ptr]
                return [gcl::_wrap_sorter $s_ptr]
            }
            setRow {
                if {"$type" ne "treeExpander"} { error "setRow only for treeExpander" }
                set row_ptr [lindex $args 0]
                gtk_ffi::call gtk_tree_expander_set_list_row void pointer $ptr pointer $row_ptr
            }
            getItem {
                # Helper for GtkTreeListRow to get the original object
                set row_ptr [lindex $args 0]
                return [gtk_ffi::call gtk_tree_list_row_get_item pointer pointer $row_ptr]
            }
            clear {
                if {[lsearch -exact {box listBox grid stack flowBox} $type] != -1} { 
                    set child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
                    while {$child != 0} { 
                        set next [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $child]
                        if {[info exists gcl::ptr_to_cmd($child)]} {
                            [set gcl::ptr_to_cmd($child)] destroy
                        } else {
                            gtk_ffi::call gtk_widget_unparent void pointer $child 
                        }
                        set child $next 
                    } 
                } elseif {$type eq "text"} { 
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set s [gcl::malloc 80]; set e [gcl::malloc 80]
                    gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf pointer $s
                    gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $e
                    gtk_ffi::call gtk_text_buffer_delete void pointer $buf pointer $s pointer $e
                    gcl::free $s; gcl::free $e 
                }
            }
            attach {
                set widget_cmd [lindex $args 0]
                set widget_ptr [gcl::get_ptr $widget_cmd]
                gtk_ffi::call gtk_widget_add_controller void pointer $widget_ptr pointer $ptr
            }
            cget { return [gcl::cget_widget $ptr $type [lindex $args 0]] }
            show { if {"$type" eq "fileChooser"} { gtk_ffi::call gtk_native_dialog_show void pointer $ptr } else { gtk_ffi::call gtk_widget_set_visible void pointer $ptr bool 1; if {[is_window_type $type]} { gtk_ffi::call gtk_window_present void pointer $ptr } } }
            hide { gtk_ffi::call gtk_widget_set_visible void pointer $ptr bool 0 }
            destroy {
                # Cleanup CSS style provider if exists (MUST happen before unparenting/disposal)
                if {[info exists ::gcl::widget_provider($ptr)]} {
                    set _context [gtk_ffi::call gtk_widget_get_style_context pointer pointer $ptr]
                    if {$_context != 0} {
                        gtk_ffi::call gtk_style_context_remove_provider void pointer $_context pointer $::gcl::widget_provider($ptr)
                    }
                    gtk_ffi::call g_object_unref void pointer $::gcl::widget_provider($ptr)
                    unset ::gcl::widget_provider($ptr)
                }
                unset -nocomplain ::gcl::widget_css($ptr)

                # 0. Widget-specific cleanup
                if {"$type" eq "canvas"} {
                    if {[info commands ::gcl::canvas_cleanup] ne ""} {
                        catch { ::gcl::canvas_cleanup $cmd_name }
                    }
                }
                set was_parented 0
                if {[gcl::is_widget_type $type]} {
                    # -1. Recursive cleanup for children
                    set _child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
                    while {$_child != 0} {
                        gcl::recursive_cleanup $_child
                        set _child [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $_child]
                    }
                    # Unparent if not a window
                    if {![is_window_type $type]} {
                        set _p [gtk_ffi::call gtk_widget_get_parent pointer pointer $ptr]
                        if {$_p != 0} { 
                            set was_parented 1
                            catch { gtk_ffi::call gtk_widget_unparent void pointer $ptr } 
                        }
                    }
                }
                # 1. Stop media if applicable
                if {"$type" eq "video" || "$type" eq "audio"} { 
                    set _s [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]
                    if {$_s != 0} { gtk_ffi::set_property $_s "playing" bool 0 }
                }
                # 2. Cleanup traces and variables
                foreach _a {label_vars entry_vars searchEntry_vars combo_vars check_vars} {
                    if {[info exists gcl::${_a}($ptr)]} {
                        set _v [set gcl::${_a}($ptr)]
                        set _t [expr {$_a eq "label_vars" ? "label_var_trace" : ($_a eq "combo_vars" ? "combo_var_trace" : "entry_var_trace")}]
                        if {$_a eq "check_vars"} { set _t "check_var_trace" }
                        catch { trace remove variable ::$_v write [list gcl::$_t $ptr] }
                        unset gcl::${_a}($ptr)
                    }
                }
                # 3. Cleanup window specific resources
                if {[is_window_type $type]} {
                    if {[info exists ::${cmd_name}_group]} {
                        gtk_ffi::call g_object_unref void pointer [set ::${cmd_name}_group]
                        unset ::${cmd_name}_group
                    }
                    gtk_ffi::call gtk_window_destroy void pointer $ptr
                } else {
                    if {!$was_parented} {
                        gtk_ffi::call g_object_unref void pointer $ptr
                    }
                }
                # 4. Global state cleanup
                unset -nocomplain gcl::data_store($ptr)
                unset -nocomplain gcl::ptr_to_cmd($ptr)
                foreach _k [array names gcl::signal_handlers "$ptr,*"] { unset gcl::signal_handlers($_k) }
                
                # 5. Command cleanup (Must be last)
                rename ::$cmd_name ""
            }
            add {
                if {[lsearch -exact {box window grid scrolledWindow notebook frame aspectFrame paned expander stack actionBar flowBox listBox revealer overlay searchBar headerBar menu popover menuButton treeExpander listItem centerBox gridView} $type] == -1} { error "Command 'add' only for containers" }
                set child_cmd [lindex $args 0]
                if {![string match "::*" $child_cmd] && [info commands "::$child_cmd"] ne ""} { set child_cmd "::$child_cmd" }
                set child_ptr [$child_cmd pointer]; set extra [lrange $args 1 end]
                set _p 0
                if {[gcl::is_widget_type [$child_cmd type]]} {
                    set _p [gtk_ffi::call gtk_widget_get_parent pointer pointer $child_ptr]
                    if {$_p != 0} { gtk_ffi::call gtk_widget_unparent void pointer $child_ptr }
                }
                ::switch -- $type {
                    box {
                        gtk_ffi::call gtk_box_append void pointer $ptr pointer $child_ptr
                        set orient [gtk_ffi::call gtk_orientable_get_orientation int pointer $ptr]
                        set has_expand 0; set expand 0; set has_fill 0; set fill {1 1}
                        foreach {o v} $extra { 
                            if {$o eq "-expand"} { set expand $v; set has_expand 1 }
                            if {$o eq "-fill"} { set fill $v; set has_fill 1 } 
                        }
                        if {$has_expand} {
                            if {$orient == 0} { gtk_ffi::call gtk_widget_set_hexpand void pointer $child_ptr bool $expand } else { gtk_ffi::call gtk_widget_set_vexpand void pointer $child_ptr bool $expand }
                        }
                        if {$has_fill} {
                            if {[llength $fill] == 1} { set hf $fill; set vf $fill } else { set hf [lindex $fill 0]; set vf [lindex $fill 1] }
                            gtk_ffi::call gtk_widget_set_halign void pointer $child_ptr int [expr {$hf ? 0 : 3}]
                            gtk_ffi::call gtk_widget_set_valign void pointer $child_ptr int [expr {$vf ? 0 : 3}]
                        }
                    }
                    treeExpander { gtk_ffi::call gtk_tree_expander_set_child void pointer $ptr pointer $child_ptr }
                    actionBar { gtk_ffi::call gtk_action_bar_pack_start void pointer $ptr pointer $child_ptr }
                    flowBox { gtk_ffi::call gtk_flow_box_insert void pointer $ptr pointer $child_ptr int -1 }
                    listBox { gtk_ffi::call gtk_list_box_append void pointer $ptr pointer $child_ptr }
                    grid { set col 0; set row 0; set cw 1; set rh 1; foreach {o v} $extra { if {$o eq "-column"} { set col $v }; if {$o eq "-row"} { set row $v }; if {$o eq "-columnSpan"} { set cw $v }; if {$o eq "-rowSpan"} { set rh $v } }; gtk_ffi::call gtk_grid_attach void pointer $ptr pointer $child_ptr int $col int $row int $cw int $rh }
                    window { gtk_ffi::call gtk_window_set_child void pointer $ptr pointer $child_ptr }
                    frame { gtk_ffi::call gtk_frame_set_child void pointer $ptr pointer $child_ptr }
                    aspectFrame { gtk_ffi::call gtk_aspect_frame_set_child void pointer $ptr pointer $child_ptr }
                    paned { set start [gtk_ffi::call gtk_paned_get_start_child pointer pointer $ptr]; if {$start == 0} { gtk_ffi::call gtk_paned_set_start_child void pointer $ptr pointer $child_ptr } else { gtk_ffi::call gtk_paned_set_end_child void pointer $ptr pointer $child_ptr; gtk_ffi::call g_object_set void pointer $ptr string "resize-end-child" bool 1 pointer 0 } }
                    scrolledWindow { gtk_ffi::call gtk_scrolled_window_set_child void pointer $ptr pointer $child_ptr }
                    expander { gtk_ffi::call gtk_expander_set_child void pointer $ptr pointer $child_ptr }
                    overlay { gtk_ffi::call gtk_overlay_set_child void pointer $ptr pointer $child_ptr }
                    revealer { gtk_ffi::call gtk_revealer_set_child void pointer $ptr pointer $child_ptr }
                    notebook { set label "Page"; foreach {o v} $extra { if {$o eq "-label"} { set label $v } }; set lbl [gtk_ffi::call gtk_label_new pointer string $label]; gtk_ffi::call gtk_notebook_append_page int pointer $ptr pointer $child_ptr pointer $lbl }
                    headerBar { set side "start"; foreach {o v} $extra { if {$o eq "-side"} { set side $v } }; if {$side eq "center"} { gtk_ffi::call gtk_header_bar_set_title_widget void pointer $ptr pointer $child_ptr } elseif {$side eq "end"} { gtk_ffi::call gtk_header_bar_pack_end void pointer $ptr pointer $child_ptr } else { gtk_ffi::call gtk_header_bar_pack_start void pointer $ptr pointer $child_ptr } }
                    menu { if {[$child_cmd type] eq "menu"} { gtk_ffi::call g_menu_append_submenu void pointer $ptr string [$child_cmd label] pointer $child_ptr } else { gtk_ffi::call g_menu_append_item void pointer $ptr pointer $child_ptr } }
                    stack { set name "page[incr ::gcl::widget_count]"; set title $name; foreach {o v} $extra { if {$o eq "-name"} { set name $v }; if {$o eq "-title"} { set title $v } }; gtk_ffi::call gtk_stack_add_titled void pointer $ptr pointer $child_ptr string $name string $title }
                    popover { gtk_ffi::call gtk_popover_set_child void pointer $ptr pointer $child_ptr }
                    menuButton { gtk_ffi::call gtk_menu_button_set_child void pointer $ptr pointer $child_ptr }
                    searchBar { gtk_ffi::call gtk_search_bar_set_child void pointer $ptr pointer $child_ptr }
                    listItem { gtk_ffi::call gtk_list_item_set_child void pointer $ptr pointer $child_ptr }
                    centerBox {
                        set side "center"
                        foreach {o v} $extra { if {$o eq "-side"} { set side $v } }
                        ::switch -- $side {
                            start { gtk_ffi::call gtk_center_box_set_start_widget void pointer $ptr pointer $child_ptr }
                            end { gtk_ffi::call gtk_center_box_set_end_widget void pointer $ptr pointer $child_ptr }
                            default { gtk_ffi::call gtk_center_box_set_center_widget void pointer $ptr pointer $child_ptr }
                        }
                    }
                    default { puts "Warning: add not implemented for $type" }
                }
            }
            prepend {
                if {$type ne "box"} { error "Command 'prepend' only supported for box widgets" }
                set child_cmd [lindex $args 0]
                if {![string match "::*" $child_cmd] && [info commands "::$child_cmd"] ne ""} { set child_cmd "::$child_cmd" }
                set child_ptr [$child_cmd pointer]; set extra [lrange $args 1 end]
                set _p [gtk_ffi::call gtk_widget_get_parent pointer pointer $child_ptr]
                if {$_p != 0} { gtk_ffi::call gtk_widget_unparent void pointer $child_ptr }
                gtk_ffi::call gtk_box_prepend void pointer $ptr pointer $child_ptr
                set orient [gtk_ffi::call gtk_orientable_get_orientation int pointer $ptr]; set fill {1 1}; set expand 0; foreach {o v} $extra { if {$o eq "-expand"} { set expand $v }; if {$o eq "-fill"} { set fill $v } }
                if {$orient == 0} { gtk_ffi::call gtk_widget_set_hexpand void pointer $child_ptr bool $expand } else { gtk_ffi::call gtk_widget_set_vexpand void pointer $child_ptr bool $expand }
                if {[llength $fill] == 1} { set hf $fill; set vf $fill } else { set hf [lindex $fill 0]; set vf [lindex $fill 1] }
                gtk_ffi::call gtk_widget_set_halign void pointer $child_ptr int [expr {$hf ? 0 : 3}]; gtk_ffi::call gtk_widget_set_valign void pointer $child_ptr int [expr {$vf ? 0 : 3}]
            }
            baseline {
                if {$type ne "box"} { error "Command 'baseline' only supported for box widgets" }
                if {[llength $args] == 0} { 
                    set res [gtk_ffi::get_property $ptr "baseline-position" int] 
                    dict for {k v} $::gcl::baseline_position_map { if {$v == $res} { return $k } }
                    return $res
                }
                gcl::configure_widget $cmd $ptr $type [list -baselinePosition [lindex $args 0]]
            }
            addPage {
                set c [lindex $args 0]; set l [lindex $args 1]
                set lbl [gtk_ffi::call gtk_label_new pointer string $l]
                gtk_ffi::call gtk_notebook_append_page int pointer $ptr pointer [gcl::get_ptr $c] pointer $lbl
            }
            removePage { gtk_ffi::call gtk_notebook_remove_page void pointer $ptr int [lindex $args 0] }
            set_current_page { gtk_ffi::call gtk_notebook_set_current_page void pointer $ptr int [lindex $args 0] }
            get_current_page { return [gtk_ffi::call gtk_notebook_get_current_page int pointer $ptr] }
            addCenter { set c [lindex $args 0]; gtk_ffi::call gtk_action_bar_set_center_widget void pointer $ptr pointer [gcl::get_ptr $c] }
            addEnd { set c [lindex $args 0]; gtk_ffi::call gtk_action_bar_pack_end void pointer $ptr pointer [gcl::get_ptr $c] }
            set_start_child { set c [lindex $args 0]; gtk_ffi::call gtk_paned_set_start_child void pointer $ptr pointer [gcl::get_ptr $c] }
            set_end_child { set c [lindex $args 0]; gtk_ffi::call gtk_paned_set_end_child void pointer $ptr pointer [gcl::get_ptr $c] }
            get_start_child { set c [gtk_ffi::call gtk_paned_get_start_child pointer pointer $ptr]; if {$c == 0} { return "" }; if {[info exists ::gcl::ptr_to_cmd($c)]} { return $::gcl::ptr_to_cmd($c) }; return $c }
            get_end_child { set c [gtk_ffi::call gtk_paned_get_end_child pointer pointer $ptr]; if {$c == 0} { return "" }; if {[info exists ::gcl::ptr_to_cmd($c)]} { return $::gcl::ptr_to_cmd($c) }; return $c }
            set_resize_start_child { gtk_ffi::call gtk_paned_set_resize_start_child void pointer $ptr bool [lindex $args 0] }
            set_resize_end_child { gtk_ffi::call gtk_paned_set_resize_end_child void pointer $ptr bool [lindex $args 0] }
            set_start_widget { set c [lindex $args 0]; gtk_ffi::call gtk_center_box_set_start_widget void pointer $ptr pointer [gcl::get_ptr $c] }
            set_center_widget { set c [lindex $args 0]; gtk_ffi::call gtk_center_box_set_center_widget void pointer $ptr pointer [gcl::get_ptr $c] }
            set_end_widget { set c [lindex $args 0]; gtk_ffi::call gtk_center_box_set_end_widget void pointer $ptr pointer [gcl::get_ptr $c] }
            get_start_widget { set c [gtk_ffi::call gtk_center_box_get_start_widget pointer pointer $ptr]; if {$c == 0} { return "" }; if {[info exists ::gcl::ptr_to_cmd($c)]} { return $::gcl::ptr_to_cmd($c) }; return $c }
            get_center_widget { set c [gtk_ffi::call gtk_center_box_get_center_widget pointer pointer $ptr]; if {$c == 0} { return "" }; if {[info exists ::gcl::ptr_to_cmd($c)]} { return $::gcl::ptr_to_cmd($c) }; return $c }
            get_end_widget { set c [gtk_ffi::call gtk_center_box_get_end_widget pointer pointer $ptr]; if {$c == 0} { return "" }; if {[info exists ::gcl::ptr_to_cmd($c)]} { return $::gcl::ptr_to_cmd($c) }; return $c }
            popup { gtk_ffi::call gtk_popover_popup void pointer $ptr }
            popdown { gtk_ffi::call gtk_popover_popdown void pointer $ptr }
            present { gtk_ffi::call gtk_window_present void pointer $ptr }
            queue_render { if {"$type" eq "glArea"} { gtk_ffi::call gtk_gl_area_queue_render void pointer $ptr } }
            make_current { if {"$type" eq "glArea"} { gtk_ffi::call gtk_gl_area_make_current void pointer $ptr } }
            get_error { if {"$type" eq "glArea"} { set err [gtk_ffi::call gtk_gl_area_get_error pointer pointer $ptr]; if {$err == 0} { return "" }; return $err } }
            maximize { if {[is_window_type $type]} { gtk_ffi::call gtk_window_maximize void pointer $ptr } }
            unmaximize { if {[is_window_type $type]} { gtk_ffi::call gtk_window_unmaximize void pointer $ptr } }
            fullscreen { if {[is_window_type $type]} { gtk_ffi::call gtk_window_fullscreen void pointer $ptr } }
            unfullscreen { if {[is_window_type $type]} { gtk_ffi::call gtk_window_unfullscreen void pointer $ptr } }
            minimize - iconify { if {[is_window_type $type]} { gtk_ffi::call gtk_window_minimize void pointer $ptr } }
            play { if {"$type" eq "video" || "$type" eq "audio"} { set stream [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]; if {$stream != 0} { gtk_ffi::call gtk_media_stream_play void pointer $stream } } }
            pause { if {"$type" eq "video" || "$type" eq "audio"} { set stream [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]; if {$stream != 0} { gtk_ffi::call gtk_media_stream_pause void pointer $stream } } }
            stop { 
                if {"$type" eq "spinner"} { 
                    gtk_ffi::call gtk_spinner_stop void pointer $ptr 
                } elseif {"$type" eq "video" || "$type" eq "audio"} { 
                    set stream [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]
                    if {$stream != 0} { 
                        gtk_ffi::set_property $stream "playing" bool 0
                        gtk_ffi::call gtk_media_stream_seek void pointer $stream int64 0 
                    } 
                } elseif {"$type" eq "webView"} { 
                    gtk_ffi::call webkit_web_view_stop_loading void pointer $ptr 
                } 
            }
            getDuration { 
                if {"$type" eq "video" || "$type" eq "audio"} { 
                    set stream [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]; if {$stream != 0} { return [gtk_ffi::call gtk_media_stream_get_duration int64 pointer $stream] }
                }
                return 0
            }
            getPosition { 
                if {"$type" eq "video" || "$type" eq "audio"} { 
                    set stream [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]; if {$stream != 0} { return [gtk_ffi::call gtk_media_stream_get_timestamp int64 pointer $stream] }
                }
                return 0
            }
            getPlaying { 
                if {"$type" eq "video" || "$type" eq "audio"} { 
                    set stream [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]; if {$stream != 0} { return [gtk_ffi::call gtk_media_stream_get_playing bool pointer $stream] }
                }
                return 0
            }
            seek { 
                if {"$type" eq "video" || "$type" eq "audio"} { 
                    set stream [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]; if {$stream != 0} { gtk_ffi::call gtk_media_stream_seek void pointer $stream int64 [lindex $args 0] }
                }
            }
            loadUri { if {"$type" eq "webView"} { gtk_ffi::call webkit_web_view_load_uri void pointer $ptr string [lindex $args 0] } }
            loadHtml { if {"$type" eq "webView"} { gtk_ffi::call webkit_web_view_load_html void pointer $ptr string [lindex $args 0] string [expr {[llength $args] > 1 ? [lindex $args 1] : ""}] } }
            reload { if {"$type" eq "webView"} { gtk_ffi::call webkit_web_view_reload void pointer $ptr } }
            goBack { if {"$type" eq "webView"} { gtk_ffi::call webkit_web_view_go_back void pointer $ptr } }
            goForward { if {"$type" eq "webView"} { gtk_ffi::call webkit_web_view_go_forward void pointer $ptr } }
            loadScheme {
                if {"$type" ne "sourceView"} { error "loadScheme only for sourceView" }
                set scheme_name [lindex $args 0]
                set sm [gtk_ffi::call gtk_source_style_scheme_manager_get_default pointer]
                set scheme [gtk_ffi::call gtk_source_style_scheme_manager_get_scheme pointer pointer $sm string $scheme_name]
                if {$scheme != 0} {
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::set_property $buf "style-scheme" object $scheme
                    return 1
                }
                return 0
            }
            loadLanguage {
                if {"$type" ne "sourceView"} { error "loadLanguage only for sourceView" }
                set lang_name [lindex $args 0]
                set lm [gtk_ffi::call gtk_source_language_manager_get_default pointer]
                set lang [gtk_ffi::call gtk_source_language_manager_get_language pointer pointer $lm string $lang_name]
                if {$lang != 0} {
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::call gtk_source_buffer_set_language void pointer $buf pointer $lang
                    return 1
                }
                return 0
            }
            present { if {"$type" eq "window"} { gtk_ffi::call gtk_window_present void pointer $ptr } }
            beep { set disp [gtk_ffi::call gdk_display_get_default pointer]; if {$disp} { gtk_ffi::call gdk_display_beep void pointer $disp } }
            center - centre {
                if {[is_window_type $type]} {
                    set disp [gtk_ffi::call gtk_widget_get_display pointer pointer $ptr]; set native [gtk_ffi::call gtk_widget_get_native pointer pointer $ptr]; if {$native != 0} {
                        set surface [gtk_ffi::call gtk_native_get_surface pointer pointer $native]; if {$surface != 0} {
                            set monitor [gtk_ffi::call gdk_display_get_monitor_at_surface pointer pointer $disp pointer $surface]; if {$monitor != 0} {
                                set mgeo [gtk_ffi::monitor_geometry $monitor]; set mx [lindex $mgeo 0]; set my [lindex $mgeo 1]; set mw [lindex $mgeo 2]; set mh [lindex $mgeo 3]; set ww [gtk_ffi::call gtk_widget_get_width int pointer $ptr]; set wh [gtk_ffi::call gtk_widget_get_height int pointer $ptr]; set nx [expr {$mx + ($mw - $ww) / 2}]; set ny [expr {$my + ($mh - $wh) / 2}]; gtk_ffi::call gtk_window_present void pointer $ptr ; gcl::update; after 500 [list gcl::x11_move $ptr $nx $ny]
                            }
                        }
                    }
                    gtk_ffi::call gtk_window_present void pointer $ptr 
                }
            }
            close { if {[is_window_type $type]} { gtk_ffi::call gtk_window_close void pointer $ptr } }
            setFocus { if {[is_window_type $type]} { set target [lindex $args 0]; set target_ptr [gcl::get_ptr $target]; if {$target_ptr != 0} { gtk_ffi::call gtk_window_set_focus void pointer $ptr pointer $target_ptr } } }
            defaultSize { if {[is_window_type $type] && [llength $args] == 2} { gtk_ffi::call gtk_window_set_default_size void pointer $ptr int [lindex $args 0] int [lindex $args 1] } }
            remove { if {[is_window_type $type]} { gtk_ffi::call gtk_window_set_child void pointer $ptr pointer 0 } }
            moveToMonitor { if {[is_window_type $type]} { set idx [lindex $args 0]; set disp [gtk_ffi::call gtk_widget_get_display pointer pointer $ptr]; set monitors [gtk_ffi::call gdk_display_get_monitors pointer pointer $disp]; set monitor [gtk_ffi::call g_list_model_get_item pointer pointer $monitors int $idx]; if {$monitor != 0} { gtk_ffi::call gtk_window_fullscreen_on_monitor void pointer $ptr pointer $monitor } } }
            set { set val [lindex $args 0]; if {"$type" eq "entry"} { gtk_ffi::call gtk_editable_set_text void pointer $ptr string $val } elseif {"$type" eq "text"} { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string $val int -1 } }
            get {
                if {"$type" eq "fileChooser"} {
                    set is_multi [gtk_ffi::call gtk_file_chooser_get_select_multiple bool pointer $ptr]; if {$is_multi} {
                        set list_model [gtk_ffi::call gtk_file_chooser_get_files pointer pointer $ptr]; if {$list_model == 0} { return "" }
                        set n [gtk_ffi::call g_list_model_get_n_items int pointer $list_model]; set res {}; for {set i 0} {$i < $n} {incr i} { set gfile [gtk_ffi::call g_list_model_get_item pointer pointer $list_model int $i]; set path [gtk_ffi::call g_file_get_path string pointer $gfile]; lappend res $path; gtk_ffi::call g_object_unref void pointer $gfile }
                        gtk_ffi::call g_object_unref void pointer $list_model; return $res
                    }
                    set gfile [gtk_ffi::call gtk_file_chooser_get_file pointer pointer $ptr]; if {$gfile == 0} { return "" }
                    set path [gtk_ffi::call g_file_get_path string pointer $gfile]; gtk_ffi::call g_object_unref void pointer $gfile; return $path
                }
                if {"$type" eq "entry"} { return [gtk_ffi::call gtk_entry_get_text string pointer $ptr] } elseif {"$type" eq "text"} { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; if {[llength $args] >= 2} { set start_pos [lindex $args 0]; set end_pos [lindex $args 1]; set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]; set txt ""; if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} { set txt [gtk_ffi::call gtk_text_buffer_get_text string pointer $buf pointer $iter1 pointer $iter2 bool 0] }; gcl::free $iter1; gcl::free $iter2; return $txt }; return [gtk_ffi::get_text $buf] }
                        }
            index {
                if {$type eq "text"} {
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set pos [lindex $args 0]
                    set iter [gcl::malloc 80]
                    if {[gcl::posToIter $buf $pos $iter]} {
                        set line [gtk_ffi::call gtk_text_iter_get_line int pointer $iter]
                        set char [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter]
                        gcl::free $iter
                        return "$line.$char"
                    }
                    gcl::free $iter; return ""
                }
            }
            insert { if {"$type" eq "entry"} { set pos [lindex $args 0]; set val [lindex $args 1]; set p [gcl::malloc 4]; gcl::poke $p 0 int $pos; gtk_ffi::call gtk_editable_insert_text void pointer $ptr string $val int [string length $val] pointer $p; gcl::free $p } elseif {"$type" eq "text"} { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; if {[llength $args] > 1} { set pos [lindex $args 0]; set val [lindex $args 1] } else { set pos "insert"; set val [lindex $args 0] }; if {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} { gcl::insertMarkup $ptr $val $pos } else { set iter [gcl::malloc 80]; if {[gcl::posToIter $buf $pos $iter]} { gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $val int -1 }; gcl::free $iter } } }
            child {
                if {[llength $args] > 0} {
                    set child_cmd [lindex $args 0]
                    if {![string match "::*" $child_cmd] && [info commands "::$child_cmd"] ne ""} { set child_cmd "::$child_cmd" }
                    $cmd_name configure -child $child_cmd
                } else {
                    return [$cmd_name cget -child]
                }
            }
            append { if {"$type" eq "comboBox"} { gtk_ffi::call gtk_combo_box_text_append_text void pointer $ptr string [lindex $args 0] } elseif {"$type" eq "text"} { set val [lindex $args 0]; if {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} { gcl::insertMarkup $ptr $val "end" } else { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer $buf string $val int -1 } } }
            erase { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set start_pos [lindex $args 0]; set end_pos [expr {[llength $args] > 1 ? [lindex $args 1] : "$start_pos + 1c"}]; set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]; if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} { gtk_ffi::call gtk_text_buffer_delete void pointer $buf pointer $iter1 pointer $iter2 }; gcl::free $iter1; gcl::free $iter2 }
            tag {
                if {![gcl::is_text_widget $type]} { error "Command 'tag' is only valid for text widgets" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer $buf]; set tag_sub [lindex $args 0]
                if {$tag_sub eq "cmds"} { return $gcl::subCommands(text,tag) }; if {$tag_sub eq "options"} { return [lsort [dict keys $gcl::options(textTag)]] }
                ::switch -- $tag_sub {
                    create { set tag_name [lindex $args 1]; set tag_args [lrange $args 2 end]; set tag [gtk_ffi::call gtk_text_tag_new pointer string $tag_name]; gtk_ffi::call gtk_text_tag_table_add void pointer $table pointer $tag; if {[llength $tag_args] > 0} { gcl::configure_widget $cmd $tag textTag $tag_args }; return $tag_name }
                    configure { set tag_name [lindex $args 1]; set tag_args [lrange $args 2 end]; set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]; if {$tag == 0} { error "Tag '$tag_name' not found" }; gcl::configure_widget $cmd $tag textTag $tag_args }
                    cget { set tag_name [lindex $args 1]; set tag_args [lrange $args 2 end]; set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]; if {$tag == 0} { error "Tag '$tag_name' not found" }; return [gcl::cget_widget $tag textTag [lindex $tag_args 0]] }
                    add { set tag_name [lindex $args 1]; set start_pos [lindex $args 2]; set end_pos [lindex $args 3]; set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]; if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} { gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string $tag_name pointer $iter1 pointer $iter2 }; gcl::free $iter1; gcl::free $iter2 }
                    apply {
                        set start_pos [lindex $args 1]; set end_pos [lindex $args 2]
                        set tag_list {}
                        if {[lindex $args 3] eq "-tags"} { set tag_list [lindex $args 4] } else { set tag_list [lindex $args 3] }
                        set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]
                        if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                            foreach tag_name $tag_list {
                                gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string $tag_name pointer $iter1 pointer $iter2
                            }
                        }
                        gcl::free $iter1; gcl::free $iter2
                    }
                    clear {
                        set tag_names [gtk_ffi::get_tag_names $table]
                        foreach tag_name $tag_names {
                            set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]
                            if {$tag != 0} {
                                gtk_ffi::call gtk_text_tag_table_remove void pointer $table pointer $tag
                            }
                        }
                    }
                    get {
                        set pos [lindex $args 1]
                        set iter [gcl::malloc 80]
                        set names {}
                        if {[gcl::posToIter $buf $pos $iter]} {
                            set slist [gtk_ffi::call gtk_text_iter_get_tags pointer pointer $iter]
                            set cur $slist
                            while {$cur != 0} {
                                set tag [gtk_ffi::peek $cur 0 pointer]
                                set name [gtk_ffi::get_property $tag name string]
                                if {$name ne ""} { lappend names $name }
                                set cur [gtk_ffi::peek $cur 8 pointer]
                            }
                            gtk_ffi::call g_slist_free void pointer $slist
                        }
                        gcl::free $iter
                        return $names
                    }
                    remove {
                        if {[llength $args] == 4} {
                            set start_pos [lindex $args 1]; set end_pos [lindex $args 2]; set tag_list [lindex $args 3]
                            set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]
                            if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                                foreach tag_name $tag_list {
                                    gtk_ffi::call gtk_text_buffer_remove_tag_by_name void pointer $buf string $tag_name pointer $iter1 pointer $iter2
                                }
                            }
                            gcl::free $iter1; gcl::free $iter2
                        } else {
                            set tag_name [lindex $args 1]; set start_pos [lindex $args 2]; set end_pos [lindex $args 3]; set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]; if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} { gtk_ffi::call gtk_text_buffer_remove_tag_by_name void pointer $buf string $tag_name pointer $iter1 pointer $iter2 }; gcl::free $iter1; gcl::free $iter2
                        }
                    }
                    delete { set tag_name [lindex $args 1]; set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]; if {$tag != 0} { gtk_ffi::call gtk_text_tag_table_remove void pointer $table pointer $tag } }
                    names { return [gtk_ffi::get_tag_names $table] }
                    default { error "Unknown tag sub-command: $tag_sub" }
                }
            }
            mark {
                if {![gcl::is_text_widget $type]} { error "Command 'mark' is only valid for text widgets" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set mark_sub [lindex $args 0]
                if {$mark_sub eq "cmds"} { return $gcl::subCommands(text,mark) }; if {$mark_sub eq "options"} { return [lsort [dict keys $gcl::options(textMark)]] }
                ::switch -- $mark_sub {
                    create { set mark_name [lindex $args 1]; set pos [lindex $args 2]; set gravity 0; foreach {o v} [lrange $args 3 end] { if {$o eq "-leftGravity"} { set gravity $v } }; set iter [gcl::malloc 80]; if {[gcl::posToIter $buf $pos $iter]} { gtk_ffi::call gtk_text_buffer_create_mark pointer pointer $buf string $mark_name pointer $iter bool $gravity }; gcl::free $iter }
                    move { set mark_name [lindex $args 1]; set pos [lindex $args 2]; set iter [gcl::malloc 80]; if {[gcl::posToIter $buf $pos $iter]} { gtk_ffi::call gtk_text_buffer_move_mark_by_name void pointer $buf string $mark_name pointer $iter }; gcl::free $iter }
                    delete { gtk_ffi::call gtk_text_buffer_delete_mark_by_name void pointer $buf string [lindex $args 1] }
                    getIndex { set mark_name [lindex $args 1]; set mark [gtk_ffi::call gtk_text_buffer_get_mark pointer pointer $buf string $mark_name]; if {$mark != 0} { set iter [gcl::malloc 80]; gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark; set line [gtk_ffi::call gtk_text_iter_get_line int pointer $iter]; set char [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter]; gcl::free $iter; return "$line.$char" }; return "" }
                }
            }
            undo { if {![gcl::is_text_widget $type]} { error "Command 'undo' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_undo void pointer $buf }
            redo { if {![gcl::is_text_widget $type]} { error "Command 'redo' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_redo void pointer $buf }
            getLineCount { if {![gcl::is_text_widget $type]} { error "Command 'getLineCount' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; return [gtk_ffi::call gtk_text_buffer_get_line_count int pointer $buf] }
            getLength { if {![gcl::is_text_widget $type]} { error "Command 'getLength' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; return [gtk_ffi::call gtk_text_buffer_get_char_count int pointer $buf] }
            setCursor { if {![gcl::is_text_widget $type]} { error "Command 'setCursor' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set pos [lindex $args 0]; set iter [gcl::malloc 80]; if {[gcl::posToIter $buf $pos $iter]} { gtk_ffi::call gtk_text_buffer_place_cursor void pointer $buf pointer $iter }; gcl::free $iter }
            getCursor { if {![gcl::is_text_widget $type]} { error "Command 'getCursor' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]; set iter [gcl::malloc 80]; gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark; set line [gtk_ffi::call gtk_text_iter_get_line int pointer $iter]; set offset [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter]; gcl::free $iter; return "$line.$offset" }
            scrollToMark { if {![gcl::is_text_widget $type]} { error "Command 'scrollToMark' only for text" }; set mark_name [lindex $args 0]; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set mark [gtk_ffi::call gtk_text_buffer_get_mark pointer pointer $buf string $mark_name]; if {$mark != 0} { gtk_ffi::call gtk_text_view_scroll_to_mark void pointer $ptr pointer $mark double 0.0 bool 0 double 0.0 double 0.0 } }
            search {
                if {![gcl::is_text_widget $type]} { error "Command 'search' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set pattern ""; set start_pos "1.0"; set flags 0; set idx 0; while {$idx < [llength $args]} { set arg [lindex $args $idx]; if {$arg eq "-nocase"} { set flags [expr {$flags | 1}] } elseif {$arg eq "-backwards"} { } else { set pattern $arg; if {$idx + 1 < [llength $args]} { set start_pos [lindex $args [expr {$idx + 1}]] }; break }; incr idx }
                set iter_start [gcl::malloc 80]; set iter_match_start [gcl::malloc 80]; set iter_match_end [gcl::malloc 80]; set res ""; if {[gcl::posToIter $buf $start_pos $iter_start]} { set found [gtk_ffi::call gtk_text_iter_forward_search bool pointer $iter_start string $pattern int $flags pointer $iter_match_start pointer $iter_match_end pointer 0]; if {$found} { set line [gtk_ffi::call gtk_text_iter_get_line int pointer $iter_match_start]; set offset [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter_match_start]; set res "$line.$offset" } }; gcl::free $iter_start; gcl::free $iter_match_start; gcl::free $iter_match_end; return $res
            }
            copy { if {![gcl::is_text_widget $type]} { error "Command 'copy' only for text" }; set clipboard [gtk_ffi::call gtk_widget_get_clipboard pointer pointer $ptr]; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_copy_clipboard void pointer $buf pointer $clipboard }
            cut { if {![gcl::is_text_widget $type]} { error "Command 'cut' only for text" }; set clipboard [gtk_ffi::call gtk_widget_get_clipboard pointer pointer $ptr]; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_cut_clipboard void pointer $buf pointer $clipboard bool 1 }
            paste { if {![gcl::is_text_widget $type]} { error "Command 'paste' only for text" }; set clipboard [gtk_ffi::call gtk_widget_get_clipboard pointer pointer $ptr]; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_paste_clipboard void pointer $buf pointer $clipboard pointer 0 bool 1 }
            select {
                if {![gcl::is_text_widget $type]} { error "Command 'select' only for text" }; set sub_select [lindex $args 0]; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                ::switch -- $sub_select { set { set start_pos [lindex $args 1]; set end_pos [lindex $args 2]; set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]; if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} { gtk_ffi::call gtk_text_buffer_select_range void pointer $buf pointer $iter1 pointer $iter2 }; gcl::free $iter1; gcl::free $iter2 } clear { set iter [gcl::malloc 80]; set insert [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]; gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $insert; gtk_ffi::call gtk_text_buffer_select_range void pointer $buf pointer $iter pointer $iter; gcl::free $iter } }
            }
            selection {
                if {![gcl::is_text_widget $type]} { error "Command 'selection' only for text" }; set sub_sel [lindex $args 0]; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                ::switch -- $sub_sel {
                    get { set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]; set has_sel [gtk_ffi::call gtk_text_buffer_get_selection_bounds bool pointer $buf pointer $iter1 pointer $iter2]; if {$has_sel} { set text [gtk_ffi::call gtk_text_buffer_get_text string pointer $buf pointer $iter1 pointer $iter2 bool 0]; gcl::free $iter1; gcl::free $iter2; return $text }; gcl::free $iter1; gcl::free $iter2; return "" }
                    delete { set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]; set has_sel [gtk_ffi::call gtk_text_buffer_get_selection_bounds bool pointer $buf pointer $iter1 pointer $iter2]; if {$has_sel} { gtk_ffi::call gtk_text_buffer_delete void pointer $buf pointer $iter1 pointer $iter2 }; gcl::free $iter1; gcl::free $iter2 }
                    range { set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]; set has_sel [gtk_ffi::call gtk_text_buffer_get_selection_bounds bool pointer $buf pointer $iter1 pointer $iter2]; if {$has_sel} { set l1 [gtk_ffi::call gtk_text_iter_get_line int pointer $iter1]; set o1 [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter1]; set l2 [gtk_ffi::call gtk_text_iter_get_line int pointer $iter2]; set o2 [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter2]; gcl::free $iter1; gcl::free $iter2; return [list "$l1.$o1" "$l2.$o2"] }; gcl::free $iter1; gcl::free $iter2; return "" }
                }
            }
            spell {
                if {![gcl::is_text_widget $type]} { error "Command 'spell' only for text" }
                set sub_spell [lindex $args 0]
                ::switch -- $sub_spell {
                    check { gcl::enable_spellchecking $cmd [lindex $args 1] }
                    init { gcl::spell_init [lindex $args 1] }
                    suggest { return [gcl::spell_suggest [lindex $args 1]] }
                    lang { return [gcl::get_spell_lang] }
                    underline { gcl::set_spell_underline $cmd [lindex $args 1] }
                    cmds { return $gcl::subCommands(text,spell) }
                }
            }
            replace { if {![gcl::is_text_widget $type]} { error "Command 'replace' only for text" }; set start_pos [lindex $args 0]; set end_pos [lindex $args 1]; set new_text [lindex $args 2]; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]; if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} { gtk_ffi::call gtk_text_buffer_begin_user_action void pointer $buf; gtk_ffi::call gtk_text_buffer_delete void pointer $buf pointer $iter1 pointer $iter2; gcl::posToIter $buf $start_pos $iter1; gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter1 string $new_text int -1; gtk_ffi::call gtk_text_buffer_end_user_action void pointer $buf }; gcl::free $iter1; gcl::free $iter2 }
            getMarkup { if {![gcl::is_text_widget $type]} { error "Command 'getMarkup' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set start_pos "0.0"; set end_pos "end"; if {[llength $args] >= 2} { set start_pos [lindex $args 0]; set end_pos [lindex $args 1] }; set iter_start [gcl::malloc 80]; set iter_end [gcl::malloc 80]; if {[gcl::posToIter $buf $start_pos $iter_start] && [gcl::posToIter $buf $end_pos $iter_end]} { set res [gtk_ffi::get_markup $buf $iter_start $iter_end] } else { set res "" }; gcl::free $iter_start; gcl::free $iter_end; return $res }
            insertMarkup { if {![gcl::is_text_widget $type]} { error "Command 'insertMarkup' only for text" }; set markup [lindex $args 0]; set pos "insert"; if {[llength $args] > 1} { set pos [lindex $args 1] }; gcl::insertMarkup $ptr $markup $pos }
            dump { if {![gcl::is_text_widget $type]} { error "Command 'dump' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; return [gtk_ffi::dump $buf] }
            attach {
                if {$type eq "grid"} {
                    set child_cmd [lindex $args 0]
                    if {![string match "::*" $child_cmd] && [info commands "::$child_cmd"] ne ""} { set child_cmd "::$child_cmd" }
                    set col [lindex $args 1]; set row [lindex $args 2]; set cw [lindex $args 3]; set rh [lindex $args 4]
                    if {$cw eq ""} { set cw 1 }; if {$rh eq ""} { set rh 1 }
                    gtk_ffi::call gtk_grid_attach void pointer $ptr pointer [gcl::get_ptr $child_cmd] int $col int $row int $cw int $rh
                } elseif {$type eq "dragSource" || $type eq "dropTarget" || $type eq "dropTargetAsync"} {
                    set target_widget [lindex $args 0]
                    set target_ptr [gcl::get_ptr $target_widget]
                    puts "DEBUG: Attaching controller $ptr to widget $target_widget ($target_ptr)"
                    gtk_ffi::call gtk_widget_add_controller void pointer $target_ptr pointer $ptr
                } else {
                    error "Command 'attach' only for grid, dragSource or dropTarget"
                }
            }
            addCenter { if {"$type" ne "actionBar"} { error "Command 'addCenter' only for actionBar" }; gtk_ffi::call gtk_action_bar_set_center_widget void pointer $ptr pointer [gcl::get_ptr [lindex $args 0]] }
            addEnd { if {"$type" ne "actionBar"} { error "Command 'addEnd' only for actionBar" }; gtk_ffi::call gtk_action_bar_pack_end void pointer $ptr pointer [gcl::get_ptr [lindex $args 0]] }
            addOverlay {
                if {"$type" ne "overlay"} { error "Command 'addOverlay' only for overlay" }
                set child_cmd [lindex $args 0]
                if {![string match "::*" $child_cmd] && [info commands "::$child_cmd"] ne ""} { set child_cmd "::$child_cmd" }
                set child_ptr [gcl::get_ptr $child_cmd]; gtk_ffi::call gtk_overlay_add_overlay void pointer $ptr pointer $child_ptr; gtk_ffi::call gtk_widget_set_visible void pointer $child_ptr bool 1
            }
            addMark { if {"$type" ne "scale"} { error "Command 'addMark' only for scale" }; set val [lindex $args 0]; set pos [lindex $args 1]; set markup [lindex $args 2]; set pos_int 2; if {$pos eq "left"} { set pos_int 0 } elseif {$pos eq "right"} { set pos_int 1 } elseif {$pos eq "top"} { set pos_int 2 } elseif {$pos eq "bottom"} { set pos_int 3 }; gtk_ffi::call gtk_scale_add_mark void pointer $ptr double $val int $pos_int string $markup }
            class { return [gtk_ffi::get_type_name $ptr] }
            parent { set p_ptr [gtk_ffi::call gtk_widget_get_parent pointer pointer $ptr]; if {$p_ptr == 0} { return "" }; if {[info exists gcl::ptr_to_cmd($p_ptr)]} { return $gcl::ptr_to_cmd($p_ptr) }; return $p_ptr }
            close { if {"$type" ne "window"} { error "Command 'close' only for window" }; gtk_ffi::call gtk_window_close void pointer $ptr }
            get - get_selected_string {
                set idx [gtk_ffi::call gtk_drop_down_get_selected int pointer $ptr]
                if {$idx == -1 || $idx == 4294967295} { return "" }
                set model [gtk_ffi::call gtk_drop_down_get_model pointer pointer $ptr]
                if {$model == 0} { return "" }
                set item [gtk_ffi::call g_list_model_get_item pointer pointer $model int $idx]
                if {$item != 0} {
                    set str [gtk_ffi::call gtk_string_object_get_string string pointer $item]
                    gtk_ffi::call g_object_unref void pointer $item
                    return $str
                }
                return ""
            }
            commands { set res $commands(universal); if {[info exists commands($type)]} { lappend res {*}$commands($type) }; return [lsort -unique $res] }
            add_css_class { gtk_ffi::call gtk_widget_add_css_class void pointer $ptr string [lindex $args 0] }
            remove_css_class { gtk_ffi::call gtk_widget_remove_css_class void pointer $ptr string [lindex $args 0] }
            export { return [gcl::export_xml $ptr] }
            options { set res {-tooltip -data -style -cssFile -canTarget}; if {[info exists gcl::options($type)]} { lappend res {*}[dict keys $gcl::options($type)] }; return [lsort -unique $res] }
            description { if {[info exists gcl::descriptions($type)]} { return $gcl::descriptions($type) }; return "No description available for $type." }
            lorem { if {![gcl::is_text_widget $type]} { error "Command 'lorem' only for text" }; set val $::gcl::samples(lorem); if {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} { gcl::insertMarkup $ptr $val "insert" } else { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer $buf string $val int -1 } }
            verse { if {![gcl::is_text_widget $type]} { error "Command 'verse' only for text" }; set n [expr {[llength $args] > 0 ? [lindex $args 0] : 1}]; if {![info exists ::gcl::samples(verse,$n)]} { set n 1 }; set val $::gcl::samples(verse,$n); if {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} { gcl::insertMarkup $ptr $val "insert" } else { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer $buf string $val int -1 } }
            default { error "Unknown command for $type: '$sub' (args: $args)" }
        }
    }

    # --- Constructors ---
    proc window {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect window {*}$args] }
        set ptr [gtk_ffi::call gtk_window_new pointer]
        
        set cmd [new_id win]; create_widget_command $cmd $ptr window
        set ::gcl::window_use_header($ptr) 1
        
        # Setup standard window properties
        set title "Window"
        set script_path [info script]
        if {$script_path ne ""} { set title [file tail $script_path] }
        $cmd configure -title $title

        # Auto-parenting for dashboard/integrated environments
        if {[info exists ::gcl::auto_parent] && $::gcl::auto_parent ne ""} {
            $cmd configure -transient $::gcl::auto_parent -destroyWithParent 1
        }

        # Early HeaderBar Management: Establish decorations before child assignment
        set use_hb 1
        foreach {o v} $args { if {$o eq "-useHeaderBar"} { set use_hb $v } }
        if {$use_hb} {
            set hb [gcl::headerBar -showTitleButtons 1]
            $hb configure -title $title
            gtk_ffi::call gtk_window_set_titlebar void pointer $ptr pointer [gcl::get_ptr $hb]
            gtk_ffi::call gtk_widget_show void pointer [gcl::get_ptr $hb]
        }
        
        set group [gtk_ffi::call g_simple_action_group_new pointer]
        set action [gtk_ffi::call g_simple_action_new pointer string "close" pointer 0]
        gtk_ffi::signal_connect $action "activate" "pointer pointer" [list gcl::signal_callback $ptr "$cmd close"]
        gtk_ffi::call g_action_map_add_action void pointer $group pointer $action
        
        gtk_ffi::call gtk_widget_insert_action_group void pointer $ptr string "win" pointer $group
        set ::${cmd}_group $group
        
        $cmd configure {*}$args
        
        # Track for later
        set ::gcl::window_ptr($cmd) $ptr
        return $cmd 
    }
    proc button {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect button {*}$args] }; set ptr [gtk_ffi::call gtk_button_new_with_label pointer string ""]; set cmd [new_id btn]; create_widget_command $cmd $ptr button; $cmd configure {*}$args; return $cmd }
    proc label {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect label {*}$args] }; set ptr [gtk_ffi::call gtk_label_new pointer string ""]; set cmd [new_id lbl]; create_widget_command $cmd $ptr label; $cmd configure {*}$args; return $cmd }
    proc entry {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect entry {*}$args] }; set ptr [gtk_ffi::call gtk_entry_new pointer]; set cmd [new_id ent]; create_widget_command $cmd $ptr entry; $cmd configure {*}$args; return $cmd }
    proc text {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect text {*}$args] }; set ptr [gtk_ffi::call gtk_text_view_new pointer]; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_set_enable_undo void pointer $buf bool 1; set cmd [new_id txt]; create_widget_command $cmd $ptr text; $cmd configure {*}$args; return $cmd }
    proc fileChooser {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect fileChooser {*}$args] }; set action 0; set title "Select File"; foreach {opt val} $args { if {$opt eq "-title"} { set title $val }; if {$opt eq "-action"} { if {$val eq "open"} { set action 0 }; if {$val eq "save"} { set action 1 }; if {$val eq "selectFolder"} { set action 2 }; if {$val eq "createFolder"} { set action 3 } } }; set ptr [gtk_ffi::call gtk_file_chooser_native_new pointer string $title pointer 0 int $action string "_Open" string "_Cancel"]; set cmd [new_id file]; create_widget_command $cmd $ptr fileChooser; $cmd configure {*}[dict remove $args -action -title]; return $cmd }
    proc fileChooserDialog {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect fileChooser {*}$args] }; set dlg [fileChooser {*}$args]; set ::_fc_res ""; set ::_fc_done 0; $dlg configure -onResponse { if {%r == -3} { set ::_fc_res [%w get] }; set ::_fc_done 1 }; $dlg show; vwait ::_fc_done; set res $::_fc_res; $dlg destroy; unset ::_fc_done; unset ::_fc_res; return $res }
    proc box {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect box {*}$args] }; set ptr [gtk_ffi::call gtk_box_new pointer int 0 int 5]; set cmd [new_id box]; create_widget_command $cmd $ptr box; $cmd configure {*}$args; return $cmd }
    proc hBox {args} { return [box -orientation 0 {*}$args] }
    proc vBox {args} { return [box -orientation 1 {*}$args] }
    proc checkButton {args} { set ptr [gtk_ffi::call gtk_check_button_new pointer]; set cmd [new_id chk]; create_widget_command $cmd $ptr checkButton; $cmd configure {*}$args; return $cmd }
    proc comboBox {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect comboBox {*}$args] }; set ptr [gtk_ffi::call gtk_combo_box_text_new pointer]; set cmd [new_id cmb]; create_widget_command $cmd $ptr comboBox; $cmd configure {*}$args; return $cmd }
    proc spinButton {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect spinButton {*}$args] }; set ptr [gtk_ffi::call gtk_spin_button_new_with_range pointer double 0 double 100 double 1]; set cmd [new_id spn]; create_widget_command $cmd $ptr spinButton; $cmd configure {*}$args; return $cmd }
    proc scale {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect scale {*}$args] }; set ptr [gtk_ffi::call gtk_scale_new_with_range pointer int 0 double 0 double 100 double 1]; set cmd [new_id scl]; create_widget_command $cmd $ptr scale; $cmd configure {*}$args; return $cmd }
    proc progressBar {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect progressBar {*}$args] }; set ptr [gtk_ffi::call gtk_progress_bar_new pointer]; set cmd [new_id prg]; create_widget_command $cmd $ptr progressBar; $cmd configure {*}$args; return $cmd }
    proc image {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect image {*}$args] }; set file ""; foreach {o v} $args { if {$o eq "-file"} { set file $v } }; if {$file ne ""} { set ptr [gtk_ffi::call gtk_image_new_from_file pointer string $file] } else { set ptr [gtk_ffi::call gtk_image_new pointer] }; set cmd [new_id img]; create_widget_command $cmd $ptr image; $cmd configure {*}$args; return $cmd }
    proc frame {args} { set ptr [gtk_ffi::call gtk_frame_new pointer string ""]; set cmd [new_id frm]; create_widget_command $cmd $ptr frame; $cmd configure {*}$args; return $cmd }
    proc scrolledWindow {args} { set ptr [gtk_ffi::call gtk_scrolled_window_new pointer]; set cmd [new_id scr]; create_widget_command $cmd $ptr scrolledWindow; $cmd configure {*}$args; return $cmd }
    proc aboutDialog {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect aboutDialog {*}$args] }; set ptr [gtk_ffi::call gtk_about_dialog_new pointer]; set cmd [new_id abd]; create_widget_command $cmd $ptr aboutDialog; $cmd configure {*}$args; $cmd show; return $cmd }
    proc actionBar {args} { set ptr [gtk_ffi::call gtk_action_bar_new pointer]; set cmd [new_id abr]; create_widget_command $cmd $ptr actionBar; $cmd configure {*}$args; return $cmd }
    proc aspectFrame {args} { set ptr [gtk_ffi::call gtk_aspect_frame_new pointer float 0.5 float 0.5 float 1.0 bool 0]; set cmd [new_id asp]; create_widget_command $cmd $ptr aspectFrame; $cmd configure {*}$args; return $cmd }
    proc calendar {args} { set ptr [gtk_ffi::call gtk_calendar_new pointer]; set cmd [new_id cal]; create_widget_command $cmd $ptr calendar; $cmd configure {*}$args; return $cmd }
    proc colorButton {args} { set ptr [gtk_ffi::call gtk_color_button_new pointer]; set cmd [new_id clb]; create_widget_command $cmd $ptr colorButton; $cmd configure {*}$args; return $cmd }
    proc colorDialog {args} { set ptr [gtk_ffi::call gtk_color_dialog_new pointer]; set cmd [new_id cld]; create_widget_command $cmd $ptr colorDialog; $cmd configure {*}$args; return $cmd }
    proc colorDialogButton {args} { 
        # Extract dialog if provided
        set dialog_ptr 0
        foreach {opt val} $args { if {$opt eq "-dialog"} { set dialog_ptr [gcl::get_ptr $val] } }
        set ptr [gtk_ffi::call gtk_color_dialog_button_new pointer pointer $dialog_ptr]
        set cmd [new_id cdb]
        create_widget_command $cmd $ptr colorDialogButton
        $cmd configure {*}$args
        return $cmd 
    }
    proc drawingArea {args} { set ptr [gtk_ffi::call gtk_drawing_area_new pointer]; set cmd [new_id dra]; create_widget_command $cmd $ptr drawingArea; $cmd configure {*}$args; return $cmd }
    proc expander {args} { set ptr [gtk_ffi::call gtk_expander_new pointer string ""]; set cmd [new_id exp]; create_widget_command $cmd $ptr expander; $cmd configure {*}$args; return $cmd }
    proc flowBox {args} { set ptr [gtk_ffi::call gtk_flow_box_new pointer]; set cmd [new_id flb]; create_widget_command $cmd $ptr flowBox; $cmd configure {*}$args; return $cmd }
    proc fontButton {args} { set ptr [gtk_ffi::call gtk_font_button_new pointer]; set cmd [new_id fob]; create_widget_command $cmd $ptr fontButton; $cmd configure {*}$args; return $cmd }
    proc grid {args} { set ptr [gtk_ffi::call gtk_grid_new pointer]; set cmd [new_id grd]; create_widget_command $cmd $ptr grid; $cmd configure {*}$args; return $cmd }
    proc headerBar {args} { set ptr [gtk_ffi::call gtk_header_bar_new pointer]; set cmd [new_id hdb]; create_widget_command $cmd $ptr headerBar; $cmd configure {*}$args; return $cmd }
    proc infoBar {args} { set ptr [gtk_ffi::call gtk_info_bar_new pointer]; set cmd [new_id ifb]; create_widget_command $cmd $ptr infoBar; $cmd configure {*}$args; return $cmd }
    proc linkButton {args} { set ptr [gtk_ffi::call gtk_link_button_new_with_label pointer string "" string ""]; set cmd [new_id lnb]; create_widget_command $cmd $ptr linkButton; $cmd configure {*}$args; return $cmd }
    proc listBox {args} { set ptr [gtk_ffi::call gtk_list_box_new pointer]; set cmd [new_id lsb]; create_widget_command $cmd $ptr listBox; $cmd configure {*}$args; return $cmd }
    proc paned {args} { set orient 0; set idx [lsearch -exact $args "-orientation"]; if {$idx != -1} { set val [lindex $args [expr {$idx + 1}]]; if {$val eq "vertical"} { set orient 1 } }; set ptr [gtk_ffi::call gtk_paned_new pointer int $orient]; set cmd [new_id pan]; create_widget_command $cmd $ptr paned; $cmd configure {*}$args; return $cmd }
    proc notebook {args} { set ptr [gtk_ffi::call gtk_notebook_new pointer]; set cmd [new_id not]; create_widget_command $cmd $ptr notebook; $cmd configure {*}$args; return $cmd }
    proc overlay {args} { set ptr [gtk_ffi::call gtk_overlay_new pointer]; set cmd [new_id ovl]; create_widget_command $cmd $ptr overlay; $cmd configure {*}$args; return $cmd }
    proc revealer {args} { set ptr [gtk_ffi::call gtk_revealer_new pointer]; set cmd [new_id rev]; create_widget_command $cmd $ptr revealer; $cmd configure {*}$args; return $cmd }
    proc searchBar {args} { set ptr [gtk_ffi::call gtk_search_bar_new pointer]; set cmd [new_id sba]; create_widget_command $cmd $ptr searchBar; $cmd configure {*}$args; return $cmd }
    proc toggleButton {args} { set ptr [gtk_ffi::call gtk_toggle_button_new pointer]; set cmd [new_id tgl]; create_widget_command $cmd $ptr toggleButton; $cmd configure {*}$args; return $cmd }
    proc menuButton {args} { set ptr [gtk_ffi::call gtk_menu_button_new pointer]; set cmd [new_id mbtn]; create_widget_command $cmd $ptr menuButton; $cmd configure {*}$args; return $cmd }
    proc picture {args} { set ptr [gtk_ffi::call gtk_picture_new pointer]; set cmd [new_id pic]; create_widget_command $cmd $ptr picture; $cmd configure {*}$args; return $cmd }
    proc searchEntry {args} { set ptr [gtk_ffi::call gtk_search_entry_new pointer]; set cmd [new_id sent]; create_widget_command $cmd $ptr searchEntry; $cmd configure {*}$args; return $cmd }
    proc passwordEntry {args} { set ptr [gtk_ffi::call gtk_password_entry_new pointer]; set cmd [new_id pent]; create_widget_command $cmd $ptr passwordEntry; $cmd configure {*}$args; return $cmd }
    proc levelBar {args} { set ptr [gtk_ffi::call gtk_level_bar_new pointer]; set cmd [new_id lvl]; create_widget_command $cmd $ptr levelBar; $cmd configure {*}$args; return $cmd }
    proc popover {args} { set ptr [gtk_ffi::call gtk_popover_new pointer]; set cmd [new_id pop]; create_widget_command $cmd $ptr popover; $cmd configure {*}$args; return $cmd }
    proc stackSwitcher {args} { set ptr [gtk_ffi::call gtk_stack_switcher_new pointer]; set cmd [new_id ssw]; create_widget_command $cmd $ptr stackSwitcher; $cmd configure {*}$args; return $cmd }
    proc separator {args} { set ptr [gtk_ffi::call gtk_separator_new pointer int 0]; set cmd [new_id sep]; create_widget_command $cmd $ptr separator; $cmd configure {*}$args; return $cmd }
    
    ## @brief Displays a simple message dialog.
    # @param -message The text to display.
    # @param -type info, warning, question, error.
    proc message_dialog {args} {
        set msg "Message"; set dtype 0; set parent 0
        foreach {o v} $args {
            if {$o eq "-message"} { set msg $v }
            if {$o eq "-parent"} {
                if {[info commands $v] ne ""} { set parent [$v pointer] } else { set parent $v }
            }
            if {$o eq "-type"} {
                ::switch $v {
                    info { set dtype 0 }
                    question { set dtype 1 }
                    warning { set dtype 2 }
                    error { set dtype 3 }
                }
            }
        }
        set ptr [gtk_ffi::call gtk_message_dialog_new pointer pointer $parent int 0 int $dtype int 1 string $msg]
        gtk_ffi::call gtk_window_present void pointer $ptr
        # Signal handler to auto-destroy on response (using apply to eat extra args)
        gtk_ffi::signal_connect $ptr "response" {int} "apply {{p args} { gtk_ffi::call gtk_window_destroy void pointer \$p }} $ptr"
        return $ptr
    }

    ## @brief Displays a modern alert dialog (Gtk4.10+).
    # @param -message The main message.
    # @param -detail Additional detail text.
    # @param -parent The parent window.
    proc alert {args} {
        set msg "Alert"; set detail ""; set parent 0
        foreach {o v} $args {
            if {$o eq "-message"} { set msg $v }
            if {$o eq "-detail"} { set detail $v }
            if {$o eq "-parent"} {
                if {[info commands $v] ne ""} { set parent [$v pointer] } else { set parent $v }
            }
        }
        set ptr [gtk_ffi::call gtk_alert_dialog_new pointer string $msg]
        if {$detail ne ""} { gtk_ffi::call gtk_alert_dialog_set_detail void pointer $ptr string $detail }
        gtk_ffi::call gtk_alert_dialog_show void pointer $ptr pointer $parent
        # The dialog object can be unrefed after show call as it's owned by the show process?
        # Actually, it's safer to let it be for now or unref immediately if show doesn't need it.
        # Most GTK4 alert examples show unrefing immediately after show.
        gtk_ffi::call g_object_unref void pointer $ptr

        return ""
    }
    proc spinner {args} { set ptr [gtk_ffi::call gtk_spinner_new pointer]; set cmd [new_id spi]; create_widget_command $cmd $ptr spinner; $cmd configure {*}$args; return $cmd }
    set commands(fileDialog) {open save}
    set commands(keyFile) {load save write get set groups keys hasGroup hasKey removeGroup removeKey free}
    set commands(webView) {addMessageHandler evaluate loadUri loadHtml reload goBack goForward stop}
    proc fileDialog {args} {
        set ptr [gtk_ffi::call gtk_file_dialog_new pointer]; if {$ptr == 0} { return "" }; set action "open"; set parent 0; set clean_args {}
        foreach {opt val} $args { if {$opt eq "-action"} { set action $val } elseif {$opt eq "-parent"} { if {[info commands $val] ne ""} { set parent [$val pointer] } else { set parent $val } } else { lappend clean_args $opt $val } }
        gcl::configure_widget "" $ptr fileDialog $clean_args; set ::gcl::_fd_res ""; set ::gcl::_fd_done 0; set cb_ptr [gtk_ffi::get_async_cb]; set data_ptr [gtk_ffi::new_async_data [list apply {{mode source res} { set path [::gcl::file_dialog_complete "" $mode $source $res]; set ::gcl::_fd_res $path; set ::gcl::_fd_done 1 }} $action]]; update
        after 0 [list apply {{ptr parent cb_ptr data_ptr action} { ::switch -- $action { "save" { gtk_ffi::call gtk_file_dialog_save void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr } "selectFolder" { gtk_ffi::call gtk_file_dialog_select_folder void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr } "open" - default { gtk_ffi::call gtk_file_dialog_open void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr } } }} $ptr $parent $cb_ptr $data_ptr $action]
        vwait ::gcl::_fd_done; set res $::gcl::_fd_res; gtk_ffi::call g_object_unref void pointer $ptr; unset ::gcl::_fd_done; unset ::gcl::_fd_res; return $res
    }
    proc stack {args} { set ptr [gtk_ffi::call gtk_stack_new pointer]; set cmd [new_id sta]; create_widget_command $cmd $ptr stack; $cmd configure {*}$args; return $cmd }
    proc switch {args} { set ptr [gtk_ffi::call gtk_switch_new pointer]; set cmd [new_id swi]; create_widget_command $cmd $ptr switch; $cmd configure -halign center -valign center {*}$args; return $cmd }
    proc menu {args} { set ptr [gtk_ffi::call g_menu_new pointer]; set cmd [new_id men]; create_widget_command $cmd $ptr menu; set label ""; foreach {opt val} $args { if {$opt eq "-label"} { set label $val } }; set body [info body ::$cmd]; proc ::$cmd {sub args} "set ptr $ptr; set label \"$label\"; if {\$sub eq \"label\"} { return \$label }; $body"; $cmd configure {*}$args; return $cmd }
    proc menuItem {args} { set label ""; set action ""; foreach {opt val} $args { if {$opt eq "-label" || $opt eq "-text"} { set label $val } ; if {$opt eq "-action"} { set action $val } }; set ptr [gtk_ffi::call g_menu_item_new pointer string $label string $action]; set cmd [new_id mit]; create_widget_command $cmd $ptr menuItem; return $cmd }
    proc menuBar {args} { set model ""; foreach {opt val} $args { if {$opt eq "-model"} { set model $val } }; if {$model eq "" && [llength $args] > 0 && [string index [lindex $args 0] 0] ne "-"} { set model [lindex $args 0] }; if {$model eq ""} { error "menuBar requires a -model" }; set ptr [gtk_ffi::call gtk_popover_menu_bar_new_from_model pointer pointer [$model pointer]]; set cmd [new_id mbr]; create_widget_command $cmd $ptr menuBar; return $cmd }
    proc treeExpander {args} { set ptr [gtk_ffi::call gtk_tree_expander_new pointer]; set cmd [new_id exp]; create_widget_command $cmd $ptr treeExpander; $cmd configure {*}$args; return $cmd }
    proc centerBox {args} { set ptr [gtk_ffi::call gtk_center_box_new pointer]; set cmd [new_id cbx]; create_widget_command $cmd $ptr centerBox; $cmd configure {*}$args; return $cmd }
    proc dropDown {args} { set ptr [gtk_ffi::call gtk_drop_down_new pointer pointer 0 pointer 0]; set cmd [new_id drp]; create_widget_command $cmd $ptr dropDown; $cmd configure {*}$args; return $cmd }
    proc emojiChooser {args} { set ptr [gtk_ffi::call gtk_emoji_chooser_new pointer]; set cmd [new_id emo]; create_widget_command $cmd $ptr emojiChooser; $cmd configure {*}$args; return $cmd }
    proc shortcutsWindow {args} { set gtype [gtk_ffi::call gtk_shortcuts_window_get_type long]; set ptr [gtk_ffi::call g_object_new pointer long $gtype pointer 0]; set cmd [new_id swin]; create_widget_command $cmd $ptr shortcutsWindow; $cmd configure {*}$args; return $cmd }
    proc editableLabel {args} { set ptr [gtk_ffi::call gtk_editable_label_new pointer string ""]; set cmd [new_id elbl]; create_widget_command $cmd $ptr editableLabel; $cmd configure {*}$args; return $cmd }

    proc _wrap_sorter {ptr} {
        set cmd [gcl::new_id srt]
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr
            ::switch -- \$sub {
                pointer { return \$ptr }
                destroy { rename ::$cmd "" }
            }
        }]
        return $cmd
    }
    proc dragSource {args} { set ptr [gtk_ffi::call gtk_drag_source_new pointer]; set cmd [new_id dgs]; create_widget_command $cmd $ptr dragSource; $cmd configure {*}$args; return $cmd }
    proc dropTarget {args} { 
        set type 0; set actions 0; set formats 0
        set filtered {}
        foreach {o v} $args {
            if {$o eq "-gtype"} { 
                set type $v 
            } elseif {$o eq "-actions"} { 
                set actions $v 
            } elseif {$o eq "-formats"} { 
                set formats $v 
            } else { 
                lappend filtered $o $v 
            }
        }
        if {$formats != 0} {
            set gtype [gtk_ffi::call gtk_drop_target_get_type long]
            set ptr [gtk_ffi::call g_object_new pointer long $gtype string "formats" pointer $formats string "actions" int $actions pointer 0]
        } else {
            set ptr [gtk_ffi::call gtk_drop_target_new pointer long $type int $actions]
        }
        set cmd [new_id dpt]; create_widget_command $cmd $ptr dropTarget
        $cmd configure {*}$filtered
        return $cmd 
    }
    proc dropTargetAsync {args} {
        set formats 0; set actions 0; set filtered {}
        foreach {o v} $args { 
            if {$o eq "-formats"} { 
                set formats $v 
            } elseif {$o eq "-actions"} { 
                if {[string is integer -strict $v]} {
                    set actions $v
                } else {
                    set actions 0
                    set action_map {copy 1 move 2 link 4 ask 8 all 7}
                    foreach a $v {
                        if {[dict exists $action_map $a]} {
                            set actions [expr {$actions | [dict get $action_map $a]}]
                        }
                    }
                }
            } else { 
                lappend filtered $o $v 
            } 
        }
        set ptr [gtk_ffi::call gtk_drop_target_async_new pointer pointer $formats int $actions]
        set cmd [new_id dpa]; create_widget_command $cmd $ptr dropTargetAsync
        $cmd configure {*}$filtered
        return $cmd
    }
}
