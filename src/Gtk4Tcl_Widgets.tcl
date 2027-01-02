# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

#REF: Gtk4Tcl_Widgets.tcl
# puts "LOADING WIDGETS FROM: [info script]"
namespace eval gcl {
    ## @brief Creates a new Tcl command bound to a GTK widget pointer.
    ## @brief Creates a new Tcl command bound to a GTK widget pointer.
    proc create_widget_command {cmd ptr type} {
        variable ptr_to_cmd; set ptr [gcl::normalize_ptr $ptr]
        
        if {[string match "::*" $cmd]} {
            set fq_cmd $cmd
        } else {
            set fq_cmd "::$cmd"
        }
        
        # Ensure parent namespace exists if fq_cmd is nested
        if {[regexp {^::(.*)::[^:]+$} $fq_cmd -> ns]} {
            namespace eval ::$ns {}
        }
        
        set ptr_to_cmd($ptr) $fq_cmd
        variable ptr_to_type; set ptr_to_type($ptr) $type
        variable type_to_cmds; lappend type_to_cmds($type) $fq_cmd
        
        # Clear any stale signal/event handler entries from reused pointer addresses
        catch {
            array unset ::gcl::signal_handlers "$ptr,*"
            array unset ::gcl::signal_scripts "$ptr,*"
            array unset ::gcl::active_signals "$ptr,*"
        }
        if {[gtk_ffi::is_valid_gobject $ptr]} {
            gtk_ffi::call g_object_ref_sink pointer pointer $ptr
            gtk_ffi::weak_ref $ptr [list ::gcl::_on_widget_finalized $ptr]
        }
        
        variable commands; variable subCommands
        if {[is_widget_type $type] && [lsearch -exact {window dialog shortcutsWindow popover popoverMenu emojiChooser menuButton infoBar} $type] == -1} { 
            gtk_ffi::call gtk_widget_set_visible void pointer $ptr bool 1 
        }
        
        proc $fq_cmd {sub args} [subst -nocommands {
            return [::gcl::widget_command $fq_cmd $ptr $type \$sub {*}\$args]
        }]
        if {[is_widget_type $type]} {
            gtk_ffi::signal_connect $ptr "destroy" {} [list ::gcl::_on_widget_destroyed $ptr]
        }
        trace add command $fq_cmd rename [list gcl::_track_rename $ptr]
    }

    ## @brief Standard widget command dispatcher.

