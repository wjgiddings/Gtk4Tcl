namespace eval gcl {
    # --- Internal State Variables ---
    variable widget_count 0
    variable action_count 0
    variable data_store
    variable signal_handlers
    variable signal_scripts
    variable ptr_to_cmd
    variable entry_vars; variable label_vars; variable searchEntry_vars; variable combo_vars; variable check_vars
    variable entry_updating; variable label_updating; variable searchEntry_updating; variable combo_updating
    variable custom_widgets; variable custom_ptrs; variable custom_components
    variable deprecation_list {}
    variable use_markup
    variable check_vars; variable check_on; variable check_off
    variable size_groups
    variable window_monitor; variable window_x; variable window_y
    variable loop_started
    variable cv_vars; variable flow_model; variable flow_bind_script; variable range_round
    variable widget_css
    variable signal_trace 0
    variable error_monitor 1



    # --- Engine Logic ---

    ## @brief Configures widget properties and signals with Property Verification.
    proc configure_widget {cmd_name ptr type opts} {
        variable options; variable policy_map; variable orientation_map; variable wrap_mode_map; variable data_store; variable signal_handlers; variable signal_scripts
        
        foreach {opt val} $opts {
            # --- Property Verification Requirement ---
            set is_known 0
            # Check universal options (common to all widgets)
            set common_opts {-tooltip -data -style -cssFile -canTarget -visible -sensitive -opacity -halign -valign -hexpand -vexpand -name -widthRequest -heightRequest -width-request -height-request -styleClass -cssClasses -classes -margin -align}
            if {[lsearch -exact $common_opts $opt] != -1 && [is_widget_type $type]} {
                set is_known 1
            } elseif {[info exists options($type)] && [dict exists $options($type) $opt]} {
                set is_known 1
            } elseif {[info exists gcl::custom_ptrs($ptr)]} {
                set customType $gcl::custom_ptrs($ptr)
                if {[dict exists $gcl::custom_widgets($customType,spec) $opt]} { set is_known 1 }
            }

            if {!$is_known} {
                puts "Warning: Unrecognized option '$opt' for widget type '$type'. Ignoring to prevent smearing."
                continue
            }

            # --- Standard Processing ---
            # ... (lines 43-60)
            if {$opt eq "-tooltip" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "tooltip-text" string $val; continue }
            if {$opt eq "-data"} { set data_store($ptr) $val; continue }
            if {$opt eq "-style" && [is_widget_type $type]} { 
                set ::gcl::widget_css($ptr) $val
                gcl::apply_css $ptr $val
                continue 
            }
            if {$opt eq "-styleClass" && [is_widget_type $type]} { gtk_ffi::call gtk_widget_add_css_class void pointer $ptr string $val; continue }
            if {$opt eq "-cssClasses" || $opt eq "-classes"} {
                foreach cls $val {
                    gtk_ffi::call gtk_widget_add_css_class void pointer $ptr string $cls
                }
                continue
            }
            if {$opt eq "-align"} {
                set a [gcl::_align_to_int $val]
                gtk_ffi::call gtk_widget_set_halign void pointer $ptr int $a
                gtk_ffi::call gtk_widget_set_valign void pointer $ptr int $a
                continue
            }
            if {$opt eq "-canTarget" && [is_widget_type $type]} { gtk_ffi::call gtk_widget_set_can_target void pointer $ptr bool $val; continue }
            if {$opt eq "-visible" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "visible" bool $val; continue }
            if {$opt eq "-sensitive" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "sensitive" bool $val; continue }
            if {$opt eq "-opacity" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "opacity" double $val; continue }
            if {$opt eq "-name"} { gtk_ffi::set_property $ptr "name" string $val; continue }
            if {($opt eq "-widthRequest" || $opt eq "-width-request") && [is_widget_type $type]} { gtk_ffi::set_property $ptr "width-request" int [expr {int($val)}]; continue }
            if {($opt eq "-heightRequest" || $opt eq "-height-request") && [is_widget_type $type]} { gtk_ffi::set_property $ptr "height-request" int [expr {int($val)}]; continue }
            if {$opt eq "-halign" && [is_widget_type $type]} { gtk_ffi::call gtk_widget_set_halign void pointer $ptr int [gcl::_align_to_int $val]; continue }
            if {$opt eq "-valign" && [is_widget_type $type]} { gtk_ffi::call gtk_widget_set_valign void pointer $ptr int [gcl::_align_to_int $val]; continue }
            if {$opt eq "-hexpand" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "hexpand" bool $val; continue }
            if {$opt eq "-vexpand" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "vexpand" bool $val; continue }
            if {$opt eq "-margin" && [is_widget_type $type]} {
                gtk_ffi::set_property $ptr "margin-top" int $val
                gtk_ffi::set_property $ptr "margin-bottom" int $val
                gtk_ffi::set_property $ptr "margin-start" int $val
                gtk_ffi::set_property $ptr "margin-end" int $val
                continue
            }
            
            
            # Handle custom widget options (Shadow Properties & Custom Scripts)
            if {[info exists gcl::custom_ptrs($ptr)]} {
                set customType $gcl::custom_ptrs($ptr)
                if {[dict exists $gcl::custom_widgets($customType,spec) $opt]} {
                    set specEntry [dict get $gcl::custom_widgets($customType,spec) $opt]
                    if {[lindex $specEntry 0] eq "shadow"} {
                        set compName [lindex $specEntry 1]
                        set compOpt [lindex $specEntry 2]
                        if {[dict exists $gcl::custom_components($ptr) $compName]} {
                            set compCmd [dict get $gcl::custom_components($ptr) $compName]
                            $compCmd configure $compOpt $val
                        }
                    } else {
                        apply $specEntry $val $ptr
                    }
                    continue
                }
            }

            if {[dict exists $options($type) $opt]} {
                set entry [dict get $options($type) $opt]
                set mode [lindex $entry 0]
                if {$mode eq "property"} {
                    set p_type [lindex $entry 2]
                    set p_val $val
                    if {$p_type eq "object"} { set p_val [gcl::get_ptr $val] }
                    if {$p_type eq "enum"} {
                        set prop_name [lindex $entry 1]
                        set map_name ""
                        if {$prop_name eq "justify" || $prop_name eq "justification"} { set map_name "justification_map" }
                        if {$prop_name eq "wrap-mode"} { set map_name "wrap_mode_map" }
                        if {$prop_name eq "selection-mode"} { set map_name "selection_mode_map" }
                        
                        if {$map_name ne "" && [dict exists [set ::gcl::$map_name] $val]} {
                            set p_val [dict get [set ::gcl::$map_name] $val]
                            set p_type "int"
                        } else {
                            set p_type "int" ;# Fallback
                        }
                    }
                    gtk_ffi::set_property $ptr [lindex $entry 1] $p_type $p_val
                } elseif {$mode eq "signal"} {
                    set signal [lindex $entry 1]; set sig_args [lindex $entry 2]
                    set connect_ptr $ptr
                    if {($type eq "text" || $type eq "sourceView") && ($signal eq "changed" || $signal eq "insert-text" || $signal eq "delete-range")} {
                        set connect_ptr [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    }
                    if {[info exists signal_handlers($connect_ptr,$opt)]} { 
                        gtk_ffi::call g_signal_handler_disconnect void pointer $connect_ptr ulong $signal_handlers($connect_ptr,$opt) 
                    }
                    set id [gtk_ffi::signal_connect $connect_ptr $signal $sig_args [list gcl::signal_callback $ptr $val]]
                    set signal_handlers($connect_ptr,$opt) $id
                    set signal_scripts($connect_ptr,$opt) $val
                } elseif {$mode eq "special"} {
                    if {$opt eq "-orientation"} {
                        set orient 0
                        if {$val eq "vertical" || $val == 1} { set orient 1 }
                        gtk_ffi::call gtk_orientable_set_orientation void pointer $ptr int $orient
                    } elseif {$opt eq "-selectionMode"} {
                        set mode 1
                        if {[dict exists $::gcl::selection_mode_map $val]} { set mode [dict get $::gcl::selection_mode_map $val] }
                        gtk_ffi::set_property $ptr "selection-mode" int $mode
                    } elseif {$opt eq "-onDraw" && $type eq "drawingArea"} {
                        gtk_ffi::set_draw_func $ptr [list gcl::signal_callback $ptr $val]
                    } elseif {$opt eq "-homogeneous" && $type eq "grid"} {
                        gtk_ffi::set_property $ptr "row-homogeneous" bool $val
                        gtk_ffi::set_property $ptr "column-homogeneous" bool $val
                    } elseif {$opt eq "-child"} {
                        set child_ptr [gcl::get_ptr $val]
                        if {$type eq "window"} { gtk_ffi::call gtk_window_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "scrolledWindow"} { gtk_ffi::call gtk_scrolled_window_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "expander"} { gtk_ffi::call gtk_expander_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "frame"} { gtk_ffi::call gtk_frame_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "revealer"} { gtk_ffi::call gtk_revealer_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "searchBar"} { gtk_ffi::call gtk_search_bar_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "headerBar"} { gtk_ffi::call gtk_header_bar_set_title_widget void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "treeExpander"} { gtk_ffi::call gtk_tree_expander_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "overlay"} { gtk_ffi::call gtk_overlay_set_child void pointer $ptr pointer $child_ptr
                        }
                    } elseif {$opt eq "-align"} {
                        set h 3
                        if {$val eq "left" || $val eq "start"} { set h 1 } elseif {$val eq "right" || $val eq "end"} { set h 2 }
                        gtk_ffi::call gtk_widget_set_halign void pointer $ptr int $h
                    } elseif {$opt eq "-hPolicy" || $opt eq "-vPolicy"} {
                        set prop [expr {$opt eq "-hPolicy" ? "hscrollbar-policy" : "vscrollbar-policy"}]
                        set enum_val [dict get $::gcl::policy_map $val]
                        gtk_ffi::set_property $ptr $prop int $enum_val
                    } elseif {$opt eq "-scrollbar"} {
                        set h automatic; set v automatic
                        if {[llength $val] == 2} { set h [lindex $val 0]; set v [lindex $val 1] } else { set h $val; set v $val }
                        gtk_ffi::set_property $ptr "hscrollbar-policy" int [dict get $::gcl::policy_map $h]
                        gtk_ffi::set_property $ptr "vscrollbar-policy" int [dict get $::gcl::policy_map $v]
                    } elseif {$opt eq "-value"} {
                        gtk_ffi::call gtk_range_set_value void pointer $ptr double $val
                    } elseif {$opt eq "-lower" || $opt eq "-upper" || $opt eq "-from" || $opt eq "-to"} {
                        set adj [gtk_ffi::call gtk_range_get_adjustment pointer pointer $ptr]
                        if {$opt eq "-lower" || $opt eq "-from"} { gtk_ffi::set_property $adj "lower" double $val } else { gtk_ffi::set_property $adj "upper" double $val }
                    } elseif {$opt eq "-transitionType" && $type eq "stack"} {
                        set val_int 0
                        set map { none 0 crossfade 1 slide-right 2 slide-left 3 slide-up 4 slide-down 5 slide-left-right 6 slide-up-down 7 over-up 8 over-down 9 over-left 10 over-right 11 under-up 12 under-down 13 under-left 14 under-right 15 over-up-down 16 over-down-up 17 over-left-right 18 over-right-left 19 }
                        if {[dict exists $map $val]} { set val_int [dict get $map $val] } elseif {[dict exists $map [string map {_ -} $val]]} { set val_int [dict get $map [string map {_ -} $val]] } else { set val_int $val }
                        gtk_ffi::set_property $ptr "transition-type" int $val_int
                    } elseif {$opt eq "-scheme" && $type eq "sourceView"} {
                        set sm [gtk_ffi::call gtk_source_style_scheme_manager_get_default pointer]
                        set scheme [gtk_ffi::call gtk_source_style_scheme_manager_get_scheme pointer pointer $sm string $val]
                        if {$scheme != 0} {
                            set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                            gtk_ffi::set_property $buf "style-scheme" object $scheme
                        }
                    } elseif {$opt eq "-language" && $type eq "sourceView"} {
                        set lm [gtk_ffi::call gtk_source_language_manager_get_default pointer]
                        set lang [gtk_ffi::call gtk_source_language_manager_get_language pointer pointer $lm string $val]
                        if {$lang != 0} {
                            set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                            gtk_ffi::call gtk_source_buffer_set_language void pointer $buf pointer $lang
                        }
                    } elseif {$opt eq "-style" && $type eq "textTag"} {
                        set val_int $val
                        if {$val eq "normal"} { set val_int 0 }
                        if {$val eq "oblique"} { set val_int 1 }
                        if {$val eq "italic"} { set val_int 2 }
                        gtk_ffi::set_property $ptr "style" int $val_int
                    } elseif {$opt eq "-weight" && $type eq "textTag"} {
                        set val_int $val
                        if {$val eq "thin"} { set val_int 100 }
                        if {$val eq "light"} { set val_int 300 }
                        if {$val eq "normal"} { set val_int 400 }
                        if {$val eq "medium"} { set val_int 500 }
                        if {$val eq "bold"} { set val_int 700 }
                        if {$val eq "heavy"} { set val_int 900 }
                        gtk_ffi::set_property $ptr "weight" int $val_int
                    } elseif {$opt eq "-file" && $type eq "image"} {
                        gtk_ffi::call gtk_image_set_from_file void pointer $ptr string $val
                    } elseif {($opt eq "-iconName" || $opt eq "-stock") && $type eq "image"} {
                        if {$opt eq "-stock"} { gcl::deprecate "-stock" "-iconName" }
                        gtk_ffi::call gtk_image_set_from_icon_name void pointer $ptr string $val
                    } elseif {$opt eq "-iconName" && $type eq "button"} {
                        gtk_ffi::set_property $ptr "icon-name" string $val
                    } elseif {($opt eq "-currentName" || $opt eq "-filename") && $type eq "fileChooser"} {
                        gtk_ffi::call gtk_file_chooser_set_current_name void pointer $ptr string $val
                    } elseif {$opt eq "-currentFolder" && $type eq "fileChooser"} {
                        set gfile [gtk_ffi::call g_file_new_for_path pointer string $val]
                        gtk_ffi::call gtk_file_chooser_set_current_folder bool pointer $ptr pointer $gfile pointer 0
                        gtk_ffi::call g_object_unref void pointer $gfile
                    } elseif {$opt eq "-model"} {
                        if {$type eq "dropDown" && [info commands $val] eq "" && [catch {expr {$val + 0}}]} {
                            set val [gcl::stringList $val]
                        }
                        set model_ptr [gcl::get_ptr $val]
                        if {$type eq "columnView" || $type eq "listView"} {
                            set type_name [gtk_ffi::get_type_name $model_ptr]
                            if {[lsearch -exact {GtkSingleSelection GtkMultiSelection GtkNoSelection} $type_name] == -1} {
                                set model_ptr [gtk_ffi::call gtk_single_selection_new pointer pointer $model_ptr]
                            }
                        }
                        if {$type eq "columnView"} { gtk_ffi::call gtk_column_view_set_model void pointer $ptr pointer $model_ptr
                        } elseif {$type eq "listView"} { gtk_ffi::call gtk_list_view_set_model void pointer $ptr pointer $model_ptr
                        } elseif {$type eq "dropDown"} { gtk_ffi::call gtk_drop_down_set_model void pointer $ptr pointer $model_ptr
                        } elseif {$type eq "flowBox"} {
                            set ::gcl::flow_model($ptr) $val
                            if {[info exists ::gcl::flow_bind_script($ptr)]} {
                                set cb_ptr [gtk_ffi::get_flow_cb]
                                set sd_ptr [gtk_ffi::new_async_data [list gcl::signal_callback $ptr $::gcl::flow_bind_script($ptr)]]
                                gtk_ffi::call gtk_flow_box_bind_model void pointer $ptr pointer $model_ptr pointer $cb_ptr pointer $sd_ptr pointer [gtk_ffi::get_free_cb]
                            }
                        }
                    } elseif {$opt eq "-bind" && $type eq "flowBox"} {
                        set ::gcl::flow_bind_script($ptr) $val
                        if {[info exists ::gcl::flow_model($ptr)]} {
                            set m_ptr [gcl::get_ptr $::gcl::flow_model($ptr)]
                            set cb_ptr [gtk_ffi::get_flow_cb]
                            set sd_ptr [gtk_ffi::new_async_data [list gcl::signal_callback $ptr $val]]
                            gtk_ffi::call gtk_flow_box_bind_model void pointer $ptr pointer $m_ptr pointer $cb_ptr pointer $sd_ptr pointer [gtk_ffi::get_free_cb]
                        }
                    } elseif {$opt eq "-variable" && ($type eq "entry" || $type eq "searchEntry" || $type eq "comboBox" || $type eq "label")} {
                        set ::gcl::${type}_vars($ptr) $val
                        if {$type eq "label"} {
                            trace remove variable ::$val write [list gcl::label_var_trace $ptr]
                            trace add variable ::$val write [list gcl::label_var_trace $ptr]
                            if {[info exists ::$val]} { gtk_ffi::set_property $ptr "label" string [set ::$val] }
                        } else {
                            if {$type eq "entry" || $type eq "searchEntry"} {
                                if {[info exists ::$val]} { gtk_ffi::call gtk_editable_set_text void pointer $ptr string [set ::$val] }
                                trace remove variable ::$val write [list gcl::entry_var_trace $ptr]
                                trace add variable ::$val write [list gcl::entry_var_trace $ptr]
                                if {[info exists signal_handlers($ptr,-variable)]} {
                                     gtk_ffi::call g_signal_handler_disconnect void pointer $ptr ulong $signal_handlers($ptr,-variable)
                                }
                                set id [gtk_ffi::signal_connect $ptr "changed" {} [list gcl::signal_callback $ptr "gcl::entry_changed_cb $val %W"]]
                                set signal_handlers($ptr,-variable) $id
                            } elseif {$type eq "comboBox"} {
                                if {[info exists ::$val]} { gtk_ffi::call gtk_combo_box_set_active void pointer $ptr int [set ::$val] }
                                trace remove variable ::$val write [list gcl::combo_var_trace $ptr]
                                trace add variable ::$val write [list gcl::combo_var_trace $ptr]
                                if {[info exists signal_handlers($ptr,-variable)]} {
                                     gtk_ffi::call g_signal_handler_disconnect void pointer $ptr ulong $signal_handlers($ptr,-variable)
                                }
                                set signal_handlers($ptr,-variable) [gtk_ffi::signal_connect $ptr "changed" {} [list gcl::signal_callback $ptr "gcl::combo_changed_cb $val %W"]]
                            }
                        }
                    } elseif {$opt eq "-variable" && $type eq "columnView"} {
                        set gcl::cv_vars($cmd_name) $val
                        gcl::_sync_columnview $cmd_name $val
                        trace remove variable ::$val write [list gcl::_sync_columnview_trace $cmd_name]
                        trace add variable ::$val write [list gcl::_sync_columnview_trace $cmd_name]
                    } elseif {$opt eq "-popover" && $type eq "menuButton"} {
                        set pop_ptr [gcl::get_ptr $val]
                        gtk_ffi::call gtk_menu_button_set_popover void pointer $ptr pointer $pop_ptr
                    } elseif {$opt eq "-label" && $type eq "menuButton"} {
                        gtk_ffi::call gtk_menu_button_set_label void pointer $ptr string $val
                    } elseif {$opt eq "-iconName" && $type eq "menuButton"} {
                        gtk_ffi::call gtk_menu_button_set_icon_name void pointer $ptr string $val
                    } elseif {$opt eq "-fileFilters" && ($type eq "fileChooser" || $type eq "fileDialog")} {
                        if {$type eq "fileDialog"} {
                            set filter_type [gtk_ffi::call gtk_file_filter_get_type ulong]
                            set store [gtk_ffi::call g_list_store_new pointer ulong $filter_type]
                            foreach {filter_name patterns} $val {
                                set filter [gtk_ffi::call gtk_file_filter_new pointer]
                                gtk_ffi::call gtk_file_filter_set_name void pointer $filter string $filter_name
                                foreach p $patterns {
                                    gtk_ffi::call gtk_file_filter_add_pattern void pointer $filter string $p
                                }
                                gtk_ffi::call g_list_store_append void pointer $store pointer $filter
                                gtk_ffi::call g_object_unref void pointer $filter
                            }
                            gtk_ffi::call gtk_file_dialog_set_filters void pointer $ptr pointer $store
                            gtk_ffi::call g_object_unref void pointer $store
                        } else {
                            foreach {filter_name patterns} $val {
                                set filter [gtk_ffi::call gtk_file_filter_new pointer]
                                gtk_ffi::call gtk_file_filter_set_name void pointer $filter string $filter_name
                                foreach p $patterns {
                                    gtk_ffi::call gtk_file_filter_add_pattern void pointer $filter string $p
                                }
                                gtk_ffi::call gtk_file_chooser_add_filter void pointer $ptr pointer $filter
                            }
                        }
                    } elseif {$opt eq "-initialFolder" && $type eq "fileDialog"} {
                        set gfile [gtk_ffi::call g_file_new_for_path pointer string $val]
                        if {$gfile != 0} {
                            gtk_ffi::call gtk_file_dialog_set_initial_folder void pointer $ptr pointer $gfile
                            gtk_ffi::call g_object_unref void pointer $gfile
                        }
                    } elseif {$opt eq "-initialFile" && $type eq "fileDialog"} {
                        set gfile [gtk_ffi::call g_file_new_for_path pointer string $val]
                        if {$gfile != 0} {
                            gtk_ffi::call gtk_file_dialog_set_initial_file void pointer $ptr pointer $gfile
                            gtk_ffi::call g_object_unref void pointer $gfile
                        }
                    } elseif {$opt eq "-fullscreen" && $type eq "window"} {
                        if {$val} { gtk_ffi::call gtk_window_fullscreen void pointer $ptr } else { gtk_ffi::call gtk_window_unfullscreen void pointer $ptr }
                    } elseif {$opt eq "-title" && $type eq "window"} {
                        gtk_ffi::call gtk_window_set_title void pointer $ptr string $val
                        gtk_ffi::set_property $ptr "title" string $val
                        set hb_ptr [gtk_ffi::call gtk_window_get_titlebar pointer pointer $ptr]
                        if {$hb_ptr != 0} {
                            variable ptr_to_cmd
                            if {[info exists ptr_to_cmd($hb_ptr)]} {
                                $ptr_to_cmd($hb_ptr) configure -title $val
                            }
                        }
                    } elseif {$opt eq "-transient" && $type eq "window"} {
                        set parent_ptr [gcl::get_ptr $val]
                        if {$parent_ptr != 0} { 
                            set parent_top [gtk_ffi::call gtk_widget_get_root pointer pointer $parent_ptr]
                            if {$parent_top == 0} { set parent_top $parent_ptr }
                            gtk_ffi::call gtk_window_set_transient_for void pointer $ptr pointer $parent_top 
                        }
                    } elseif {$opt eq "-geometry" && $type eq "window"} {
                        set w [lindex $val 2]; set h [lindex $val 3]
                        gtk_ffi::call gtk_window_set_default_size void pointer $ptr int $w int $h
                    } elseif {$opt eq "-setSize" && $type eq "window"} {
                        set display [gtk_ffi::call gtk_widget_get_display pointer pointer $ptr]
                        set monitors [gtk_ffi::call gdk_display_get_monitors pointer pointer $display]
                        set monitor [gtk_ffi::call g_list_model_get_item pointer pointer $monitors int 0]
                        if {$monitor != 0} {
                            set geo [gtk_ffi::monitor_geometry $monitor]
                            set sw [lindex $geo 2]; set sh [lindex $geo 3]
                            set w [expr {int($sw * $val)}]; set h [expr {int($sh * $val)}]
                            gtk_ffi::call gtk_window_set_default_size void pointer $ptr int $w int $h
                        }
                    } elseif {$opt eq "-defaultSize" && $type eq "window"} {
                        set w [lindex $val 0]; set h [lindex $val 1]
                        gtk_ffi::call gtk_window_set_default_size void pointer $ptr int $w int $h
                    } elseif {$opt eq "-monitor" && $type eq "window"} {
                        set ::gcl::window_monitor($ptr) $val
                    } elseif {($opt eq "-x" || $opt eq "-y") && $type eq "window"} {
                        set cur_x [expr {[info exists ::gcl::window_x($ptr)] ? $::gcl::window_x($ptr) : 0}]
                        set cur_y [expr {[info exists ::gcl::window_y($ptr)] ? $::gcl::window_y($ptr) : 0}]
                        if {$opt eq "-x"} { set cur_x $val } else { set cur_y $val }
                        set ::gcl::window_x($ptr) $cur_x
                        set ::gcl::window_y($ptr) $cur_y
                        gcl::x11_move $ptr $cur_x $cur_y
                    } elseif {($opt eq "-file" || $opt eq "-filename") && ($type eq "video" || $type eq "audio")} {
                        set ::gcl::media_files($ptr) $val
                        set mfile [gtk_ffi::call gtk_media_file_new_for_filename pointer string $val]
                        gtk_ffi::call gtk_video_set_media_stream void pointer $ptr pointer $mfile
                        gtk_ffi::call g_object_unref void pointer $mfile
                    } elseif {($opt eq "-file" || $opt eq "-filename") && $type eq "picture"} {
                        set gfile [gtk_ffi::call g_file_new_for_path pointer string $val]
                        gtk_ffi::call gtk_picture_set_file void pointer $ptr pointer $gfile
                        gtk_ffi::call g_object_unref void pointer $gfile
                    } elseif {$opt eq "-headerBar" && $type eq "window"} {
                        set hb_ptr [gcl::get_ptr $val]
                        gtk_ffi::call gtk_window_set_titlebar void pointer $ptr pointer $hb_ptr
                    } elseif {$opt eq "-title" && $type eq "headerBar"} {
                        set lbl_ptr [gtk_ffi::call gtk_label_new pointer string $val]
                        gtk_ffi::call gtk_widget_add_css_class void pointer $lbl_ptr string "title"
                        gtk_ffi::call gtk_header_bar_set_title_widget void pointer $ptr pointer $lbl_ptr
                    } elseif {$opt eq "-useHeaderBar" && $type eq "window"} {
                        set ::gcl::window_use_header($ptr) $val
                    } elseif {$opt eq "-useMarkup" || $opt eq "-markup"} {
                        if {$opt eq "-markup"} { gtk_ffi::set_property $ptr "label" string $val; set val 1 }
                        set ::gcl::use_markup($ptr) $val
                        if {$type eq "label" || $type eq "checkButton" || $type eq "toggleButton" || $type eq "button"} {
                            gtk_ffi::set_property $ptr "use-markup" bool $val
                        }
                        if {$val && ($type eq "text" || $type eq "sourceView")} { gcl::create_default_tags $ptr }
                    } elseif {$opt eq "-widthGroup" || $opt eq "-heightGroup"} {
                        set mode [expr {$opt eq "-widthGroup" ? 1 : 2}]
                        if {![info exists ::gcl::size_groups($val,$mode)]} {
                            set ::gcl::size_groups($val,$mode) [gtk_ffi::call gtk_size_group_new pointer int $mode]
                        }
                        gtk_ffi::call gtk_size_group_add_widget void pointer $::gcl::size_groups($val,$mode) pointer $ptr
                    } elseif {$opt eq "-activeBackgroundColor" || $opt eq "-normalBackgroundColor" || $opt eq "-prelightBackgroundColor"} {
                        set state ""
                        if {$opt eq "-activeBackgroundColor"} { set state ":active, :checked" }
                        if {$opt eq "-prelightBackgroundColor"} { set state ":hover" }
                        set css "* { background-color: $val; }"
                        if {$state ne ""} { set css "*$state { background-color: $val; }" }
                        gcl::apply_css $ptr $css
                    } elseif {$opt eq "-baseFont"} {
                        gcl::apply_css $ptr "* { font: $val; }"
                    } elseif {$opt eq "-wrapMode"} {
                        set enum_val [dict get $wrap_mode_map $val]
                        gtk_ffi::set_property $ptr "wrap-mode" int $enum_val
                    } elseif {$opt eq "-logo" && $type eq "aboutDialog"} {
                        set path [string map {"%/" ""} $val]
                        set texture [gtk_ffi::call gdk_texture_new_from_filename pointer string $path pointer 0]
                        if {$texture != 0} {
                            gtk_ffi::call gtk_about_dialog_set_logo void pointer $ptr pointer $texture
                            gtk_ffi::call g_object_unref void pointer $texture
                        }
                    } elseif {$opt eq "-variable" || $opt eq "-onValue" || $opt eq "-offValue" || $opt eq "-value"} {
                        # Store metadata for sync
                        if {$opt eq "-onValue"} { set ::gcl::check_on($ptr) $val; return }
                        if {$opt eq "-offValue"} { set ::gcl::check_off($ptr) $val; return }
                        
                        if {$type eq "checkButton" || $type eq "toggleButton" || $type eq "switch"} {
                            # Boolean Sync
                            if {![info exists ::gcl::check_on($ptr)]} { set ::gcl::check_on($ptr) 1 }
                            if {![info exists ::gcl::check_off($ptr)]} { set ::gcl::check_off($ptr) 0 }
                            
                            if {$opt eq "-value"} {
                                gtk_ffi::set_property $ptr "active" bool [expr {$val eq $::gcl::check_on($ptr)}]
                            } elseif {$opt eq "-variable"} {
                                set ::gcl::check_vars($ptr) $val
                                if {[info exists ::$val]} {
                                    gtk_ffi::set_property $ptr "active" bool [expr {[set ::$val] eq $::gcl::check_on($ptr)}]
                                }
                                trace remove variable ::$val write [list gcl::check_var_trace $ptr]
                                trace add variable ::$val write [list gcl::check_var_trace $ptr]
                                gtk_ffi::signal_connect $ptr "toggled" {} [list gcl::signal_callback $ptr "gcl::check_toggled_cb $val %W"]
                            }
                        } elseif {$type eq "scale" || $type eq "spinButton"} {
                            # Range Sync
                            if {$opt eq "-value"} {
                                gtk_ffi::call gtk_range_set_value void pointer $ptr double $val
                            } elseif {$opt eq "-variable"} {
                                set ::gcl::range_vars($ptr) $val
                                if {[info exists ::$val]} { gtk_ffi::call gtk_range_set_value void pointer $ptr double [set ::$val] }
                                trace remove variable ::$val write [list gcl::range_var_trace $ptr]
                                trace add variable ::$val write [list gcl::range_var_trace $ptr]
                                gtk_ffi::signal_connect $ptr "value-changed" {} [list gcl::signal_callback $ptr "gcl::range_value_changed_cb $val %W"]
                            } elseif {$opt eq "-roundDigits"} {
                                set ::gcl::range_round($ptr) $val
                            }
                        }
                    } elseif {$opt eq "-text" && ($type eq "text" || $type eq "sourceView")} {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string $val int -1
                    }
                }
            }
        }
    }

    ## @brief Retrieves a widget property or data value.
    proc cget_widget {ptr type opt} {
        variable options; variable data_store
        if {$opt eq "-tooltip"} { return [gtk_ffi::get_property $ptr "tooltip-text" string] }
        if {$opt eq "-data"} { return [expr {[info exists data_store($ptr)] ? $data_store($ptr) : ""}] }
        if {[dict exists $options($type) $opt]} {
            set entry [dict get $options($type) $opt]
            if {[lindex $entry 0] eq "property"} { return [gtk_ffi::get_property $ptr [lindex $entry 1] [lindex $entry 2]] }
            if {$opt eq "-active" && ($type eq "comboBox" || $type eq "checkButton" || $type eq "toggleButton")} { 
                if {$type eq "comboBox"} { return [gtk_ffi::call gtk_combo_box_get_active int pointer $ptr] }
                return [gtk_ffi::get_property $ptr "active" bool]
            }
            if {$opt eq "-value"} { 
                if {$type eq "checkButton" || $type eq "toggleButton"} {
                    set is_on [gtk_ffi::get_property $ptr "active" bool]
                    if {$is_on} { return $::gcl::check_on($ptr) } else { return $::gcl::check_off($ptr) }
                }
                return [gtk_ffi::call gtk_range_get_value double pointer $ptr] 
            }
            if {$opt eq "-lower" || $opt eq "-upper"} {
                set adj [gtk_ffi::call gtk_range_get_adjustment pointer pointer $ptr]
                if {$opt eq "-lower"} { return [gtk_ffi::get_property $adj "lower" double] }
                return [gtk_ffi::get_property $adj "upper" double]
            }
            if {[lindex $entry 0] eq "signal"} {
                variable signal_scripts
                if {[info exists signal_scripts($ptr,$opt)]} { return $signal_scripts($ptr,$opt) }
                return ""
            }
            if {($opt eq "-file" || $opt eq "-filename") && ($type eq "video" || $type eq "audio")} {
                return [expr {[info exists ::gcl::media_files($ptr)] ? $::gcl::media_files($ptr) : ""}]
            }
            if {$opt eq "-variable"} { 
                if {[info exists ::gcl::entry_vars($ptr)]} { return $::gcl::entry_vars($ptr) }
                if {[info exists ::gcl::searchEntry_vars($ptr)]} { return $::gcl::searchEntry_vars($ptr) }
                if {[info exists ::gcl::combo_vars($ptr)]} { return $::gcl::combo_vars($ptr) }
                if {[info exists ::gcl::check_vars($ptr)]} { return $::gcl::check_vars($ptr) }
                return ""
            }
            if {$opt eq "-geometry" && $type eq "window"} {
                set w [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
                set h [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
                return [list 0 0 $w $h]
            }
            if {$opt eq "-child"} {
                set child_ptr [gtk_ffi::get_property $ptr "child" object]
                if {$child_ptr == 0} { return "" }
                variable ptr_to_cmd
                if {[info exists ptr_to_cmd($child_ptr)]} { return $ptr_to_cmd($child_ptr) }
                return $child_ptr
            }
            if {$opt eq "-monitor" && $type eq "window"} {
                set display [gtk_ffi::call gtk_widget_get_display pointer pointer $ptr]
                set native [gtk_ffi::call gtk_widget_get_native pointer pointer $ptr]
                if {$native == 0} { return 0 }
                set surface [gtk_ffi::call gtk_native_get_surface pointer pointer $native]
                if {$surface == 0} { return 0 }
                set monitor [gtk_ffi::call gdk_display_get_monitor_at_surface pointer pointer $display pointer $surface]
                if {$monitor == 0} { return 0 }
                set monitors [gtk_ffi::call gdk_display_get_monitors pointer pointer $display]
                set n [gtk_ffi::call g_list_model_get_n_items int pointer $monitors]
                for {set i 0} {$i < $n} {incr i} {
                    if {[gtk_ffi::call g_list_model_get_item pointer pointer $monitors int $i] == $monitor} { return $i }
                }
                return 0
            }
            if {($opt eq "-x" || $opt eq "-y") && $type eq "window"} {
                if {$opt eq "-x"} { return [expr {[info exists ::gcl::window_x($ptr)] ? $::gcl::window_x($ptr) : 0}] }
                return [expr {[info exists ::gcl::window_y($ptr)] ? $::gcl::window_y($ptr) : 0}]
            }
            if {$opt eq "-headerBar" && $type eq "window"} {
                set hb_ptr [gtk_ffi::call gtk_window_get_titlebar pointer pointer $ptr]
                if {$hb_ptr == 0} { return "" }
                variable ptr_to_cmd
                if {[info exists ptr_to_cmd($hb_ptr)]} { return $ptr_to_cmd($hb_ptr) }
                return $hb_ptr
            }
            if {$opt eq "-title" && $type eq "window"} {
                return [gtk_ffi::get_property $ptr "title" string]
            }
            if {$opt eq "-useHeaderBar" && $type eq "window"} {
                return [expr {[info exists ::gcl::window_use_header($ptr)] ? $::gcl::window_use_header($ptr) : 1}]
            }
        }
        error "Unknown option '$opt' for widget type '$type'"
    }

    proc range_var_trace {ptr name1 name2 op} {
        if {[info exists ::$name1]} {
            gtk_ffi::call gtk_range_set_value void pointer $ptr double [set ::$name1]
        }
    }
    proc range_value_changed_cb {varname widget} {
        set ptr [gcl::get_ptr $widget]
        set val [gtk_ffi::call gtk_range_get_value double pointer $ptr]
        if {[info exists ::gcl::range_round($ptr)]} {
            set d [set ::gcl::range_round($ptr)]
            set val [format "%.${d}f" $val]
        }
        set ::$varname $val
    }

    ## @brief High-level signal callback dispatcher.
    proc signal_callback {ptr script args} {
        variable ptr_to_cmd; variable signal_trace; variable error_monitor
        if {![info exists ptr_to_cmd($ptr)]} {
            if {[info commands $ptr] ne "" && [catch {$ptr pointer} p] == 0} {
                set ptr $p
            } else {
                puts "Warning: signal for unknown pointer $ptr"
                return ""
            }
        }
        set cmd $ptr_to_cmd($ptr)
        set type [$cmd type]
        
        # Determine signal name if possible (heuristic)
        set signal_name "unknown"
        if {[info exists ::gcl::active_signals($ptr,$script)]} {
            set signal_name [lindex $::gcl::active_signals($ptr,$script) 0]
        }

        if {$signal_trace} {
            puts "TRACE: Signal '$signal_name' on $cmd ($type) -> $script"
        }

        set root 0
        if {[lsearch -exact {selectionModel listStore customFilter customSorter multiSorter} $type] == -1} {
            if {[catch {gtk_ffi::get_type_name $ptr} gtype_name] == 0} {
                if {[string match "Gtk*" $gtype_name] && [lsearch -exact {GtkSingleSelection GtkMultiSelection GtkNoSelection GtkStringList GtkFilter GtkSorter GtkCustomFilter GtkCustomSorter GtkMultiSorter} $gtype_name] == -1} {
                    set root [gtk_ffi::call gtk_widget_get_root pointer pointer $ptr]
                }
            }
        }
        set root_cmd ""
        if {[info exists ptr_to_cmd($root)]} { set root_cmd $ptr_to_cmd($root) }

        set map [list %P $ptr %w $root_cmd %T $root_cmd]
        
        if {[info commands $cmd] ne ""} {
            lappend map %W $cmd
            set val ""
            if {[catch { set val [$cmd cget -value] }]} {
                if {[catch { set val [$cmd cget -active] }]} {
                    catch { set val [$cmd cget -text] }
                }
            }
            if {$type eq "selectionModel"} { set val [$cmd getSelection] }
            if {$val eq "" && [lsearch -exact {entry searchEntry text} $type] == -1} { set val "0" }
            lappend map %v $val; lappend map %d [$cmd cget -data]
        } else {
            lappend map %W $cmd %v 0 %d ""
        }
        
        set i 0; foreach arg $args { lappend map "%$i" $arg; incr i }
        set final_script [string map $map $script]
        
        set status [catch {uplevel #0 $final_script} err opts]
        if {$status != 0 && $status != 2} {
            if {$error_monitor} {
                puts "===================================================="
                puts "ERROR in signal callback ($cmd / $signal_name)"
                puts "Script: $final_script"
                puts "Error: $err"
                puts "Traceback: [dict get $opts -errorinfo]"
                puts "===================================================="
            }
            return ""
        }
        return $err
    }


    ## @brief Translates a Gcl-style position string to a GtkTextIter.
    proc posToIter {buf_ptr pos iter_ptr} {
        if {$pos eq "end"} {
            gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf_ptr pointer $iter_ptr
        } elseif {$pos eq "insert"} {
            set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf_ptr]
            gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
        } elseif {$pos eq "selection_bound"} {
            set mark [gtk_ffi::call gtk_text_buffer_get_selection_bound pointer pointer $buf_ptr]
            gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
        } elseif {[regexp {^([0-9]+)\.([0-9]+)$} $pos -> line char]} {
            gtk_ffi::call gtk_text_buffer_get_iter_at_line_offset void pointer $buf_ptr pointer $iter_ptr int $line int $char
        } else {
            set mark [gtk_ffi::call gtk_text_buffer_get_mark pointer pointer $buf_ptr string $pos]
            if {$mark != 0} {
                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
            } else {
                return 0
            }
        }
        return 1
    }

    proc create_default_tags {ptr} {
        variable default_tag_data
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        set table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer $buf]
        foreach {name props} $default_tag_data {
            set tag [gtk_ffi::call gtk_text_tag_new pointer string $name]
            foreach {prop type val} $props {
                gtk_ffi::set_property $tag $prop $type $val
            }
            gtk_ffi::call gtk_text_tag_table_add void pointer $table pointer $tag
        }
    }

    proc insertMarkup {ptr markup pos} {
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        set active_tags {}; set i 0; set len [string length $markup]
        gtk_ffi::call gtk_text_buffer_begin_user_action void pointer $buf
        while {$i < $len} {
            set next_lt [string first "<" $markup $i]
            if {$next_lt == -1} { set next_lt $len }
            if {$next_lt > $i} {
                set text [string range $markup $i [expr {$next_lt - 1}]]
                set text [string map {&lt; < &gt; > &amp; & &quot; \" &#39; '} $text]
                set iter [gcl::malloc 80]
                if {[gcl::posToIter $buf $pos $iter]} {
                    set start_mark [gtk_ffi::call gtk_text_buffer_create_mark pointer pointer $buf string "tmp_m_start" pointer $iter bool 1]
                    gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $text int -1
                    if {[llength $active_tags] > 0} {
                        set end_iter [gcl::malloc 80]
                        gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $start_mark
                        gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $end_iter pointer [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
                        foreach t $active_tags {
                            gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string $t pointer $iter pointer $end_iter
                        }
                        gcl::free $end_iter
                    }
                    gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer $start_mark
                }
                gcl::free $iter
                set i $next_lt
            }
            if {$i >= $len} break
            set next_gt [string first ">" $markup $i]
            if {$next_gt == -1} { set i $len; break }
            set tag [string range $markup $i $next_gt]
            if {[string index $tag 1] eq "/"} {
                set tags_to_close [string range $tag 2 end-1]
                if {$tags_to_close eq "span"} {
                    set found -1
                    for {set k [expr {[llength $active_tags] - 1}]} {$k >= 0} {incr k -1} {
                        if {[string match "<span*" [lindex $active_tags $k]]} { set found $k; break }
                    }
                    if {$found != -1} { set active_tags [lreplace $active_tags $found $found] }
                } else {
                    set full_tag_name "<$tags_to_close>"
                    set found [lsearch -exact $active_tags $full_tag_name]
                    if {$found != -1} { set active_tags [lreplace $active_tags $found $found] }
                }
            } else {
                lappend active_tags $tag
            }
            set i [expr {$next_gt + 1}]
        }
        gtk_ffi::call gtk_text_buffer_end_user_action void pointer $buf
    }

    proc is_text_widget {type} {
        return [expr {$type eq "text" || $type eq "sourceView"}]
    }

    # --- Utility Logic ---
    proc get_ptr {val} {
        if {[info commands $val] ne "" && [catch {$val pointer} ptr] == 0} { return $ptr }
        return $val
    }

    proc new_id {prefix} {
        variable widget_count
        return "gcl_${prefix}[incr widget_count]"
    }

    proc get_id {ptr} {
        variable ptr_to_cmd
        if {[info exists ptr_to_cmd($ptr)]} { return [string trimleft $ptr_to_cmd($ptr) ":"] }
        return "obj_[expr {$ptr + 0}]"
    }

    proc _track_rename {ptr old new op} {
        variable ptr_to_cmd
        if {$new ne ""} {
            # puts "[Gtk4Tcl] Tracking rename: $ptr ($old -> $new)"
            set ptr_to_cmd($ptr) $new
        }
    }

    proc signalEmit {wid signal args} {
        set ptr [get_ptr $wid]
        gtk_ffi::call g_signal_emit_by_name void pointer $ptr string $signal {*}$args
    }

    proc assets {args} {
        variable assetsPath
        set len [llength $args]
        if {$len == 0} { return $assetsPath }
        set cmd [lindex $args 0]
        if {$cmd eq "set"} {
            foreach {key value} [lrange $args 1 end] { dict set assetsPath $key $value }
            return $assetsPath
        }
        if {$len == 2 && [dict exists $assetsPath $cmd]} {
            return [file join [dict get $assetsPath $cmd] [lindex $args 1]]
        }
        if {$len == 1 && [dict exists $assetsPath $cmd]} {
            return [dict get $assetsPath $cmd]
        }
        return -code error "Invalid asset call: $args"
    }

    proc _align_to_int {val} {
        ::switch -exact -- $val {
            fill { return 0 }
            start - left { return 1 }
            end - right { return 2 }
            center { return 3 }
            baseline { return 4 }
            default { return $val }
        }
    }

    # --- Trace and Callback Helpers ---
    proc entry_var_trace {ptr name1 name2 op} {
        if {[info exists ::gcl::entry_updating($ptr)]} { return }
        set val [set ::$name1]
        gtk_ffi::call gtk_editable_set_text void pointer $ptr string $val
    }
    proc label_var_trace {ptr name1 name2 op} {
        if {[info exists ::gcl::label_updating($ptr)]} { return }
        set val [set ::$name1]
        gtk_ffi::set_property $ptr "label" string $val
    }
    proc entry_changed_cb {var_name cmd_name args} {
        set ptr [$cmd_name pointer]
        if {[info exists ::gcl::entry_updating($ptr)]} { return }
        set text [gtk_ffi::call gtk_editable_get_text string pointer $ptr]
        set ::gcl::entry_updating($ptr) 1
        set ::$var_name $text
        unset ::gcl::entry_updating($ptr)
    }
    proc combo_var_trace {ptr name1 name2 op} {
        if {[info exists ::gcl::combo_updating($ptr)]} { return }
        set val [set ::$name1]
        gtk_ffi::call gtk_combo_box_set_active void pointer $ptr int $val
    }
    proc combo_changed_cb {var_name cmd_name args} {
        set ptr [$cmd_name pointer]
        if {[info exists ::gcl::combo_updating($ptr)]} { return }
        set idx [gtk_ffi::call gtk_combo_box_get_active int pointer $ptr]
        set ::gcl::combo_updating($ptr) 1
        set ::$var_name $idx
        unset ::gcl::combo_updating($ptr)
    }
    proc check_var_trace {ptr name1 name2 op} {
        set varname $name1
        if {$name2 ne ""} { append varname ($name2) }
        if {[info exists ::$varname]} {
            set val [set ::$varname]
            set is_on [expr {$val eq $::gcl::check_on($ptr)}]
            gtk_ffi::set_property $ptr "active" bool $is_on
        }
    }
    proc check_toggled_cb {var_name cmd_name args} {
        set ptr [$cmd_name pointer]
        set is_active [gtk_ffi::get_property $ptr "active" bool]
        set val [expr {$is_active ? $::gcl::check_on($ptr) : $::gcl::check_off($ptr)}]
        trace remove variable ::$varname write [list gcl::check_var_trace $ptr]
        set ::$varname $val
        trace add variable ::$varname write [list gcl::check_var_trace $ptr]
    }

    # --- Core Lifecycle ---
    proc init {} { 
        gtk_ffi::call gtk_init void 

        # Try loading WebKitGTK for webView support
        foreach lib {libwebkitgtk-6.0.so.4 libwebkit2gtk-4.1.so.0} {
            if {![catch {gtk_ffi::dlopen $lib}]} { break }
        }

        # Load GtkSourceView
        if {![catch {gtk_ffi::dlopen libgtksourceview-5.so.0}]} {
            set lm [gtk_ffi::call gtk_source_language_manager_get_default pointer]
            set local_lang [file normalize [file join [file dirname [info script]] .. resources languages]]
            catch { gtk_ffi::call gtk_source_language_manager_append_search_path void pointer $lm string $local_lang }
        }

        # Load and init GStreamer for multimedia
        if {![catch {gtk_ffi::dlopen libgstreamer-1.0.so.0}]} {
            gtk_ffi::call gst_init void pointer 0 pointer 0
        }

        # Load OpenGL support
        foreach lib {libepoxy.so.0 libGL.so.1 libGL.so} {
            if {![catch {gtk_ffi::dlopen $lib}]} { break }
        }

        # Define common GL constants in gcl::const namespace
        namespace eval const {
            variable COLOR_BUFFER_BIT 0x00004000
            variable DEPTH_BUFFER_BIT 0x00000100
            variable STENCIL_BUFFER_BIT 0x00000400
            variable TRIANGLES 0x0004
            variable TRIANGLE_STRIP 0x0005
            variable TRIANGLE_FAN 0x0006
            variable QUADS 0x0007
            variable QUAD_STRIP 0x0008
            variable DEPTH_TEST 0x0B71
            variable LIGHTING 0x0B50
            variable LIGHT0 0x4000
            variable POSITION 0x1203
            variable DIFFUSE 0x1201
            variable SPECULAR 0x1202
            variable SHININESS 0x1203
            variable SMOOTH 0x1D01
            variable FLAT 0x1D00
            variable PROJECTION 0x1701
            variable MODELVIEW 0x1700
            variable FRONT 0x0404
            variable AMBIENT_AND_DIFFUSE 0x1602
            variable NORMALIZE 0x0BA1
            variable CULL_FACE 0x0B44
            variable VERTEX_SHADER 0x8B31
            variable FRAGMENT_SHADER 0x8B30
            variable ARRAY_BUFFER 0x8892
            variable ELEMENT_ARRAY_BUFFER 0x8893
            variable STATIC_DRAW 0x88E4
            variable FLOAT 0x1406
            variable UNSIGNED_SHORT 0x1403
            variable COMPILE_STATUS 0x8B81
            variable LINK_STATUS 0x8B82
            variable TEXTURE_2D 0x0DE1
            variable TEXTURE_WRAP_S 0x2802
            variable TEXTURE_WRAP_T 0x2803
            variable TEXTURE_MIN_FILTER 0x2801
            variable TEXTURE_MAG_FILTER 0x2800
            variable REPEAT 0x2901
            variable NEAREST 0x2600
            variable LINEAR 0x2601
            variable RGBA 0x1908
            variable UNSIGNED_BYTE 0x1401
            variable BLEND 0x0BE2
            variable SRC_ALPHA 0x0302
            variable ONE_MINUS_SRC_ALPHA 0x0303
            
            # Common GTK constants (exported with GTK_ prefix)
            variable ORIENTATION_HORIZONTAL 0
            variable ORIENTATION_VERTICAL 1
            variable ALIGN_FILL 0
            variable ALIGN_START 1
            variable ALIGN_END 2
            variable ALIGN_CENTER 3
            variable POLICY_ALWAYS 0
            variable POLICY_AUTOMATIC 1
            variable POLICY_NEVER 2
            variable POS_LEFT 0
            variable POS_RIGHT 1
            variable POS_TOP 2
            variable POS_BOTTOM 3
        }
        
        # Legacy support: export to global namespace
        export_constants GL_
        export_constants GTK_

        gcl::_process_events
        gtk_ffi::set_main_loop
    }

    ## @brief Exports namespaced constants to the global namespace.
    proc export_constants {{prefix ""}} {
        foreach var [info vars ::gcl::const::*] {
            set name [namespace tail $var]
            set ::${prefix}${name} [set $var]
        }
    }

    proc mainLoop {} {
        if {![info exists ::gcl::loop_started]} {
            set ::gcl::loop_started 1
            vwait forever
        }
    }
    proc _process_events {} {
        while {[gtk_ffi::call g_main_context_iteration int pointer 0 int 0]} {}
        after 10 gcl::_process_events
    }
    # --- Application Lifecycle ---
    variable shutdown_scripts {}
    
    ## @brief Registers a script to be run on application shutdown.
    proc on_shutdown {script} {
        variable shutdown_scripts
        lappend shutdown_scripts $script
    }

    ## @brief Performs a graceful shutdown and exits the application.
    proc exit {{code 0}} {
        variable shutdown_scripts
        foreach script $shutdown_scripts {
            if {[catch {uplevel #0 $script} err]} {
                puts stderr "Error in shutdown script: $err"
            }
        }
        ::exit $code
    }

    proc update {args} {
        while {[gtk_ffi::call g_main_context_iteration bool pointer 0 bool 0]} {}
    }

    ## @brief Toggles signal tracing for debugging.
    proc signalTrace {{val ""}} {
        variable signal_trace
        if {$val ne ""} { set signal_trace $val }
        return $signal_trace
    }

    ## @brief Toggles the automatic error monitor for signal callbacks.
    proc errorMonitor {{val ""}} {
        variable error_monitor
        if {$val ne ""} { set error_monitor $val }
        return $error_monitor
    }

    # --- Additional Core Functions ---
    proc version {{flag "-all"}} {
        variable LIBRARY_VERSION
        set major [gtk_ffi::call gtk_get_major_version int]; set minor [gtk_ffi::call gtk_get_minor_version int]; set micro [gtk_ffi::call gtk_get_micro_version int]; set gtk_v "$major.$minor.$micro"
        set display [gtk_ffi::call gdk_display_get_default pointer]; set backend "unknown"
        if {$display != 0} { set backend_name [gtk_ffi::call gdk_display_get_name string pointer $display]; set backend_type [gtk_ffi::get_type_name $display]; set backend "$backend_type ($backend_name)" }
        
        set ffi_info [gtk_ffi::version]
        set ffi_v [dict get $ffi_info ffi_bridge]
        set gtk_c [dict get $ffi_info gtk_compiled]

        ::switch -- $flag {
            "-library" { return $LIBRARY_VERSION }
            "-gtk"     { return $gtk_v }
            "-backend" { return $backend }
            "-ffi"     { return $ffi_v }
            "-compiled" { return $gtk_c }
            "-all" - default { 
                return [list library $LIBRARY_VERSION gtk_runtime $gtk_v gtk_compiled $gtk_c ffi_bridge $ffi_v backend $backend] 
            }
        }
    }

    proc monitors {{flag ""}} {
        set disp [gtk_ffi::call gdk_display_get_default pointer]; if {$disp == 0} { return 0 }
        set monitors [gtk_ffi::call gdk_display_get_monitors pointer pointer $disp]; set count [gtk_ffi::call g_list_model_get_n_items int pointer $monitors]
        if {$flag eq "-info"} {
            set res {}
            for {set i 0} {$i < $count} {incr i} {
                set monitor [gtk_ffi::call g_list_model_get_item pointer pointer $monitors int $i]
                lappend res [list id $i geometry [gtk_ffi::monitor_geometry $monitor] manufacturer [gtk_ffi::call gdk_monitor_get_manufacturer string pointer $monitor] model [gtk_ffi::call gdk_monitor_get_model string pointer $monitor] refresh [gtk_ffi::call gdk_monitor_get_refresh_rate int pointer $monitor] scale [gtk_ffi::call gdk_monitor_get_scale_factor int pointer $monitor]]
                gtk_ffi::call g_object_unref void pointer $monitor
            }
            return $res
        }
        return $count
    }
    proc x11_move {ptr x y} {
        set gdisplay [gtk_ffi::call gtk_widget_get_display pointer pointer $ptr]; set native [gtk_ffi::call gtk_widget_get_native pointer pointer $ptr]; if {$native == 0} { return }
        set surface [gtk_ffi::call gtk_native_get_surface pointer pointer $native]; if {$surface == 0} { return }
        if {[catch {set xid [gtk_ffi::call gdk_x11_surface_get_xid ulong pointer $surface]}]} { return }
        if {$xid != 0} {
            set xdisplay [gtk_ffi::call XOpenDisplay pointer pointer 0]
            if {$xdisplay != 0} { gtk_ffi::call XMoveWindow void pointer $xdisplay ulong $xid int $x int $y; gtk_ffi::call XFlush void pointer $xdisplay; gtk_ffi::call XCloseDisplay void pointer $xdisplay }
        }
    }
    proc apply_css {ptr css} {
        if {![string match "*\{*" $css]} { 
            set node [gtk_ffi::call gtk_widget_get_css_name string pointer $ptr]
            set css "$node { $css }" 
        }
        set ::gcl::widget_css($ptr) $css
        set provider [gtk_ffi::call gtk_css_provider_new pointer]
        if {$provider == 0} { return }
        gtk_ffi::call gtk_css_provider_load_from_string void pointer $provider string $css
        set context [gtk_ffi::call gtk_widget_get_style_context pointer pointer $ptr]
        if {$context != 0} {
            gtk_ffi::call gtk_style_context_add_provider void pointer $context pointer $provider int 600
        }
        gtk_ffi::call g_object_unref void pointer $provider
    }

    variable global_css_provider 0
    proc apply_global_css {css} {
        variable global_css_provider
        set display [gtk_ffi::call gdk_display_get_default pointer]
        if {$display != 0 && $global_css_provider != 0} {
            gtk_ffi::call gtk_style_context_remove_provider_for_display void pointer $display pointer $global_css_provider
            gtk_ffi::call g_object_unref void pointer $global_css_provider
            set global_css_provider 0
        }
        set provider [gtk_ffi::call gtk_css_provider_new pointer]
        gtk_ffi::call gtk_css_provider_load_from_data void pointer $provider string $css int -1
        if {$display != 0} {
            gtk_ffi::call gtk_style_context_add_provider_for_display void pointer $display pointer $provider int 600
            set global_css_provider $provider
        } else {
            gtk_ffi::call g_object_unref void pointer $provider
        }
    }
    proc css {sub args} {
        variable options; variable blueprints
        if {$sub eq "set"} {
            set wid [lindex $args 0]; set opts [lrange $args 1 end]; set ptr [gcl::get_ptr $wid]
            foreach {opt val} $opts {
                if {$opt eq "-data"} { gcl::apply_css $ptr $val } elseif {$opt eq "-cssFile"} {
                    if {[file exists $val]} { set f [open $val r]; set css [read $f]; close $f; gcl::apply_css $ptr $css } else { error "CSS file not found: $val" }
                } else { error "Unknown option: $opt. Expected -data or -cssFile" }
            }
            return
        }
        if {$sub eq "node"} { set wid [lindex $args 0]; set ptr [gcl::get_ptr $wid]; return [gtk_ffi::call gtk_widget_get_css_name string pointer $ptr] }
        if {$sub eq "blueprint"} { set type [lindex $args 0]; if {[info exists blueprints($type)]} { return $blueprints($type) }; return "$type \{ \}" }
        set type $sub; if {[info commands $sub] ne "" && [catch {$sub type} t] == 0} { set type $t }
        if {[info exists options($type)]} {
            set res {}
            dict for {opt val} $options($type) { if {[string match "special css_*" [lindex $val 0] ] || [lindex $val 0] eq "special" && [string match "css_*" [lindex $val 1]]} { lappend res $opt } }
            return [lsort $res]
        }
        error "Unknown CSS subcommand or widget type: $sub"
    }
    proc introspect {type args} {
        variable commands; variable options; variable descriptions; variable subCommands
        set sub [lindex $args 0]
        if {$sub eq "commands"} { set res $commands(universal); if {[info exists commands($type)]} { return [lsort -unique [concat $res $commands($type)]] }; return [lsort -unique $res] }
        if {$sub eq "options"} { if {[info exists options($type)]} { return [lsort [dict keys $options($type)]] }; return {} }
        if {$sub eq "description"} { if {[info exists descriptions($type)]} { return $descriptions($type) }; return "No description available for $type." }
        if {[info exists subCommands($type,$sub)]} {
            set sub_sub [lindex $args 1]
            if {$sub_sub eq "cmds"} { return $subCommands($type,$sub) }
            if {$sub_sub eq "options"} {
                set type_map [dict create tag textTag mark textMark]
                if {[dict exists $type_map $sub]} { set target [dict get $type_map $sub]; return [lsort [dict keys $options($target)]] }
            }
        }
        error "Unknown command or option: $args"
    }
    proc deprecate {name alternative} {
        variable deprecation_list
        if {[lsearch -exact $deprecation_list $name] == -1} { puts stderr "Gtk4Tcl DEPRECATION: '$name' is deprecated. Use '$alternative' instead."; lappend deprecation_list $name }
    }
    proc widgets {{type ""}} {
        variable options; variable type_to_cmds
        if {$type eq ""} { return [lsort [array names options]] }
        if {[info exists type_to_cmds($type)]} { return $type_to_cmds($type) }
        return {}
    }
    proc commands {} { set res {init mainLoop widgets update dialog signalEmit commands monitors version}; return [lsort [concat $res [widgets]]] }
    proc dialog {args} {
        set text ""; set child ""; set title "Dialog"; foreach {o v} $args { if {$o eq "-text"} { set text $v } ; if {$o eq "-child"} { set child $v }; if {$o eq "-title"} { set title $v } }
        set win [window -title $title -setSize 0.1]; set outer [box -orientation vertical -spacing 15 -style "box { padding: 20px; }"]
        if {$child ne ""} { $outer add $child -expand 1 -fill 1 } elseif {$text ne ""} { set lbl [label -text $text -wrap 1]; $outer add $lbl } else { set lbl [label -text "Message" -wrap 1]; $outer add $lbl }
        set btn [button -text "OK" -onClicked "$win destroy"]; $outer add $btn; $win configure -child $outer; $win show; return $win
    }
    proc selection {} { return "" }
    proc malloc {size} { return [gtk_ffi::malloc $size] }
    proc free {ptr} { gtk_ffi::free $ptr }
    proc peek {ptr offset type} { return [gtk_ffi::peek $ptr $offset $type] }
    proc poke {ptr offset type value} { gtk_ffi::memset $ptr $offset $type $value }
    proc floatArray {list} {
        set len [llength $list]
        set ptr [gtk_ffi::malloc [expr {$len * 4}]]
        set i 0
        foreach v $list {
            if {[string is double -strict $v]} {
                gtk_ffi::memset $ptr [expr {$i * 4}] float $v
            }
            incr i
        }
        return $ptr
    }
    proc shortArray {list} {
        set len [llength $list]
        set ptr [gtk_ffi::malloc [expr {$len * 2}]]
        set i 0
        foreach v $list {
            gtk_ffi::memset $ptr [expr {$i * 2}] short [expr {int($v)}]
            incr i
        }
        return $ptr
    }
    
    # --- OpenGL Helpers ---
    proc glClearColor {r g b a} { gtk_ffi::call glClearColor void float $r float $g float $b float $a }
    proc glClear {mask} { gtk_ffi::call glClear void uint $mask }
    proc glFlush {} { gtk_ffi::call glFlush void }
    
    # Modern GL (Shaders)
    proc glCreateShader {type} { return [gtk_ffi::call glCreateShader uint uint $type] }
    proc glShaderSource {shader source} {
        set sptr [gtk_ffi::call g_strdup pointer string $source]
        set ptrptr [gcl::malloc 8]
        gtk_ffi::memset $ptrptr 0 pointer $sptr
        gtk_ffi::call glShaderSource void uint $shader int 1 pointer $ptrptr pointer 0
        gcl::free $ptrptr
        # Note: sptr is leaked for now to be safe, but ideally g_free it after compile
    }
    proc glCompileShader {shader} { gtk_ffi::call glCompileShader void uint $shader }
    proc glGetShaderiv {shader prop ptr} { gtk_ffi::call glGetShaderiv void uint $shader uint $prop pointer $ptr }
    proc glGetProgramiv {program prop ptr} { gtk_ffi::call glGetProgramiv void uint $program uint $prop pointer $ptr }
    proc glCreateProgram {} { return [gtk_ffi::call glCreateProgram uint] }
    proc glAttachShader {program shader} { gtk_ffi::call glAttachShader void uint $program uint $shader }
    proc glLinkProgram {program} { gtk_ffi::call glLinkProgram void uint $program }
    proc glUseProgram {program} { gtk_ffi::call glUseProgram void uint $program }
    
    # Buffers
    proc glGenBuffers {n ptr} { gtk_ffi::call glGenBuffers void int $n pointer $ptr }
    proc glBindBuffer {target buffer} { gtk_ffi::call glBindBuffer void uint $target uint $buffer }
    proc glBufferData {target size data usage} { gtk_ffi::call glBufferData void uint $target long $size pointer $data uint $usage }
    
    # Vertex Attributes
    proc glEnableVertexAttribArray {index} { gtk_ffi::call glEnableVertexAttribArray void uint $index }
    proc glVertexAttribPointer {index size type normalized stride pointer} { gtk_ffi::call glVertexAttribPointer void uint $index int $size uint $type bool $normalized int $stride pointer $pointer }
    proc glGetAttribLocation {program name} { return [gtk_ffi::call glGetAttribLocation int uint $program string $name] }
    
    # Drawing
    proc glDrawArrays {mode first count} { gtk_ffi::call glDrawArrays void uint $mode int $first int $count }
    proc glDrawElements {mode count type indices} { gtk_ffi::call glDrawElements void uint $mode int $count uint $type pointer $indices }
    
    # Uniforms
    proc glGetUniformLocation {program name} { return [gtk_ffi::call glGetUniformLocation int uint $program string $name] }
    proc glUniform4f {loc v0 v1 v2 v3} { gtk_ffi::call glUniform4f void int $loc float $v0 float $v1 float $v2 float $v3 }
    proc glUniform3f {loc v0 v1 v2} { gtk_ffi::call glUniform3f void int $loc float $v0 float $v1 float $v2 }
    
    # States & Capability
    proc glEnable {cap} { gtk_ffi::call glEnable void uint $cap }
    proc glDisable {cap} { gtk_ffi::call glDisable void uint $cap }
    proc glGetError {} { return [gtk_ffi::call glGetError uint] }
    proc glDepthFunc {func} { gtk_ffi::call glDepthFunc void uint $func }
    proc glCullFace {mode} { gtk_ffi::call glCullFace void uint $mode }

    # VAOs
    proc glGenVertexArrays {n ptr} { gtk_ffi::call glGenVertexArrays void int $n pointer $ptr }
    proc glBindVertexArray {vao} { gtk_ffi::call glBindVertexArray void uint $vao }
    proc glDeleteVertexArrays {n ptr} { gtk_ffi::call glDeleteVertexArrays void int $n pointer $ptr }

    # Clean up
    proc glDeleteBuffers {n ptr} { gtk_ffi::call glDeleteBuffers void int $n pointer $ptr }
    proc glDeleteProgram {program} { gtk_ffi::call glDeleteProgram void uint $program }
    proc glDeleteShader {shader} { gtk_ffi::call glDeleteShader void uint $shader }
    
    # Transformation (Legacy but useful for reference)
    proc glPushMatrix {} { gtk_ffi::call glPushMatrix void }
    proc glPopMatrix {} { gtk_ffi::call glPopMatrix void }
    proc glRotatef {a x y z} { gtk_ffi::call glRotatef void float $a float $x float $y float $z }
    proc glTranslatef {x y z} { gtk_ffi::call glTranslatef void float $x float $y float $z }
    proc glScalef {x y z} { gtk_ffi::call glScalef void float $x float $y float $z }
    
    # Primitives (Legacy)
    proc glBegin {mode} { gtk_ffi::call glBegin void uint $mode }
    proc glEnd {} { gtk_ffi::call glEnd void }
    proc glVertex3f {x y z} { gtk_ffi::call glVertex3f void float $x float $y float $z }
    proc glNormal3f {x y z} { gtk_ffi::call glNormal3f void float $x float $y float $z }
    proc glColor3f {r g b} { gtk_ffi::call glColor3f void float $r float $g float $b }

    # Lighting & Materials
    proc glShadeModel {mode} { gtk_ffi::call glShadeModel void uint $mode }
    proc glLightfv {light prop valPtr} { gtk_ffi::call glLightfv void uint $light uint $prop pointer $valPtr }
    proc glMaterialfv {face prop valPtr} { gtk_ffi::call glMaterialfv void uint $face uint $prop pointer $valPtr }

    # Legacy Matrix management
    proc glMatrixMode {mode} { gtk_ffi::call glMatrixMode void uint $mode }
    proc glLoadIdentity {} { gtk_ffi::call glLoadIdentity void }
    proc glFrustum {l r b t n f} { gtk_ffi::call glFrustum void double $l double $r double $b double $t double $n double $f }

    # Legacy/Misc
    proc glViewport {x y w h} { gtk_ffi::call glViewport void int $x int $y int $w int $h }

    # --- 3D Math Helpers (Matrix 4x4) ---
    # These are used for modern GL pipelines where glRotate/glFrustum are missing.
    namespace eval math {
        proc identity {} { return {1.0 0.0 0.0 0.0  0.0 1.0 0.0 0.0  0.0 0.0 1.0 0.0  0.0 0.0 0.0 1.0} }
        proc translate {m x y z} {
            set t [identity]
            lset t 12 $x; lset t 13 $y; lset t 14 $z
            return [multiply $m $t]
        }
        proc scale {m x y z} {
            set s [identity]
            lset s 0 $x; lset s 5 $y; lset s 10 $z
            return [multiply $m $s]
        }
        proc rotate {m angle x y z} {
            set s [expr {sin($angle * 0.01745329)}]
            set c [expr {cos($angle * 0.01745329)}]
            set n [expr {sqrt($x*$x + $y*$y + $z*$z)}]
            if {$n == 0} { return $m }
            set x [expr {$x/$n}]; set y [expr {$y/$n}]; set z [expr {$z/$n}]
            set ic [expr {1.0 - $c}]
            set r [list \
                [expr {$c + $x*$x*$ic}] [expr {$y*$x*$ic + $z*$s}] [expr {$z*$x*$ic - $y*$s}] 0.0 \
                [expr {$x*$y*$ic - $z*$s}] [expr {$c + $y*$y*$ic}] [expr {$z*$y*$ic + $x*$s}] 0.0 \
                [expr {$x*$z*$ic + $y*$s}] [expr {$y*$z*$ic - $x*$s}] [expr {$c + $z*$z*$ic}] 0.0 \
                0.0 0.0 0.0 1.0 \
            ]
            return [multiply $m $r]
        }
        proc perspective {fovy aspect near far} {
            set f [expr {1.0 / tan($fovy * 0.0087266)}]
            set nf [expr {1.0 / ($near - $far)}]
            return [list \
                [expr {$f / $aspect}] 0.0 0.0 0.0 \
                0.0 $f 0.0 0.0 \
                0.0 0.0 [expr {($far + $near) * $nf}] -1.0 \
                0.0 0.0 [expr {(2.0 * $far * $near) * $nf}] 0.0 \
            ]
        }
        proc multiply {a b} {
            set res {0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0}
            for {set i 0} {$i < 4} {incr i} { ;# column
                for {set j 0} {$j < 4} {incr j} { ;# row
                    set sum 0.0
                    for {set k 0} {$k < 4} {incr k} {
                        # a[k,j] * b[i,k]
                        set va [lindex $a [expr {$k*4 + $j}]]
                        set vb [lindex $b [expr {$i*4 + $k}]]
                        set sum [expr {$sum + $va * $vb}]
                    }
                    lset res [expr {$i*4 + $j}] $sum
                }
            }
            return $res
        }
        proc ortho {left right bottom top near far} {
            set rl [expr {$right - $left}]; set tb [expr {$top - $bottom}]; set fn [expr {$far - $near}]
            return [list \
                [expr {2.0 / $rl}] 0.0 0.0 0.0 \
                0.0 [expr {2.0 / $tb}] 0.0 0.0 \
                0.0 0.0 [expr {-2.0 / $fn}] 0.0 \
                [expr {-($right + $left) / $rl}] [expr {-($top + $bottom) / $tb}] [expr {-($far + $near) / $fn}] 1.0 \
            ]
        }
        proc lookAt {eye center up} {
            set eyeX [lindex $eye 0]; set eyeY [lindex $eye 1]; set eyeZ [lindex $eye 2]
            set centerX [lindex $center 0]; set centerY [lindex $center 1]; set centerZ [lindex $center 2]
            set upX [lindex $up 0]; set upY [lindex $up 1]; set upZ [lindex $up 2]
            
            set fx [expr {$centerX - $eyeX}]; set fy [expr {$centerY - $eyeY}]; set fz [expr {$centerZ - $eyeZ}]
            set rlen [expr {sqrt($fx*$fx + $fy*$fy + $fz*$fz)}]
            set fx [expr {$fx/$rlen}]; set fy [expr {$fy/$rlen}]; set fz [expr {$fz/$rlen}]
            
            # Cross(f, up) -> s
            set sx [expr {$fy*$upZ - $fz*$upY}]; set sy [expr {$fz*$upX - $fx*$upZ}]; set sz [expr {$fx*$upY - $fy*$upX}]
            set rlen [expr {sqrt($sx*$sx + $sy*$sy + $sz*$sz)}]
            set sx [expr {$sx/$rlen}]; set sy [expr {$sy/$rlen}]; set sz [expr {$sz/$rlen}]
            
            # Cross(s, f) -> u
            set ux [expr {$sy*$fz - $sz*$fy}]; set uy [expr {$sz*$fx - $sx*$fz}]; set uz [expr {$sx*$fy - $sy*$fx}]
            
            return [list \
                $sx $ux [expr {-$fx}] 0.0 \
                $sy $uy [expr {-$fy}] 0.0 \
                $sz $uz [expr {-$fz}] 0.0 \
                [expr {-($sx*$eyeX + $sy*$eyeY + $sz*$eyeZ)}] [expr {-($ux*$eyeX + $uy*$eyeY + $uz*$eyeZ)}] [expr {$fx*$eyeX + $fy*$eyeY + $fz*$eyeZ}] 1.0 \
            ]
        }
        proc inverseTranspose {m} {
            # Compute inverse of 3x3 top-left and transpose it for normal matrix
            set a00 [lindex $m 0]; set a01 [lindex $m 1]; set a02 [lindex $m 2]
            set a10 [lindex $m 4]; set a11 [lindex $m 5]; set a12 [lindex $m 6]
            set a20 [lindex $m 8]; set a21 [lindex $m 9]; set a22 [lindex $m 10]
            
            set b01 [expr {$a22*$a11 - $a12*$a21}]; set b11 [expr {-$a22*$a10 + $a12*$a20}]; set b21 [expr {$a21*$a10 - $a11*$a20}]
            set det [expr {$a00*$b01 + $a01*$b11 + $a02*$b21}]
            if {$det == 0} { return {1 0 0  0 1 0  0 0 1} }
            set idet [expr {1.0 / $det}]
            
            return [list \
                [expr {$b01*$idet}] [expr {$b11*$idet}] [expr {$b21*$idet}] \
                [expr {(-$a22*$a01 + $a02*$a21)*$idet}] [expr {($a22*$a00 - $a02*$a20)*$idet}] [expr {(-$a21*$a00 + $a01*$a20)*$idet}] \
                [expr {($a12*$a01 - $a02*$a11)*$idet}] [expr {(-$a12*$a00 + $a02*$a10)*$idet}] [expr {($a11*$a00 - $a01*$a10)*$idet}] \
            ]
        }
        proc normalMatrix {m} { return [inverseTranspose $m] }
    }
    
    # Uniform upload helper
    proc glUniformMatrix4fv {loc count transpose matList} {
        set ptr [gcl::floatArray $matList]
        gtk_ffi::call glUniformMatrix4fv void int $loc int $count bool $transpose pointer $ptr
        gcl::free $ptr
    }
    proc glUniformMatrix3fv {loc count transpose matList} {
        set ptr [gcl::floatArray $matList]
        gtk_ffi::call glUniformMatrix3fv void int $loc int $count bool $transpose pointer $ptr
        gcl::free $ptr
    }

    # --- MVC & Builder Helpers ---
    proc builder {args} {
        set xml ""; set file ""; set expose 0; set connect 0; set prefix ""
        for {set i 0} {$i < [llength $args]} {incr i} {
            set opt [lindex $args $i]
            if {$opt eq "-xml"} { incr i; set xml [lindex $args $i] } \
            elseif {$opt eq "-file"} { incr i; set file [lindex $args $i] } \
            elseif {$opt eq "-expose"} { set expose 1 } \
            elseif {$opt eq "-connectSignals" || $opt eq "-connect"} { 
                set connect 1 
                if {$i + 1 < [llength $args] && ![string match "-*" [lindex $args [expr {$i + 1}]]]} {
                    incr i; set prefix [lindex $args $i]
                }
            } \
            else { set xml $opt }
        }
        if {$xml eq "" && $file eq "" && [llength $args] == 1} { set xml [lindex $args 0] }
        if {$file ne ""} { set f [open $file r]; set xml [read $f]; close $f }
        
        set ptr [gtk_ffi::call gtk_builder_new pointer]
        if {$connect} {
            gtk_ffi::builder_set_tcl_scope $ptr $prefix
        }
        set err_ptr [gcl::malloc 8]; # GError**
        gtk_ffi::call gtk_builder_add_from_string int pointer $ptr string $xml int -1 pointer $err_ptr
        gcl::free $err_ptr
        
        set objects [gtk_ffi::builder_get_objects $ptr]; set res_dict {}
        dict for {id obj_ptr} $objects {
            set cmd [_wrap_pointer $obj_ptr]
            dict set res_dict $id $cmd
            if {$expose} { interp alias {} ::$id {} $cmd }
        }
        return $res_dict
    }
    proc bind {var widget {script ""}} { _sync_binding $var $widget $script; trace add variable ::$var write [list gcl::_sync_binding_cb $widget $script] }
    proc _sync_binding_cb {widget script name1 name2 op} { set var $name1; if {$name2 ne ""} { set var "${name1}(${name2})" }; _sync_binding $var $widget $script }
    proc _sync_binding {var widget script} { if {![info exists ::$var]} { return }; $widget clear; foreach item [set ::$var] { if {$script ne ""} { set child [apply $script $item]; $widget add $child } else { $widget add [gcl::label -text $item -xalign 0] } } }
    proc defineWidget {name spec body} { 
        variable custom_widgets
        set custom_widgets($name,spec) $spec
        set custom_widgets($name,body) $body
        proc ::gcl::$name {args} [subst -nocommands { 
            set res [apply [list {args} {$body}] \$args]
            if {[llength \$res] == 2 && [info commands [lindex \$res 0]] ne ""} {
                set root [lindex \$res 0]
                set components [lindex \$res 1]
            } else {
                set root \$res
                set components {}
            }
            set ptr [\$root pointer]
            set ::gcl::custom_ptrs(\$ptr) $name
            set ::gcl::custom_components(\$ptr) \$components
            \$root configure {*}\$args
            return \$root 
        }] 
    }
    proc _wrap_pointer {ptr} {
        variable ptr_to_cmd; if {[info exists ptr_to_cmd($ptr)]} { return $ptr_to_cmd($ptr) }
        set typeName [gtk_ffi::get_type_name $ptr]; set gclType [string tolower [string range $typeName 3 end]]
        set map { textview text checkbutton checkButton togglebutton toggleButton combobox comboBox spinbutton spinButton progressbar progressBar scrolledwindow scrolledWindow colorbutton colorButton fontbutton fontButton linkbutton linkButton headerbar headerBar actionbar actionBar infobar infoBar searchbar searchBar searchentry searchEntry passwordentry passwordEntry levelbar levelBar stackswitcher stackSwitcher flowbox flowBox listbox listBox aspectframe aspectFrame popovermenubar menuBar }
        if {[dict exists $map $gclType]} { set gclType [dict get $map $gclType] }
        set prefix [string range $gclType 0 2]; set cmd [new_id $prefix]; create_widget_command $cmd $ptr $gclType; return $cmd
    }
    proc _cv_get_data {item_ptr} {
        if {$item_ptr == 0} { return "" }
        set type_name [gtk_ffi::get_type_name $item_ptr]
        set row_idx [gtk_ffi::call g_object_get_data int pointer $item_ptr string "gcl_index"]
        set store_ptr [gtk_ffi::call g_object_get_data pointer pointer $item_ptr string "gcl_store"]
        
        # Fallback for GtkStringObject if data was lost or not set
        if {$store_ptr == 0 && $type_name eq "GtkStringObject"} {
            set row_idx [gtk_ffi::call gtk_string_object_get_string string pointer $item_ptr]
            foreach k [array names ::gcl::model_data "*,$row_idx"] {
                return [set ::gcl::model_data($k)]
            }
        }

        # If it's a TreeListRow, we must unwrap it to get the original item
        if {$type_name eq "GtkTreeListRow"} {
            set unwrapped [gtk_ffi::call gtk_tree_list_row_get_item pointer pointer $item_ptr]
            if {$unwrapped != 0} { 
                set res [_cv_get_data $unwrapped]
                gtk_ffi::call g_object_unref void pointer $unwrapped
                return $res
            }
            return ""
        }
        
        set key [expr {$store_ptr + 0}]
        if {[info exists ::gcl::model_data($key,$row_idx)]} { 
            set res [set ::gcl::model_data($key,$row_idx)]
            return $res
        } else {
        }
        return ""
    }
    
    proc _cv_setup {script factory_ptr list_item_ptr} { 
        set item_cmd [gcl::new_id lit]
        gcl::create_widget_command $item_cmd $list_item_ptr listItem
        
        set map [list \$item $item_cmd %I $item_cmd]
        set script [string map $map $script]

        set status [catch {uplevel #0 $script} child_cmd options]
        if {$status != 0 && $status != 2} {
            puts "ERROR in setup: $child_cmd"
            return
        }
        if {$child_cmd eq ""} { return }
        
        set root_cmd $child_cmd
        set components {}
        if {[llength $child_cmd] == 2 && [info commands [lindex $child_cmd 0]] ne ""} {
            set root_cmd [lindex $child_cmd 0]
            set components [lindex $child_cmd 1]
        }

        set child_ptr [gcl::get_ptr $root_cmd]
        gtk_ffi::call gtk_list_item_set_child void pointer $list_item_ptr pointer $child_ptr
        set ::gcl::data_store($child_ptr) [list $root_cmd $components]
    }
    proc _cv_bind {cv_cmd script factory_ptr list_item_ptr} {
        set li_ptr [gcl::get_ptr $list_item_ptr]
        set item_obj [gtk_ffi::call gtk_list_item_get_item pointer pointer $li_ptr]
        if {$item_obj == 0} { return }
        
        set child_ptr [gtk_ffi::call gtk_list_item_get_child pointer pointer $li_ptr]
        if {$child_ptr == 0} { return }
        
        if {![info exists ::gcl::data_store($child_ptr)]} { return }
        lassign $::gcl::data_store($child_ptr) child_cmd components
        
        # Determine the correct item for the expander (%I) and the data (%v)
        set tree_row 0
        set type_name [gtk_ffi::get_type_name $item_obj]
        if {$type_name eq "GtkTreeListRow"} {
            set tree_row $item_obj
            set ::gcl::v [_cv_get_data $item_obj]
        } else {
            set ::gcl::v [_cv_get_data $item_obj]
        }
        
        # %i: ListItem, %I: TreeRow (or item), %v: data
        set map [list %W $child_cmd %c $cv_cmd %i $list_item_ptr %I [expr {$tree_row ? $tree_row : $item_obj}] %k [list $components]]
        set final_script [string map $map $script]
        uplevel #0 $final_script
    }
    proc _sync_columnview {cv_cmd var} {
        set ptr [gcl::get_ptr $cv_cmd]; set items [set ::$var]; set len [llength $items]; set sl [gtk_ffi::call gtk_string_list_new pointer pointer 0]
        for {set i 0} {$i < $len} {incr i} { gtk_ffi::call gtk_string_list_append void pointer $sl string "$i" }
        set sel [gtk_ffi::call gtk_single_selection_new pointer pointer $sl]; gtk_ffi::call gtk_column_view_set_model void pointer $ptr pointer $sel; gtk_ffi::call g_object_unref void pointer $sel; gtk_ffi::call g_object_unref void pointer $sl
    }
    proc _sync_columnview_trace {cv_cmd name1 name2 op} { set var $name1; if {$name2 ne ""} { set var "${name1}(${name2})" }; gcl::_sync_columnview $cv_cmd $var }
    proc file_dialog_complete {user_callback mode source res} {
        set gfile 0; if {$mode eq "open"} { set gfile [gtk_ffi::call gtk_file_dialog_open_finish pointer pointer $source pointer $res pointer 0] } elseif {$mode eq "save"} { set gfile [gtk_ffi::call gtk_file_dialog_save_finish pointer pointer $source pointer $res pointer 0] } elseif {$mode eq "selectFolder"} { set gfile [gtk_ffi::call gtk_file_dialog_select_folder_finish pointer pointer $source pointer $res pointer 0] }
        set path ""; if {$gfile != 0} { set path [gtk_ffi::call g_file_get_path string pointer $gfile]; gtk_ffi::call g_object_unref void pointer $gfile }
        if {$user_callback ne ""} { set cmd [string map [list %v $path] $user_callback]; if {[catch {uplevel #0 $cmd} err]} {} }
        return $path
    }
    proc registerAction {win_cmd name script} { set group [set ::${win_cmd}_group]; set action [gtk_ffi::call g_simple_action_new pointer string $name pointer 0]; gtk_ffi::call g_action_map_add_action void pointer $group pointer $action; gtk_ffi::signal_connect $action activate {pointer pointer} "gcl::signal_callback {$win_cmd} {$script}"; gtk_ffi::call g_object_unref void pointer $action }
    ## @brief Recursively cleans up Tcl commands for a widget and all its descendants.
    proc recursive_cleanup {ptr} {
        # Traverse children using GTK4 API
        set child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
        while {$child != 0} {
            recursive_cleanup $child
            set child [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $child]
        }
        
        # Cleanup Tcl side for this pointer
        if {[info exists ::gcl::ptr_to_cmd($ptr)]} {
            set cmd $::gcl::ptr_to_cmd($ptr)
            # Remove from all tracking maps
            unset -nocomplain ::gcl::ptr_to_cmd($ptr)
            unset -nocomplain ::gcl::ptr_to_type($ptr)
            # Delete the command
            if {[info commands ::$cmd] ne ""} {
                rename ::$cmd ""
            }
        }
    }
    proc is_widget_type {type} {
        if {[lsearch -exact {textTag textMark listStore filterListModel sortListModel selectionModel columnViewColumn customFilter stringSorter numericSorter fileDialog fileChooser} $type] != -1} {
            return 0
        }
        return 1
    }
}
# --- End of Module ---