    proc widget_command {cmd ptr type sub args} {
        variable ptr_to_cmd; set ptr [gcl::normalize_ptr $ptr]; set cmd_name $ptr_to_cmd($ptr)
        set ::gcl::ptr_to_type($ptr) $type
        set is_valid 0
        variable commands; variable subCommands; variable options; variable descriptions
        if {[lsearch -exact $commands(universal) $sub] != -1} { set is_valid 1 }
        if {[info exists commands($type)] && [lsearch -exact $commands($type) $sub] != -1} { set is_valid 1 }
        if {!$is_valid} {
            set msg "Unknown command '$sub' for widget type '$type'. Valid commands: [lsort [concat $commands(universal) [expr {[info exists commands($type)] ? $commands($type) : ""}]]]"
            gcl::show_warning $msg
            error $msg
        }
        if {[info exists subCommands($type,$sub)] && [llength $args] > 0} { 
            set sub_sub [lindex $args 0]
            if {$sub eq "gutter" && ($sub_sub eq "left" || $sub_sub eq "right")} {
                if {[llength $args] == 1} {
                    set sub_sub "get"
                } else {
                    set sub_sub [lindex $args 1]
                }
            }
            if {[lsearch -exact $subCommands($type,$sub) $sub_sub] == -1} { 
                set msg "Unknown sub-command '$sub_sub' for '$type $sub'. Valid: $subCommands($type,$sub)" 
                gcl::show_warning $msg
                error $msg 
            } 
        }

        if {$type eq "sourceSearchContext" && [lsearch -exact {configure cget pointer type class parent destroy commands options} $sub] == -1} {
            return [gcl::sourceSearchContext_cmd $cmd $ptr $sub {*}$args]
        }
        if {$type eq "sourceFile" && [lsearch -exact {pointer type class parent destroy commands options} $sub] == -1} {
            return [gcl::sourceFile_cmd $cmd $ptr $sub {*}$args]
        }
        if {$type eq "sourceFileLoader" && [lsearch -exact {pointer type class parent destroy commands options} $sub] == -1} {
            return [gcl::sourceFileLoader_cmd $cmd $ptr $sub {*}$args]
        }
        if {$type eq "sourceFileSaver" && [lsearch -exact {pointer type class parent destroy commands options} $sub] == -1} {
            return [gcl::sourceFileSaver_cmd $cmd $ptr $sub {*}$args]
        }
        if {$type eq "keyFile" && [lsearch -exact {pointer type commands options} $sub] == -1} {
            return [gcl::keyFile_cmd $cmd $ptr $sub {*}$args]
        }
        if {$type eq "multiPaned" && [lsearch -exact {configure cget add insert remove clear children count paneds setPosition getPosition setPositions getPositions setShrinkChild getShrinkChild setResizeChild getResizeChild} $sub] != -1} {
            return [gcl::multiPaned_cmd $cmd $ptr $sub {*}$args]
        }
        if {$type eq "timer" && [lsearch -exact {pointer type commands options} $sub] == -1} {
            return [gcl::timer_cmd $cmd $ptr $sub {*}$args]
        }
        if {$type eq "pixbuf" && [lsearch -exact {pointer type commands options} $sub] == -1} {
            return [gcl::pixbuf_cmd $cmd $ptr $sub {*}$args]
        }

        ::switch -- $sub {
            pointer { return $ptr }
            type { return $type }
            configure { gcl::configure_widget $cmd $ptr $type $args }
            focus { gtk_ffi::call gtk_widget_grab_focus void pointer $ptr }
            width { return [gtk_ffi::call gtk_widget_get_width int pointer $ptr] }
            height { return [gtk_ffi::call gtk_widget_get_height int pointer $ptr] }
            show { gtk_ffi::set_property $ptr "visible" bool 1 }
            hide { gtk_ffi::set_property $ptr "visible" bool 0 }
            signal_connect - signalConnect {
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
                } elseif {$type eq "sourceView" || $type eq "sourceMap"} {
                    return [gcl::sourceView_load_cmd $cmd $ptr {*}$args]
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
                if {$parent != 0 && $parent ne "" && ![gcl::is_window_ptr $parent]} { error "Invalid parent window pointer: '$parent'. Parent must be a GtkWindow or subclass." }
                set cb_ptr [gtk_ffi::get_async_cb]; set data_ptr [gtk_ffi::new_async_data [list gcl::file_dialog_complete $callback "open"]]; gtk_ffi::call gtk_file_dialog_open void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr
            }
            selectFolder {
                if {$type ne "fileDialog"} { error "Command 'selectFolder' only for fileDialog" }
                set parent 0; set callback ""; foreach {o v} $args { if {$o eq "-parent"} { set parent [gcl::get_ptr $v] }; if {$o eq "-callback"} { set callback $v } }
                if {$parent != 0 && $parent ne "" && ![gcl::is_window_ptr $parent]} { error "Invalid parent window pointer: '$parent'. Parent must be a GtkWindow or subclass." }
                set cb_ptr [gtk_ffi::get_async_cb]; set data_ptr [gtk_ffi::new_async_data [list gcl::file_dialog_complete $callback "selectFolder"]]; gtk_ffi::call gtk_file_dialog_select_folder void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr
            }
            save {
                if {$type eq "fileDialog"} {
                    set parent 0; set callback ""; foreach {o v} $args { if {$o eq "-parent"} { set parent [gcl::get_ptr $v] }; if {$o eq "-callback"} { set callback $v } }
                    if {$parent != 0 && $parent ne "" && ![gcl::is_window_ptr $parent]} { error "Invalid parent window pointer: '$parent'. Parent must be a GtkWindow or subclass." }
                    set cb_ptr [gtk_ffi::get_async_cb]; set data_ptr [gtk_ffi::new_async_data [list gcl::file_dialog_complete $callback "save"]]; gtk_ffi::call gtk_file_dialog_save void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr
                } elseif {$type eq "sourceView" || $type eq "sourceMap"} {
                    return [gcl::sourceView_save_cmd $cmd $ptr {*}$args]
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
            evaluateWithResult - evaluate_with_result {
                if {"$type" ne "webView"} { error "$sub only supported on webView" }
                return [gcl::evaluate_with_result $ptr {*}$args]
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
                if {"$type" eq "label"} { return [gtk_ffi::call gtk_label_get_text string pointer $ptr] }
                if {"$type" eq "text" || "$type" eq "sourceView"} {
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    if {[llength $args] >= 2} {
                        set start_pos [lindex $args 0]
                        set end_pos [lindex $args 1]
                        set iter1 [gcl::malloc 80]
                        set iter2 [gcl::malloc 80]
                        set txt ""
                        if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                            set txt [gtk_ffi::call gtk_text_buffer_get_text string pointer $buf pointer $iter1 pointer $iter2 bool 0]
                        }
                        gcl::free $iter1
                        gcl::free $iter2
                        return $txt
                    }
                    return [gtk_ffi::get_text $buf]
                }
                if {"$type" eq "fontButton"} {
                    return [gtk_ffi::call gtk_font_chooser_get_font string pointer $ptr]
                }
                if {"$type" eq "fontDialogButton"} {
                    set desc [gtk_ffi::call gtk_font_dialog_button_get_font_desc pointer pointer $ptr]
                    if {$desc != 0} {
                        return [gtk_ffi::call pango_font_description_to_string string pointer $desc]
                    }
                    return ""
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
                set val [lindex $args 0]
                if {"$type" eq "scale"} {
                    gtk_ffi::call gtk_range_set_value void pointer $ptr double $val
                } elseif {"$type" eq "switch"} {
                    gtk_ffi::set_property $ptr "active" bool $val
                } elseif {"$type" eq "entry"} {
                    gtk_ffi::call gtk_editable_set_text void pointer $ptr string $val
                } elseif {"$type" eq "label"} {
                    if {[info exists ::gcl::use_markdown($ptr)] && $::gcl::use_markdown($ptr)} {
                        set val [gcl::markdownToPango $val]
                        gtk_ffi::set_property $ptr "use-markup" bool 1
                        gtk_ffi::call gtk_label_set_markup void pointer $ptr string $val
                    } else {
                        gtk_ffi::call gtk_label_set_text void pointer $ptr string $val
                    }
                } elseif {[gcl::is_text_widget $type]} {
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    if {([info exists ::gcl::use_markdown($ptr)] && $::gcl::use_markdown($ptr)) || ([info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr))} {
                        gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string "" int 0
                        if {[info exists ::gcl::use_markdown($ptr)] && $::gcl::use_markdown($ptr)} {
                            gcl::insertMarkdown $ptr $val "insert"
                        } else {
                            gcl::insertMarkup $ptr $val "insert"
                        }
                    } else {
                        gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string $val int -1
                    }
                } elseif {"$type" eq "fontButton"} {
                    gtk_ffi::call gtk_font_chooser_set_font void pointer $ptr string $val
                } elseif {"$type" eq "fontDialogButton"} {
                    if {[string is integer -strict $val] && $val > 10000} {
                        gtk_ffi::call gtk_font_dialog_button_set_font_desc void pointer $ptr pointer $val
                    } else {
                        set font_desc [gtk_ffi::call pango_font_description_from_string pointer string $val]
                        gtk_ffi::call gtk_font_dialog_button_set_font_desc void pointer $ptr pointer $font_desc
                        gtk_ffi::call pango_font_description_free void pointer $font_desc
                    }
                } elseif {"$type" eq "keyFile"} {
                    gcl::keyFile_cmd $cmd $ptr set {*}$args
                }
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
                gtk_ffi::signal_connect $factory "teardown" {pointer} [list gcl::_cv_teardown $teardown_script]
                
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
                gtk_ffi::signal_connect $factory "teardown" {pointer} [list gcl::_cv_teardown $teardown_script]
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
                    gtk_ffi::call gtk_column_view_scroll_to void pointer $ptr int $idx pointer 0 int 0 pointer 0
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
                        
                        # Recursively clean up Tcl commands and signal handlers for child and descendants
                        gcl::recursive_cleanup $child
                        
                        # Remove the widget from its parent if not already unparented by recursive_cleanup
                        if {[gtk_ffi::is_valid_gobject $child]} {
                            set parent [gtk_ffi::call gtk_widget_get_parent pointer pointer $child]
                            if {$parent != 0} {
                                if {$type eq "listBox"} {
                                    gtk_ffi::call gtk_list_box_remove void pointer $ptr pointer $child
                                } elseif {$type eq "flowBox"} {
                                    gtk_ffi::call gtk_flow_box_remove void pointer $ptr pointer $child
                                } else {
                                    gtk_ffi::call gtk_widget_unparent void pointer $child 
                                }
                            }
                        }
                        
                        set child $next 
                    } 
                } elseif {$type eq "text" || $type eq "sourceView" || $type eq "sourceMap"} { 
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set s [gcl::malloc 80]; set e [gcl::malloc 80]
                    gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf pointer $s
                    gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $e
                    gtk_ffi::call gtk_text_buffer_delete void pointer $buf pointer $s pointer $e
                    gcl::free $s; gcl::free $e 
                } elseif {$type eq "notebook"} {
                    set n [gtk_ffi::call gtk_notebook_get_n_pages int pointer $ptr]
                    for {set i [expr {$n - 1}]} {$i >= 0} {incr i -1} {
                        gtk_ffi::call gtk_notebook_remove_page void pointer $ptr int $i
                    }
                }
            }

            cget { return [gcl::cget_widget $ptr $type [lindex $args 0]] }
            show { gtk_ffi::call gtk_widget_set_visible void pointer $ptr bool 1; if {[is_window_type $type]} { gtk_ffi::call gtk_window_present void pointer $ptr } }
            hide { gtk_ffi::call gtk_widget_set_visible void pointer $ptr bool 0 }
            destroy {
                if {[is_window_type $type]} {
                    # Guard against double destroy
                    if {[info exists ::gcl::destroying_window($ptr)]} { return }
                    set ::gcl::destroying_window($ptr) 1

                    # Unset mappings and remove Tcl command immediately
                    unset -nocomplain ::gcl::ptr_to_cmd($ptr)
                    unset -nocomplain ::gcl::ptr_to_type($ptr)
                    if {[info commands $cmd_name] ne ""} {
                        rename $cmd_name ""
                    }

                    # Hide window, release modal grab, and disconnect signals immediately
                    # so late signals cannot fire and a follow-up modal dialog won't collide.
                    if {[gtk_ffi::is_valid_gobject $ptr]} {
                        catch { gtk_ffi::call gtk_window_set_modal void pointer $ptr bool 0 }
                        catch { gtk_ffi::call gtk_widget_set_visible void pointer $ptr bool 0 }
                        gcl::_disconnect_tree_signals $ptr
                    }

                    # Defer child unparenting and gtk_window_destroy to idle so any active
                    # GtkGestureClick / button signal stack unwinds cleanly first.
                    after 0 [list gcl::_deferred_window_destroy $ptr $cmd_name $type]
                    return
                }

                # 1. Unset mappings early so C-side destroy signal doesn't trigger double cleanup
                unset -nocomplain ::gcl::ptr_to_cmd($ptr)
                unset -nocomplain ::gcl::ptr_to_type($ptr)

                # 2. Recursively cleanup Tcl resources for children without unparenting them
                #    individually, then detach $ptr cleanly from its parent container.
                set was_parented 0
                if {[gcl::is_widget_type $type] && [gtk_ffi::is_valid_gobject $ptr]} {
                    set _child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
                    while {$_child != 0} {
                        set _next [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $_child]
                        gcl::_cleanup_subtree_tcl_only $_child
                        set _child $_next
                    }
                    # Detach from parent if not a window
                    if {![is_window_type $type] && [gtk_ffi::is_valid_gobject $ptr]} {
                        set _p [gtk_ffi::call gtk_widget_get_parent pointer pointer $ptr]
                        if {$_p != 0 && [gtk_ffi::is_valid_gobject $_p]} {
                            set was_parented 1
                            set _p_norm [gcl::normalize_ptr $_p]
                            set _ptype ""
                            if {[info exists ::gcl::ptr_to_type($_p_norm)]} {
                                set _ptype $::gcl::ptr_to_type($_p_norm)
                            }
                            ::switch -exact -- $_ptype {
                                box        { catch { gtk_ffi::call gtk_box_remove void pointer $_p pointer $ptr } }
                                grid       { catch { gtk_ffi::call gtk_grid_remove void pointer $_p pointer $ptr } }
                                listBox    { catch { gtk_ffi::call gtk_list_box_remove void pointer $_p pointer $ptr } }
                                flowBox    { catch { gtk_ffi::call gtk_flow_box_remove void pointer $_p pointer $ptr } }
                                default    { catch { gtk_ffi::call gtk_widget_unparent void pointer $ptr } }
                            }
                        }
                    }
                }
                
                # 3. Stop media if applicable
                if {"$type" eq "video" || "$type" eq "audio"} { 
                    set _s [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]
                    if {$_s != 0} { gtk_ffi::set_property $_s "playing" bool 0 }
                }
                
                # 4. Clean up Tcl resources without unreffing yet
                gcl::_cleanup_tcl_resources $ptr $cmd_name $type 0
                
                # 5. Destroy C-side widget
                if {[is_window_type $type]} {
                    if {[info exists ::${cmd_name}_group]} {
                        catch { gtk_ffi::call g_object_unref void pointer [set ::${cmd_name}_group] }
                        unset -nocomplain ::${cmd_name}_group
                    }
                    gtk_ffi::call gtk_window_destroy void pointer $ptr
                }
                
                # 6. Finally release Tcl's strong reference to GObject
                if {![is_window_type $type] && [gtk_ffi::is_valid_gobject $ptr]} {
                    catch { gtk_ffi::call g_object_unref void pointer $ptr }
                }
            }
            add {
                if {[lsearch -exact {box window grid scrolledWindow notebook frame aspectFrame paned expander stack actionBar flowBox listBox revealer overlay searchBar headerBar menu popover button menuButton treeExpander listItem centerBox gridView shortcutsWindow shortcutsSection shortcutsGroup} $type] == -1} { error "Command 'add' only for containers" }
                if {$type eq "paned" && [llength [lindex $args 0]] == 2} {
                    set child_list [lindex $args 0]
                    set c1 [lindex $child_list 0]; set c2 [lindex $child_list 1]
                    if {![string match "::*" $c1] && [info commands "::$c1"] ne ""} { set c1 "::$c1" }
                    if {![string match "::*" $c2] && [info commands "::$c2"] ne ""} { set c2 "::$c2" }
                    set p1 [$c1 pointer]; set p2 [$c2 pointer]
                    foreach c [list $c1 $c2] p [list $p1 $p2] {
                        set _p [gcl::normalize_ptr [gtk_ffi::call gtk_widget_get_parent pointer pointer $p]]
                        if {$_p != 0 && $_p ne "0x0000000000000000"} {
                            set p_cmd "unknown parent"; if {[info exists ::gcl::ptr_to_cmd($_p)]} { set p_cmd $::gcl::ptr_to_cmd($_p) }
                            set msg "Hierarchy Error: Cannot add '$c' to '$cmd_name' because it is already a child of container '$p_cmd'."
                            gcl::message_dialog -type error -message $msg
                            error $msg
                        }
                    }
                    gtk_ffi::call gtk_paned_set_start_child void pointer $ptr pointer $p1
                    gtk_ffi::call gtk_paned_set_end_child void pointer $ptr pointer $p2
                    gtk_ffi::call g_object_set void pointer $ptr string "resize-end-child" bool 1 pointer 0
                    return
                }
                set child_cmd [lindex $args 0]
                if {![string match "::*" $child_cmd] && [info commands "::$child_cmd"] ne ""} { set child_cmd "::$child_cmd" }
                set child_ptr [$child_cmd pointer]; set extra [lrange $args 1 end]
                set _p 0
                if {[gcl::is_widget_type [$child_cmd type]]} {
                    set _p [gcl::normalize_ptr [gtk_ffi::call gtk_widget_get_parent pointer pointer $child_ptr]]
                    if {$_p != 0 && $_p ne "0x0000000000000000"} {
                        set p_cmd "unknown parent"; if {[info exists ::gcl::ptr_to_cmd($_p)]} { set p_cmd $::gcl::ptr_to_cmd($_p) }
                        set msg "Hierarchy Error: Cannot add '$child_cmd' to '$cmd_name' because it is already a child of container '$p_cmd'."
                        gcl::message_dialog -type error -message $msg
                        error $msg
                    }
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
                    notebook {
                        set label "Page"
                        set tooltip ""
                        if {[llength $extra] == 1 && ![string match "-*" [lindex $extra 0]]} {
                            set label [lindex $extra 0]
                        } else {
                            foreach {o v} $extra { 
                                if {$o eq "-label"} { set label $v } 
                                if {$o eq "-tooltip"} { set tooltip $v }
                            }
                        }
                        set lbl [gtk_ffi::call gtk_label_new pointer string $label]
                        if {$tooltip ne ""} {
                            gtk_ffi::call gtk_widget_set_tooltip_text void pointer $lbl string $tooltip
                        }
                        gtk_ffi::call gtk_notebook_append_page int pointer $ptr pointer $child_ptr pointer $lbl
                        ::gcl::_notebook_page_added $ptr $child_ptr
                    }
                    headerBar { set side "start"; foreach {o v} $extra { if {$o eq "-side"} { set side $v } }; if {$side eq "center"} { gtk_ffi::call gtk_header_bar_set_title_widget void pointer $ptr pointer $child_ptr } elseif {$side eq "end"} { gtk_ffi::call gtk_header_bar_pack_end void pointer $ptr pointer $child_ptr } else { gtk_ffi::call gtk_header_bar_pack_start void pointer $ptr pointer $child_ptr } }
                    menu {
                        set is_section 0; foreach {o v} $extra { if {$o eq "-type" && $v eq "section"} { set is_section 1 } }
                        if {$is_section} { 
                            gtk_ffi::call g_menu_append_section void pointer $ptr pointer 0 pointer $child_ptr 
                        } elseif {[$child_cmd type] eq "menu"} { 
                            gtk_ffi::call g_menu_append_submenu void pointer $ptr string [$child_cmd label] pointer $child_ptr 
                        } elseif {[$child_cmd type] eq "separator"} {
                            gtk_ffi::call g_menu_append void pointer $ptr pointer 0 pointer 0
                        } else { 
                            gtk_ffi::call g_menu_append_item void pointer $ptr pointer $child_ptr 
                        }
                    }
                    stack { set name "page[incr ::gcl::widget_count]"; set title $name; foreach {o v} $extra { if {$o eq "-name"} { set name $v }; if {$o eq "-title"} { set title $v } }; gtk_ffi::call gtk_stack_add_titled void pointer $ptr pointer $child_ptr string $name string $title }
                    popover { gtk_ffi::call gtk_popover_set_child void pointer $ptr pointer $child_ptr }
                    button { gtk_ffi::call gtk_button_set_child void pointer $ptr pointer $child_ptr }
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
                    shortcutsWindow { gtk_ffi::call gtk_shortcuts_window_add_section void pointer $ptr pointer $child_ptr }
                    shortcutsSection { gtk_ffi::call gtk_widget_set_parent void pointer $child_ptr pointer $ptr }
                    shortcutsGroup { gtk_ffi::call gtk_widget_set_parent void pointer $child_ptr pointer $ptr }
                    default { puts "Warning: add not implemented for $type" }
                }
            }
            prepend {
                if {$type ne "box"} { error "Command 'prepend' only supported for box widgets" }
                set child_cmd [lindex $args 0]
                if {![string match "::*" $child_cmd] && [info commands "::$child_cmd"] ne ""} { set child_cmd "::$child_cmd" }
                set child_ptr [$child_cmd pointer]; set extra [lrange $args 1 end]
                set _p [gcl::normalize_ptr [gtk_ffi::call gtk_widget_get_parent pointer pointer $child_ptr]]
                if {$_p != 0 && $_p ne "0x0000000000000000"} {
                    set p_cmd "unknown parent"; if {[info exists ::gcl::ptr_to_cmd($_p)]} { set p_cmd $::gcl::ptr_to_cmd($_p) }
                    set msg "Hierarchy Error: Cannot prepend '$child_cmd' to '$cmd_name' because it is already a child of container '$p_cmd'."
                    gcl::message_dialog -type error -message $msg
                    error $msg
                }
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
            tab {
                set sub [lindex $args 0]
                if {$sub eq "detach"} {
                    set child [lindex $args 1]
                    set val 1
                    if {[llength $args] > 2} { set val [lindex $args 2] }
                    set child_ptr [gcl::get_ptr $child]
                    gtk_ffi::call gtk_notebook_set_tab_detachable void pointer $ptr pointer $child_ptr bool $val
                    gtk_ffi::call gtk_notebook_set_tab_reorderable void pointer $ptr pointer $child_ptr bool $val
                    
                    if {$val} {
                        # Ensure group name is set
                        set group_name [gtk_ffi::call gtk_notebook_get_group_name string pointer $ptr]
                        if {$group_name eq ""} {
                            set group_name "gcl-notebook-group"
                            gtk_ffi::call gtk_notebook_set_group_name void pointer $ptr string $group_name
                        }
                        
                        # Connect create-window signal if not already
                        if {![info exists ::gcl::notebook_create_window_connected($ptr)]} {
                            gtk_ffi::signal_connect $ptr "create-window" {pointer} [list gcl::_notebook_create_window_cb $ptr] pointer
                            set ::gcl::notebook_create_window_connected($ptr) 1
                        }
                    }
                } else {
                    error "Unknown tab subcommand: $sub. Must be: detach"
                }
            }
            addPage {
                set c [lindex $args 0]; set l [lindex $args 1]; set flag [lindex $args 2]
                set lbl [gtk_ffi::call gtk_label_new pointer string $l]
                if {$flag eq "-markup"} {
                    gtk_ffi::call gtk_label_set_markup void pointer $lbl string $l
                }
                set child_ptr [gcl::get_ptr $c]
                gtk_ffi::call gtk_notebook_append_page int pointer $ptr pointer $child_ptr pointer $lbl
                ::gcl::_notebook_page_added $ptr $child_ptr
            }
            removePage { gtk_ffi::call gtk_notebook_remove_page void pointer $ptr int [lindex $args 0] }
            setTabLabel {
                set child_ptr [gcl::get_ptr [lindex $args 0]]
                set label_arg [lindex $args 1]
                set flag [lindex $args 2]
                if {$flag eq "-markup"} {
                    set lbl [gtk_ffi::call gtk_label_new pointer string $label_arg]
                    gtk_ffi::call gtk_label_set_markup void pointer $lbl string $label_arg
                    gtk_ffi::call gtk_notebook_set_tab_label void pointer $ptr pointer $child_ptr pointer $lbl
                } elseif {![catch {gcl::get_ptr $label_arg} lbl_ptr] && $lbl_ptr != 0 && $lbl_ptr ne "0x0000000000000000"} {
                    gtk_ffi::call gtk_notebook_set_tab_label void pointer $ptr pointer $child_ptr pointer $lbl_ptr
                } else {
                    gtk_ffi::call gtk_notebook_set_tab_label_text void pointer $ptr pointer $child_ptr string $label_arg
                }
            }
            tabLabel { 
                set child_ptr [gcl::get_ptr [lindex $args 0]]; set text [lindex $args 1]
                gtk_ffi::call gtk_notebook_set_tab_label_text void pointer $ptr pointer $child_ptr string $text
            }
            getTabLabel {
                set child_ptr [gcl::get_ptr [lindex $args 0]]
                return [gtk_ffi::call gtk_notebook_get_tab_label_text string pointer $ptr pointer $child_ptr]
            }
            get_n_pages - getNPages { return [gtk_ffi::call gtk_notebook_get_n_pages int pointer $ptr] }
            set_action_widget - setActionWidget { set c [lindex $args 0]; set pt [lindex $args 1]; gtk_ffi::call gtk_notebook_set_action_widget void pointer $ptr pointer [gcl::get_ptr $c] int $pt }
            get_nth_page - getNthPage - nthPage { set cp [gcl::normalize_ptr [gtk_ffi::call gtk_notebook_get_nth_page pointer pointer $ptr int [lindex $args 0]]]; if {$cp != 0 && $cp ne "0x0000000000000000" && [info exists ::gcl::ptr_to_cmd($cp)]} { return $::gcl::ptr_to_cmd($cp) }; return $cp }
            set_current_page - setCurrentPage { gtk_ffi::call gtk_notebook_set_current_page void pointer $ptr int [lindex $args 0] }
            get_current_page - getCurrentPage { return [gtk_ffi::call gtk_notebook_get_current_page int pointer $ptr] }
            addCenter { set c [lindex $args 0]; gtk_ffi::call gtk_action_bar_set_center_widget void pointer $ptr pointer [gcl::get_ptr $c] }
            addEnd { set c [lindex $args 0]; gtk_ffi::call gtk_action_bar_pack_end void pointer $ptr pointer [gcl::get_ptr $c] }
            set_start_child - setStartChild { set c [lindex $args 0]; gtk_ffi::call gtk_paned_set_start_child void pointer $ptr pointer [gcl::get_ptr $c] }
            set_end_child - setEndChild { set c [lindex $args 0]; gtk_ffi::call gtk_paned_set_end_child void pointer $ptr pointer [gcl::get_ptr $c] }
            get_start_child - getStartChild { set c [gcl::normalize_ptr [gtk_ffi::call gtk_paned_get_start_child pointer pointer $ptr]]; if {$c == 0 || $c eq "0x0000000000000000"} { return "" }; if {[info exists ::gcl::ptr_to_cmd($c)]} { return $::gcl::ptr_to_cmd($c) }; return $c }
            get_end_child - getEndChild { set c [gcl::normalize_ptr [gtk_ffi::call gtk_paned_get_end_child pointer pointer $ptr]]; if {$c == 0 || $c eq "0x0000000000000000"} { return "" }; if {[info exists ::gcl::ptr_to_cmd($c)]} { return $::gcl::ptr_to_cmd($c) }; return $c }
            set_resize_start_child - setResizeStartChild { gtk_ffi::call gtk_paned_set_resize_start_child void pointer $ptr bool [lindex $args 0] }
            set_resize_end_child - setResizeEndChild { gtk_ffi::call gtk_paned_set_resize_end_child void pointer $ptr bool [lindex $args 0] }
            set_shrink_start_child - setShrinkStartChild { gtk_ffi::call gtk_paned_set_shrink_start_child void pointer $ptr bool [lindex $args 0] }
            set_shrink_end_child - setShrinkEndChild { gtk_ffi::call gtk_paned_set_shrink_end_child void pointer $ptr bool [lindex $args 0] }
            get_shrink_start_child - getShrinkStartChild { return [gtk_ffi::call gtk_paned_get_shrink_start_child bool pointer $ptr] }
            get_shrink_end_child - getShrinkEndChild { return [gtk_ffi::call gtk_paned_get_shrink_end_child bool pointer $ptr] }
            set_start_widget - setStartWidget { set c [lindex $args 0]; gtk_ffi::call gtk_center_box_set_start_widget void pointer $ptr pointer [gcl::get_ptr $c] }
            set_center_widget - setCenterWidget { set c [lindex $args 0]; gtk_ffi::call gtk_center_box_set_center_widget void pointer $ptr pointer [gcl::get_ptr $c] }
            set_end_widget - setEndWidget { set c [lindex $args 0]; gtk_ffi::call gtk_center_box_set_end_widget void pointer $ptr pointer [gcl::get_ptr $c] }
            get_start_widget - getStartWidget { set c [gcl::normalize_ptr [gtk_ffi::call gtk_center_box_get_start_widget pointer pointer $ptr]]; if {$c == 0 || $c eq "0x0000000000000000"} { return "" }; if {[info exists ::gcl::ptr_to_cmd($c)]} { return $::gcl::ptr_to_cmd($c) }; return $c }
            get_center_widget - getCenterWidget { set c [gcl::normalize_ptr [gtk_ffi::call gtk_center_box_get_center_widget pointer pointer $ptr]]; if {$c == 0 || $c eq "0x0000000000000000"} { return "" }; if {[info exists ::gcl::ptr_to_cmd($c)]} { return $::gcl::ptr_to_cmd($c) }; return $c }
            get_end_widget - getEndWidget { set c [gcl::normalize_ptr [gtk_ffi::call gtk_center_box_get_end_widget pointer pointer $ptr]]; if {$c == 0 || $c eq "0x0000000000000000"} { return "" }; if {[info exists ::gcl::ptr_to_cmd($c)]} { return $::gcl::ptr_to_cmd($c) }; return $c }
            showChild - setVisibleChild { if {$type eq "stack"} { gtk_ffi::call gtk_stack_set_visible_child_name void pointer $ptr string [lindex $args 0] } }
            scrollToBottom {
                if {$type eq "scrolledWindow"} {
                    set adj [gtk_ffi::call gtk_scrolled_window_get_vadjustment pointer pointer $ptr]
                    if {$adj != 0} {
                        set upper [gtk_ffi::call gtk_adjustment_get_upper double pointer $adj]
                        gtk_ffi::call gtk_adjustment_set_value void pointer $adj double $upper
                    }
                }
            }
            scrollToTop {
                if {$type eq "scrolledWindow"} {
                    set adj [gtk_ffi::call gtk_scrolled_window_get_vadjustment pointer pointer $ptr]
                    if {$adj != 0} {
                        set lower [gtk_ffi::call gtk_adjustment_get_lower double pointer $adj]
                        gtk_ffi::call gtk_adjustment_set_value void pointer $adj double $lower
                    }
                }
            }
            width { return [gtk_ffi::call gtk_widget_get_width int pointer $ptr] }
            height { return [gtk_ffi::call gtk_widget_get_height int pointer $ptr] }
            addShortcut {
                set trigger_str [lindex $args 0]
                set action_name [lindex $args 1]
                set phase 1 ;# GTK_PHASE_CAPTURE by default
                for {set _i 2} {$_i < [llength $args]} {incr _i} {
                    if {[lindex $args $_i] eq "-phase"} {
                        incr _i
                        ::switch -exact -- [lindex $args $_i] {
                            none    { set phase 0 }
                            capture { set phase 1 }
                            bubble  { set phase 2 }
                            target  { set phase 3 }
                            default { set phase [lindex $args $_i] }
                        }
                    }
                }
                set trigger [gtk_ffi::call gtk_shortcut_trigger_parse_string pointer string $trigger_str]
                set action [gtk_ffi::call gtk_named_action_new pointer string $action_name]
                set shortcut [gtk_ffi::call gtk_shortcut_new pointer pointer $trigger pointer $action]
                set ctrl [gtk_ffi::call gtk_shortcut_controller_new pointer]
                gtk_ffi::call gtk_event_controller_set_propagation_phase void pointer $ctrl int $phase
                gtk_ffi::call gtk_shortcut_controller_add_shortcut void pointer $ctrl pointer $shortcut
                gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $ctrl
            }
            addScrollController {
                # @brief Attach a GtkEventControllerScroll to this widget.
                # Options:
                #   -flags    none|vertical|horizontal|both_axes|discrete|kinetic|int (default: vertical)
                #   -phase    none|capture|bubble|target|int (default: capture)
                #   -onScroll {dx dy state} { body }  OR  -onScroll commandPrefix
                # Returns the GtkEventController pointer. Callback returns 1 to stop propagation, 0 to propagate.
                set flags 1 ;# GTK_EVENT_CONTROLLER_SCROLL_VERTICAL
                set phase 1 ;# GTK_PHASE_CAPTURE (intercept before GtkScrolledWindow consumes)
                set is_lambda 0
                set arg_list {}
                set body_or_cmd {}
                set has_cb 0
                for {set _i 0} {$_i < [llength $args]} {incr _i} {
                    set _opt [lindex $args $_i]
                    ::switch -exact -- $_opt {
                        -flags {
                            incr _i
                            set _fval [lindex $args $_i]
                            if {[string is integer -strict $_fval]} {
                                set flags $_fval
                            } else {
                                set flags 0
                                foreach _flag $_fval {
                                    ::switch -exact -- [string tolower $_flag] {
                                        none       { set flags [expr {$flags | 0}] }
                                        vertical   { set flags [expr {$flags | 1}] }
                                        horizontal { set flags [expr {$flags | 2}] }
                                        both -
                                        both_axes  { set flags [expr {$flags | 3}] }
                                        discrete   { set flags [expr {$flags | 4}] }
                                        kinetic    { set flags [expr {$flags | 8}] }
                                        default    { error "Unknown scroll controller flag '$_flag' (expected none, vertical, horizontal, both_axes, discrete, kinetic, or integer)" }
                                    }
                                }
                            }
                        }
                        -phase {
                            incr _i
                            ::switch -exact -- [lindex $args $_i] {
                                none    { set phase 0 }
                                capture { set phase 1 }
                                bubble  { set phase 2 }
                                target  { set phase 3 }
                                default { set phase [lindex $args $_i] }
                            }
                        }
                        -onScroll {
                            incr _i
                            set _first [lindex $args $_i]
                            if {($_i + 1) < [llength $args] && ![string match -* [lindex $args [expr {$_i + 1}]]]} {
                                incr _i
                                set is_lambda 1
                                set arg_list $_first
                                set body_or_cmd [lindex $args $_i]
                            } else {
                                set is_lambda 0
                                set arg_list {}
                                set body_or_cmd $_first
                            }
                            set has_cb 1
                        }
                        default {
                            error "Unknown option '$_opt' for addScrollController (expected -flags, -phase, -onScroll)"
                        }
                    }
                }
                if {!$has_cb} {
                    error "addScrollController requires -onScroll callback"
                }
                set ctrl [gtk_ffi::call gtk_event_controller_scroll_new pointer int $flags]
                gtk_ffi::call gtk_event_controller_set_propagation_phase void pointer $ctrl int $phase
                gtk_ffi::signal_connect $ctrl "scroll" {double double} [list gcl::scroll_controller_callback $ptr $is_lambda $arg_list $body_or_cmd]
                gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $ctrl
                return $ctrl
            }
            addContextMenuItem {
                if {![gcl::is_text_widget $type]} { error "Command 'addContextMenuItem' only for text widgets" }
                set lbl [lindex $args 0]
                set detailed_action [lindex $args 1]
                set menu [gtk_ffi::call gtk_text_view_get_extra_menu pointer pointer $ptr]
                if {$menu == 0 || $menu eq "0x0000000000000000"} {
                    set menu [gtk_ffi::call g_menu_new pointer]
                    gtk_ffi::call gtk_text_view_set_extra_menu void pointer $ptr pointer $menu
                }
                gtk_ffi::call g_menu_append void pointer $menu string $lbl string $detailed_action
            }
            getVScroll { 
                if {$type eq "scrolledWindow"} { 
                    set adj [gtk_ffi::call gtk_scrolled_window_get_vadjustment pointer pointer $ptr]
                    return [dict create value [gtk_ffi::call gtk_adjustment_get_value double pointer $adj] page_size [gtk_ffi::call gtk_adjustment_get_page_size double pointer $adj] upper [gtk_ffi::call gtk_adjustment_get_upper double pointer $adj]]
                } 
            }
            getHScroll { 
                if {$type eq "scrolledWindow"} { 
                    set adj [gtk_ffi::call gtk_scrolled_window_get_hadjustment pointer pointer $ptr]
                    return [dict create value [gtk_ffi::call gtk_adjustment_get_value double pointer $adj] page_size [gtk_ffi::call gtk_adjustment_get_page_size double pointer $adj] upper [gtk_ffi::call gtk_adjustment_get_upper double pointer $adj]]
                } 
            }
            setVScroll {
                if {$type eq "scrolledWindow"} { 
                    set adj [gtk_ffi::call gtk_scrolled_window_get_vadjustment pointer pointer $ptr]
                    gtk_ffi::call gtk_adjustment_set_value void pointer $adj double [lindex $args 0]
                }
            }
            setHScroll {
                if {$type eq "scrolledWindow"} { 
                    set adj [gtk_ffi::call gtk_scrolled_window_get_hadjustment pointer pointer $ptr]
                    gtk_ffi::call gtk_adjustment_set_value void pointer $adj double [lindex $args 0]
                }
            }
            popup { gtk_ffi::call gtk_popover_popup void pointer $ptr }
            popdown { gtk_ffi::call gtk_popover_popdown void pointer $ptr }
            setOffset - set_offset { 
                set x_off [lindex $args 0]
                set y_off [lindex $args 1]
                gtk_ffi::call gtk_popover_set_offset void pointer $ptr int $x_off int $y_off 
            }
            setPointingTo - set_pointing_to {
                set px [expr {int([lindex $args 0])}]
                set py [expr {int([lindex $args 1])}]
                set pw [expr {int([lindex $args 2])}]
                set ph [expr {int([lindex $args 3])}]
                set rect_ptr [gcl::malloc 16]
                gtk_ffi::put_data $rect_ptr [binary format i4 [list $px $py $pw $ph]]
                gtk_ffi::call gtk_popover_set_pointing_to void pointer $ptr pointer $rect_ptr
                # Depending on ownership, we might need to free it or keep it alive. 
                # According to GTK, it copies it: "Sets the rectangle that popover points to"
                gcl::free $rect_ptr
            }
            present { gtk_ffi::call gtk_window_present void pointer $ptr }
            queue_render - queueRender { if {"$type" eq "glArea"} { gtk_ffi::call gtk_gl_area_queue_render void pointer $ptr } }
            make_current - makeCurrent { if {"$type" eq "glArea"} { gtk_ffi::call gtk_gl_area_make_current void pointer $ptr } }
            get_error - getError { if {"$type" eq "glArea"} { set err [gtk_ffi::call gtk_gl_area_get_error pointer pointer $ptr]; if {$err == 0} { return "" }; return $err } }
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
            inspect - showInspector {
                if {"$type" ne "webView"} { error "$sub only supported on webView" }
                set settings [gtk_ffi::call webkit_web_view_get_settings pointer pointer $ptr]
                if {$settings != 0} {
                    gtk_ffi::call webkit_settings_set_enable_developer_extras void pointer $settings bool 1
                }
                set inspector [gtk_ffi::call webkit_web_view_get_inspector pointer pointer $ptr]
                if {$inspector != 0} {
                    gtk_ffi::call webkit_web_inspector_show void pointer $inspector
                }
                return $inspector
            }
            closeInspector {
                if {"$type" ne "webView"} { error "closeInspector only supported on webView" }
                set inspector [gtk_ffi::call webkit_web_view_get_inspector pointer pointer $ptr]
                if {$inspector != 0} {
                    gtk_ffi::call webkit_web_inspector_close void pointer $inspector
                }
            }
            setBackgroundColor {
                if {"$type" ne "webView"} { error "setBackgroundColor only supported on webView" }
                ::gcl::webview_set_bg_color $ptr [lindex $args 0]
            }
            getBackgroundColor {
                if {"$type" ne "webView"} { error "getBackgroundColor only supported on webView" }
                set rgba [gtk_ffi::malloc 16]
                gtk_ffi::call webkit_web_view_get_background_color void pointer $ptr pointer $rgba
                set col_str [gtk_ffi::call gdk_rgba_to_string string pointer $rgba]
                gtk_ffi::free $rgba
                return $col_str
            }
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
            spaceDrawer {
                if {"$type" ne "sourceView" && "$type" ne "sourceMap"} { error "spaceDrawer only for sourceView or sourceMap" }
                set sd [gtk_ffi::call gtk_source_view_get_space_drawer pointer pointer $ptr]
                if {[llength $args] == 0} { return $sd }
                set sub [lindex $args 0]
                ::switch -exact -- $sub {
                    enable {
                        set val [lindex $args 1]
                        gtk_ffi::call gtk_source_space_drawer_set_enable_matrix void pointer $sd bool $val
                    }
                    set {
                        set loc_list [lindex $args 1]
                        set type_list [lindex $args 2]
                        set loc_mask 0
                        foreach loc $loc_list {
                            ::switch -exact -- $loc {
                                none     { set loc_mask [expr {$loc_mask | 0}] }
                                leading  { set loc_mask [expr {$loc_mask | 1}] }
                                inside   { set loc_mask [expr {$loc_mask | 2}] }
                                trailing { set loc_mask [expr {$loc_mask | 4}] }
                                all      { set loc_mask [expr {$loc_mask | 15}] }
                            }
                        }
                        set type_mask 0
                        foreach t $type_list {
                            ::switch -exact -- $t {
                                none    { set type_mask [expr {$type_mask | 0}] }
                                space   { set type_mask [expr {$type_mask | 1}] }
                                tab     { set type_mask [expr {$type_mask | 2}] }
                                newline { set type_mask [expr {$type_mask | 4}] }
                                nbsp    { set type_mask [expr {$type_mask | 8}] }
                                all     { set type_mask [expr {$type_mask | 15}] }
                            }
                        }
                        gtk_ffi::call gtk_source_space_drawer_set_types_for_locations void pointer $sd int $loc_mask int $type_mask
                    }
                    default {
                        error "Unknown spaceDrawer subcommand: $sub. Must be: enable, set"
                    }
                }
            }
            gutter {
                # $view gutter ?left|right? ?insert|remove|reorder? ?renderer? ?priority?
                if {"$type" ne "sourceView" && "$type" ne "sourceMap"} { error "gutter only for sourceView or sourceMap" }
                # GTK_TEXT_WINDOW_LEFT=3, GTK_TEXT_WINDOW_RIGHT=4
                set side "left"
                set a0 [lindex $args 0]
                if {$a0 eq "left" || $a0 eq "right"} {
                    set side $a0
                    set args [lrange $args 1 end]
                }
                set win_type [expr {$side eq "right" ? 4 : 3}]
                set g [gtk_ffi::call gtk_source_view_get_gutter pointer pointer $ptr int $win_type]
                if {[llength $args] == 0} { return $g }
                set gsub [lindex $args 0]
                ::switch -exact -- $gsub {
                    get { return $g }
                    insert {
                        set type_or_cmd [lindex $args 1]
                        if {$type_or_cmd eq "text" || $type_or_cmd eq "pixbuf"} {
                            set next_arg [lindex $args 2]
                            if {[string is integer -strict $next_arg]} {
                                set priority $next_arg
                                set opts [lrange $args 3 end]
                            } else {
                                set priority 10
                                set opts [lrange $args 2 end]
                            }
                            if {$type_or_cmd eq "text"} {
                                set rptr [gtk_ffi::call gtk_source_gutter_renderer_text_new pointer]
                                set rtype "gutterRendererText"
                                set rprefix "grt"
                            } else {
                                set rptr [gtk_ffi::call gtk_source_gutter_renderer_pixbuf_new pointer]
                                set rtype "gutterRendererPixbuf"
                                set rprefix "grp"
                            }
                            set renderer_cmd [new_id $rprefix]
                            create_widget_command $renderer_cmd $rptr $rtype
                            if {[llength $opts] > 0} {
                                $renderer_cmd configure {*}$opts
                            }
                            gtk_ffi::call gtk_source_gutter_insert bool pointer $g pointer $rptr int $priority
                            return $renderer_cmd
                        } else {
                            set renderer_cmd $type_or_cmd
                            set priority [expr {[llength $args] > 2 ? [lindex $args 2] : 10}]
                            set rptr [gcl::get_ptr $renderer_cmd]
                            gtk_ffi::call gtk_source_gutter_insert bool pointer $g pointer $rptr int $priority
                        }
                    }
                    remove {
                        set renderer_cmd [lindex $args 1]
                        set rptr [gcl::get_ptr $renderer_cmd]
                        gtk_ffi::call gtk_source_gutter_remove void pointer $g pointer $rptr
                    }
                    reorder {
                        set renderer_cmd [lindex $args 1]
                        set priority [lindex $args 2]
                        set rptr [gcl::get_ptr $renderer_cmd]
                        gtk_ffi::call gtk_source_gutter_reorder void pointer $g pointer $rptr int $priority
                    }
                    default {
                        error "Unknown gutter subcommand: $gsub. Must be: get, insert, remove, reorder"
                    }
                }
            }
            hover {
                if {"$type" ne "sourceView" && "$type" ne "sourceMap"} { error "hover only for sourceView or sourceMap" }
                set h [gtk_ffi::call gtk_source_view_get_hover pointer pointer $ptr]
                if {[llength $args] == 0} { return $h }
                set sub [lindex $args 0]
                ::switch -exact -- $sub {
                    addProvider {
                        set provider [lindex $args 1]
                        set pptr [gcl::get_ptr $provider]
                        gtk_ffi::call gtk_source_hover_add_provider void pointer $h pointer $pptr
                    }
                    removeProvider {
                        set provider [lindex $args 1]
                        set pptr [gcl::get_ptr $provider]
                        gtk_ffi::call gtk_source_hover_remove_provider void pointer $h pointer $pptr
                    }
                    default {
                        error "Unknown hover subcommand: $sub. Must be: addProvider, removeProvider"
                    }
                }
            }
            completion {
                if {"$type" ne "sourceView" && "$type" ne "sourceMap"} { error "completion only for sourceView or sourceMap" }
                set c [gtk_ffi::call gtk_source_view_get_completion pointer pointer $ptr]
                if {[llength $args] == 0} { return $c }
                set sub [lindex $args 0]
                ::switch -exact -- $sub {
                    addProvider {
                        set provider [lindex $args 1]
                        set pptr [gcl::get_ptr $provider]
                        gtk_ffi::call gtk_source_completion_add_provider void pointer $c pointer $pptr
                    }
                    removeProvider {
                        set provider [lindex $args 1]
                        set pptr [gcl::get_ptr $provider]
                        gtk_ffi::call gtk_source_completion_remove_provider void pointer $c pointer $pptr
                    }
                    show {
                        gtk_ffi::call gtk_source_completion_show void pointer $c
                    }
                    hide {
                        gtk_ffi::call gtk_source_completion_hide void pointer $c
                    }
                    default {
                        error "Unknown completion subcommand: $sub. Must be: addProvider, removeProvider, show, hide"
                    }
                }
            }
            pushSnippet {
                if {"$type" ne "sourceView" && "$type" ne "sourceMap"} { error "pushSnippet only for sourceView or sourceMap" }
                set snippet [lindex $args 0]
                set sptr [gcl::get_ptr $snippet]
                set iter_ptr 0
                if {[llength $args] > 1} {
                    set pos [lindex $args 1]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set iter_ptr [gcl::malloc 80]
                    if {![gcl::posToIter $buf $pos $iter_ptr]} {
                        gcl::free $iter_ptr
                        set iter_ptr 0
                    }
                }
                gtk_ffi::call gtk_source_view_push_snippet void pointer $ptr pointer $sptr pointer $iter_ptr
                if {$iter_ptr != 0} {
                    gcl::free $iter_ptr
                }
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
            remove {
                if {[is_window_type $type]} {
                    gtk_ffi::call gtk_window_set_child void pointer $ptr pointer 0
                } elseif {$type eq "fixed"} {
                    set child [lindex $args 0]
                    set child_ptr [gcl::get_ptr $child]
                    gtk_ffi::call gtk_fixed_remove void pointer $ptr pointer $child_ptr
                }
            }
            put {
                if {$type eq "fixed"} {
                    set child [lindex $args 0]
                    set x [lindex $args 1]
                    set y [lindex $args 2]
                    set child_ptr [gcl::get_ptr $child]
                    gtk_ffi::call gtk_fixed_put void pointer $ptr pointer $child_ptr double $x double $y
                }
            }
            move {
                if {$type eq "fixed"} {
                    set child [lindex $args 0]
                    set x [lindex $args 1]
                    set y [lindex $args 2]
                    set child_ptr [gcl::get_ptr $child]
                    gtk_ffi::call gtk_fixed_move void pointer $ptr pointer $child_ptr double $x double $y
                }
            }
            moveToMonitor { if {[is_window_type $type]} { set idx [lindex $args 0]; set disp [gtk_ffi::call gtk_widget_get_display pointer pointer $ptr]; set monitors [gtk_ffi::call gdk_display_get_monitors pointer pointer $disp]; set monitor [gtk_ffi::call g_list_model_get_item pointer pointer $monitors int $idx]; if {$monitor != 0} { gtk_ffi::call gtk_window_fullscreen_on_monitor void pointer $ptr pointer $monitor } } }
            get {
                if {"$type" eq "entry"} { return [gtk_ffi::call gtk_editable_get_text string pointer $ptr] } elseif {[gcl::is_text_widget $type]} { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; if {[llength $args] >= 2} { set start_pos [lindex $args 0]; set end_pos [lindex $args 1]; set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]; set txt ""; if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} { set txt [gtk_ffi::call gtk_text_buffer_get_text string pointer $buf pointer $iter1 pointer $iter2 bool 0] }; gcl::free $iter1; gcl::free $iter2; return $txt }; return [gtk_ffi::get_text $buf] }
            }
            index {
                if {[gcl::is_text_widget $type]} {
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
            insert { if {"$type" eq "entry"} { set pos [lindex $args 0]; set val [lindex $args 1]; set p [gcl::malloc 4]; gcl::poke $p 0 int $pos; gtk_ffi::call gtk_editable_insert_text void pointer $ptr string $val int [string length $val] pointer $p; gcl::free $p } elseif {[gcl::is_text_widget $type]} { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; if {[llength $args] > 1} { set pos [lindex $args 0]; set val [lindex $args 1] } else { set pos "insert"; set val [lindex $args 0] }; if {[info exists ::gcl::use_markdown($ptr)] && $::gcl::use_markdown($ptr)} { gcl::insertMarkdown $ptr $val $pos } elseif {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} { gcl::insertMarkup $ptr $val $pos } else { set iter [gcl::malloc 80]; if {[gcl::posToIter $buf $pos $iter]} { gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $val int -1 }; gcl::free $iter } } }
            child {
                if {[llength $args] > 0} {
                    set child_cmd [lindex $args 0]
                    if {![string match "::*" $child_cmd] && [info commands "::$child_cmd"] ne ""} { set child_cmd "::$child_cmd" }
                    $cmd_name configure -child $child_cmd
                } else {
                    return [$cmd_name cget -child]
                }
            }
            append { if {"$type" eq "comboBox"} { gtk_ffi::call gtk_combo_box_text_append_text void pointer $ptr string [lindex $args 0] } elseif {[gcl::is_text_widget $type]} { set val [lindex $args 0]; if {[info exists ::gcl::use_markdown($ptr)] && $::gcl::use_markdown($ptr)} { gcl::insertMarkdown $ptr $val "end" } elseif {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} { gcl::insertMarkup $ptr $val "end" } else { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer $buf string $val int -1 } } }
            erase { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set start_pos [lindex $args 0]; if {[llength $args] > 1} { set end_pos [lindex $args 1] } else { set end_pos "$start_pos + 1c" }; set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]; if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} { gtk_ffi::call gtk_text_buffer_delete void pointer $buf pointer $iter1 pointer $iter2 }; gcl::free $iter1; gcl::free $iter2 }
            tag {
                if {![gcl::is_text_widget $type]} { error "Command 'tag' is only valid for text widgets" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer $buf]; set tag_sub [lindex $args 0]
                if {$tag_sub eq "cmds"} { return $gcl::subCommands(text,tag) }; if {$tag_sub eq "options"} { return [lsort [dict keys $gcl::options(textTag)]] }
                ::switch -- $tag_sub {
                    create { set tag_name [lindex $args 1]; set tag_args [lrange $args 2 end]; set existing [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]; if {$existing != 0} { set tag $existing } else { set tag [gtk_ffi::call gtk_text_tag_new pointer string $tag_name]; gtk_ffi::call gtk_text_tag_table_add void pointer $table pointer $tag }; if {[llength $tag_args] > 0} { gcl::configure_widget $cmd $tag textTag $tag_args }; return $tag_name }
                    configure { set tag_name [lindex $args 1]; set tag_args [lrange $args 2 end]; set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]; if {$tag == 0} { error "Tag '$tag_name' not found" }; gcl::configure_widget $cmd $tag textTag $tag_args }
                    cget { set tag_name [lindex $args 1]; set tag_args [lrange $args 2 end]; set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]; if {$tag == 0} { error "Tag '$tag_name' not found" }; return [gcl::cget_widget $tag textTag [lindex $tag_args 0]] }
                    add {
                        set tag_name [lindex $args 1]; set start_pos [lindex $args 2]; set end_pos [lindex $args 3]
                        set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]
                        if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                            gcl::_push_tag_undo $buf "add" $tag_name $iter1 $iter2
                            gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string $tag_name pointer $iter1 pointer $iter2
                        }
                        gcl::free $iter1; gcl::free $iter2
                    }
                    pointer { set tag_name [lindex $args 1]; set tag_ptr [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]; if {$tag_ptr == 0} { error "Tag '$tag_name' not found" }; return $tag_ptr }
                    apply {
                        set start_pos [lindex $args 1]; set end_pos [lindex $args 2]
                        set tag_list {}
                        if {[lindex $args 3] eq "-tags"} { set tag_list [lindex $args 4] } else { set tag_list [lindex $args 3] }
                        set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]
                        if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                            foreach tag_name $tag_list {
                                gcl::_push_tag_undo $buf "add" $tag_name $iter1 $iter2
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
                            # Disambiguate:
                            # Syntax A: tag remove <start_pos> <end_pos> <tag_list> (Tk/GtkTextDoc multi-tag syntax)
                            # Syntax B: tag remove <tag_name> <start_pos> <end_pos> (standard single tag syntax)
                            set a1 [lindex $args 1]; set a2 [lindex $args 2]; set a3 [lindex $args 3]
                            set it_test [gcl::malloc 80]
                            set a1_is_pos [gcl::posToIter $buf $a1 $it_test]
                            set a2_is_pos [gcl::posToIter $buf $a2 $it_test]
                            gcl::free $it_test
                            if {$a1_is_pos && $a2_is_pos} {
                                set start_pos $a1; set end_pos $a2; set tag_list $a3
                                set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]
                                if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                                    foreach tag_name $tag_list {
                                        gcl::_push_tag_undo $buf "remove" $tag_name $iter1 $iter2
                                        gtk_ffi::call gtk_text_buffer_remove_tag_by_name void pointer $buf string $tag_name pointer $iter1 pointer $iter2
                                    }
                                }
                                gcl::free $iter1; gcl::free $iter2
                            } else {
                                set tag_name $a1; set start_pos $a2; set end_pos $a3
                                set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]
                                if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                                    gcl::_push_tag_undo $buf "remove" $tag_name $iter1 $iter2
                                    gtk_ffi::call gtk_text_buffer_remove_tag_by_name void pointer $buf string $tag_name pointer $iter1 pointer $iter2
                                }
                                gcl::free $iter1; gcl::free $iter2
                            }
                        } else {
                            set tag_name [lindex $args 1]; set start_pos [lindex $args 2]; set end_pos [lindex $args 3]
                            set iter1 [gcl::malloc 80]; set iter2 [gcl::malloc 80]
                            if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                                gcl::_push_tag_undo $buf "remove" $tag_name $iter1 $iter2
                                gtk_ffi::call gtk_text_buffer_remove_tag_by_name void pointer $buf string $tag_name pointer $iter1 pointer $iter2
                            }
                            gcl::free $iter1; gcl::free $iter2
                        }
                    }
                    delete { set tag_name [lindex $args 1]; set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]; if {$tag != 0} { gtk_ffi::call gtk_text_tag_table_remove void pointer $table pointer $tag } }
                    names { return [gtk_ffi::get_tag_names $table] }
                    default { error "Unknown tag sub-command: $tag_sub" }
                }
            }
            mark {
                if {"$type" eq "sourceView"} {
                    return [gcl::sourceView_mark_cmd $cmd $ptr {*}$args]
                }
                if {![gcl::is_text_widget $type]} { error "Command 'mark' is only valid for text widgets" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set mark_sub [lindex $args 0]
                if {$mark_sub eq "cmds"} { return $gcl::subCommands(text,mark) }; if {$mark_sub eq "options"} { return [lsort [dict keys $gcl::options(textMark)]] }
                ::switch -- $mark_sub {
                    create { set mark_name [lindex $args 1]; set pos [lindex $args 2]; set gravity 0; foreach {o v} [lrange $args 3 end] { if {$o eq "-leftGravity"} { set gravity $v } }; set iter [gcl::malloc 80]; if {[gcl::posToIter $buf $pos $iter]} { gtk_ffi::call gtk_text_buffer_create_mark pointer pointer $buf string $mark_name pointer $iter bool $gravity }; gcl::free $iter }
                    move { set mark_name [lindex $args 1]; set pos [lindex $args 2]; set iter [gcl::malloc 80]; if {[gcl::posToIter $buf $pos $iter]} { gtk_ffi::call gtk_text_buffer_move_mark_by_name void pointer $buf string $mark_name pointer $iter }; gcl::free $iter }
                    delete { gtk_ffi::call gtk_text_buffer_delete_mark_by_name void pointer $buf string [lindex $args 1] }
                    getIndex { set mark_name [lindex $args 1]; set mark [gtk_ffi::call gtk_text_buffer_get_mark pointer pointer $buf string $mark_name]; if {$mark != 0} { set iter [gcl::malloc 80]; gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark; set line [gtk_ffi::call gtk_text_iter_get_line int pointer $iter]; set char [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter]; gcl::free $iter; return "$line.$char" }; return "" }
                }
            }
            undo { if {![gcl::is_text_widget $type]} { error "Command 'undo' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gcl::_text_undo_step $buf }
            redo { if {![gcl::is_text_widget $type]} { error "Command 'redo' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gcl::_text_redo_step $buf }
            getLineCount { if {![gcl::is_text_widget $type]} { error "Command 'getLineCount' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; return [gtk_ffi::call gtk_text_buffer_get_line_count int pointer $buf] }
            getLength { if {![gcl::is_text_widget $type]} { error "Command 'getLength' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; return [gtk_ffi::call gtk_text_buffer_get_char_count int pointer $buf] }
            setCursor { if {![gcl::is_text_widget $type]} { error "Command 'setCursor' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set pos [lindex $args 0]; set iter [gcl::malloc 80]; if {[gcl::posToIter $buf $pos $iter]} { gtk_ffi::call gtk_text_buffer_place_cursor void pointer $buf pointer $iter }; gcl::free $iter }
            getCursor { if {![gcl::is_text_widget $type]} { error "Command 'getCursor' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]; set iter [gcl::malloc 80]; gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark; set line [gtk_ffi::call gtk_text_iter_get_line int pointer $iter]; set offset [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter]; gcl::free $iter; return "$line.$offset" }
            scrollToMark { if {![gcl::is_text_widget $type]} { error "Command 'scrollToMark' only for text" }; set mark_name [lindex $args 0]; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set mark [gtk_ffi::call gtk_text_buffer_get_mark pointer pointer $buf string $mark_name]; if {$mark != 0} { gtk_ffi::call gtk_text_view_scroll_to_mark void pointer $ptr pointer $mark double 0.0 bool 0 double 0.0 double 0.0 } }
            search {
                if {"$type" eq "sourceView" || "$type" eq "sourceMap"} {
                    return [gcl::sourceView_search_cmd $cmd $ptr {*}$args]
                }
                if {![gcl::is_text_widget $type]} { error "Command 'search' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; set pattern ""; set start_pos "1.0"; set flags 1; set idx 0; while {$idx < [llength $args]} { set arg [lindex $args $idx]; if {$arg eq "-nocase"} { set flags [expr {$flags | 4}] } elseif {$arg eq "-backwards"} { } else { set pattern $arg; if {$idx + 1 < [llength $args]} { set start_pos [lindex $args [expr {$idx + 1}]] }; break }; incr idx }
                set iter_start [gcl::malloc 80]; set iter_match_start [gcl::malloc 80]; set iter_match_end [gcl::malloc 80]; set res ""; if {[gcl::posToIter $buf $start_pos $iter_start]} { set found [gtk_ffi::call gtk_text_iter_forward_search bool pointer $iter_start string $pattern int $flags pointer $iter_match_start pointer $iter_match_end pointer 0]; if {$found} { set line1 [gtk_ffi::call gtk_text_iter_get_line int pointer $iter_match_start]; set offset1 [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter_match_start]; set line2 [gtk_ffi::call gtk_text_iter_get_line int pointer $iter_match_end]; set offset2 [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter_match_end]; set res [list "$line1.$offset1" "$line2.$offset2"] } }; gcl::free $iter_start; gcl::free $iter_match_start; gcl::free $iter_match_end; return $res
            }
            fold {
                if {"$type" eq "sourceView"} {
                    return [gcl::sourceView_fold_cmd $cmd $ptr {*}$args]
                }
                error "Command 'fold' only for sourceView"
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
            insertImage {
                if {![gcl::is_text_widget $type]} { error "Command 'insertImage' only for text" }
                if {[llength $args] > 1} {
                    set pos [lindex $args 0]
                    set file_path [lindex $args 1]
                } else {
                    set pos "insert"
                    set file_path [lindex $args 0]
                }
                set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                set iter [gcl::malloc 80]
                if {[gcl::posToIter $buf $pos $iter]} {
                    set texture [gtk_ffi::call gdk_texture_new_from_filename pointer string $file_path pointer 0]
                    if {$texture ne "0"} {
                        gtk_ffi::call gtk_text_buffer_insert_paintable void pointer $buf pointer $iter pointer $texture
                        gtk_ffi::call g_object_unref void pointer $texture
                    } else {
                        puts stderr "Failed to load image for text insertion: $file_path"
                    }
                }
                gcl::free $iter
            }
            insertLatex {
                if {![gcl::is_text_widget $type]} { error "Command 'insertLatex' only for text" }
                set math_string [lindex $args 0]
                set pos "insert"
                set fg ""
                
                # Parse optional arguments
                set i 1
                while {$i < [llength $args]} {
                    set arg [lindex $args $i]
                    if {$arg eq "-fg"} {
                        incr i
                        set fg [lindex $args $i]
                    } elseif {[string index $arg 0] ne "-"} {
                        set pos $arg
                    }
                    incr i
                }
                
                if {$fg eq ""} {
                    # Attempt to query textview CSS color
                    set context [gtk_ffi::call gtk_widget_get_style_context pointer pointer $ptr]
                    if {$context != 0} {
                        set rgba [gcl::malloc 32]
                        gtk_ffi::call gtk_style_context_get_color void pointer $context int 0 pointer $rgba
                        # rgba is struct GdkRGBA { float red; float green; float blue; float alpha; }
                        set r [expr {int([gtk_ffi::peek $rgba 0 float] * 255.0)}]
                        set g [expr {int([gtk_ffi::peek $rgba 4 float] * 255.0)}]
                        set b [expr {int([gtk_ffi::peek $rgba 8 float] * 255.0)}]
                        set fg [format "#%02x%02x%02x" $r $g $b]
                        gcl::free $rgba
                    }
                }
                
                if {[catch {
                    set pixbuf_id [gcl::pixbuf fromLatex $math_string -fg $fg]
                } err]} {
                    # Fallback to inserting text
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set iter [gcl::malloc 80]
                    if {[gcl::posToIter $buf $pos $iter]} {
                        gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $math_string int -1
                    }
                    gcl::free $iter
                    if {[string match "*command not found*" $err] || [string match "*dvipng failed*" $err] || [string match "*LaTeX compilation failed*" $err]} {
                        return -code error -errorcode MISSING_LATEX "LaTeX dependencies missing: $err"
                    }
                    return -code error $err
                }
                
                set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                set iter [gcl::malloc 80]
                if {[gcl::posToIter $buf $pos $iter]} {
                    set pix_ptr [gcl::get_ptr $pixbuf_id]
                    set texture [gtk_ffi::call gdk_texture_new_for_pixbuf pointer pointer $pix_ptr]
                    if {$texture ne "0"} {
                        gtk_ffi::call gtk_text_buffer_insert_paintable void pointer $buf pointer $iter pointer $texture
                        gtk_ffi::call g_object_unref void pointer $texture
                    } else {
                        puts stderr "Failed to create texture from latex pixbuf"
                    }
                    # Free the generated pixbuf
                    $pixbuf_id free
                }
                gcl::free $iter
            }
            insertDot {
                if {![gcl::is_text_widget $type]} { error "Command 'insertDot' only for text" }
                set dot_string [lindex $args 0]
                set pos "insert"
                set engine "dot"
                
                # Parse optional arguments
                set i 1
                while {$i < [llength $args]} {
                    set arg [lindex $args $i]
                    if {$arg eq "-engine"} {
                        incr i
                        set engine [lindex $args $i]
                    } elseif {[string index $arg 0] ne "-"} {
                        set pos $arg
                    }
                    incr i
                }
                
                if {[catch {
                    set pixbuf_id [gcl::pixbuf fromDot $dot_string -engine $engine]
                } err]} {
                    # Fallback to inserting text
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set iter [gcl::malloc 80]
                    if {[gcl::posToIter $buf $pos $iter]} {
                        gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $dot_string int -1
                    }
                    gcl::free $iter
                    if {[string match "*command not found*" $err] || [string match "*compilation failed*" $err]} {
                        return -code error -errorcode MISSING_GRAPHVIZ "Graphviz dependencies missing: $err"
                    }
                    return -code error $err
                }
                
                set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                set iter [gcl::malloc 80]
                if {[gcl::posToIter $buf $pos $iter]} {
                    set pix_ptr [gcl::get_ptr $pixbuf_id]
                    set texture [gtk_ffi::call gdk_texture_new_for_pixbuf pointer pointer $pix_ptr]
                    if {$texture ne "0"} {
                        gtk_ffi::call gtk_text_buffer_insert_paintable void pointer $buf pointer $iter pointer $texture
                        gtk_ffi::call g_object_unref void pointer $texture
                    } else {
                        puts stderr "Failed to create texture from dot pixbuf"
                    }
                    # Free the generated pixbuf
                    $pixbuf_id free
                }
                gcl::free $iter
            }
            dump { if {![gcl::is_text_widget $type]} { error "Command 'dump' only for text" }; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; return [gtk_ffi::dump $buf] }
            bufferToWindowCoords {
                if {![gcl::is_text_widget $type]} { error "Command 'bufferToWindowCoords' only for text" }
                lassign $args win_type bx by
                set wtype_val 1
                ::switch -exact -- $win_type {
                    widget { set wtype_val 1 }
                    text { set wtype_val 2 }
                    left { set wtype_val 3 }
                    right { set wtype_val 4 }
                    top { set wtype_val 5 }
                    bottom { set wtype_val 6 }
                }
                set out_x [gcl::malloc 4]
                set out_y [gcl::malloc 4]
                gtk_ffi::call gtk_text_view_buffer_to_window_coords void pointer $ptr int $wtype_val int $bx int $by pointer $out_x pointer $out_y
                set wx [gcl::peek $out_x 0 int]
                set wy [gcl::peek $out_y 0 int]
                gcl::free $out_x
                gcl::free $out_y
                return [list $wx $wy]
            }
            windowToBufferCoords {
                if {![gcl::is_text_widget $type]} { error "Command 'windowToBufferCoords' only for text" }
                lassign $args win_type wx wy
                set wtype_val 1
                ::switch -exact -- $win_type {
                    widget { set wtype_val 1 }
                    text { set wtype_val 2 }
                    left { set wtype_val 3 }
                    right { set wtype_val 4 }
                    top { set wtype_val 5 }
                    bottom { set wtype_val 6 }
                }
                set out_x [gcl::malloc 4]
                set out_y [gcl::malloc 4]
                gtk_ffi::call gtk_text_view_window_to_buffer_coords void pointer $ptr int $wtype_val int $wx int $wy pointer $out_x pointer $out_y
                set bx [gcl::peek $out_x 0 int]
                set by [gcl::peek $out_y 0 int]
                gcl::free $out_x
                gcl::free $out_y
                return [list $bx $by]
            }
            addChild {
                if {![gcl::is_text_widget $type]} { error "Command 'addChild' only for text" }
                lassign $args child_cmd pos
                set child_ptr [gcl::get_ptr $child_cmd]
                set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                set iter [gcl::malloc 80]
                if {[gcl::posToIter $buf $pos $iter]} {
                    set anchor [gtk_ffi::call gtk_text_buffer_create_child_anchor pointer pointer $buf pointer $iter]
                    gtk_ffi::call gtk_text_view_add_child_at_anchor void pointer $ptr pointer $child_ptr pointer $anchor
                } else {
                    error "Invalid position '$pos'"
                }
                gcl::free $iter
            }
            addOverlay {
                if {[gcl::is_text_widget $type]} {
                    lassign $args child_cmd x y
                    set child_ptr [gcl::get_ptr $child_cmd]
                    # -passThrough defaults to 1: overlay is decorative and does not intercept pointer events.
                    # Set to 0 for interactive overlays that need to receive their own click/hover events.
                    set pass_through 1
                    set rest [lrange $args 3 end]
                    set idx [lsearch -exact $rest "-passThrough"]
                    if {$idx >= 0} { set pass_through [lindex $rest [expr {$idx + 1}]] }
                    gtk_ffi::call gtk_text_view_add_overlay void pointer $ptr pointer $child_ptr int $x int $y
                    set can_target [expr {!$pass_through}]
                    gtk_ffi::call gtk_widget_set_can_target void pointer $child_ptr bool $can_target
                    # Also disable can-target on the internal GtkTextViewChild wrapper that GTK creates,
                    # otherwise it intercepts pointer events even when the child itself is non-targetable.
                    set wrapper [gtk_ffi::call gtk_widget_get_parent pointer pointer $child_ptr]
                    if {$wrapper != 0} {
                        gtk_ffi::call gtk_widget_set_can_target void pointer $wrapper bool $can_target
                    }
                } elseif {$type eq "overlay"} {
                    set child_cmd [lindex $args 0]
                    if {![string match "::*" $child_cmd] && [info commands "::$child_cmd"] ne ""} { set child_cmd "::$child_cmd" }
                    set child_ptr [gcl::get_ptr $child_cmd]
                    gtk_ffi::call gtk_overlay_add_overlay void pointer $ptr pointer $child_ptr
                    gtk_ffi::call gtk_widget_set_visible void pointer $child_ptr bool 1
                } else {
                    error "Command 'addOverlay' only supported for text or overlay widgets"
                }
            }
            moveOverlay {
                if {![gcl::is_text_widget $type]} { error "Command 'moveOverlay' only for text" }
                lassign $args child_cmd x y
                set child_ptr [gcl::get_ptr $child_cmd]
                gtk_ffi::call gtk_text_view_move_overlay void pointer $ptr pointer $child_ptr int $x int $y
            }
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
                    gtk_ffi::call gtk_widget_add_controller void pointer $target_ptr pointer $ptr
                } else {
                    error "Command 'attach' only for grid, dragSource or dropTarget"
                }
            }
            addCenter { if {"$type" ne "actionBar"} { error "Command 'addCenter' only for actionBar" }; gtk_ffi::call gtk_action_bar_set_center_widget void pointer $ptr pointer [gcl::get_ptr [lindex $args 0]] }
            addEnd { if {"$type" ne "actionBar"} { error "Command 'addEnd' only for actionBar" }; gtk_ffi::call gtk_action_bar_pack_end void pointer $ptr pointer [gcl::get_ptr [lindex $args 0]] }
            addMark { if {"$type" ne "scale"} { error "Command 'addMark' only for scale" }; set val [lindex $args 0]; set pos [lindex $args 1]; set markup [lindex $args 2]; set pos_int 2; if {$pos eq "left"} { set pos_int 0 } elseif {$pos eq "right"} { set pos_int 1 } elseif {$pos eq "top"} { set pos_int 2 } elseif {$pos eq "bottom"} { set pos_int 3 }; gtk_ffi::call gtk_scale_add_mark void pointer $ptr double $val int $pos_int string $markup }
            class { return [gtk_ffi::get_type_name $ptr] }
            parent { set p_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_widget_get_parent pointer pointer $ptr]]; if {$p_ptr == 0 || $p_ptr eq "0x0000000000000000"} { return "" }; if {[info exists gcl::ptr_to_cmd($p_ptr)]} { return $gcl::ptr_to_cmd($p_ptr) }; return $p_ptr }
            close { if {"$type" ne "window"} { error "Command 'close' only for window" }; gtk_ffi::call gtk_window_close void pointer $ptr }
            get - get_selected_string - getSelectedString {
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
            has_focus { return [gtk_ffi::call gtk_widget_has_focus bool pointer $ptr] }
            grab_focus { gtk_ffi::call gtk_widget_grab_focus bool pointer $ptr }
            get_realized { return [gtk_ffi::call gtk_widget_get_realized bool pointer $ptr] }
            get_parent { set p_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_widget_get_parent pointer pointer $ptr]]; if {$p_ptr == 0 || $p_ptr eq "0x0000000000000000"} { return "" }; if {[info exists gcl::ptr_to_cmd($p_ptr)]} { return $gcl::ptr_to_cmd($p_ptr) }; return $p_ptr }
            get_root { set r_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_widget_get_root pointer pointer $ptr]]; if {$r_ptr == 0 || $r_ptr eq "0x0000000000000000"} { return "" }; if {[info exists gcl::ptr_to_cmd($r_ptr)]} { return $gcl::ptr_to_cmd($r_ptr) }; return $r_ptr }
            get_native { set n_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_widget_get_native pointer pointer $ptr]]; if {$n_ptr == 0 || $n_ptr eq "0x0000000000000000"} { return "" }; if {[info exists gcl::ptr_to_cmd($n_ptr)]} { return $gcl::ptr_to_cmd($n_ptr) }; return $n_ptr }
            get_first_child { set c_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]]; if {$c_ptr == 0 || $c_ptr eq "0x0000000000000000"} { return "" }; if {[info exists gcl::ptr_to_cmd($c_ptr)]} { return $gcl::ptr_to_cmd($c_ptr) }; return $c_ptr }
            set_transient_for { if {[is_window_type $type]} { gtk_ffi::call gtk_window_set_transient_for void pointer $ptr pointer [gcl::get_ptr [lindex $args 0]] } }
            commands { set res $commands(universal); if {[info exists commands($type)]} { lappend res {*}$commands($type) }; return [lsort -unique $res] }
            add_css_class - addCssClass { gtk_ffi::call gtk_widget_add_css_class void pointer $ptr string [lindex $args 0] }
            remove_css_class - removeCssClass { gtk_ffi::call gtk_widget_remove_css_class void pointer $ptr string [lindex $args 0] }
            export { return [gcl::export_xml $ptr] }
            options { set res {-tooltip -data -style -cssFile -canTarget}; if {[info exists options($type)]} { lappend res {*}[dict keys $options($type)] } elseif {[info exists ::gcl::options($type)]} { lappend res {*}[dict keys $::gcl::options($type)] }; return [lsort -unique $res] }
            description { if {[info exists descriptions($type)]} { return $descriptions($type) } elseif {[info exists ::gcl::descriptions($type)]} { return $::gcl::descriptions($type) }; return "No description available for $type." }
            lorem { if {![gcl::is_text_widget $type]} { error "Command 'lorem' only for text" }; set val $::gcl::samples(lorem); if {[info exists ::gcl::use_markdown($ptr)] && $::gcl::use_markdown($ptr)} { gcl::insertMarkdown $ptr $val "insert" } elseif {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} { gcl::insertMarkup $ptr $val "insert" } else { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer $buf string $val int -1 } }
            verse { if {![gcl::is_text_widget $type]} { error "Command 'verse' only for text" }; set n [expr {[llength $args] > 0 ? [lindex $args 0] : 1}]; if {![info exists ::gcl::samples(verse,$n)]} { set n 1 }; set val $::gcl::samples(verse,$n); if {[info exists ::gcl::use_markdown($ptr)] && $::gcl::use_markdown($ptr)} { gcl::insertMarkdown $ptr $val "insert" } elseif {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} { gcl::insertMarkup $ptr $val "insert" } else { set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer $buf string $val int -1 } }
            default { 
                set msg "Unknown command for $type: '$sub' (args: $args)" 
                gcl::show_warning $msg
                error $msg
            }
        }
    }

    # --- Constructors ---
    proc window {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect window {*}$args] }
        set ptr [gtk_ffi::call gtk_window_new pointer]
        
        set cmd [new_id win]; create_widget_command $cmd $ptr window
        set default_hb [expr {[gcl::is_windows] ? 0 : 1}]
        set ::gcl::window_use_header($ptr) $default_hb
        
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
        set use_hb $default_hb
        set custom_hb ""
        foreach {o v} $args { 
            if {$o eq "-useHeaderBar"} { set use_hb $v }
            if {$o eq "-titlebar" || $o eq "-headerBar"} { set custom_hb $v }
        }
        if {$custom_hb ne ""} {
            gtk_ffi::call gtk_window_set_titlebar void pointer $ptr pointer [gcl::get_ptr $custom_hb]
        } elseif {$use_hb} {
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
    ## @brief Creates a read-only text label widget.
    ## @param -text string Display text for the label. Alias for -label.
    ## @param -markup string Pango markup formatted text.
    ## @param -angle float Clockwise rotation angle in degrees (e.g. 0, 90, 180, 270).
    ## @param -wrap bool Enable text wrapping.
    ## @param -wrapMode enum Wrap mode (none, char, word, wordChar).
    ## @param -justify enum Text justification (left, right, center, fill).
    ## @param -selectable bool Allow text selection and copying.
    ## @param -variable string Global Tcl variable bound to the label text.
    ## @return Command path/name representing the label widget.
    proc label {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect label {*}$args] }; set ptr [gtk_ffi::call gtk_label_new pointer string ""]; set cmd [new_id lbl]; create_widget_command $cmd $ptr label; $cmd configure {*}$args; return $cmd }
    proc entry {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect entry {*}$args] }; set ptr [gtk_ffi::call gtk_entry_new pointer]; set cmd [new_id ent]; create_widget_command $cmd $ptr entry; $cmd configure {*}$args; return $cmd }
    proc text {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect text {*}$args] }; set ptr [gtk_ffi::call gtk_text_view_new pointer]; set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]; gtk_ffi::call gtk_text_buffer_set_enable_undo void pointer $buf bool 1; gcl::_setup_text_buffer_undo $buf; set cmd [new_id txt]; create_widget_command $cmd $ptr text; $cmd configure {*}$args; return $cmd }
    proc sourceView {args} { 
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect sourceView {*}$args] }
        set loaded [gcl::load_native_lib gtksourceview]
        if {!$loaded} { return [text {*}$args] }
        catch {gtk_ffi::call gtk_source_init void}
        gcl::_load_module source Gtk4Tcl_Source.tcl ""
        set ptr [gtk_ffi::call gtk_source_view_new pointer]
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        gtk_ffi::call gtk_text_buffer_set_enable_undo void pointer $buf bool 1
        gcl::_setup_text_buffer_undo $buf
        set cmd [new_id src]
        create_widget_command $cmd $ptr sourceView
        $cmd configure {*}$args
        return $cmd
    }
    proc sourceMap {args} { 
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect sourceMap {*}$args] }
        set loaded [gcl::load_native_lib gtksourceview]
        if {!$loaded} { return [text {*}$args] }
        catch {gtk_ffi::call gtk_source_init void}
        gcl::_load_module source Gtk4Tcl_Source.tcl ""
        set ptr [gtk_ffi::call gtk_source_map_new pointer]
        set cmd [new_id smap]
        create_widget_command $cmd $ptr sourceMap
        return $cmd
    }
    proc box {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect box {*}$args] }; set ptr [gtk_ffi::call gtk_box_new pointer int 0 int 5]; set cmd [new_id box]; create_widget_command $cmd $ptr box; $cmd configure {*}$args; return $cmd }
    proc hBox {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect hBox {*}$args] }; return [box -orientation 0 {*}$args] }
    proc vBox {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect vBox {*}$args] }; return [box -orientation 1 {*}$args] }
    proc checkButton {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect checkButton {*}$args] }; set ptr [gtk_ffi::call gtk_check_button_new pointer]; set cmd [new_id chk]; create_widget_command $cmd $ptr checkButton; $cmd configure {*}$args; return $cmd }
    proc comboBox {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect comboBox {*}$args] }; set ptr [gtk_ffi::call gtk_combo_box_text_new pointer]; set cmd [new_id cmb]; create_widget_command $cmd $ptr comboBox; $cmd configure {*}$args; return $cmd }
    proc spinButton {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect spinButton {*}$args] }; set ptr [gtk_ffi::call gtk_spin_button_new_with_range pointer double 0 double 100 double 1]; set cmd [new_id spn]; create_widget_command $cmd $ptr spinButton; $cmd configure {*}$args; return $cmd }
    proc scale {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect scale {*}$args] }; set ptr [gtk_ffi::call gtk_scale_new_with_range pointer int 0 double 0 double 100 double 1]; set cmd [new_id scl]; create_widget_command $cmd $ptr scale; $cmd configure {*}$args; return $cmd }
    proc progressBar {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect progressBar {*}$args] }; set ptr [gtk_ffi::call gtk_progress_bar_new pointer]; set cmd [new_id prg]; create_widget_command $cmd $ptr progressBar; $cmd configure {*}$args; return $cmd }
    proc image {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect image {*}$args] }; set file ""; set pb ""; foreach {o v} $args { if {$o eq "-file"} { set file $v } elseif {$o eq "-pixbuf"} { set pb $v } }; if {$file ne ""} { set ptr [gtk_ffi::call gtk_image_new_from_file pointer string $file] } elseif {$pb ne ""} { set pb_ptr [gcl::get_ptr $pb]; set texture [gtk_ffi::call gdk_texture_new_for_pixbuf pointer pointer $pb_ptr]; set ptr [gtk_ffi::call gtk_image_new_from_paintable pointer pointer $texture]; gtk_ffi::call g_object_unref void pointer $texture } else { set ptr [gtk_ffi::call gtk_image_new pointer] }; set cmd [new_id img]; create_widget_command $cmd $ptr image; $cmd configure {*}$args; return $cmd }
    proc frame {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect frame {*}$args] }; set ptr [gtk_ffi::call gtk_frame_new pointer string ""]; set cmd [new_id frm]; create_widget_command $cmd $ptr frame; $cmd configure {*}$args; return $cmd }
    proc scrolledWindow {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect scrolledWindow {*}$args] }; set ptr [gtk_ffi::call gtk_scrolled_window_new pointer]; set cmd [new_id scr]; create_widget_command $cmd $ptr scrolledWindow; $cmd configure {*}$args; return $cmd }
    proc aboutDialog {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect aboutDialog {*}$args] }; set ptr [gtk_ffi::call gtk_about_dialog_new pointer]; set cmd [new_id abd]; create_widget_command $cmd $ptr aboutDialog; $cmd configure {*}$args; $cmd show; return $cmd }
    proc actionBar {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect actionBar {*}$args] }; set ptr [gtk_ffi::call gtk_action_bar_new pointer]; set cmd [new_id abr]; create_widget_command $cmd $ptr actionBar; $cmd configure {*}$args; return $cmd }
    proc aspectFrame {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect aspectFrame {*}$args] }; set ptr [gtk_ffi::call gtk_aspect_frame_new pointer float 0.5 float 0.5 float 1.0 bool 0]; set cmd [new_id asp]; create_widget_command $cmd $ptr aspectFrame; $cmd configure {*}$args; return $cmd }
    proc calendar {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect calendar {*}$args] }; set ptr [gtk_ffi::call gtk_calendar_new pointer]; set cmd [new_id cal]; create_widget_command $cmd $ptr calendar; $cmd configure {*}$args; return $cmd }
    proc colorButton {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect colorButton {*}$args] }; set ptr [gtk_ffi::call gtk_color_button_new pointer]; set cmd [new_id clb]; create_widget_command $cmd $ptr colorButton; $cmd configure {*}$args; return $cmd }
    proc colorDialog {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect colorDialog {*}$args] }; set ptr [gtk_ffi::call gtk_color_dialog_new pointer]; set cmd [new_id cld]; create_widget_command $cmd $ptr colorDialog; $cmd configure {*}$args; return $cmd }
    proc colorDialogButton {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect colorDialogButton {*}$args] }; # Extract dialog if provided
        set dialog_ptr 0
        foreach {opt val} $args { if {$opt eq "-dialog"} { set dialog_ptr [gcl::get_ptr $val] } }
        set ptr [gtk_ffi::call gtk_color_dialog_button_new pointer pointer $dialog_ptr]
        set cmd [new_id cdb]
        create_widget_command $cmd $ptr colorDialogButton
        $cmd configure {*}$args
        return $cmd 
    }
    proc drawingArea {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect drawingArea {*}$args] }; set ptr [gtk_ffi::call gtk_drawing_area_new pointer]; set cmd [new_id dra]; create_widget_command $cmd $ptr drawingArea; $cmd configure {*}$args; return $cmd }
    proc expander {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect expander {*}$args] }; set ptr [gtk_ffi::call gtk_expander_new pointer string ""]; set cmd [new_id exp]; create_widget_command $cmd $ptr expander; $cmd configure {*}$args; return $cmd }
    proc flowBox {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect flowBox {*}$args] }; set ptr [gtk_ffi::call gtk_flow_box_new pointer]; set cmd [new_id flb]; create_widget_command $cmd $ptr flowBox; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a font button widget (GtkFontButton) that opens a font chooser dialog.
    ## @param -title string The title of the font selection dialog.
    ## @param -font string Full Pango font description string (e.g. "Noto Sans CJK HK 13").
    ## @param -fontName string Alias for -font.
    ## @param -language string BCP-47 / POSIX language tag for script preview and font filtering (e.g. "zh-cn", "sa", "bo").
    ## @param -features string OpenType layout feature specification string (e.g. "liga 1, dlig 1, smcp 1").
    ## @param -fontFeatures string Alias for -features.
    ## @param -previewText string The custom text displayed in the font preview area.
    ## @param -showPreviewEntry bool Whether the editable preview text entry is visible in the dialog.
    ## @param -useFont bool Whether to render the button label using the selected font.
    ## @param -useSize bool Whether to render the button label using the selected font size.
    ## @param -modal bool Whether the font selection dialog is modal.
    ## @param -onFontSet script Callback evaluated when a font is selected.
    ## @return Command path representing the fontButton widget.
    proc fontButton {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect fontButton {*}$args] }; set ptr [gtk_ffi::call gtk_font_button_new pointer]; set cmd [new_id fob]; create_widget_command $cmd $ptr fontButton; $cmd configure {*}$args; return $cmd }
    proc grid {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect grid {*}$args] }; set ptr [gtk_ffi::call gtk_grid_new pointer]; set cmd [new_id grd]; create_widget_command $cmd $ptr grid; $cmd configure {*}$args; return $cmd }
    proc headerBar {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect headerBar {*}$args] }; set ptr [gtk_ffi::call gtk_header_bar_new pointer]; set cmd [new_id hdb]; create_widget_command $cmd $ptr headerBar; $cmd configure {*}$args; return $cmd }
    proc infoBar {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect infoBar {*}$args] }; set ptr [gtk_ffi::call gtk_info_bar_new pointer]; set cmd [new_id ifb]; create_widget_command $cmd $ptr infoBar; $cmd configure {*}$args; return $cmd }
    proc linkButton {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect linkButton {*}$args] }; set ptr [gtk_ffi::call gtk_link_button_new_with_label pointer string "" string ""]; set cmd [new_id lnb]; create_widget_command $cmd $ptr linkButton; $cmd configure {*}$args; return $cmd }
    proc listBox {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect listBox {*}$args] }; set ptr [gtk_ffi::call gtk_list_box_new pointer]; set cmd [new_id lsb]; create_widget_command $cmd $ptr listBox; $cmd configure {*}$args; return $cmd }
    proc paned {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect paned {*}$args] }; set orient 0; set idx [lsearch -exact $args "-orientation"]; if {$idx != -1} { set val [lindex $args [expr {$idx + 1}]]; if {$val eq "vertical"} { set orient 1 } }; set ptr [gtk_ffi::call gtk_paned_new pointer int $orient]; set cmd [new_id pan]; create_widget_command $cmd $ptr paned; $cmd configure {*}$args; return $cmd }
    proc notebook {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect notebook {*}$args] }; set ptr [gtk_ffi::call gtk_notebook_new pointer]; set cmd [new_id not]; create_widget_command $cmd $ptr notebook; $cmd configure {*}$args; return $cmd }
    proc overlay {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect overlay {*}$args] }; set ptr [gtk_ffi::call gtk_overlay_new pointer]; set cmd [new_id ovl]; create_widget_command $cmd $ptr overlay; $cmd configure {*}$args; return $cmd }
    proc revealer {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect revealer {*}$args] }; set ptr [gtk_ffi::call gtk_revealer_new pointer]; set cmd [new_id rev]; create_widget_command $cmd $ptr revealer; $cmd configure {*}$args; return $cmd }
    proc searchBar {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect searchBar {*}$args] }; set ptr [gtk_ffi::call gtk_search_bar_new pointer]; set cmd [new_id sba]; create_widget_command $cmd $ptr searchBar; $cmd configure {*}$args; return $cmd }
    proc toggleButton {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect toggleButton {*}$args] }; set ptr [gtk_ffi::call gtk_toggle_button_new pointer]; set cmd [new_id tgl]; create_widget_command $cmd $ptr toggleButton; $cmd configure {*}$args; return $cmd }
    proc menuButton {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect menuButton {*}$args] }; set ptr [gtk_ffi::call gtk_menu_button_new pointer]; set cmd [new_id mbtn]; create_widget_command $cmd $ptr menuButton; $cmd configure {*}$args; return $cmd }
    proc picture {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect picture {*}$args] }; set ptr [gtk_ffi::call gtk_picture_new pointer]; set cmd [new_id pic]; create_widget_command $cmd $ptr picture; $cmd configure {*}$args; return $cmd }
    proc searchEntry {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect searchEntry {*}$args] }; set ptr [gtk_ffi::call gtk_search_entry_new pointer]; set cmd [new_id sent]; create_widget_command $cmd $ptr searchEntry; $cmd configure {*}$args; return $cmd }
    proc passwordEntry {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect passwordEntry {*}$args] }; set ptr [gtk_ffi::call gtk_password_entry_new pointer]; set cmd [new_id pent]; create_widget_command $cmd $ptr passwordEntry; $cmd configure {*}$args; return $cmd }
    proc levelBar {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect levelBar {*}$args] }; set ptr [gtk_ffi::call gtk_level_bar_new pointer]; set cmd [new_id lvl]; create_widget_command $cmd $ptr levelBar; $cmd configure {*}$args; return $cmd }
    proc popover {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect popover {*}$args] }; set ptr [gtk_ffi::call gtk_popover_new pointer]; set cmd [new_id pop]; create_widget_command $cmd $ptr popover; $cmd configure {*}$args; return $cmd }
    proc stackSwitcher {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect stackSwitcher {*}$args] }; set ptr [gtk_ffi::call gtk_stack_switcher_new pointer]; set cmd [new_id ssw]; create_widget_command $cmd $ptr stackSwitcher; $cmd configure {*}$args; return $cmd }
    proc separator {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect separator {*}$args] }; set ptr [gtk_ffi::call gtk_separator_new pointer int 0]; set cmd [new_id sep]; create_widget_command $cmd $ptr separator; $cmd configure {*}$args; return $cmd }
    
    ## @brief Displays a simple message dialog.
    # @param -message The text to display.
    # @param -type info, warning, question, error.
    proc message_dialog {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect message_dialog {*}$args] }; set msg "Message"; set dtype 0; set parent 0
        foreach {o v} $args {
            if {$o eq "-message"} { set msg $v }
            if {$o eq "-parent"} { set parent [get_ptr $v] }
            if {$o eq "-type"} {
                ::switch $v {
                    info { set dtype 0 }
                    question { set dtype 1 }
                    warning { set dtype 2 }
                    error { set dtype 3 }
                }
            }
        }
        if {$parent == 0 || $parent eq ""} {
            set parent [find_parent_window]
        }
        if {$parent != 0 && $parent ne "" && ![is_window_ptr $parent]} {
            error "Invalid parent window pointer: '$parent'. Parent must be a GtkWindow or subclass."
        }
        set ptr [gtk_ffi::call gtk_message_dialog_new pointer pointer $parent int 0 int $dtype int 1 string $msg]
        gtk_ffi::call gtk_window_present void pointer $ptr
        # Signal handler to auto-destroy on response (deferred so GTK signal stack unwinds cleanly)
        gtk_ffi::signal_connect $ptr "response" {int} "apply {{p args} { catch { gtk_ffi::call gtk_window_set_modal void pointer \$p bool 0 }; catch { gtk_ffi::call gtk_widget_set_visible void pointer \$p bool 0 }; after 0 \[list apply {{w} { if {\[gtk_ffi::is_valid_gobject \$w\]} { catch { gtk_ffi::call gtk_window_destroy void pointer \$w } } }} \$p\] }} $ptr"
        return $ptr
    }

    ## @brief Displays a modern alert dialog (Gtk4.10+).
    # @param -message The main message.
    # @param -detail Additional detail text.
    # @param -parent The parent window.
    proc alert {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect alert {*}$args] }; set msg "Alert"; set detail ""; set parent 0
        foreach {o v} $args {
            if {$o eq "-message"} { set msg $v }
            if {$o eq "-detail"} { set detail $v }
            if {$o eq "-parent"} { set parent [get_ptr $v] }
        }
        if {$parent == 0 || $parent eq ""} {
            set parent [find_parent_window]
        }
        if {$parent != 0 && $parent ne "" && ![is_window_ptr $parent]} {
            error "Invalid parent window pointer: '$parent'. Parent must be a GtkWindow or subclass."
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
    proc spinner {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect spinner {*}$args] }; set ptr [gtk_ffi::call gtk_spinner_new pointer]; set cmd [new_id spi]; create_widget_command $cmd $ptr spinner; $cmd configure {*}$args; return $cmd }

    set commands(keyFile) {load save write get set groups keys hasGroup hasKey removeGroup removeKey free delete destroy class clear has remove comment setComment}
    set commands(pixbuf) {pointer class geometry info copy scale resize save setPixel draw actions filter deskewAngle line rectangle text free delete destroy saturation gradient drawHistogram}
    set commands(webView) {addMessageHandler evaluate evaluateWithResult evaluate_with_result inspect showInspector closeInspector setBackgroundColor getBackgroundColor loadUri loadHtml reload goBack goForward stop}
    proc fileDialog {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect fileDialog {*}$args] }
        set ptr [gtk_ffi::call gtk_file_dialog_new pointer]; if {$ptr == 0} { return "" }; set action "open"; set parent 0; set clean_args {}
        foreach {opt val} $args {
            if {$opt eq "-action"} {
                set action $val
            } elseif {$opt eq "-parent"} {
                set parent [get_ptr $val]
            } else {
                lappend clean_args $opt $val
            }
        }
        if {$parent == 0 || $parent eq ""} {
            set parent [find_parent_window]
        }
        if {$parent != 0 && $parent ne "" && ![is_window_ptr $parent]} {
            gtk_ffi::call g_object_unref void pointer $ptr
            error "Invalid parent window pointer: '$parent'. Parent must be a GtkWindow or subclass."
        }
        gcl::configure_widget "" $ptr fileDialog $clean_args
        set id [clock clicks]
        
        # Flush pending events first
        update
        
        set ::gcl::_fd_res_${id} ""
        set ::gcl::_fd_done_${id} 0
        set cb_ptr [gtk_ffi::get_async_cb]
        set data_ptr [gtk_ffi::new_async_data [list apply {{mode id ptr source res} {
            set path ""
            catch {
                set path [::gcl::file_dialog_complete "" $mode $source $res]
            }
            set ::gcl::_fd_res_${id} $path
            set ::gcl::_fd_done_${id} 1
            catch { gtk_ffi::call g_object_unref void pointer $ptr }
        }} $action $id $ptr]]
        
        ::switch -- $action {
            "save" { gtk_ffi::call gtk_file_dialog_save void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr }
            "selectFolder" { gtk_ffi::call gtk_file_dialog_select_folder void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr }
            "open" -
            default { gtk_ffi::call gtk_file_dialog_open void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr }
        }
        
        # Process GLib events until the dialog completes
        if {![set ::gcl::_fd_done_${id}]} {
            vwait ::gcl::_fd_done_${id}
        }
        
        set res [set ::gcl::_fd_res_${id}]
        unset ::gcl::_fd_done_${id}
        unset ::gcl::_fd_res_${id}
        return $res
    }
    proc stack {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect stack {*}$args] }; set ptr [gtk_ffi::call gtk_stack_new pointer]; set cmd [new_id sta]; create_widget_command $cmd $ptr stack; $cmd configure {*}$args; return $cmd }
    proc switch {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect switch {*}$args] }; set ptr [gtk_ffi::call gtk_switch_new pointer]; set cmd [new_id swi]; create_widget_command $cmd $ptr switch; $cmd configure -halign center -valign center {*}$args; return $cmd }
    proc menu {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect menu {*}$args] }; set ptr [gtk_ffi::call g_menu_new pointer]; set cmd [new_id men]; create_widget_command $cmd $ptr menu; set label ""; foreach {opt val} $args { if {$opt eq "-label"} { set label $val } }; set body [info body ::$cmd]; proc ::$cmd {sub args} "set ptr $ptr; set label \"$label\"; if {\$sub eq \"label\"} { return \$label }; $body"; $cmd configure {*}$args; return $cmd }
    proc menuItem {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect menuItem {*}$args] }; set label ""; set action ""; set clean_args {}; foreach {opt val} $args { if {$opt eq "-label" || $opt eq "-text"} { set label $val } elseif {$opt eq "-action"} { set action $val } else { lappend clean_args $opt $val } }; set ptr [gtk_ffi::call g_menu_item_new pointer string $label string $action]; set cmd [new_id mit]; create_widget_command $cmd $ptr menuItem; set ::gcl::data_store($ptr,-label) $label; set ::gcl::data_store($ptr,-action) $action; $cmd configure {*}$clean_args; return $cmd }
    proc menuBar {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect menuBar {*}$args] }; set model ""; foreach {opt val} $args { if {$opt eq "-model"} { set model $val } }; if {$model eq "" && [llength $args] > 0 && [string index [lindex $args 0] 0] ne "-"} { set model [lindex $args 0] }; if {$model eq ""} { error "menuBar requires a -model" }; set ptr [gtk_ffi::call gtk_popover_menu_bar_new_from_model pointer pointer [$model pointer]]; set cmd [new_id mbr]; create_widget_command $cmd $ptr menuBar; return $cmd }
    proc treeExpander {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect treeExpander {*}$args] }; set ptr [gtk_ffi::call gtk_tree_expander_new pointer]; set cmd [new_id exp]; create_widget_command $cmd $ptr treeExpander; $cmd configure {*}$args; return $cmd }
    proc centerBox {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect centerBox {*}$args] }; set ptr [gtk_ffi::call gtk_center_box_new pointer]; set cmd [new_id cbx]; create_widget_command $cmd $ptr centerBox; $cmd configure {*}$args; return $cmd }
    proc dropDown {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect dropDown {*}$args] }; set ptr [gtk_ffi::call gtk_drop_down_new pointer pointer 0 pointer 0]; set cmd [new_id drp]; create_widget_command $cmd $ptr dropDown; $cmd configure {*}$args; return $cmd }
    proc emojiChooser {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect emojiChooser {*}$args] }; set ptr [gtk_ffi::call gtk_emoji_chooser_new pointer]; set cmd [new_id emo]; create_widget_command $cmd $ptr emojiChooser; $cmd configure {*}$args; return $cmd }
    proc shortcutsWindow {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect shortcutsWindow {*}$args] }; set gtype [gtk_ffi::call gtk_shortcuts_window_get_type gtype]; set ptr [gtk_ffi::call g_object_new pointer gtype $gtype pointer 0]; set cmd [new_id swin]; create_widget_command $cmd $ptr shortcutsWindow; $cmd configure {*}$args; return $cmd }
    proc shortcutsSection {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect shortcutsSection {*}$args] }; set gtype [gtk_ffi::call gtk_shortcuts_section_get_type gtype]; set ptr [gtk_ffi::call g_object_new pointer gtype $gtype pointer 0]; set cmd [new_id ssct]; create_widget_command $cmd $ptr shortcutsSection; $cmd configure {*}$args; return $cmd }
    proc shortcutsGroup {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect shortcutsGroup {*}$args] }; set gtype [gtk_ffi::call gtk_shortcuts_group_get_type gtype]; set ptr [gtk_ffi::call g_object_new pointer gtype $gtype pointer 0]; set cmd [new_id sgrp]; create_widget_command $cmd $ptr shortcutsGroup; $cmd configure {*}$args; return $cmd }
    proc shortcutsShortcut {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect shortcutsShortcut {*}$args] }; set gtype [gtk_ffi::call gtk_shortcuts_shortcut_get_type gtype]; set ptr [gtk_ffi::call g_object_new pointer gtype $gtype pointer 0]; set cmd [new_id shrt]; create_widget_command $cmd $ptr shortcutsShortcut; $cmd configure {*}$args; return $cmd }
    proc editableLabel {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect editableLabel {*}$args] }; set ptr [gtk_ffi::call gtk_editable_label_new pointer string ""]; set cmd [new_id elbl]; create_widget_command $cmd $ptr editableLabel; $cmd configure {*}$args; return $cmd }
    proc fixed {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect fixed {*}$args] }; set ptr [gtk_ffi::call gtk_fixed_new pointer]; set cmd [new_id fxd]; create_widget_command $cmd $ptr fixed; $cmd configure {*}$args; return $cmd }
    proc stackSidebar {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect stackSidebar {*}$args] }; set ptr [gtk_ffi::call gtk_stack_sidebar_new pointer]; set cmd [new_id ssb]; create_widget_command $cmd $ptr stackSidebar; $cmd configure {*}$args; return $cmd }
    proc scrollbar {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect scrollbar {*}$args] }; set ptr [gtk_ffi::call gtk_scrollbar_new pointer int 0 pointer 0]; set cmd [new_id scb]; create_widget_command $cmd $ptr scrollbar; $cmd configure {*}$args; return $cmd }
    proc viewport {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect viewport {*}$args] }; set ptr [gtk_ffi::call gtk_viewport_new pointer pointer 0 pointer 0]; set cmd [new_id vpt]; create_widget_command $cmd $ptr viewport; $cmd configure {*}$args; return $cmd }
    proc shortcutLabel {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect shortcutLabel {*}$args] }; set ptr [gtk_ffi::call gtk_shortcut_label_new pointer string ""]; set cmd [new_id scl]; create_widget_command $cmd $ptr shortcutLabel; $cmd configure {*}$args; return $cmd }
    proc windowControls {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect windowControls {*}$args] }; set ptr [gtk_ffi::call gtk_window_controls_new pointer int 0]; set cmd [new_id wct]; create_widget_command $cmd $ptr windowControls; $cmd configure {*}$args; return $cmd }
    proc windowHandle {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect windowHandle {*}$args] }; set ptr [gtk_ffi::call gtk_window_handle_new pointer]; set cmd [new_id wwh]; create_widget_command $cmd $ptr windowHandle; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a modern font dialog controller object (GtkFontDialog, GTK 4.10+).
    ## @param -title string The title of the font selection dialog window.
    ## @param -modal bool Whether the font dialog is modal.
    ## @param -language string BCP-47 / POSIX language tag for script preview and font filtering (e.g. "zh-cn", "sa", "bo").
    ## @param -filter object Custom font filter (GtkFilter object, pointer, or a Tcl script callback {item { ... }} returning boolean).
    ## @return Command path representing the fontDialog object.
    proc fontDialog {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect fontDialog {*}$args] }; set ptr [gtk_ffi::call gtk_font_dialog_new pointer]; set cmd [new_id fnd]; create_widget_command $cmd $ptr fontDialog; $cmd configure {*}$args; return $cmd }

    ## @brief Creates a button linked to a GtkFontDialog (GtkFontDialogButton, GTK 4.10+).
    ## @param -dialog object The associated gcl::fontDialog object or pointer.
    ## @param -font string Full Pango font description string (e.g. "Noto Sans CJK HK 13").
    ## @param -fontDesc pointer PangoFontDescription pointer or string.
    ## @param -features string OpenType layout feature specification string (e.g. "liga 1, calt 1").
    ## @param -fontFeatures string Alias for -features.
    ## @param -language string BCP-47 / POSIX language tag for font filtering and preview.
    ## @param -useFont bool Whether to style the button text with the selected font.
    ## @param -useSize bool Whether to scale the button text with the selected font size.
    ## @param -onChanged script Callback evaluated when the selected font changes.
    ## @return Command path representing the fontDialogButton widget.
    proc fontDialogButton {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect fontDialogButton {*}$args] }; set dialog_ptr 0; foreach {opt val} $args { if {$opt eq "-dialog"} { set dialog_ptr [gcl::get_ptr $val] } }; set ptr [gtk_ffi::call gtk_font_dialog_button_new pointer pointer $dialog_ptr]; set cmd [new_id fdb]; create_widget_command $cmd $ptr fontDialogButton; $cmd configure {*}$args; return $cmd }
    proc mediaControls {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect mediaControls {*}$args] }; set ptr [gtk_ffi::call gtk_media_controls_new pointer pointer 0]; set cmd [new_id mct]; create_widget_command $cmd $ptr mediaControls; $cmd configure {*}$args; return $cmd }
    proc lockButton {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect lockButton {*}$args] }; set ptr [gtk_ffi::call gtk_lock_button_new pointer pointer 0]; set cmd [new_id lkb]; create_widget_command $cmd $ptr lockButton; $cmd configure {*}$args; return $cmd }
    proc graphicsOffload {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect graphicsOffload {*}$args] }; set ptr [gtk_ffi::call gtk_graphics_offload_new pointer pointer 0]; set cmd [new_id gof]; create_widget_command $cmd $ptr graphicsOffload; $cmd configure {*}$args; return $cmd }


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
    proc dragSource {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect dragSource {*}$args] }; set ptr [gtk_ffi::call gtk_drag_source_new pointer]; set cmd [new_id dgs]; create_widget_command $cmd $ptr dragSource; $cmd configure {*}$args; return $cmd }
    proc dropTarget {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect dropTarget {*}$args] }; set type 0; set actions 0; set formats 0
        set filtered {}
        foreach {o v} $args {
            if {$o eq "-gtype"} { 
                set type $v 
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
            } elseif {$o eq "-formats"} { 
                # Ignored for GtkDropTarget (only GtkDropTargetAsync uses formats).
                # The GType from -gtype controls what data is accepted.
                set formats $v 
            } else { 
                lappend filtered $o $v 
            }
        }
        # GtkDropTarget uses GTypes, not GdkContentFormats.
        # If type is 0 but formats were provided (e.g. via -types on dnd::target), default to G_TYPE_STRING.
        if {$type == 0 && $formats != 0} {
            set type [gtk_ffi::gtype string]
        }
        set ptr [gtk_ffi::call gtk_drop_target_new pointer gtype $type int $actions]
        set cmd [new_id dpt]; create_widget_command $cmd $ptr dropTarget
        $cmd configure {*}$filtered
        return $cmd 
    }
    proc dropTargetAsync {args} { if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect dropTargetAsync {*}$args] }; set formats 0; set actions 0; set filtered {}
        foreach {o v} $args { 
            if {$o eq "-formats"} { 
                set formats [gtk_ffi::content_formats_new $v]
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

    proc _notebook_create_window_cb {args} {
        if {[llength $args] == 1} { set args [lindex $args 0] }
        try {
            set src_nb_ptr [gcl::normalize_ptr [lindex $args 0]]
            set page_ptr [gcl::normalize_ptr [lindex $args 2]]
            set src_nb $::gcl::ptr_to_cmd($src_nb_ptr)
            set group_name [gtk_ffi::call gtk_notebook_get_group_name string pointer $src_nb_ptr]
            if {$group_name eq ""} {
                set group_name "gcl-notebook-group"
                gtk_ffi::call gtk_notebook_set_group_name void pointer $src_nb_ptr string $group_name
            }
            set win [gcl::window -title "Detached Tab" -defaultSize {400 300}]
            set new_nb [gcl::notebook -groupName $group_name]
            $win add $new_nb
            
            set new_nb_ptr [$new_nb pointer]
            set verify_group [gtk_ffi::call gtk_notebook_get_group_name string pointer $new_nb_ptr]
            
            $win configure -onClose [list ::gcl::_notebook_return_tabs_cb $new_nb_ptr $src_nb_ptr $win]
            
            # Connect page-removed to destroy the window once the last tab is dragged back
            gtk_ffi::signal_connect $new_nb_ptr "page-removed" {pointer int} [list ::gcl::_notebook_page_removed_cb $new_nb $win]

            $win show
            return $new_nb_ptr
        } on error {msg options} {
            puts stderr "GCL_ERROR in _notebook_create_window_cb: $msg"
            puts stderr [dict get $options -errorinfo]
            return 0
        }
    }

    proc _safe_destroy {win} {
        if {[info commands $win] ne ""} {
            $win destroy
        }
    }

    proc _notebook_page_removed_cb {args} {
        try {
            set new_nb [lindex $args 0]
            set win [lindex $args 1]
            set new_nb_ptr [gcl::get_ptr $new_nb]
            set n [gtk_ffi::call gtk_notebook_get_n_pages int pointer $new_nb_ptr]
            if {$n == 0} {
                after idle [list ::gcl::_safe_destroy $win]
            }
        } on error {msg options} {
            puts stderr "GCL_ERROR in _notebook_page_removed_cb: $msg"
            puts stderr [dict get $options -errorinfo]
        }
    }

    proc _notebook_return_tabs_cb {args} {
        try {
            set new_nb_ptr [gcl::normalize_ptr [lindex $args 0]]
            set src_nb_ptr [gcl::normalize_ptr [lindex $args 1]]
            set win [lindex $args 2]
            if {[::gtk_ffi::is_valid_gobject $src_nb_ptr]} {
                set n [gtk_ffi::call gtk_notebook_get_n_pages int pointer $new_nb_ptr]
                for {set i 0} {$i < $n} {incr i} {
                    set page_ptr [gtk_ffi::call gtk_notebook_get_nth_page pointer pointer $new_nb_ptr int 0]
                    set tab_label_ptr [gtk_ffi::call gtk_notebook_get_tab_label pointer pointer $new_nb_ptr pointer $page_ptr]
                    if {$tab_label_ptr != 0} {
                        gtk_ffi::call g_object_ref void pointer $tab_label_ptr
                    }
                    gtk_ffi::call g_object_ref void pointer $page_ptr
                    
                    gtk_ffi::call gtk_notebook_remove_page void pointer $new_nb_ptr int 0
                    
                    # Ensure widget is fully unparented before appending
                    set new_idx [gtk_ffi::call gtk_notebook_append_page int pointer $src_nb_ptr pointer $page_ptr pointer $tab_label_ptr]
                    
                    gtk_ffi::call g_object_unref void pointer $page_ptr
                    if {$tab_label_ptr != 0} {
                        gtk_ffi::call g_object_unref void pointer $tab_label_ptr
                    }
                    
                    gtk_ffi::call gtk_notebook_set_tab_detachable void pointer $src_nb_ptr pointer $page_ptr bool 1
                    gtk_ffi::call gtk_notebook_set_tab_reorderable void pointer $src_nb_ptr pointer $page_ptr bool 1
                    
                    # Make the returned tab visible and selected
                    gtk_ffi::call gtk_notebook_set_current_page void pointer $src_nb_ptr int $new_idx
                }
            }
        } on error {msg options} {
            puts stderr "GCL_ERROR in _notebook_return_tabs_cb: $msg"
            puts stderr [dict get $options -errorinfo]
        }
        after idle [list ::gcl::_safe_destroy $win]
        return 1
    }

    proc _notebook_page_added {ptr child_ptr} {
        set ptr [gcl::normalize_ptr $ptr]
        set child_ptr [gcl::normalize_ptr $child_ptr]
        if {[info exists ::gcl::notebook_detachable($ptr)] && $::gcl::notebook_detachable($ptr)} {
            gtk_ffi::call gtk_notebook_set_tab_detachable void pointer $ptr pointer $child_ptr bool 1
            gtk_ffi::call gtk_notebook_set_tab_reorderable void pointer $ptr pointer $child_ptr bool 1
            
            # Setup group name if not set
            set group_name [gtk_ffi::call gtk_notebook_get_group_name string pointer $ptr]
            if {$group_name eq ""} {
                set group_name "gcl-notebook-group"
                gtk_ffi::call gtk_notebook_set_group_name void pointer $ptr string $group_name
            }
            
            # Setup create-window signal if not connected
            if {![info exists ::gcl::notebook_create_window_connected($ptr)]} {
                gtk_ffi::signal_connect $ptr "create-window" {pointer} [list gcl::_notebook_create_window_cb $ptr] pointer
                set ::gcl::notebook_create_window_connected($ptr) 1
            }
        }
    }

    proc _notebook_set_detachable {ptr val} {
        set ptr [gcl::normalize_ptr $ptr]
        set ::gcl::notebook_detachable($ptr) $val
        if {$val} {
            # Loop through all existing pages and configure them
            set n [gtk_ffi::call gtk_notebook_get_n_pages int pointer $ptr]
            for {set i 0} {$i < $n} {incr i} {
                set child_ptr [gtk_ffi::call gtk_notebook_get_nth_page pointer pointer $ptr int $i]
                if {$child_ptr != 0} {
                    gtk_ffi::call gtk_notebook_set_tab_detachable void pointer $ptr pointer $child_ptr bool 1
                    gtk_ffi::call gtk_notebook_set_tab_reorderable void pointer $ptr pointer $child_ptr bool 1
                }
            }
            
            # Setup group name if not set
            set group_name [gtk_ffi::call gtk_notebook_get_group_name string pointer $ptr]
            if {$group_name eq ""} {
                set group_name "gcl-notebook-group"
                gtk_ffi::call gtk_notebook_set_group_name void pointer $ptr string $group_name
            }
            
            # Setup create-window signal if not connected
            if {![info exists ::gcl::notebook_create_window_connected($ptr)]} {
                gtk_ffi::signal_connect $ptr "create-window" {pointer} [list gcl::_notebook_create_window_cb $ptr] pointer
                set ::gcl::notebook_create_window_connected($ptr) 1
            }
            
            # Setup drop target on top-level window
            if {[gtk_ffi::call gtk_widget_get_realized bool pointer $ptr]} {
                set root [gtk_ffi::call gtk_widget_get_root pointer pointer $ptr]
                if {$root != 0} {
                    ::gcl::_notebook_setup_window_drop_target $root
                }
            } else {
                if {![info exists ::gcl::notebook_realize_connected($ptr)]} {
                    gtk_ffi::signal_connect $ptr "realize" {} [list ::gcl::_notebook_realize_cb $ptr]
                    set ::gcl::notebook_realize_connected($ptr) 1
                }
            }
        }
    }

    proc _notebook_realize_cb {args} {
        set ptr [lindex $args 0]
        set root [gtk_ffi::call gtk_widget_get_root pointer pointer $ptr]
        if {$root != 0} {
            ::gcl::_notebook_setup_window_drop_target $root
        }
    }

    proc _notebook_setup_window_drop_target {win_ptr} {
        if {[info exists ::gcl::window_notebook_drop_target($win_ptr)]} {
            return
        }
        set page_gtype [gtk_ffi::call gtk_notebook_page_get_type gtype]
        set dt [gtk_ffi::call gtk_drop_target_new pointer gtype $page_gtype int 2]
        gtk_ffi::call gtk_widget_add_controller void pointer $win_ptr pointer $dt
        gtk_ffi::signal_connect $dt "drop" {gvalue double double} [list ::gcl::_window_notebook_drop_cb $win_ptr] bool
        set ::gcl::window_notebook_drop_target($win_ptr) $dt
    }

    proc _window_notebook_drop_cb {win_ptr args} {
        try {
            set win_ptr [gcl::normalize_ptr $win_ptr]
            set dt_ptr [gcl::normalize_ptr [lindex $args 0]]
            if {$dt_ptr == 0 || $dt_ptr eq "0x0000000000000000"} { return 0 }
            set gvalue_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_drop_target_get_value pointer pointer $dt_ptr]]
            if {$gvalue_ptr == 0 || $gvalue_ptr eq "0x0000000000000000"} { return 0 }
            
            set page_ptr [gcl::normalize_ptr [gtk_ffi::call g_value_get_object pointer pointer $gvalue_ptr]]
            if {$page_ptr == 0 || $page_ptr eq "0x0000000000000000"} { return 0 }
            set child_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_notebook_page_get_child pointer pointer $page_ptr]]
            if {$child_ptr == 0 || $child_ptr eq "0x0000000000000000"} { return 0 }
            
            set src_nb_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_widget_get_parent pointer pointer $child_ptr]]
            while {$src_nb_ptr != 0 && $src_nb_ptr ne "0x0000000000000000"} {
                set nb_typename [gtk_ffi::call g_type_name_from_instance string pointer $src_nb_ptr]
                if {$nb_typename eq "GtkNotebook"} {
                    break
                }
                set src_nb_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_widget_get_parent pointer pointer $src_nb_ptr]]
            }
            if {$src_nb_ptr == 0 || $src_nb_ptr eq "0x0000000000000000"} { return 0 }
            
            set detachable [gtk_ffi::call gtk_notebook_get_tab_detachable bool pointer $src_nb_ptr pointer $child_ptr]
            if {!$detachable} { return 0 }
            
            set pos [_x11_get_cursor_position $win_ptr]
            set rx 100
            set ry 100
            if {$pos ne ""} {
                set rx [lindex $pos 0]
                set ry [lindex $pos 1]
            }
            
            set src_nb_cmd [expr {[info exists ::gcl::ptr_to_cmd($src_nb_ptr)] ? $::gcl::ptr_to_cmd($src_nb_ptr) : ""}]
            set child_cmd [expr {[info exists ::gcl::ptr_to_cmd($child_ptr)] ? $::gcl::ptr_to_cmd($child_ptr) : ""}]
            if {$src_nb_cmd eq "" || $child_cmd eq ""} {
                return 0
            }
            
            # Reference child widget to protect it from deletion before the deferred callback runs
            gtk_ffi::call g_object_ref void pointer $child_ptr
            
            after 10 [list ::gcl::_window_notebook_perform_migration $src_nb_ptr $src_nb_cmd $child_ptr $child_cmd $rx $ry]
            
            return 1
        } on error {msg options} {
            puts stderr "GCL_ERROR in _window_notebook_drop_cb: $msg"
            puts stderr [dict get $options -errorinfo]
            return 0
        }
    }

    proc _window_notebook_perform_migration {src_nb_ptr src_nb_cmd child_ptr child_cmd rx ry} {
        try {
            set src_nb_ptr [gcl::normalize_ptr $src_nb_ptr]
            set child_ptr [gcl::normalize_ptr $child_ptr]
            # 1. Create the new window and notebook
            set new_nb_ptr [gcl::normalize_ptr [_notebook_create_window_cb [list $src_nb_ptr $src_nb_cmd $child_cmd]]]
            if {$new_nb_ptr == 0 || $new_nb_ptr eq "0x0000000000000000"} {
                gtk_ffi::call g_object_unref void pointer $child_ptr
                return
            }
            
            set new_nb_cmd [expr {[info exists ::gcl::ptr_to_cmd($new_nb_ptr)] ? $::gcl::ptr_to_cmd($new_nb_ptr) : ""}]
            if {$new_nb_cmd ne ""} {
                set new_win_cmd [$new_nb_cmd parent]
                if {$new_win_cmd ne ""} {
                    if {[info commands $new_win_cmd] ne ""} {
                        set new_win_ptr [$new_win_cmd pointer]
                    } else {
                        set new_win_ptr $new_win_cmd
                    }
                    gtk_ffi::call gtk_window_present void pointer $new_win_ptr
                    gcl::update
                    after 100 [list gcl::x11_move $new_win_ptr $rx $ry]
                }
            }
            
            # 2. Get the tab label widget from the source notebook
            set tab_label_ptr [gtk_ffi::call gtk_notebook_get_tab_label pointer pointer $src_nb_ptr pointer $child_ptr]
            if {$tab_label_ptr != 0} {
                gtk_ffi::call g_object_ref void pointer $tab_label_ptr
            }
            
            # 3. Detach from source notebook
            gtk_ffi::call gtk_notebook_detach_tab void pointer $src_nb_ptr pointer $child_ptr
            
            # 4. Append to the new notebook
            set new_idx [gtk_ffi::call gtk_notebook_append_page int pointer $new_nb_ptr pointer $child_ptr pointer $tab_label_ptr]
            
            # 5. Clean up references
            gtk_ffi::call g_object_unref void pointer $child_ptr
            if {$tab_label_ptr != 0} {
                gtk_ffi::call g_object_unref void pointer $tab_label_ptr
            }
            
            # 6. Make the tab detachable and reorderable in the new notebook
            gtk_ffi::call gtk_notebook_set_tab_detachable void pointer $new_nb_ptr pointer $child_ptr bool 1
            gtk_ffi::call gtk_notebook_set_tab_reorderable void pointer $new_nb_ptr pointer $child_ptr bool 1
            
        } on error {msg options} {
            puts stderr "GCL_ERROR in _window_notebook_perform_migration: $msg"
            puts stderr [dict get $options -errorinfo]
            catch { gtk_ffi::call g_object_unref void pointer $child_ptr }
        }
    }

    proc _x11_get_cursor_position {win_ptr} {
        if {[gcl::is_windows]} {
            if {[info commands ::gtk_ffi::win_cursor_pos] ne ""} {
                return [gtk_ffi::win_cursor_pos]
            }
            return ""
        }
        set native [gtk_ffi::call gtk_widget_get_native pointer pointer $win_ptr]
        if {$native == 0} { return "" }
        set surface [gtk_ffi::call gtk_native_get_surface pointer pointer $native]
        if {$surface == 0} { return "" }
        if {[catch {set xid [gtk_ffi::call gdk_x11_surface_get_xid ulong pointer $surface]}]} { return "" }
        if {$xid == 0} { return "" }
        
        set xdisplay [gtk_ffi::call XOpenDisplay pointer pointer 0]
        if {$xdisplay == 0} { return "" }
        
        set buf [gtk_ffi::malloc 128]
        set root_ptr [expr {$buf + 0}]
        set child_ptr [expr {$buf + 8}]
        set rx_ptr [expr {$buf + 16}]
        set ry_ptr [expr {$buf + 24}]
        set wx_ptr [expr {$buf + 32}]
        set wy_ptr [expr {$buf + 40}]
        set mask_ptr [expr {$buf + 48}]
        
        set status [gtk_ffi::call XQueryPointer int pointer $xdisplay ulong $xid pointer $root_ptr pointer $child_ptr pointer $rx_ptr pointer $ry_ptr pointer $wx_ptr pointer $wy_ptr pointer $mask_ptr]
        
        set res ""
        if {$status != 0} {
            set rx [gtk_ffi::peek $buf 16 int]
            set ry [gtk_ffi::peek $buf 24 int]
            set res [list $rx $ry]
        }
        
        gtk_ffi::free $buf
        gtk_ffi::call XCloseDisplay void pointer $xdisplay
        return $res
    }

    # ==============================================================================
    # gcl::actionButton Megawidget Class
    # ==============================================================================
    ## @brief Megawidget providing a split-action button linked to a dropdown popover.
    #
    # The actionButton megawidget encapsulates a primary action button and an adjacent
    # dropdown menu button that opens a popover containing an actionMap selector.
    #
    # @param -actionMap          dict    Dictionary mapping keys to {label, icon, tooltip, action}.
    # @param -selected           string  Key of the currently selected active action.
    # @param -styleClass         string  CSS class(es) added to the root container box.
    # @param -cssClasses         list    Full list of CSS classes applied to root box.
    # @param -buttonStyleClass   string  CSS class(es) applied to the primary action button.
    # @param -dropdownStyleClass string  CSS class(es) applied to the dropdown menu button.
    # @param -dropdownHasFrame   bool    Whether dropdown button has an inner frame (default: 0).
    # @param -spacing            int     Horizontal spacing in pixels between buttons (default: 1).
    # @param -popoverStyleClass  string  CSS class(es) applied to the popover contents container.
    # @param -flat               bool    Convenience flag applying flat styling to both buttons (default: 0).
    #
    # Semantic CSS Node Selectors:
    #   .action-button          Root container box
    #   .action-button-main     Primary action button
    #   .action-button-dropdown Dropdown menu button
    #   .action-button-popover  Popover and inner contents box
    #
    # Public Component Handles ($widget component <name>):
    #   root        Root container gcl::box
    #   actionBtn   Primary action gcl::button
    #   dropdownBtn Dropdown gcl::menuButton
    #   popover     Dropdown gcl::popover
    #   popoverBox  Inner action list container gcl::box
    gcl::defineOOWidget actionButton {
        -actionMap {}
        -selected ""
        -styleClass ""
        -cssClasses ""
        -buttonStyleClass ""
        -dropdownStyleClass ""
        -dropdownHasFrame 0
        -spacing 1
        -popoverStyleClass ""
        -flat 0
    } {
        set root [gcl::box -orientation horizontal -spacing 1 -halign center -valign center]
        gtk_ffi::call gtk_widget_add_css_class void pointer [$root pointer] string "action-button"
        
        set btn_action [gcl::button -halign center -valign center]
        gtk_ffi::call gtk_widget_add_css_class void pointer [$btn_action pointer] string "action-button-main"

        set btn_dropdown [gcl::menuButton -iconName "pan-down-symbolic" -halign center -valign center]
        gtk_ffi::call gtk_widget_add_css_class void pointer [$btn_dropdown pointer] string "action-button-dropdown"
        gtk_ffi::call gtk_menu_button_set_has_frame void pointer [$btn_dropdown pointer] bool 0
        
        set popover [gcl::popover]
        gtk_ffi::call gtk_widget_add_css_class void pointer [$popover pointer] string "action-button-popover"

        set popover_box [gcl::box -orientation vertical -spacing 5 -margin 5]
        gtk_ffi::call gtk_widget_add_css_class void pointer [$popover_box pointer] string "action-button-popover"
        $popover configure -child $popover_box
        $btn_dropdown configure -popover $popover

        $root add $btn_action
        $root add $btn_dropdown
        
        my registerComponent root $root
        my registerComponent actionBtn $btn_action
        my registerComponent dropdownBtn $btn_dropdown
        my registerComponent popover $popover
        my registerComponent popoverBox $popover_box

        variable state
        set state [dict create \
            -actionMap {} \
            -selected "" \
            -styleClass "" \
            -cssClasses "" \
            -buttonStyleClass "" \
            -dropdownStyleClass "" \
            -dropdownHasFrame 0 \
            -spacing 1 \
            -popoverStyleClass "" \
            -flat 0 \
        ]
        
        return $root
    }

    oo::define ::gcl::oo::actionButton {
        variable item_buttons action_btn_child state

        ## @brief Destructor cleans up any dynamically allocated child buttons and widget handles.
        destructor {
            if {[info exists action_btn_child] && [info commands $action_btn_child] ne ""} {
                catch { $action_btn_child destroy }
            }
            if {[info exists item_buttons]} {
                foreach child $item_buttons {
                    if {[info commands $child] ne ""} {
                        catch { $child destroy }
                    }
                }
            }
            next
        }

        ## @brief Populates the popover dropdown menu from an action dictionary.
        # Supports text-only actions (omitted or empty icon) without layout gaps.
        # @param val Dictionary mapping action keys to {label, icon, tooltip, action}.
        method setActionmap {val} {
            dict set state -actionMap $val
            set popbox [my component popoverBox]
            if {[info exists item_buttons]} {
                foreach child $item_buttons {
                    if {[info commands $child] ne ""} {
                        $child destroy
                    }
                }
            }
            set item_buttons {}
            
            dict for {name config} $val {
                set opt_btn [gcl::button -cssClasses "flat" -halign start]
                
                set icon_name [expr {[dict exists $config icon] ? [dict get $config icon] : ""}]
                set label_text [expr {[dict exists $config label] ? [dict get $config label] : $name}]
                
                if {$icon_name ne "" && $label_text ne ""} {
                    set btn_box [gcl::box -orientation horizontal -spacing 8]
                    set btn_img [gcl::image -iconName $icon_name]
                    set btn_lbl [gcl::label -text $label_text]
                    $btn_box add $btn_img
                    $btn_box add $btn_lbl
                    $opt_btn add $btn_box
                } elseif {$icon_name ne ""} {
                    set btn_img [gcl::image -iconName $icon_name]
                    $opt_btn add $btn_img
                } else {
                    set btn_lbl [gcl::label -text $label_text -halign start]
                    $opt_btn add $btn_lbl
                }
                
                if {[dict exists $config tooltip] && [dict get $config tooltip] ne ""} {
                    $opt_btn configure -tooltip [dict get $config tooltip]
                }
                
                $opt_btn configure -onClicked [list [self] configure -selected $name]
                $popbox add $opt_btn
                lappend item_buttons $opt_btn
            }
        }

        ## @brief Alias for setActionmap.
        method setActionMap {val} {
            my setActionmap $val
        }
        
        ## @brief Sets the currently active action item by key.
        # Updates the primary button's icon, label, tooltip, and click callback.
        # @param key Action key from the actionMap.
        method setSelected {key} {
            dict set state -selected $key
            set map [my cget -actionMap]
            if {[dict exists $map $key]} {
                set config [dict get $map $key]
                set act_btn [my component actionBtn]
                
                set icon_name [expr {[dict exists $config icon] ? [dict get $config icon] : ""}]
                set label_text [expr {[dict exists $config label] ? [dict get $config label] : ""}]
                set tooltip_text [expr {[dict exists $config tooltip] ? [dict get $config tooltip] : ""}]
                
                if {[info exists action_btn_child] && [info commands $action_btn_child] ne ""} {
                    $action_btn_child destroy
                    unset action_btn_child
                }
                
                if {$icon_name ne "" && $label_text ne ""} {
                    set btn_box [gcl::box -orientation horizontal -spacing 6 -halign center -valign center]
                    set btn_img [gcl::image -iconName $icon_name]
                    set btn_lbl [gcl::label -text $label_text]
                    $btn_box add $btn_img
                    $btn_box add $btn_lbl
                    $act_btn configure -child $btn_box
                    set action_btn_child $btn_box
                } elseif {$icon_name ne ""} {
                    set btn_img [gcl::image -iconName $icon_name]
                    $act_btn configure -child $btn_img
                    set action_btn_child $btn_img
                } else {
                    set btn_lbl [gcl::label -text $label_text -halign center -valign center]
                    $act_btn configure -child $btn_lbl
                    set action_btn_child $btn_lbl
                }
                
                $act_btn configure -tooltip $tooltip_text
                
                if {[dict exists $config action]} {
                    set action_script [dict get $config action]
                    $act_btn configure -onClicked [list eval $action_script]
                }
                [my component popover] popdown
            }
        }
        
        ## @brief Programmatically executes the active action script.
        method execute {} {
            set map [my cget -actionMap]
            set key [my cget -selected]
            if {[dict exists $map $key] && [dict exists [dict get $map $key] action]} {
                eval [dict get $map $key action]
            }
        }

        ## @brief Adds CSS class(es) to the root container box.
        method setStyleclass {val} {
            dict set state -styleClass $val
            set root [my component root]
            if {[info commands $root] ne ""} {
                foreach cls $val {
                    if {$cls ne ""} {
                        gtk_ffi::call gtk_widget_add_css_class void pointer [$root pointer] string $cls
                    }
                }
            }
        }
        method setStyleClass {val} { my setStyleclass $val }

        ## @brief Sets the CSS classes on the root container box.
        method setCssclasses {val} {
            dict set state -cssClasses $val
            set root [my component root]
            if {[info commands $root] ne ""} {
                set classes [list action-button]
                foreach c $val {
                    if {$c ne ""} { lappend classes $c }
                }
                gtk_ffi::set_property [$root pointer] "css-classes" strv $classes
            }
        }
        method setCssClasses {val} { my setCssclasses $val }

        ## @brief Applies custom CSS class(es) to the primary action button.
        method setButtonstyleclass {val} {
            dict set state -buttonStyleClass $val
            set btn [my component actionBtn]
            if {[info commands $btn] ne ""} {
                set classes [list action-button-main]
                if {[dict exists $state -flat] && [dict get $state -flat]} {
                    lappend classes "flat"
                }
                foreach c $val {
                    if {$c ne ""} { lappend classes $c }
                }
                gtk_ffi::set_property [$btn pointer] "css-classes" strv $classes
            }
        }
        method setButtonStyleClass {val} { my setButtonstyleclass $val }

        ## @brief Applies custom CSS class(es) to the dropdown menu button.
        method setDropdownstyleclass {val} {
            dict set state -dropdownStyleClass $val
            set btn [my component dropdownBtn]
            if {[info commands $btn] ne ""} {
                set classes [list action-button-dropdown]
                if {[dict exists $state -flat] && [dict get $state -flat]} {
                    lappend classes "flat"
                }
                foreach c $val {
                    if {$c ne ""} { lappend classes $c }
                }
                gtk_ffi::set_property [$btn pointer] "css-classes" strv $classes
            }
        }
        method setDropdownStyleClass {val} { my setDropdownstyleclass $val }

        ## @brief Controls frame/border drawing on the dropdown menu button.
        # @param val Boolean (0 = frameless, 1 = bordered frame).
        method setDropdownhasframe {val} {
            set bool_val [expr {[string is true -strict $val] ? 1 : 0}]
            dict set state -dropdownHasFrame $bool_val
            set btn [my component dropdownBtn]
            if {[info commands $btn] ne ""} {
                gtk_ffi::call gtk_menu_button_set_has_frame void pointer [$btn pointer] bool $bool_val
            }
        }
        method setDropdownHasFrame {val} { my setDropdownhasframe $val }

        ## @brief Sets horizontal pixel spacing between the action and dropdown buttons.
        # @param val Integer spacing in pixels.
        method setSpacing {val} {
            dict set state -spacing $val
            set root [my component root]
            if {[info commands $root] ne ""} {
                gtk_ffi::call gtk_box_set_spacing void pointer [$root pointer] int [expr {int($val)}]
            }
        }

        ## @brief Applies CSS class(es) to the popover window and inner container box.
        method setPopoverstyleclass {val} {
            dict set state -popoverStyleClass $val
            set pbox [my component popoverBox]
            if {[info commands $pbox] ne ""} {
                set classes [list action-button-popover]
                foreach c $val {
                    if {$c ne ""} { lappend classes $c }
                }
                gtk_ffi::set_property [$pbox pointer] "css-classes" strv $classes
            }
            set pop [my component popover]
            if {[info commands $pop] ne ""} {
                set classes [list action-button-popover]
                foreach c $val {
                    if {$c ne ""} { lappend classes $c }
                }
                gtk_ffi::set_property [$pop pointer] "css-classes" strv $classes
            }
        }
        method setPopoverStyleClass {val} { my setPopoverstyleclass $val }

        ## @brief Toggles flat button styling mode on both buttons.
        # @param val Boolean (1 = flat frameless buttons, 0 = standard buttons).
        method setFlat {val} {
            set bool_val [expr {[string is true -strict $val] ? 1 : 0}]
            dict set state -flat $bool_val
            set btn_style [expr {[dict exists $state -buttonStyleClass] ? [dict get $state -buttonStyleClass] : ""}]
            set drop_style [expr {[dict exists $state -dropdownStyleClass] ? [dict get $state -dropdownStyleClass] : ""}]
            my setButtonstyleclass $btn_style
            my setDropdownstyleclass $drop_style
        }
    }
    
    # -------------------------------------------------------------------------
    # folderChooserButton - A convenience button that launches a selectFolder dialog
    # -------------------------------------------------------------------------
    proc folderChooserButton {args} {
        set btn [gcl::button]
        $btn configure -label "(None Chosen)"
        
        set title "Select a Folder"
        set onChanged ""
        set btn_args {}
        
        foreach {key val} $args {
            if {$key eq "-title"} {
                set title $val
            } elseif {$key eq "-onChanged"} {
                set onChanged $val
            } else {
                lappend btn_args $key $val
            }
        }
        
        if {[llength $btn_args] > 0} {
            $btn configure {*}$btn_args
        }
        
        $btn configure -onClicked [list apply {{btn title onChanged} {
            after 0 [list apply {{btn title onChanged} {
                set folderPath [gcl::fileDialog -action selectFolder -title $title]
                if {$folderPath ne ""} {
                    $btn configure -label $folderPath
                    if {$onChanged ne ""} {
                        uplevel #0 [list {*}$onChanged $folderPath]
                    }
                }
            }} $btn $title $onChanged]
        }} $btn $title $onChanged]
        
        return $btn
    }

    # ==============================================================================
    # gcl::card Megawidget Class
    # ==============================================================================
    gcl::defineOOWidget card {
        -title "Card Title"
        -description "Card description goes here."
        -iconName "applications-games-symbolic"
        -iconSize 48
        -iconColor "#3b82f6"
        -buttonLabel "Launch Demo"
        -buttonStyle "suggested-action"
        -buttonBackground "#15803d"
        -buttonColor "#ffffff"
        -cardBackground "#ffffff"
        -cardBorderColor "#e2e8f0"
        -titleColor "#0f172a"
        -descriptionColor "#64748b"
        -onClicked ""
    } {
        set root [gcl::box -orientation vertical -spacing 12 -halign center -valign center \
            -style "background-color: #ffffff; border: 1px solid #e2e8f0; border-radius: 16px; padding: 20px; min-width: 200px;"]
        
        set img_icon [gcl::image -iconName "applications-games-symbolic" -pixelSize 48 -halign center \
            -style "color: #3b82f6;"]

        set lbl_title [gcl::label -text "Card Title" -halign center \
            -style "font-size: 1.15em; font-weight: bold; color: #0f172a; margin-top: 4px;"]

        set lbl_desc [gcl::label -text "Card description goes here." -wrap 1 -wrapMode word -halign center -justify center \
            -style "font-size: 0.88em; color: #64748b; margin-bottom: 4px;"]

        set btn_action [gcl::button -label "Launch Demo" -halign fill -styleClass "suggested-action" \
            -style "background-color: #15803d; color: #ffffff; border-radius: 8px; font-weight: bold; padding: 8px 16px;"]

        $root add $img_icon
        $root add $lbl_title
        $root add $lbl_desc
        $root add $btn_action

        my registerComponent root $root
        my registerComponent icon $img_icon
        my registerComponent title $lbl_title
        my registerComponent description $lbl_desc
        my registerComponent button $btn_action

        return $root
    }

    oo::define ::gcl::oo::card {
        method setTitle {val} {
            set lbl [my component title]
            if {[info commands $lbl] ne ""} {
                $lbl configure -text $val
            }
        }

        method setDescription {val} {
            set lbl [my component description]
            if {[info commands $lbl] ne ""} {
                $lbl configure -text $val
            }
        }

        method setIconName {val} {
            set img [my component icon]
            if {[info commands $img] ne ""} {
                $img configure -iconName $val
            }
        }

        method setIconSize {val} {
            set img [my component icon]
            if {[info commands $img] ne ""} {
                $img configure -pixelSize $val
            }
        }

        method setButtonLabel {val} {
            set btn [my component button]
            if {[info commands $btn] ne ""} {
                $btn configure -label $val
            }
        }

        method setOnClicked {script} {
            set btn [my component button]
            if {[info commands $btn] ne ""} {
                $btn configure -onClicked $script
            }
        }

        method setCardBackground {val} {
            my _update_card_style
        }

        method setCardBorderColor {val} {
            my _update_card_style
        }

        method setTitleColor {val} {
            set lbl [my component title]
            if {[info commands $lbl] ne ""} {
                $lbl configure -style "font-size: 1.15em; font-weight: bold; color: $val; margin-top: 4px;"
            }
        }

        method setDescriptionColor {val} {
            set lbl [my component description]
            if {[info commands $lbl] ne ""} {
                $lbl configure -style "font-size: 0.88em; color: $val; margin-bottom: 4px;"
            }
        }

        method setIconColor {val} {
            set img [my component icon]
            if {[info commands $img] ne ""} {
                $img configure -style "color: $val;"
            }
        }

        method setButtonBackground {val} {
            my _update_button_style
        }

        method setButtonColor {val} {
            my _update_button_style
        }

        method _update_card_style {} {
            set bg [my cget -cardBackground]
            set border [my cget -cardBorderColor]
            set root [my component root]
            if {[info commands $root] ne ""} {
                $root configure -style "background-color: $bg; border: 1px solid $border; border-radius: 16px; padding: 20px; min-width: 200px;"
            }
        }

        method _update_button_style {} {
            set bg [my cget -buttonBackground]
            set fg [my cget -buttonColor]
            set btn [my component button]
            if {[info commands $btn] ne ""} {
                $btn configure -style "background-color: $bg; color: $fg; border-radius: 8px; font-weight: bold; padding: 8px 16px;"
            }
        }

        method invoke {} {
            set btn [my component button]
            if {[info commands $btn] ne ""} {
                $btn clicked
            }
        }
    }
}
