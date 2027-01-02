# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

namespace eval gcl {
    # --- Internal State Variables ---
    variable widget_count 0
    variable action_count 0
    variable data_store
    variable signal_handlers
    variable signal_scripts
    variable ptr_to_cmd
    variable entry_vars; variable label_vars; variable searchEntry_vars; variable combo_vars; variable check_vars; variable dropDown_vars
    variable entry_updating; variable label_updating; variable searchEntry_updating; variable combo_updating; variable dropDown_updating
    variable custom_widgets; variable custom_ptrs; variable custom_components; variable custom_draw_widgets; variable custom_draw_ptrs; variable custom_draw_state
    variable deprecation_list {}
    variable use_markup; variable use_markdown; variable dynamic_md_table
    variable tag_undo_stack; variable tag_redo_stack; variable tag_replaying
    variable tag_user_action_depth; variable tag_user_action_stack
    variable check_vars; variable check_on; variable check_off
    variable size_groups
    variable window_monitor; variable window_x; variable window_y
    variable loop_started
    variable cv_vars; variable flow_model; variable flow_bind_script; variable range_round
    variable widget_css
    variable widget_provider
    variable label_angle
    variable label_angle_provider
    variable class_selectors
    array set class_selectors {
        aboutDialog   window
        actionBar     actionbar
        actionButton  box.action-button
        aspectFrame   aspectframe
        audio         video
        box           box
        button        button
        calendar      calendar
        canvas        drawingarea
        centerBox     centerbox
        checkButton   checkbutton
        colorButton   colorbutton
        colorDialogButton colorbutton
        columnView    columnview
        comboBox      combobox
        dialog        window
        drawingArea   drawingarea
        dropDown      dropdown
        editableLabel editablelabel
        emojiChooser  popover
        entry         entry
        expander      expander
        flowBox       flowbox
        fontButton    fontbutton
        frame         frame
        glArea        glarea
        grid          grid
        gridView      gridview
        headerBar     headerbar
        image         image
        infoBar       infobar
        label         label
        levelBar      levelbar
        linkButton    button
        listBox       listbox
        listView      listview
        menu          popover
        menuBar       menubar
        menuButton    menubutton
        notebook      notebook
        overlay       overlay
        paned         paned
        passwordEntry entry
        picture       picture
        popover       popover
        progressBar   progressbar
        revealer      revealer
        scale         scale
        scrolledWindow scrolledwindow
        searchBar     searchbar
        searchEntry   entry
        separator     separator
        shortcutsWindow window
        sourceView    textview
        spinButton    spinbutton
        spinner       spinner
        stack         stack
        stackSwitcher stackswitcher
        switch        switch
        terminal      vte-terminal
        text          textview
        toggleButton  button
        treeExpander  treeexpander
        video         video
        webView       webview
        window        window
    }
    variable signal_trace 0
    variable error_monitor 1
    variable callback_warn_threshold 100
    
    # --- Token Escaping ---
    # Safely maps signal tokens while allowing '%%' to be escaped (bypassing the map).
    proc format_script {map_dict script} {
        set script [string map [list "%%" "\0"] $script]
        set script [string map $map_dict $script]
        return [string map [list "\0" "%"] $script]
    }

    # Safely evaluates a callback script by mapping tokens to namespace variables
    # referenced via command substitution [set ::gcl::cb_...] to prevent injection.
    proc eval_callback {script map_dict} {
        set script [string map [list "%%" "\0"] $script]
        set saved [list]
        set string_map [list]
        foreach {token val} $map_dict {
            set first_char [string index $token 0]
            if {$first_char eq "%" || $first_char eq "\$"} {
                set var_name [string range $token 1 end]
            } else {
                set var_name $token
            }
            set var "::gcl::cb_$var_name"
            if {[info exists $var]} {
                dict set saved $var [set $var]
            }
            set $var $val
            lappend string_map "\{$token\}" "\[set $var\]"
            lappend string_map $token "\[set $var\]"
        }
        set final_script [string map $string_map $script]
        set final_script [string map [list "\0" "%"] $final_script]


        set start_time [clock milliseconds]
        set status [catch {uplevel #0 $final_script} err opts]
        set elapsed [expr {[clock milliseconds] - $start_time}]
        variable callback_warn_threshold
        if {[info exists callback_warn_threshold] && $callback_warn_threshold > 0 && $elapsed > $callback_warn_threshold} {
            puts stderr "\[Gtk4Tcl Warning\] Callback execution exceeded threshold of ${callback_warn_threshold}ms (took ${elapsed}ms):"
            puts stderr "  Script: $script"
            puts stderr "  This blocks the GTK main event loop. Consider running long-running operations asynchronously (e.g. using 'after 0' or background threads)."
        }
        foreach {token val} $map_dict {
            set first_char [string index $token 0]
            if {$first_char eq "%" || $first_char eq "\$"} {
                set var_name [string range $token 1 end]
            } else {
                set var_name $token
            }
            set var "::gcl::cb_$var_name"
            if {[dict exists $saved $var]} {
                set $var [dict get $saved $var]
            } else {
                unset -nocomplain $var
            }
        }
        if {$status != 0 && $status != 2} {
            return -options $opts $err
        }
        return $err
    }


    # --- Platform & Native Library Helpers ---
    proc is_windows {} {
        return [expr {$::tcl_platform(platform) eq "windows"}]
    }

    proc temp_dir {{subdir ""}} {
        set base ""
        if {[info exists ::env(TEMP)] && $::env(TEMP) ne ""} {
            set base $::env(TEMP)
        } elseif {[info exists ::env(TMP)] && $::env(TMP) ne ""} {
            set base $::env(TMP)
        } else {
            set base "/tmp"
        }
        if {$subdir ne ""} {
            set path [file join $base $subdir]
            if {![file exists $path]} {
                file mkdir $path
            }
            return $path
        }
        return $base
    }

    proc load_native_lib {logical_name} {
        if {[is_windows]} {
            set lib_map {
                gtksourceview {libgtksourceview-5-0.dll}
                epoxy         {libepoxy-0.dll}
                spelling      {libspelling-1-2.dll libspelling-1-1.dll}
                enchant       {libenchant-2.dll libenchant-2-2.dll}
                rsvg          {librsvg-2-2.dll}
                webkit        {}
                gstreamer     {}
                vte           {}
            }
        } else {
            set lib_map {
                gtksourceview {libgtksourceview-5.so.0 libgtksourceview-5.so}
                epoxy         {libepoxy.so.0 libGL.so.1 libGL.so}
                spelling      {libspelling-1.so.1 libspelling-1.so}
                gtkspell3     {libgtkspell3-3.so.0 libgtkspell3-3.so}
                enchant       {libenchant-2.so.2 libenchant-2.so}
                rsvg          {librsvg-2.so.2 librsvg-2.so}
                webkit        {libwebkitgtk-6.0.so.4 libwebkitgtk-6.0.so}
                gstreamer     {libgstreamer-1.0.so.0}
                vte           {libvte-2.91-gtk4.so.0 libvte-2.91-gtk4.so libvte-2.91.so.0}
            }
        }
        if {![dict exists $lib_map $logical_name]} {
            return 0
        }
        foreach cand [dict get $lib_map $logical_name] {
            if {![catch {gtk_ffi::dlopen $cand}]} {
                return 1
            }
        }
        return 0
    }

    # --- Ghost Dispatcher (On-demand loading) ---
    variable _gcl_dir [file normalize [file dirname [info script]]]
    variable _module_loaded
    proc _load_module {module file cmd args} {
        variable _gcl_dir
        variable _module_loaded
        if {![info exists _module_loaded($module)]} {
            set path [file join $_gcl_dir $file]
            if {![file exists $path]} {
                error "Gtk4Tcl Error: Modular extension '$module' not found at $path. Please check your installation."
            }
            if {[catch {uplevel #0 [list source $path]} err]} {
                 error "Gtk4Tcl Error: Failed to load extension '$module' from $file: $err"
            }
            set _module_loaded($module) 1
        }
        if {$cmd eq ""} {
            return
        }
        # Final check: is the command now defined?
        if {[info commands $cmd] eq ""} {
             # Try qualifying with ::gcl:: if not already
             if {![string match "::*" $cmd] && ![string match "gcl::*" $cmd]} {
                 if {[info commands ::gcl::$cmd] ne ""} { set cmd ::gcl::$cmd }
             }
             
             # If still not found, check if the name passed was already gcl::something
             if {[info commands $cmd] eq "" && [info commands ::$cmd] ne ""} {
                 set cmd ::$cmd
             }

             if {[info commands $cmd] eq ""} {
                error "Gtk4Tcl Error: Command '$cmd' not found in loaded module '$module'. The extension may be corrupt or incompatible."
             }
        }
        return [uplevel 1 [list $cmd {*}$args]]
    }

    # GL Stubs
    foreach cmd {
        glArea glClear glClearColor glFlush glCreateShader glShaderSource glCompileShader
        glGetShaderiv glGetProgramiv glCreateProgram glAttachShader glLinkProgram glUseProgram
        glGenBuffers glBindBuffer glBufferData glEnableVertexAttribArray glVertexAttribPointer
        glGetAttribLocation glDrawArrays glDrawElements glGetUniformLocation glUniform1f
        glUniform2f glUniform3f glUniform4f glUniform1i glUniform2i glUniform3i glUniform4i
        glEnable glDisable glGetError glDepthFunc glCullFace glGenVertexArrays
        glBindVertexArray glDeleteVertexArrays glGenTextures glBindTexture
        glTexParameteri glTexImage2D glPixelStorei glBlendFunc
        glDeleteBuffers glDeleteProgram glDeleteShader
        glPushMatrix glPopMatrix glRotatef glTranslatef glScalef glBegin glEnd glVertex3f
        glNormal3f glColor3f glShadeModel glLightfv glMaterialfv glMatrixMode glLoadIdentity
        glFrustum glViewport glUniformMatrix4fv glUniformMatrix3fv
    } {
        proc $cmd {args} [subst -nocommands { return [gcl::_load_module gl Gtk4Tcl_GL.tcl ::gcl::$cmd {*}\$args] }]
    }

    # Math stubs
    namespace eval math {
        foreach cmd {
            identity translate scale rotate perspective multiply ortho lookAt
            inverseTranspose normalMatrix
        } {
            proc $cmd {args} [subst -nocommands { return [gcl::_load_module gl Gtk4Tcl_GL.tcl ::gcl::math::$cmd {*}\$args] }]
        }
    }

    # Media Stubs
    foreach cmd { video audio screenshot } {
        proc $cmd {args} [subst -nocommands { return [gcl::_load_module media Gtk4Tcl_Media.tcl ::gcl::$cmd {*}\$args] }]
    }

    # Web Stubs
    foreach cmd { webView add_message_handler evaluate_javascript evaluate_with_result register_uri_scheme uri_scheme_request_get_uri uri_scheme_request_get_path uri_scheme_request_get_scheme uri_scheme_request_get_web_view uri_scheme_request_finish enable_console_interception } {
        proc $cmd {args} [subst -nocommands { return [gcl::_load_module web Gtk4Tcl_Web.tcl ::gcl::$cmd {*}\$args] }]
    }

    # Source Stubs
    foreach cmd { sourceView sourceMap sourceSearchSettings sourceSearchContext sourceSearchContext_cmd } {
        proc $cmd {args} [subst -nocommands { return [gcl::_load_module source Gtk4Tcl_Source.tcl ::gcl::$cmd {*}\$args] }]
    }

    # KeyFile (INI) Stubs
    foreach cmd { keyFile } {
        proc $cmd {args} [subst -nocommands { return [gcl::_load_module keyfile Gtk4Tcl_KeyFile.tcl ::gcl::$cmd {*}\$args] }]
    }

    # Timer Stubs
    foreach cmd { timer } {
        proc $cmd {args} [subst -nocommands { return [gcl::_load_module timer Gtk4Tcl_Timer.tcl ::gcl::$cmd {*}\$args] }]
    }


    # Print Stubs
    foreach cmd { print_operation } {
        proc $cmd {args} [subst -nocommands { return [gcl::_load_module print Gtk4Tcl_Print.tcl ::gcl::$cmd {*}\$args] }]
    }

    # Canvas Stub
    foreach cmd { canvas } {
        proc $cmd {args} [subst -nocommands { return [gcl::_load_module canvas Gtk4Tcl_Canvas.tcl ::gcl::$cmd {*}\$args] }]
    }

    # Spellchecking Stubs
    set _spell_module [expr {[is_windows] ? "Gtk4Tcl_Spelling.tcl" : "Gtk4Tcl_Spell.tcl"}]
    foreach cmd {
        spell_init spell_check_word spell_suggest enable_spellchecking set_spell_underline get_spell_lang
    } {
        proc $cmd {args} [subst -nocommands { return [gcl::_load_module spell $_spell_module ::gcl::$cmd {*}\$args] }]
    }

    # Terminal Stubs
    foreach cmd { terminal } {
        proc $cmd {args} [subst -nocommands { return [gcl::_load_module terminal Gtk4Tcl_Terminal.tcl ::gcl::$cmd {*}\$args] }]
    }

    # --- Engine Logic ---

    variable warning_dialog_active 0
    variable suppress_warnings 0
    proc show_warning {msg} {
        variable warning_dialog_active
        variable suppress_warnings
        
        if {$suppress_warnings} { return }

        # Build context from the first frame outside of Gtk4Tcl
        set context ""
        set max [info frame]
        for {set i $max} {$i > 0} {incr i -1} {
            set fr [info frame $i]
            if {[dict exists $fr file]} {
                set f [dict get $fr file]
                if {![string match "Gtk4Tcl*" [file tail $f]]} {
                    set line [expr {[dict exists $fr line] ? [dict get $fr line] : "?"}]
                    set cmd [expr {[dict exists $fr cmd] ? [dict get $fr cmd] : "?"}]
                    set context "\n\nContext:\nScript: [file tail $f] (Line: $line)\nContent: $cmd"
                    break
                }
            }
        }
        
        set full_msg "${msg}${context}"

        # If another warning is currently active, wait for it to finish first
        while {$warning_dialog_active} {
            vwait ::gcl::warning_dialog_active
        }
        
        set warning_dialog_active 1
        
        set d [gtk_ffi::call gtk_alert_dialog_new pointer string "%s" string "Gtk4Tcl Warning"]
        gtk_ffi::call gtk_alert_dialog_set_detail void pointer $d string $full_msg
        
        set cb [gtk_ffi::get_async_cb]
        set data [gtk_ffi::new_async_data [list gcl::warning_dialog_closed $d]]
        set parent [find_parent_window]
        gtk_ffi::call gtk_alert_dialog_choose void pointer $d pointer $parent pointer 0 pointer $cb pointer $data
        
        # Block execution until the user clicks a button and the dialog closes
        vwait ::gcl::warning_dialog_active
    }
    
    proc warning_dialog_closed {d source res} {
        variable warning_dialog_active
        set err [gcl::malloc 8]
        catch { gtk_ffi::call gtk_alert_dialog_choose_finish int pointer $d pointer $res pointer $err }
        gcl::free $err
        gtk_ffi::call g_object_unref void pointer $d
        set warning_dialog_active 0
    }

    proc _paned_apply_position {cmd} {
        set ptr [$cmd pointer]
        if {[info exists ::gcl::paned_proportion($ptr)]} {
            set prop $::gcl::paned_proportion($ptr)
            set is_proportion 1
        } elseif {[info exists ::gcl::paned_position($ptr)]} {
            set prop $::gcl::paned_position($ptr)
            set is_proportion 0
        } else {
            return 0
        }
        set orient [gtk_ffi::call gtk_orientable_get_orientation int pointer $ptr]
        set size [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
        if {$orient == 0} { set size [gtk_ffi::call gtk_widget_get_width int pointer $ptr] }
        if {$size > 0} {
            if {$is_proportion} {
                if {$prop < 0.0} { set prop 0.0 }
                if {$prop > 1.0} { set prop 1.0 }
                set pos [expr {int($size * $prop)}]
            } else {
                if {$prop <= 1.0} {
                    set pos [expr {int($size * $prop)}]
                } else {
                    set pos [expr {int($prop)}]
                }
            }
            gtk_ffi::set_property $ptr "position" int $pos
            unset -nocomplain ::gcl::paned_tick($ptr)
            return 0
        }
        return 1
    }

    ## @brief Configures widget properties and signals with Property Verification.
    proc configure_widget {cmd_name ptr type opts} {
        variable options; variable policy_map; variable orientation_map; variable wrap_mode_map; variable data_store; variable signal_handlers; variable signal_scripts; variable widget_click_gesture
        set ptr [gcl::normalize_ptr $ptr]
        
        foreach {opt val} $opts {
            # --- Property Verification Requirement ---
            set is_known 0
            if {[is_widget_type $type]} {
                # Check universal options (common to all widgets)
                set common_opts {-tooltip -data -style -cssFile -canTarget -visible -sensitive -opacity -halign -valign -hexpand -vexpand -expand -name -widthRequest -heightRequest -width-request -height-request -width -height -defaultWidth -defaultHeight -default-width -default-height -styleClass -cssClasses -classes -margin -marginTop -marginBottom -marginStart -marginEnd -align -accessibleLabel -accessibleDescription -focusable -canFocus -focusOnClick -receivesDefault -justification -onButtonPress -onButtonRelease -onRightClick -onKeyPress -useMarkdown -onMotion -widthGroup -heightGroup}
                if {[lsearch -exact $common_opts $opt] != -1} {
                    set is_known 1
                } elseif {[info exists options($type)] && [dict exists $options($type) $opt]} {
                    set is_known 1
                }
            } else {
                # For non-widget types, we do not support common options except -data.
                # menuItem is a special non-widget type that also supports -tooltip.
                if {$opt eq "-data"} {
                    set is_known 1
                } elseif {$type eq "menuItem" && $opt eq "-tooltip"} {
                    set is_known 1
                } elseif {[info exists options($type)] && [dict exists $options($type) $opt]} {
                    set is_known 1
                }
            }
            if {!$is_known && [info exists ::gcl::custom_ptrs($ptr)]} {
                set customType $::gcl::custom_ptrs($ptr)
                if {[dict exists $::gcl::custom_widgets($customType,spec) $opt]} { set is_known 1 }
            }
            if {!$is_known && [info exists ::gcl::ptr_to_cmd($ptr)]} {
                set obj $::gcl::ptr_to_cmd($ptr)
                if {[info commands $obj] ne "" && [info object isa object $obj]} {
                    set target_name "set[string tolower [string trimleft $opt -]]"
                    foreach m [info object methods $obj -all] {
                        if {[string tolower $m] eq $target_name} {
                            set is_known 1
                            break
                        }
                    }
                }
            }

            if {!$is_known} {
                set msg "Warning: Unrecognized option '$opt' for widget type '$type'. Ignoring to prevent smearing."
                gcl::show_warning $msg
                continue
            }

            # --- Standard Processing ---
            if {$opt eq "-tooltip"} {
                if {[is_widget_type $type]} {
                    gtk_ffi::set_property $ptr "tooltip-markup" string $val
                    continue
                } elseif {$type eq "menuItem"} {
                    set v [gtk_ffi::call g_variant_new_string pointer string $val]
                    gtk_ffi::call g_menu_item_set_attribute_value void pointer $ptr string "tooltip" pointer $v
                    set data_store($ptr,$opt) $val
                    continue
                }
            }
            if {$opt eq "-data"} { set data_store($ptr) $val; continue }
            if {$opt eq "-style" && [is_widget_type $type]} { 
                set ::gcl::widget_css($ptr) $val
                gcl::apply_css $ptr $val
                continue 
            }
            if {$opt eq "-styleClass" && [is_widget_type $type]} { gtk_ffi::call gtk_widget_add_css_class void pointer $ptr string $val; continue }
            if {$opt eq "-cssClasses" || $opt eq "-classes"} {
                gtk_ffi::set_property $ptr "css-classes" strv $val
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
            if {($opt eq "-widthRequest" || $opt eq "-width-request" || $opt eq "-width" || $opt eq "-defaultWidth" || $opt eq "-default-width") && [is_widget_type $type]} {
                if {[gcl::is_window_type $type]} {
                    set h_ptr [gcl::malloc 4]
                    set w_ptr [gcl::malloc 4]
                    gtk_ffi::call gtk_window_get_default_size void pointer $ptr pointer $w_ptr pointer $h_ptr
                    set cur_h [gtk_ffi::peek $h_ptr 0 int]
                    gcl::free $w_ptr
                    gcl::free $h_ptr
                    gtk_ffi::call gtk_window_set_default_size void pointer $ptr int [expr {int($val)}] int $cur_h
                } else {
                    gtk_ffi::set_property $ptr "width-request" int [expr {int($val)}]
                }
                continue
            }
            if {($opt eq "-heightRequest" || $opt eq "-height-request" || $opt eq "-height" || $opt eq "-defaultHeight" || $opt eq "-default-height") && [is_widget_type $type]} {
                if {[gcl::is_window_type $type]} {
                    set h_ptr [gcl::malloc 4]
                    set w_ptr [gcl::malloc 4]
                    gtk_ffi::call gtk_window_get_default_size void pointer $ptr pointer $w_ptr pointer $h_ptr
                    set cur_w [gtk_ffi::peek $w_ptr 0 int]
                    gcl::free $w_ptr
                    gcl::free $h_ptr
                    gtk_ffi::call gtk_window_set_default_size void pointer $ptr int $cur_w int [expr {int($val)}]
                } else {
                    gtk_ffi::set_property $ptr "height-request" int [expr {int($val)}]
                }
                continue
            }
            if {$opt eq "-halign" && [is_widget_type $type]} { gtk_ffi::call gtk_widget_set_halign void pointer $ptr int [gcl::_align_to_int $val]; continue }
            if {$opt eq "-valign" && [is_widget_type $type]} { gtk_ffi::call gtk_widget_set_valign void pointer $ptr int [gcl::_align_to_int $val]; continue }
            if {$opt eq "-hexpand" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "hexpand" bool $val; continue }
            if {$opt eq "-vexpand" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "vexpand" bool $val; continue }
            if {$opt eq "-expand" && [is_widget_type $type]} {
                gtk_ffi::set_property $ptr "hexpand" bool $val
                gtk_ffi::set_property $ptr "vexpand" bool $val
                continue
            }
            if {$opt eq "-focusable" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "focusable" bool $val; continue }
            if {$opt eq "-canFocus" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "can-focus" bool $val; continue }
            if {$opt eq "-focusOnClick" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "focus-on-click" bool $val; continue }
            if {$opt eq "-receivesDefault" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "receives-default" bool $val; continue }
            if {$opt eq "-accessibleLabel" && [is_widget_type $type]} {
                # GTK_ACCESSIBLE_PROPERTY_LABEL = 4
                gtk_ffi::call gtk_accessible_update_property void pointer $ptr int 4 string $val int -1
                continue
            }
            if {$opt eq "-accessibleDescription" && [is_widget_type $type]} {
                # GTK_ACCESSIBLE_PROPERTY_DESCRIPTION = 1
                gtk_ffi::call gtk_accessible_update_property void pointer $ptr int 1 string $val int -1
                continue
            }
            if {$opt eq "-margin" && [is_widget_type $type]} {
                gtk_ffi::set_property $ptr "margin-top" int $val
                gtk_ffi::set_property $ptr "margin-bottom" int $val
                gtk_ffi::set_property $ptr "margin-start" int $val
                gtk_ffi::set_property $ptr "margin-end" int $val
                continue
            }
            if {$opt eq "-marginTop" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "margin-top" int $val; continue }
            if {$opt eq "-marginBottom" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "margin-bottom" int $val; continue }
            if {$opt eq "-marginStart" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "margin-start" int $val; continue }
            if {$opt eq "-marginEnd" && [is_widget_type $type]} { gtk_ffi::set_property $ptr "margin-end" int $val; continue }
            
            
            # Handle custom widget options (Shadow Properties & Custom Scripts)
            if {[info exists ::gcl::custom_ptrs($ptr)]} {
                set customType $::gcl::custom_ptrs($ptr)
                if {[dict exists $::gcl::custom_widgets($customType,spec) $opt]} {
                    set specEntry [dict get $::gcl::custom_widgets($customType,spec) $opt]
                    if {[lindex $specEntry 0] eq "shadow"} {
                        set compName [lindex $specEntry 1]
                        set compOpt [lindex $specEntry 2]
                        if {[dict exists ::gcl::custom_components($ptr) $compName]} {
                            set compCmd [dict get ::gcl::custom_components($ptr) $compName]
                            $compCmd configure $compOpt $val
                        }
                    } else {
                        apply $specEntry $val $ptr
                    }
                    continue
                }
            }

            # Handle TclOO megawidget / custom draw options
            if {[info exists ::gcl::ptr_to_cmd($ptr)]} {
                set obj $::gcl::ptr_to_cmd($ptr)
                if {[info commands $obj] ne "" && [info object isa object $obj]} {
                    set method_name "set[string totitle [string trimleft $opt -]]"
                    if {[lsearch -exact [info object methods $obj -all] $method_name] != -1} {
                        $obj configure $opt $val
                        continue
                    }
                }
            }

            set opts $options($type)
            if {[info exists options(common)] && [is_widget_type $type]} { set opts [dict merge $opts $options(common)] }
            if {[dict exists $opts $opt]} {
                set entry [dict get $opts $opt]
                set mode [lindex $entry 0]
                if {$mode eq "custom"} {
                    set custom_name [lindex $entry 1]
                    if {$type eq "notebook" && $custom_name eq "detachable"} {
                        ::gcl::_notebook_set_detachable $ptr $val
                        continue
                    }
                    if {$type eq "notebook" && $custom_name eq "onSwitchPage"} {
                        gtk_ffi::signal_connect $ptr "switch-page" {pointer uint} [list apply {{script page page_num} {
                            uplevel #0 [concat $script [list $page_num]]
                        }} $val]
                        continue
                    }
                }
                if {$mode eq "property"} {
                    set p_type [lindex $entry 2]
                    set p_val $val
                    if {$type eq "notebook" && [lindex $entry 1] eq "group-name"} {
                        gtk_ffi::call gtk_notebook_set_group_name void pointer $ptr string $val
                        continue
                    }
                    if {$p_type eq "object"} { set p_val [gcl::get_ptr $val] }
                    if {$p_type eq "tabs"} {
                        if {[string is integer -strict $val] && $val > 10000} {
                            set p_val $val
                        } else {
                            set array_ptr [::gcl::pango::tab_array_new $val "pixels"]
                            gtk_ffi::set_property $ptr [lindex $entry 1] "tabs" $array_ptr
                            ::gcl::pango::tab_array_free $array_ptr
                            continue
                        }
                    }
                    if {$p_type eq "enum"} {
                        set prop_name [lindex $entry 1]
                        set map_name ""
                        if { $prop_name eq "baseline-position" } { set map_name "baseline_position_map" }
                        if {$prop_name eq "justify" || $prop_name eq "justification"} { set map_name "justification_map" }
                        if {$prop_name eq "wrap-mode"} { set map_name "wrap_mode_map" }
                        if {$prop_name eq "selection-mode"} { set map_name "selection_mode_map" }
                        if {$prop_name eq "input-purpose"} { set map_name "input_purpose_map" }
                        if {$prop_name eq "input-hints"} { set map_name "input_hints_map" }
                        if {$prop_name eq "overline"} { set map_name "overline_map" }
                        if {$prop_name eq "value-pos" || $prop_name eq "tab-pos"} { set map_name "position_type_map" }
                        if {$prop_name eq "natural-wrap-mode"} { set map_name "natural_wrap_mode_map" }
                        if {$prop_name eq "icon-size"} { set map_name "icon_size_map" }
                        if {$prop_name eq "message-type"} { set map_name "message_type_map" }
                        
                        if {$map_name ne ""} {
                            set sum 0
                            set found 0
                            foreach word $val {
                                if {[dict exists [set ::gcl::$map_name] $word]} {
                                    set sum [expr {$sum | [dict get [set ::gcl::$map_name] $word]}]
                                    set found 1
                                }
                            }
                            if {$found} {
                                set p_val $sum
                            }
                            set p_type "int"
                        } else {
                            set p_type "int" ;# Fallback
                        }
                    }
                    gtk_ffi::set_property $ptr [lindex $entry 1] $p_type $p_val
                    if {$opt eq "-digits" && ($type eq "scale" || $type eq "spinButton")} {
                        set ::gcl::range_round($ptr) $val
                    }
                } elseif {$mode eq "signal"} {
                    set signal [lindex $entry 1]; set sig_args [lindex $entry 2]
                    set connect_ptr $ptr
                    if {($type eq "text" || $type eq "sourceView") && ($signal eq "changed" || $signal eq "insert-text" || $signal eq "delete-range")} {
                        set connect_ptr [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    }
                    if {[info exists signal_handlers($connect_ptr,$opt)]} { 
                        gtk_ffi::call g_signal_handler_disconnect void pointer $connect_ptr ulong $signal_handlers($connect_ptr,$opt) 
                    }
                    set retType [lindex $entry 3]
                    if {$retType ne ""} {
                        set id [gtk_ffi::signal_connect $connect_ptr $signal $sig_args [list ::gcl::signal_callback $ptr $val] $retType]
                    } else {
                        set id [gtk_ffi::signal_connect $connect_ptr $signal $sig_args [list ::gcl::signal_callback $ptr $val]]
                    }
                    set signal_handlers($connect_ptr,$opt) $id
                    set signal_scripts($connect_ptr,$opt) $val
                    set ::gcl::active_signals($ptr,$val) [list $signal $opt]
                } elseif {$mode eq "special"} {
                    if {$opt eq "-uri" && $type eq "webView"} {
                        gtk_ffi::call webkit_web_view_load_uri void pointer $ptr string $val
                    } elseif {$opt eq "-backgroundColor" && $type eq "webView"} {
                        ::gcl::webview_set_bg_color $ptr $val
                    } elseif {$opt eq "-onLoadChanged" && $type eq "webView"} {
                        if {[info exists signal_handlers($ptr,$opt)]} {
                            catch { gtk_ffi::signal_handler_disconnect $ptr $signal_handlers($ptr,$opt) }
                            unset signal_handlers($ptr,$opt)
                        }
                        if {$val ne ""} {
                            if {[string first "%" $val] == -1} {
                                set id [gtk_ffi::signal_connect $ptr "load-changed" {pointer int} $val]
                            } else {
                                set id [gtk_ffi::signal_connect $ptr "load-changed" {pointer int} [list ::gcl::signal_callback $ptr $val]]
                            }
                            set signal_handlers($ptr,$opt) $id
                            set signal_scripts($ptr,$opt) $val
                            set ::gcl::active_signals($ptr,$val) [list "load-changed" $opt]
                        }
                    } elseif {$opt eq "-developerExtras" && $type eq "webView"} {
                        set settings [gtk_ffi::call webkit_web_view_get_settings pointer pointer $ptr]
                        if {$settings != 0} {
                            gtk_ffi::call webkit_settings_set_enable_developer_extras void pointer $settings bool [expr {[string is true -strict $val] ? 1 : 0}]
                        }
                    } elseif {$opt eq "-onConsoleMessage" && $type eq "webView"} {
                        gcl::enable_console_interception $ptr $val
                    } elseif {$opt eq "-orientation"} {
                        set orient 0
                        if {$val eq "vertical" || $val == 1} { set orient 1 }
                        gtk_ffi::call gtk_orientable_set_orientation void pointer $ptr int $orient
                    } elseif {$opt eq "-drawIndicator" && $type eq "checkButton"} {
                        set draw_ind [expr {[string is true -strict $val] ? 1 : 0}]
                        set ::gcl::check_draw_indicator($ptr) $draw_ind
                        if {!$draw_ind} {
                            gcl::apply_css $ptr "checkbutton check, checkbutton radio { min-width: 0px; min-height: 0px; margin: 0px; padding: 0px; opacity: 0; border: none; } checkbutton { padding: 6px 16px; border-radius: 6px; } checkbutton:checked { background-color: #3584e4; color: #ffffff; }"
                        } else {
                            gcl::apply_css $ptr "checkbutton check, checkbutton radio { min-width: 14px; min-height: 14px; opacity: 1; margin: initial; padding: initial; border: initial; } checkbutton { padding: initial; border-radius: initial; }"
                        }
                    } elseif {$opt eq "-position" && $type eq "paned"} {
                        set ::gcl::paned_position($ptr) $val
                        unset -nocomplain ::gcl::paned_proportion($ptr)
                        if {![info exists ::gcl::paned_tick($ptr)]} {
                            set ::gcl::paned_tick($ptr) 1
                            gtk_ffi::add_tick_callback $ptr [list ::gcl::signal_callback $ptr "gcl::_paned_apply_position $cmd_name"]
                        }
                    } elseif {$opt eq "-proportion" && $type eq "paned"} {
                        if {$val < 0.0} { set val 0.0 }
                        if {$val > 1.0} { set val 1.0 }
                        set ::gcl::paned_proportion($ptr) $val
                        unset -nocomplain ::gcl::paned_position($ptr)
                        if {![info exists ::gcl::paned_tick($ptr)]} {
                            set ::gcl::paned_tick($ptr) 1
                            gtk_ffi::add_tick_callback $ptr [list ::gcl::signal_callback $ptr "gcl::_paned_apply_position $cmd_name"]
                        }
                    } elseif {$opt eq "-shrinkStartChild" && $type eq "paned"} {
                        gtk_ffi::call gtk_paned_set_shrink_start_child void pointer $ptr bool $val
                    } elseif {$opt eq "-shrinkEndChild" && $type eq "paned"} {
                        gtk_ffi::call gtk_paned_set_shrink_end_child void pointer $ptr bool $val
                    } elseif {$opt eq "-selectionMode"} {
                        set mode 1
                        if {[dict exists $::gcl::selection_mode_map $val]} { set mode [dict get $::gcl::selection_mode_map $val] }
                        gtk_ffi::set_property $ptr "selection-mode" int $mode
                    } elseif {$opt eq "-onDraw" && $type eq "drawingArea"} {
                        gtk_ffi::set_draw_func $ptr [list gcl::signal_callback $ptr $val]
                    } elseif {$opt eq "-actions" && $type eq "drawingArea"} {
                        set ::gcl::drawingarea_actions($ptr) $val
                        gtk_ffi::set_draw_func $ptr [list gcl::signal_callback $ptr {::gcl::drawingArea_draw_actions_cb %W %1 %2 %3}]
                        gtk_ffi::call gtk_widget_queue_draw void pointer $ptr
                    } elseif {$opt eq "-homogeneous" && $type eq "grid"} {
                        gtk_ffi::set_property $ptr "row-homogeneous" bool $val
                        gtk_ffi::set_property $ptr "column-homogeneous" bool $val
                    } elseif {$opt eq "-spacing" && $type eq "grid"} {
                        gtk_ffi::set_property $ptr "row-spacing" int $val
                        gtk_ffi::set_property $ptr "column-spacing" int $val
                    } elseif {$opt eq "-titleWidget" && $type eq "headerBar"} {
                        set child_ptr [gcl::get_ptr $val]
                        gtk_ffi::call gtk_header_bar_set_title_widget void pointer $ptr pointer $child_ptr
                    } elseif {$opt eq "-child"} {
                        set child_ptr [gcl::get_ptr $val]
                        if {[gcl::is_window_type $type]} { gtk_ffi::call gtk_window_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "scrolledWindow"} { gtk_ffi::call gtk_scrolled_window_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "viewport"} { gtk_ffi::call gtk_viewport_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "windowHandle"} { gtk_ffi::call gtk_window_handle_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "graphicsOffload"} { gtk_ffi::call gtk_graphics_offload_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "expander"} { gtk_ffi::call gtk_expander_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "frame"} { gtk_ffi::call gtk_frame_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "revealer"} { gtk_ffi::call gtk_revealer_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "searchBar"} { gtk_ffi::call gtk_search_bar_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "headerBar"} { gtk_ffi::call gtk_header_bar_set_title_widget void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "treeExpander"} { gtk_ffi::call gtk_tree_expander_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "overlay"} { gtk_ffi::call gtk_overlay_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "popover"} { gtk_ffi::call gtk_popover_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "aspectFrame"} { gtk_ffi::call gtk_aspect_frame_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "menuButton"} { gtk_ffi::call gtk_menu_button_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "infoBar"} { gtk_ffi::call gtk_info_bar_add_child void pointer $ptr pointer $child_ptr
                        }
                    } elseif {$opt eq "-align"} {
                        set h 3
                        if {$val eq "left" || $val eq "start"} { set h 1 } elseif {$val eq "right" || $val eq "end"} { set h 2 }
                        gtk_ffi::call gtk_widget_set_halign void pointer $ptr int $h
                    } elseif {$opt eq "-hPolicy" || $opt eq "-vPolicy" || $opt eq "-hscrollbarPolicy" || $opt eq "-vscrollbarPolicy" || $opt eq "-hscrollbar_policy" || $opt eq "-vscrollbar_policy"} {
                        set enum_val [dict get $::gcl::policy_map $val]
                        if {$opt eq "-hPolicy" || $opt eq "-hscrollbarPolicy" || $opt eq "-hscrollbar_policy"} {
                            gtk_ffi::call g_object_set void pointer $ptr string "hscrollbar-policy" int $enum_val pointer 0
                        } else {
                            gtk_ffi::call g_object_set void pointer $ptr string "vscrollbar-policy" int $enum_val pointer 0
                        }
                    } elseif {$opt eq "-scrollbar"} {
                        set h automatic; set v automatic
                        if {[llength $val] == 2} { set h [lindex $val 0]; set v [lindex $val 1] } else { set h $val; set v $val }
                        gtk_ffi::call gtk_scrolled_window_set_policy void pointer $ptr int [dict get $::gcl::policy_map $h] int [dict get $::gcl::policy_map $v]
                    } elseif {$opt eq "-value"} {
                        gtk_ffi::call gtk_range_set_value void pointer $ptr double $val
                    } elseif {$opt eq "-lower" || $opt eq "-upper" || $opt eq "-from" || $opt eq "-to" || $opt eq "-step"} {
                        if {$type eq "spinButton"} { set adj [gtk_ffi::call gtk_spin_button_get_adjustment pointer pointer $ptr] } else { set adj [gtk_ffi::call gtk_range_get_adjustment pointer pointer $ptr] }
                        if {$opt eq "-lower" || $opt eq "-from"} {
                            gtk_ffi::set_property $adj "lower" double $val
                        } elseif {$opt eq "-upper" || $opt eq "-to"} {
                            gtk_ffi::set_property $adj "upper" double $val
                        } elseif {$opt eq "-step"} {
                            gtk_ffi::set_property $adj "step-increment" double $val
                        }
                    } elseif {$opt eq "-transitionType" && $type eq "stack"} {
                        set val_int 0
                        set map { none 0 crossfade 1 slide-right 2 slide-left 3 slide-up 4 slide-down 5 slide-left-right 6 slide-up-down 7 over-up 8 over-down 9 over-left 10 over-right 11 under-up 12 under-down 13 under-left 14 under-right 15 over-up-down 16 over-down-up 17 over-left-right 18 over-right-left 19 }
                        if {[dict exists $map $val]} { set val_int [dict get $map $val] } elseif {[dict exists $map [string map {_ -} $val]]} { set val_int [dict get $map [string map {_ -} $val]] } else { set val_int $val }
                        gtk_ffi::set_property $ptr "transition-type" int $val_int
                    } elseif {$opt eq "-text" && ($type eq "text" || $type eq "sourceView" || $type eq "label")} {
                        if {$type eq "label"} {
                            if {[info exists ::gcl::use_markdown($ptr)] && $::gcl::use_markdown($ptr)} {
                                set val [gcl::markdownToPango $val]
                                gtk_ffi::set_property $ptr "use-markup" bool 1
                            }
                            gtk_ffi::set_property $ptr "label" string $val
                        } else {
                            set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                            if {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} {
                                gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string "" int 0
                                gcl::insertMarkup $ptr $val "insert"
                            } else {
                                gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string $val int -1
                            }
                        }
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
                    } elseif {$opt eq "-spaceDraw" && ($type eq "sourceView" || $type eq "sourceMap")} {
                        set ::gcl::space_draw($ptr) $val
                        set sd [gtk_ffi::call gtk_source_view_get_space_drawer pointer pointer $ptr]
                        gtk_ffi::call gtk_source_space_drawer_set_enable_matrix void pointer $sd bool $val
                    } elseif {$opt eq "-autoClosePairs" && $type eq "sourceView"} {
                        set ::gcl::auto_close_pairs($ptr) $val
                        if {$val} {
                            if {![info exists ::gcl::source_key_ctrl($ptr)]} {
                                set ec [gtk_ffi::call gtk_event_controller_key_new pointer]
                                gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $ec
                                set sig_id [gtk_ffi::signal_connect $ec "key-pressed" {pointer uint uint uint} [list ::gcl::_sourceview_on_key_press $ptr]]
                                set ::gcl::source_key_ctrl($ptr) [list $ec $sig_id]
                            }
                        } else {
                            if {[info exists ::gcl::source_key_ctrl($ptr)]} {
                                lassign $::gcl::source_key_ctrl($ptr) ec sig_id
                                gtk_ffi::call g_signal_handler_disconnect void pointer $ec ulong $sig_id
                                gtk_ffi::call gtk_widget_remove_controller void pointer $ptr pointer $ec
                                unset ::gcl::source_key_ctrl($ptr)
                            }
                        }
                    } elseif {$opt eq "-smartQuotes" && [gcl::is_text_widget $type]} {
                        set ::gcl::smart_quotes($ptr) [expr {$val ? 1 : 0}]
                        if {$::gcl::smart_quotes($ptr)} {
                            if {![info exists ::gcl::smart_quotes_ctrl($ptr)]} {
                                set ec [gtk_ffi::call gtk_event_controller_key_new pointer]
                                gtk_ffi::call gtk_event_controller_set_propagation_phase void pointer $ec int 1 ;# GTK_PHASE_CAPTURE
                                gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $ec
                                set sig_id [gtk_ffi::signal_connect $ec "key-pressed" {pointer uint uint uint} [list ::gcl::_text_on_smart_quote_key $ptr]]
                                set ::gcl::smart_quotes_ctrl($ptr) [list $ec $sig_id]
                            }
                        } else {
                            if {[info exists ::gcl::smart_quotes_ctrl($ptr)]} {
                                lassign $::gcl::smart_quotes_ctrl($ptr) ec sig_id
                                gtk_ffi::call g_signal_handler_disconnect void pointer $ec ulong $sig_id
                                gtk_ffi::call gtk_widget_remove_controller void pointer $ptr pointer $ec
                                unset ::gcl::smart_quotes_ctrl($ptr)
                            }
                        }
                    } elseif {$opt eq "-smartQuoteStyle" && [gcl::is_text_widget $type]} {
                        set ::gcl::smart_quote_style($ptr) $val
                    } elseif {$opt eq "-smartQuotesWrapSelection" && [gcl::is_text_widget $type]} {
                        set ::gcl::smart_quotes_wrap($ptr) [expr {$val ? 1 : 0}]
                    } elseif {$opt eq "-iconName" && $type eq "gutterRendererPixbuf"} {
                        gtk_ffi::call gtk_source_gutter_renderer_pixbuf_set_icon_name void pointer $ptr string $val
                    } elseif {$opt eq "-text" && $type eq "gutterRendererText"} {
                        gtk_ffi::call gtk_source_gutter_renderer_text_set_text void pointer $ptr string $val int -1
                    } elseif {$opt eq "-markup" && $type eq "gutterRendererText"} {
                        gtk_ffi::call gtk_source_gutter_renderer_text_set_markup void pointer $ptr string $val int -1
                    } elseif {$opt eq "-xpad" && ($type eq "gutterRendererPixbuf" || $type eq "gutterRendererText")} {
                        gtk_ffi::call gtk_source_gutter_renderer_set_xpad void pointer $ptr int $val
                    } elseif {$opt eq "-ypad" && ($type eq "gutterRendererPixbuf" || $type eq "gutterRendererText")} {
                        gtk_ffi::call gtk_source_gutter_renderer_set_ypad void pointer $ptr int $val
                    } elseif {$opt eq "-xalign" && ($type eq "gutterRendererPixbuf" || $type eq "gutterRendererText")} {
                        gtk_ffi::call gtk_source_gutter_renderer_set_xalign void pointer $ptr float $val
                    } elseif {$opt eq "-yalign" && ($type eq "gutterRendererPixbuf" || $type eq "gutterRendererText")} {
                        gtk_ffi::call gtk_source_gutter_renderer_set_yalign void pointer $ptr float $val
                    } elseif {$opt eq "-alignmentMode" && ($type eq "gutterRendererPixbuf" || $type eq "gutterRendererText")} {
                        # 0=cell, 1=first, 2=last
                        set mode_int $val
                        if {$val eq "cell"}  { set mode_int 0 }
                        if {$val eq "first"} { set mode_int 1 }
                        if {$val eq "last"}  { set mode_int 2 }
                        gtk_ffi::call gtk_source_gutter_renderer_set_alignment_mode void pointer $ptr int $mode_int
                    } elseif {$opt eq "-onQueryData" && ($type eq "gutterRendererPixbuf" || $type eq "gutterRendererText")} {
                        variable signal_scripts
                        if {[info exists signal_handlers($ptr,-onQueryData)]} {
                            gtk_ffi::call g_signal_handler_disconnect void pointer $ptr ulong $signal_handlers($ptr,-onQueryData)
                        }
                        set signal_scripts($ptr,-onQueryData) $val
                        set id [gtk_ffi::signal_connect $ptr "query-data" {pointer int} [list ::gcl::_gutter_query_data_cb $ptr $val]]
                        set signal_handlers($ptr,-onQueryData) $id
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
                    } elseif {$opt eq "-pixbuf" && ($type eq "image" || $type eq "picture")} {
                        set pb_ptr [gcl::get_ptr $val]
                        if {$pb_ptr != 0 && $pb_ptr ne ""} {
                            set texture [gtk_ffi::call gdk_texture_new_for_pixbuf pointer pointer $pb_ptr]
                            if {$texture != 0} {
                                if {$type eq "image"} {
                                    gtk_ffi::call gtk_image_set_from_paintable void pointer $ptr pointer $texture
                                } else {
                                    gtk_ffi::call gtk_picture_set_paintable void pointer $ptr pointer $texture
                                }
                                gtk_ffi::call g_object_unref void pointer $texture
                            }
                        } else {
                            if {$type eq "image"} {
                                gtk_ffi::call gtk_image_clear void pointer $ptr
                            } else {
                                gtk_ffi::call gtk_picture_set_paintable void pointer $ptr pointer 0
                            }
                        }
                    } elseif {($opt eq "-iconName" || $opt eq "-stock") && $type eq "image"} {
                        if {$opt eq "-stock"} { gcl::deprecate "-stock" "-iconName" }
                        gtk_ffi::call gtk_image_set_from_icon_name void pointer $ptr string $val
                    } elseif {$opt eq "-iconName" && $type eq "button"} {
                        gtk_ffi::set_property $ptr "icon-name" string $val
                    } elseif {$opt eq "-group" && $type eq "checkButton"} {
                        set group_ptr [gcl::get_ptr $val]
                        gtk_ffi::call gtk_check_button_set_group void pointer $ptr pointer $group_ptr
                    } elseif {$opt eq "-label" && $type eq "aspectFrame"} {
                        gcl::deprecate "-label for aspectFrame" "wrapping inside a frame"
                    } elseif {$opt eq "-model"} {
                        if {$type eq "columnView"} {
                            gcl::_cleanup_columnview_sync $cmd_name
                        }
                        if {$type eq "dropDown" && [info commands $val] eq "" && [catch {expr {$val + 0}}]} {
                            set val [gcl::stringList $val]
                        }
                        set model_ptr [gcl::get_ptr $val]
                        if {$model_ptr ne "" && $model_ptr != 0} {
                            if {$type eq "columnView" || $type eq "listView" || $type eq "gridView"} {
                                set type_name [gtk_ffi::get_type_name $model_ptr]
                                if {[lsearch -exact {GtkSingleSelection GtkMultiSelection GtkNoSelection} $type_name] == -1} {
                                    set model_ptr [gtk_ffi::call gtk_single_selection_new pointer pointer $model_ptr]
                                }
                            }
                        }
                        set ::gcl::model_vars($ptr) $val
                        if {$type eq "columnView"} { gtk_ffi::call gtk_column_view_set_model void pointer $ptr pointer $model_ptr
                        } elseif {$type eq "listView"} { gtk_ffi::call gtk_list_view_set_model void pointer $ptr pointer $model_ptr
                        } elseif {$type eq "gridView"} { gtk_ffi::call gtk_grid_view_set_model void pointer $ptr pointer $model_ptr
                        } elseif {$type eq "dropDown"} { gtk_ffi::call gtk_drop_down_set_model void pointer $ptr pointer $model_ptr
                        } elseif {$type eq "menuButton"} { gtk_ffi::call gtk_menu_button_set_menu_model void pointer $ptr pointer $model_ptr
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
                    } elseif {$opt eq "-variable" && ($type eq "entry" || $type eq "searchEntry" || $type eq "comboBox" || $type eq "label" || $type eq "dropDown")} {
                        set ::gcl::${type}_vars($ptr) $val
                        set fq_var [gcl::canonical_varname $val]
                        if {$type eq "label"} {
                            trace remove variable $fq_var write [list gcl::label_var_trace $ptr $fq_var]
                            trace add variable $fq_var write [list gcl::label_var_trace $ptr $fq_var]
                            if {[info exists $fq_var]} { gtk_ffi::set_property $ptr "label" string [set $fq_var] }
                        } else {
                            if {$type eq "entry" || $type eq "searchEntry"} {
                                if {[info exists $fq_var]} { gtk_ffi::call gtk_editable_set_text void pointer $ptr string [set $fq_var] }
                                trace remove variable $fq_var write [list gcl::entry_var_trace $ptr $fq_var]
                                trace add variable $fq_var write [list gcl::entry_var_trace $ptr $fq_var]
                                if {[info exists signal_handlers($ptr,-variable)]} {
                                     gtk_ffi::call g_signal_handler_disconnect void pointer $ptr ulong $signal_handlers($ptr,-variable)
                                }
                                set id [gtk_ffi::signal_connect $ptr "changed" {} [list gcl::signal_callback $ptr "gcl::entry_changed_cb $val %W"]]
                                set signal_handlers($ptr,-variable) $id
                            } elseif {$type eq "comboBox"} {
                                if {[info exists $fq_var]} { gtk_ffi::call gtk_combo_box_set_active void pointer $ptr int [set $fq_var] }
                                trace remove variable $fq_var write [list gcl::combo_var_trace $ptr $fq_var]
                                trace add variable $fq_var write [list gcl::combo_var_trace $ptr $fq_var]
                                if {[info exists signal_handlers($ptr,-variable)]} {
                                     gtk_ffi::call g_signal_handler_disconnect void pointer $ptr ulong $signal_handlers($ptr,-variable)
                                }
                                set signal_handlers($ptr,-variable) [gtk_ffi::signal_connect $ptr "changed" {} [list gcl::signal_callback $ptr "gcl::combo_changed_cb $val %W"]]
                            } elseif {$type eq "dropDown"} {
                                if {[info exists $fq_var]} { gtk_ffi::call gtk_drop_down_set_selected void pointer $ptr int [set $fq_var] }
                                trace remove variable $fq_var write [list gcl::dropDown_var_trace $ptr $fq_var]
                                trace add variable $fq_var write [list gcl::dropDown_var_trace $ptr $fq_var]
                                if {[info exists signal_handlers($ptr,-variable)]} {
                                     gtk_ffi::call g_signal_handler_disconnect void pointer $ptr ulong $signal_handlers($ptr,-variable)
                                }
                                set signal_handlers($ptr,-variable) [gtk_ffi::signal_connect $ptr "notify::selected" {} [list gcl::signal_callback $ptr "gcl::dropDown_changed_cb $val %W"]]
                            }
                        }
                    } elseif {$opt eq "-variable" && $type eq "columnView"} {
                        gcl::_cleanup_columnview_sync $cmd_name
                        set gcl::cv_vars($cmd_name) $val
                        set fq_var [gcl::canonical_varname $val]
                        gcl::_sync_columnview $cmd_name $fq_var
                        trace remove variable $fq_var write [list gcl::_sync_columnview_trace $cmd_name $fq_var]
                        trace add variable $fq_var write [list gcl::_sync_columnview_trace $cmd_name $fq_var]
                    } elseif {$opt eq "-onButtonPress" || $opt eq "-onButtonRelease"} {
                        variable widget_click_gesture
                        if {![info exists widget_click_gesture($ptr)]} {
                            set gesture [gtk_ffi::call gtk_gesture_click_new pointer]
                            gtk_ffi::call gtk_gesture_single_set_button void pointer $gesture int 0
                            gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $gesture
                            set widget_click_gesture($ptr) $gesture
                        } else {
                            set gesture $widget_click_gesture($ptr)
                        }
                        set event [expr {$opt eq "-onButtonPress" ? "pressed" : "released"}]
                        gtk_ffi::signal_connect $gesture $event {int double double} [list gcl::gesture_click_callback $ptr $val $event]
                    } elseif {$opt eq "-onRightClick" && $type ne "menuItem"} {
                        set gesture [gtk_ffi::call gtk_gesture_click_new pointer]
                        gtk_ffi::call gtk_gesture_single_set_button void pointer $gesture int 3
                        gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $gesture
                        gtk_ffi::signal_connect $gesture "pressed" {int double double} [list gcl::gesture_click_callback $ptr $val "pressed"]
                    } elseif {$opt eq "-onKeyPress"} {
                        set controller [gtk_ffi::call gtk_event_controller_key_new pointer]
                        gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $controller
                        gtk_ffi::signal_connect $controller "key-pressed" {int int int int} [list gcl::signal_callback $ptr $val]
                    } elseif {$opt eq "-onMotion"} {
                        variable widget_motion_controller
                        if {![info exists widget_motion_controller($ptr)]} {
                            set controller [gtk_ffi::call gtk_event_controller_motion_new pointer]
                            gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $controller
                            set widget_motion_controller($ptr) $controller
                        } else {
                            set controller $widget_motion_controller($ptr)
                        }
                        gtk_ffi::signal_connect $controller "motion" {double double} [list gcl::signal_callback $ptr $val]
                    } elseif {$opt eq "-onRightClick" && $type eq "menuItem"} {
                        set v [gtk_ffi::call g_variant_new_string pointer string $val]
                        gtk_ffi::call g_menu_item_set_attribute_value void pointer $ptr string "on-right-click" pointer $v
                        set ::gcl::data_store($ptr,$opt) $val
                    } elseif {$opt eq "-label" && $type eq "menuItem"} {
                        gtk_ffi::call g_menu_item_set_label void pointer $ptr string $val
                        set ::gcl::data_store($ptr,$opt) $val
                    } elseif {$opt eq "-action" && $type eq "menuItem"} {
                        gtk_ffi::call g_menu_item_set_detailed_action void pointer $ptr string $val
                        set ::gcl::data_store($ptr,$opt) $val
                    } elseif {$opt eq "-accel" && $type eq "menuItem"} {
                        set v [gtk_ffi::call g_variant_new_string pointer string $val]
                        gtk_ffi::call g_menu_item_set_attribute_value void pointer $ptr string "accel" pointer $v
                        set ::gcl::data_store($ptr,$opt) $val
                    } elseif {$opt eq "-relativeTo" && $type eq "popover"} {
                        set rel_ptr [gcl::get_ptr $val]
                        if {$rel_ptr != 0} {
                            gtk_ffi::call gtk_widget_set_parent void pointer $ptr pointer $rel_ptr
                        }
                    } elseif {$opt eq "-position" && $type eq "popover"} {
                        set pos 2 ;# top default
                        if {$val eq "left"} { set pos 0 }
                        elseif {$val eq "right"} { set pos 1 }
                        elseif {$val eq "top"} { set pos 2 }
                        elseif {$val eq "bottom"} { set pos 3 }
                        gtk_ffi::call gtk_popover_set_position void pointer $ptr int $pos
                    } elseif {$opt eq "-popover" && $type eq "menuButton"} {
                        set pop_ptr [gcl::get_ptr $val]
                        gtk_ffi::call gtk_menu_button_set_popover void pointer $ptr pointer $pop_ptr
                    } elseif {$opt eq "-label" && $type eq "menuButton"} {
                        gtk_ffi::call gtk_menu_button_set_label void pointer $ptr string $val
                    } elseif {$opt eq "-iconName" && $type eq "menuButton"} {
                        gtk_ffi::call gtk_menu_button_set_icon_name void pointer $ptr string $val
                    } elseif {$opt eq "-fileFilters" && $type eq "fileDialog"} {
                        set filter_type [gtk_ffi::call gtk_file_filter_get_type gtype]
                        set store [gtk_ffi::call g_list_store_new pointer gtype $filter_type]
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
                    } elseif {$opt eq "-fullscreen" && [gcl::is_window_type $type]} {
                        if {$val} { gtk_ffi::call gtk_window_fullscreen void pointer $ptr } else { gtk_ffi::call gtk_window_unfullscreen void pointer $ptr }
                    } elseif {$opt eq "-title" && [gcl::is_window_type $type]} {
                        gtk_ffi::call gtk_window_set_title void pointer $ptr string $val
                        gtk_ffi::set_property $ptr "title" string $val
                        set hb_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_window_get_titlebar pointer pointer $ptr]]
                        if {$hb_ptr != 0 && $hb_ptr ne "0x0000000000000000"} {
                            variable ptr_to_cmd
                            if {[info exists ptr_to_cmd($hb_ptr)]} {
                                $ptr_to_cmd($hb_ptr) configure -title $val
                            }
                        }
                    } elseif {$opt eq "-transient" && [gcl::is_window_type $type]} {
                        set parent_ptr [gcl::get_ptr $val]
                        if {$parent_ptr != 0} { 
                            set parent_top [gtk_ffi::call gtk_widget_get_root pointer pointer $parent_ptr]
                            if {$parent_top == 0} { set parent_top $parent_ptr }
                            gtk_ffi::call gtk_window_set_transient_for void pointer $ptr pointer $parent_top 
                        }
                    } elseif {$opt eq "-geometry" && [gcl::is_window_type $type]} {
                        set w [lindex $val 2]; set h [lindex $val 3]
                        gtk_ffi::call gtk_window_set_default_size void pointer $ptr int $w int $h
                    } elseif {$opt eq "-setSize" && [gcl::is_window_type $type]} {
                        set display [gtk_ffi::call gdk_display_get_default pointer]
                        set monitors [gtk_ffi::call gdk_display_get_monitors pointer pointer $display]
                        set monitor [gtk_ffi::call g_list_model_get_item pointer pointer $monitors int 0]
                        if {$monitor != 0} {
                            set geo [gtk_ffi::monitor_geometry $monitor]
                            set sw [lindex $geo 2]; set sh [lindex $geo 3]
                            set val_clean [string map {, .} $val]
                            set parts [regexp -all -inline {\S+} $val_clean]
                            if {[llength $parts] == 1} {
                                set w_mult [lindex $parts 0]
                                set h_mult [lindex $parts 0]
                            } elseif {[llength $parts] >= 2} {
                                set w_mult [lindex $parts 0]
                                set h_mult [lindex $parts 1]
                            } else {
                                set w_mult 0.1
                                set h_mult 0.1
                            }
                            set w [expr {int($sw * $w_mult)}]
                            set h [expr {int($sh * $h_mult)}]
                            gtk_ffi::call gtk_window_set_default_size void pointer $ptr int $w int $h
                        }
                    } elseif {$opt eq "-defaultSize" && [gcl::is_window_type $type]} {
                        set w [lindex $val 0]; set h [lindex $val 1]
                        gtk_ffi::call gtk_window_set_default_size void pointer $ptr int $w int $h
                    } elseif {$opt eq "-monitor" && [gcl::is_window_type $type]} {
                        set ::gcl::window_monitor($ptr) $val
                    } elseif {($opt eq "-x" || $opt eq "-y") && [gcl::is_window_type $type]} {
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
                    } elseif {$opt eq "-headerBar" && [gcl::is_window_type $type]} {
                        set hb_ptr [gcl::get_ptr $val]
                        gtk_ffi::call gtk_window_set_titlebar void pointer $ptr pointer $hb_ptr
                    } elseif {$opt eq "-title" && $type eq "headerBar"} {
                        set lbl_ptr [gtk_ffi::call gtk_label_new pointer string $val]
                        gtk_ffi::call gtk_widget_add_css_class void pointer $lbl_ptr string "title"
                        gtk_ffi::call gtk_header_bar_set_title_widget void pointer $ptr pointer $lbl_ptr
                    } elseif {$opt eq "-useHeaderBar" && [gcl::is_window_type $type]} {
                        set ::gcl::window_use_header($ptr) $val
                    } elseif {$opt eq "-pixelSize" && $type eq "button"} {
                        set child_ptr [gtk_ffi::call gtk_button_get_child pointer pointer $ptr]
                        if {$child_ptr != 0 && $child_ptr ne "0x0000000000000000"} {
                            catch { gtk_ffi::call gtk_image_set_pixel_size void pointer $child_ptr int $val }
                        }
                    } elseif {$opt eq "-onMarkSet" && ($type eq "text" || $type eq "sourceView")} {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        if {$buf != 0 && $buf ne "0x0000000000000000"} {
                            gtk_ffi::signal_connect $buf "mark-set" {pointer pointer} [list apply {{script iter mark} {
                                set mname ""
                                catch { set mname [gtk_ffi::call gtk_text_mark_get_name string pointer $mark] }
                                set cmd [string map [list %m [list $mname]] $script]
                                uplevel #0 $cmd
                            }} $val]
                        }
                    } elseif {$opt eq "-useMarkdown"} {
                        set ::gcl::use_markdown($ptr) $val
                        if {$val && ($type eq "text" || $type eq "sourceView")} { gcl::create_default_tags $ptr }
                    } elseif {$opt eq "-dynamicMDTable"} {
                        set ::gcl::dynamic_md_table($ptr) $val
                    } elseif {$opt eq "-useMarkup" || $opt eq "-markup"} {
                        if {$opt eq "-markup"} { gtk_ffi::set_property $ptr "label" string $val; set val 1 }
                        set ::gcl::use_markup($ptr) $val
                        if {$type eq "label" || $type eq "checkButton" || $type eq "toggleButton" || $type eq "button"} {
                            gtk_ffi::set_property $ptr "use-markup" bool $val
                        }
                        if {$val && ($type eq "text" || $type eq "sourceView")} { gcl::create_default_tags $ptr }
                    } elseif {$opt eq "-angle" && $type eq "label"} {
                        if {$val eq "" || ![string is double -strict $val] || $val == 0} {
                            set ::gcl::label_angle($ptr) 0
                            set css "label { transform: none; }"
                        } else {
                            set ::gcl::label_angle($ptr) $val
                            set css "label { transform: rotate(${val}deg); transform-origin: center center; }"
                        }
                        set context [gtk_ffi::call gtk_widget_get_style_context pointer pointer $ptr]
                        if {$context != 0} {
                            if {[info exists ::gcl::label_angle_provider($ptr)]} {
                                set old_provider $::gcl::label_angle_provider($ptr)
                                gtk_ffi::call gtk_style_context_remove_provider void pointer $context pointer $old_provider
                                gtk_ffi::call g_object_unref void pointer $old_provider
                                unset ::gcl::label_angle_provider($ptr)
                            }
                            set provider [gtk_ffi::call gtk_css_provider_new pointer]
                            if {$provider != 0} {
                                gtk_ffi::call gtk_css_provider_load_from_data void pointer $provider string $css ssize -1
                                gtk_ffi::call gtk_style_context_add_provider void pointer $context pointer $provider int 600
                                set ::gcl::label_angle_provider($ptr) $provider
                            }
                        }
                    } elseif {$opt eq "-widthGroup" || $opt eq "-heightGroup"} {
                        set mode [expr {$opt eq "-widthGroup" ? 1 : 2}]
                        set ::gcl::widget_size_group($ptr,$mode) $val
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
                        gcl::css append $ptr $css
                    } elseif {$opt eq "-baseFont"} {
                        gcl::css append $ptr "* { font: $val; }"
                    } elseif {$opt eq "-wrapMode"} {
                        set enum_val [dict get $wrap_mode_map $val]
                        if {$type eq "text"} {
                            gtk_ffi::call gtk_text_view_set_wrap_mode void pointer $ptr int $enum_val
                        } elseif {$type eq "label"} {
                            gtk_ffi::call gtk_label_set_wrap_mode void pointer $ptr int $enum_val
                        } else {
                            gtk_ffi::call g_object_set void pointer $ptr string "wrap-mode" int $enum_val pointer 0
                        }
                    } elseif {$opt eq "-logo" && $type eq "aboutDialog"} {
                        set path [string map {"%/" ""} $val]
                        set texture [gtk_ffi::call gdk_texture_new_from_filename pointer string $path pointer 0]
                        if {$texture != 0} {
                            gtk_ffi::call gtk_about_dialog_set_logo void pointer $ptr pointer $texture
                            gtk_ffi::call g_object_unref void pointer $texture
                        }
                    } elseif {$opt eq "-variable" || $opt eq "-onValue" || $opt eq "-offValue" || $opt eq "-value" || $opt eq "-roundDigits"} {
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
                                set fq_var [gcl::canonical_varname $val]
                                if {[info exists $fq_var]} {
                                    gtk_ffi::set_property $ptr "active" bool [expr {[set $fq_var] eq $::gcl::check_on($ptr)}]
                                }
                                trace remove variable $fq_var write [list gcl::check_var_trace $ptr $fq_var]
                                trace add variable $fq_var write [list gcl::check_var_trace $ptr $fq_var]
                                gtk_ffi::signal_connect $ptr "toggled" {} [list gcl::signal_callback $ptr "gcl::check_toggled_cb $val %W"]
                            }
                        } elseif {$type eq "scale" || $type eq "spinButton"} {
                            # Range Sync
                            if {$opt eq "-value"} {
                                if {$type eq "spinButton"} {
                                    gtk_ffi::call gtk_spin_button_set_value void pointer $ptr double $val
                                } else {
                                    gtk_ffi::call gtk_range_set_value void pointer $ptr double $val
                                }
                            } elseif {$opt eq "-variable"} {
                                set ::gcl::range_vars($ptr) $val
                                set fq_var [gcl::canonical_varname $val]
                                if {[info exists $fq_var]} {
                                    if {$type eq "spinButton"} {
                                        gtk_ffi::call gtk_spin_button_set_value void pointer $ptr double [set $fq_var]
                                    } else {
                                        gtk_ffi::call gtk_range_set_value void pointer $ptr double [set $fq_var]
                                    }
                                }
                                trace remove variable $fq_var write [list gcl::range_var_trace $ptr $fq_var]
                                trace add variable $fq_var write [list gcl::range_var_trace $ptr $fq_var]
                                gtk_ffi::signal_connect $ptr "value-changed" {} [list gcl::signal_callback $ptr "gcl::range_value_changed_cb $val %W"]
                            } elseif {$opt eq "-roundDigits"} {
                                set ::gcl::range_round($ptr) $val
                            }
                        }
                    } elseif {($opt eq "-startWidget" || $opt eq "-centerWidget" || $opt eq "-endWidget") && $type eq "centerBox"} {
                        set child_ptr [gcl::get_ptr $val]
                        if {$opt eq "-startWidget"} { gtk_ffi::call gtk_center_box_set_start_widget void pointer $ptr pointer $child_ptr }
                        if {$opt eq "-centerWidget"} { gtk_ffi::call gtk_center_box_set_center_widget void pointer $ptr pointer $child_ptr }
                        if {$opt eq "-endWidget"} { gtk_ffi::call gtk_center_box_set_end_widget void pointer $ptr pointer $child_ptr }
                    } elseif {$type eq "canvas"} {
                        variable canvas_grid; variable canvas_gridcolor; variable canvas_snap
                        if {$opt eq "-grid"} { set canvas_grid($ptr) $val }
                        if {$opt eq "-gridcolor"} { set canvas_gridcolor($ptr) $val }
                        if {$opt eq "-snap"} { set canvas_snap($ptr) $val }
                        if {$opt eq "-request"} {
                            lassign $val w h
                            if {$h eq ""} { set h $w }
                            gtk_ffi::call gtk_widget_set_size_request void pointer $ptr int $w int $h
                        }
                    } elseif {$type eq "terminal" && $opt eq "-font"} {
                        set font_desc [gtk_ffi::call pango_font_description_from_string pointer string $val]
                        gtk_ffi::call vte_terminal_set_font void pointer $ptr pointer $font_desc
                        gtk_ffi::call pango_font_description_free void pointer $font_desc
                    } elseif {$type eq "fontButton"} {
                        if {$opt eq "-font" || $opt eq "-fontName"} {
                            gtk_ffi::call gtk_font_chooser_set_font void pointer $ptr string $val
                        } elseif {$opt eq "-language"} {
                            set lang_ptr [gtk_ffi::call pango_language_from_string pointer string $val]
                            gtk_ffi::call gtk_font_chooser_set_language void pointer $ptr pointer $lang_ptr
                            set ::gcl::data_store($ptr,-language) $val
                        } elseif {$opt eq "-features" || $opt eq "-fontFeatures"} {
                            set ::gcl::data_store($ptr,-features) $val
                            set ::gcl::data_store($ptr,-fontFeatures) $val
                        } else {
                            set ::gcl::data_store($ptr,$opt) $val
                        }
                    } elseif {$type eq "fontDialog"} {
                        if {$opt eq "-language"} {
                            set lang_ptr [gtk_ffi::call pango_language_from_string pointer string $val]
                            gtk_ffi::call gtk_font_dialog_set_language void pointer $ptr pointer $lang_ptr
                            set ::gcl::data_store($ptr,-language) $val
                        } elseif {$opt eq "-filter"} {
                            if {$val eq "" || $val == 0} {
                                if {[info exists ::gcl::font_dialog_filter($ptr)]} {
                                    set prev $::gcl::font_dialog_filter($ptr)
                                    if {[info commands $prev] ne ""} { catch { $prev destroy } }
                                    unset -nocomplain ::gcl::font_dialog_filter($ptr)
                                }
                                gtk_ffi::call gtk_font_dialog_set_filter void pointer $ptr pointer 0
                                set ::gcl::data_store($ptr,-filter) ""
                            } elseif {[info commands $val] ne "" || ([string is integer -strict $val] && $val > 10000)} {
                                if {[info exists ::gcl::font_dialog_filter($ptr)]} {
                                    set prev $::gcl::font_dialog_filter($ptr)
                                    if {[info commands $prev] ne "" && $prev ne $val} { catch { $prev destroy } }
                                    unset -nocomplain ::gcl::font_dialog_filter($ptr)
                                }
                                set flt_ptr [gcl::get_ptr $val]
                                gtk_ffi::call gtk_font_dialog_set_filter void pointer $ptr pointer $flt_ptr
                                set ::gcl::data_store($ptr,-filter) $val
                            } else {
                                # Script provided: dynamically wrap in a customFilter
                                if {[info exists ::gcl::font_dialog_filter($ptr)]} {
                                    set prev $::gcl::font_dialog_filter($ptr)
                                    if {[info commands $prev] ne ""} { catch { $prev destroy } }
                                    unset -nocomplain ::gcl::font_dialog_filter($ptr)
                                }
                                set flt_cmd [gcl::customFilter $val]
                                set ::gcl::font_dialog_filter($ptr) $flt_cmd
                                set flt_ptr [gcl::get_ptr $flt_cmd]
                                gtk_ffi::call gtk_font_dialog_set_filter void pointer $ptr pointer $flt_ptr
                                set ::gcl::data_store($ptr,-filter) $flt_cmd
                            }
                        } else {
                            set ::gcl::data_store($ptr,$opt) $val
                        }
                    } elseif {$type eq "fontDialogButton"} {
                        if {$opt eq "-font" || $opt eq "-fontDesc"} {
                            if {[string is integer -strict $val] && $val > 10000} {
                                gtk_ffi::call gtk_font_dialog_button_set_font_desc void pointer $ptr pointer $val
                            } else {
                                set font_desc [gtk_ffi::call pango_font_description_from_string pointer string $val]
                                gtk_ffi::call gtk_font_dialog_button_set_font_desc void pointer $ptr pointer $font_desc
                                gtk_ffi::call pango_font_description_free void pointer $font_desc
                            }
                        } elseif {$opt eq "-dialog"} {
                            set dialog_ptr [gcl::get_ptr $val]
                            gtk_ffi::call gtk_font_dialog_button_set_dialog void pointer $ptr pointer $dialog_ptr
                            set ::gcl::data_store($ptr,-dialog) $val
                        } elseif {$opt eq "-language"} {
                            set lang_ptr [gtk_ffi::call pango_language_from_string pointer string $val]
                            gtk_ffi::call gtk_font_dialog_button_set_language void pointer $ptr pointer $lang_ptr
                            set ::gcl::data_store($ptr,-language) $val
                        } else {
                            set ::gcl::data_store($ptr,$opt) $val
                        }
                    } else {
                        set ::gcl::data_store($ptr,$opt) $val
                    }
                }
            }
        }
    }

    ## @brief Retrieves a widget property or data value.
    proc cget_widget {ptr type opt} {
        set ptr [gcl::normalize_ptr $ptr]
        variable options; variable data_store
        if {$opt eq "-angle" && $type eq "label"} {
            if {[info exists ::gcl::label_angle($ptr)] && $::gcl::label_angle($ptr) ne ""} {
                return $::gcl::label_angle($ptr)
            }
            return 0
        }
        if {$opt eq "-actions" && $type eq "drawingArea"} {
            return [expr {[info exists ::gcl::drawingarea_actions($ptr)] ? $::gcl::drawingarea_actions($ptr) : ""}]
        }
        if {$opt eq "-smartQuotes" && [gcl::is_text_widget $type]} {
            return [expr {[info exists ::gcl::smart_quotes($ptr)] ? $::gcl::smart_quotes($ptr) : 0}]
        }
        if {$opt eq "-smartQuoteStyle" && [gcl::is_text_widget $type]} {
            return [expr {[info exists ::gcl::smart_quote_style($ptr)] ? $::gcl::smart_quote_style($ptr) : "english"}]
        }
        if {$opt eq "-smartQuotesWrapSelection" && [gcl::is_text_widget $type]} {
            return [expr {[info exists ::gcl::smart_quotes_wrap($ptr)] ? $::gcl::smart_quotes_wrap($ptr) : 1}]
        }
        if {[info exists ::gcl::ptr_to_cmd($ptr)]} {
            set obj $::gcl::ptr_to_cmd($ptr)
            if {[info commands $obj] ne "" && [info object isa object $obj]} {
                if {[catch {$obj cget $opt} val] == 0} {
                    return $val
                }
            }
        }
        if {$opt eq "-tooltip"} {
            if {[is_widget_type $type]} {
                return [gtk_ffi::get_property $ptr "tooltip-markup" string]
            } elseif {$type eq "menuItem"} {
                return [expr {[info exists data_store($ptr,$opt)] ? $data_store($ptr,$opt) : ""}]
            }
        }
        if {$opt eq "-data"} { return [expr {[info exists data_store($ptr)] ? $data_store($ptr) : ""}] }
        if {[gcl::is_window_type $type] && $opt in {-width -defaultWidth -default-width -height -defaultHeight -default-height}} {
            set w_ptr [gcl::malloc 4]
            set h_ptr [gcl::malloc 4]
            gtk_ffi::call gtk_window_get_default_size void pointer $ptr pointer $w_ptr pointer $h_ptr
            set dw [gtk_ffi::peek $w_ptr 0 int]
            set dh [gtk_ffi::peek $h_ptr 0 int]
            gcl::free $w_ptr
            gcl::free $h_ptr
            if {$opt in {-width -defaultWidth -default-width}} { return $dw } else { return $dh }
        }
        if {$opt eq "-defaultWidth" || $opt eq "-default-width"} { set opt "-widthRequest" }
        if {$opt eq "-defaultHeight" || $opt eq "-default-height"} { set opt "-heightRequest" }
        if {$opt eq "-width"} { set opt "-widthRequest" }
        if {$opt eq "-height"} { set opt "-heightRequest" }
        if {$opt eq "-widthGroup"} { return [expr {[info exists ::gcl::widget_size_group($ptr,1)] ? $::gcl::widget_size_group($ptr,1) : ""}] }
        if {$opt eq "-heightGroup"} { return [expr {[info exists ::gcl::widget_size_group($ptr,2)] ? $::gcl::widget_size_group($ptr,2) : ""}] }
        set opts $options($type)
        if {[info exists options(common)] && [is_widget_type $type]} { set opts [dict merge $opts $options(common)] }
        if {[dict exists $opts $opt]} {
            set entry [dict get $opts $opt]
            if {[lindex $entry 0] eq "property"} {
                set p_type [lindex $entry 2]
                if {$p_type eq "tabs"} {
                    set tabs_ptr [gtk_ffi::get_property $ptr [lindex $entry 1] tabs]
                    if {$tabs_ptr == 0} { return {} }
                    set size [gtk_ffi::call pango_tab_array_get_size int pointer $tabs_ptr]
                    set result {}
                    set loc_ptr [gcl::malloc 4]
                    set align_ptr [gcl::malloc 4]
                    for {set i 0} {$i < $size} {incr i} {
                        gtk_ffi::call pango_tab_array_get_tab void pointer $tabs_ptr int $i pointer $align_ptr pointer $loc_ptr
                        lappend result [gtk_ffi::peek $loc_ptr 0 int]
                    }
                    gcl::free $loc_ptr
                    gcl::free $align_ptr
                    gtk_ffi::call pango_tab_array_free void pointer $tabs_ptr
                    return $result
                }
                return [gtk_ffi::get_property $ptr [lindex $entry 1] $p_type]
            }
            if {$opt eq "-active" && ($type eq "comboBox" || $type eq "checkButton" || $type eq "toggleButton")} { 
                if {$type eq "comboBox"} { return [gtk_ffi::call gtk_combo_box_get_active int pointer $ptr] }
                return [gtk_ffi::get_property $ptr "active" bool]
            }
            if {$opt eq "-drawIndicator" && $type eq "checkButton"} {
                return [expr {[info exists ::gcl::check_draw_indicator($ptr)] ? $::gcl::check_draw_indicator($ptr) : 1}]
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
            if {$opt eq "-spaceDraw" && ($type eq "sourceView" || $type eq "sourceMap")} {
                return [expr {[info exists ::gcl::space_draw($ptr)] ? $::gcl::space_draw($ptr) : 0}]
            }
            if {($opt eq "-file" || $opt eq "-filename") && ($type eq "video" || $type eq "audio")} {
                return [expr {[info exists ::gcl::media_files($ptr)] ? $::gcl::media_files($ptr) : ""}]
            }
            if {$opt eq "-model" && ($type eq "columnView" || $type eq "listView" || $type eq "dropDown")} {
                return [expr {[info exists ::gcl::model_vars($ptr)] ? $::gcl::model_vars($ptr) : ""}]
            }
            if {$opt eq "-variable"} { 
                if {[info exists ::gcl::entry_vars($ptr)]} { return $::gcl::entry_vars($ptr) }
                if {[info exists ::gcl::searchEntry_vars($ptr)]} { return $::gcl::searchEntry_vars($ptr) }
                if {[info exists ::gcl::combo_vars($ptr)]} { return $::gcl::combo_vars($ptr) }
                if {[info exists ::gcl::check_vars($ptr)]} { return $::gcl::check_vars($ptr) }
                return ""
            }
            if {$opt eq "-geometry" && [gcl::is_window_type $type]} {
                set w [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
                set h [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
                return [list 0 0 $w $h]
            }
            if {($opt eq "-hPolicy" || $opt eq "-hscrollbarPolicy") && $type eq "scrolledWindow"} {
                set p [gtk_ffi::get_property $ptr "hscrollbar-policy" int]
                set map {0 always 1 automatic 2 never}
                return [expr {[dict exists $map $p] ? [dict get $map $p] : $p}]
            }
            if {($opt eq "-vPolicy" || $opt eq "-vscrollbarPolicy") && $type eq "scrolledWindow"} {
                set p [gtk_ffi::get_property $ptr "vscrollbar-policy" int]
                set map {0 always 1 automatic 2 never}
                return [expr {[dict exists $map $p] ? [dict get $map $p] : $p}]
            }
            if {$opt eq "-child"} {
                set child_ptr [gcl::normalize_ptr [gtk_ffi::get_property $ptr "child" object]]
                if {$child_ptr == 0 || $child_ptr eq "0x0000000000000000"} { return "" }
                variable ptr_to_cmd
                if {[info exists ptr_to_cmd($child_ptr)]} { return $ptr_to_cmd($child_ptr) }
                return $child_ptr
            }
            if {$opt eq "-position" && $type eq "paned"} {
                set orient [gtk_ffi::call gtk_orientable_get_orientation int pointer $ptr]
                set size [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
                if {$orient == 0} { set size [gtk_ffi::call gtk_widget_get_width int pointer $ptr] }
                set pos [gtk_ffi::get_property $ptr "position" int]
                if {$size > 0} { return [expr {double($pos) / $size}] }
                if {[info exists ::gcl::paned_position($ptr)]} { return $::gcl::paned_position($ptr) }
                if {[info exists ::gcl::paned_proportion($ptr)]} { return $::gcl::paned_proportion($ptr) }
                return 0.0
            }
            if {$opt eq "-proportion" && $type eq "paned"} {
                set orient [gtk_ffi::call gtk_orientable_get_orientation int pointer $ptr]
                set size [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
                if {$orient == 0} { set size [gtk_ffi::call gtk_widget_get_width int pointer $ptr] }
                set pos [gtk_ffi::get_property $ptr "position" int]
                if {$size > 0} { return [expr {double($pos) / $size}] }
                if {[info exists ::gcl::paned_proportion($ptr)]} { return $::gcl::paned_proportion($ptr) }
                if {[info exists ::gcl::paned_position($ptr)]} { return $::gcl::paned_position($ptr) }
                return 0.0
            }
            if {$opt eq "-monitor" && [gcl::is_window_type $type]} {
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
            if {($opt eq "-x" || $opt eq "-y") && [gcl::is_window_type $type]} {
                if {$opt eq "-x"} { return [expr {[info exists ::gcl::window_x($ptr)] ? $::gcl::window_x($ptr) : 0}] }
                return [expr {[info exists ::gcl::window_y($ptr)] ? $::gcl::window_y($ptr) : 0}]
            }
            if {$opt eq "-headerBar" && [gcl::is_window_type $type]} {
                set hb_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_window_get_titlebar pointer pointer $ptr]]
                if {$hb_ptr == 0 || $hb_ptr eq "0x0000000000000000"} { return "" }
                variable ptr_to_cmd
                if {[info exists ptr_to_cmd($hb_ptr)]} { return $ptr_to_cmd($hb_ptr) }
                return $hb_ptr
            }
            if {$opt eq "-title" && [gcl::is_window_type $type]} {
                return [gtk_ffi::get_property $ptr "title" string]
            }
            if {$opt eq "-useHeaderBar" && [gcl::is_window_type $type]} {
                return [expr {[info exists ::gcl::window_use_header($ptr)] ? $::gcl::window_use_header($ptr) : ([gcl::is_windows] ? 0 : 1)}]
            }
            if {[lindex $entry 0] eq "special"} {
                if {$type eq "webView"} {
                    if {$opt eq "-uri"} {
                        return [gtk_ffi::call webkit_web_view_get_uri string pointer $ptr]
                    }
                    if {$opt eq "-backgroundColor"} {
                        set rgba [gtk_ffi::malloc 16]
                        gtk_ffi::call webkit_web_view_get_background_color void pointer $ptr pointer $rgba
                        set col_str [gtk_ffi::call gdk_rgba_to_string string pointer $rgba]
                        gtk_ffi::free $rgba
                        return $col_str
                    }
                    if {$opt eq "-developerExtras"} {
                        set settings [gtk_ffi::call webkit_web_view_get_settings pointer pointer $ptr]
                        if {$settings != 0} {
                            return [gtk_ffi::call webkit_settings_get_enable_developer_extras bool pointer $settings]
                        }
                        return 0
                    }
                    if {$opt eq "-onConsoleMessage"} {
                        return [expr {[info exists ::gcl::webview_console_cb($ptr)] ? $::gcl::webview_console_cb($ptr) : ""}]
                    }
                    if {$opt eq "-onLoadChanged"} {
                        return [expr {[info exists ::gcl::signal_scripts($ptr,$opt)] ? $::gcl::signal_scripts($ptr,$opt) : ""}]
                    }
                }
                if {$type eq "fontButton"} {
                    if {$opt eq "-font" || $opt eq "-fontName"} {
                        return [gtk_ffi::call gtk_font_chooser_get_font string pointer $ptr]
                    }
                    if {$opt eq "-language"} {
                        set lang [gtk_ffi::call gtk_font_chooser_get_language string pointer $ptr]
                        if {$lang eq "" && [info exists data_store($ptr,-language)]} { return $data_store($ptr,-language) }
                        return $lang
                    }
                    if {$opt eq "-features" || $opt eq "-fontFeatures"} {
                        set feats [gtk_ffi::call gtk_font_chooser_get_font_features string pointer $ptr]
                        if {$feats eq "" && [info exists data_store($ptr,-features)]} { return $data_store($ptr,-features) }
                        return $feats
                    }
                }
                if {$type eq "fontDialog"} {
                    if {$opt eq "-language"} {
                        set lang_ptr [gtk_ffi::call gtk_font_dialog_get_language pointer pointer $ptr]
                        if {$lang_ptr != 0} {
                            return [gtk_ffi::call pango_language_to_string string pointer $lang_ptr]
                        }
                        return [expr {[info exists data_store($ptr,-language)] ? $data_store($ptr,-language) : ""}]
                    }
                    if {$opt eq "-filter"} {
                        set flt_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_font_dialog_get_filter pointer pointer $ptr]]
                        if {$flt_ptr == 0 || $flt_ptr eq "0x0000000000000000"} { return "" }
                        if {[info exists ::gcl::font_dialog_filter($ptr)]} {
                            return $::gcl::font_dialog_filter($ptr)
                        }
                        if {[info exists ::gcl::ptr_to_cmd($flt_ptr)]} {
                            return $::gcl::ptr_to_cmd($flt_ptr)
                        }
                        if {[info exists data_store($ptr,-filter)]} { return $data_store($ptr,-filter) }
                        return $flt_ptr
                    }
                }
                if {$type eq "fontDialogButton"} {
                    if {$opt eq "-font"} {
                        set desc [gtk_ffi::call gtk_font_dialog_button_get_font_desc pointer pointer $ptr]
                        if {$desc != 0} {
                            return [gtk_ffi::call pango_font_description_to_string string pointer $desc]
                        }
                        return ""
                    }
                    if {$opt eq "-fontDesc"} {
                        return [gtk_ffi::call gtk_font_dialog_button_get_font_desc pointer pointer $ptr]
                    }
                    if {$opt eq "-dialog"} {
                        set d_ptr [gcl::normalize_ptr [gtk_ffi::call gtk_font_dialog_button_get_dialog pointer pointer $ptr]]
                        if {$d_ptr != 0 && [info exists ::gcl::ptr_to_cmd($d_ptr)]} {
                            return $::gcl::ptr_to_cmd($d_ptr)
                        }
                        if {[info exists data_store($ptr,-dialog)]} { return $data_store($ptr,-dialog) }
                        return $d_ptr
                    }
                    if {$opt eq "-language"} {
                        set lang_ptr [gtk_ffi::call gtk_font_dialog_button_get_language pointer pointer $ptr]
                        if {$lang_ptr != 0} {
                            return [gtk_ffi::call pango_language_to_string string pointer $lang_ptr]
                        }
                        return [expr {[info exists data_store($ptr,-language)] ? $data_store($ptr,-language) : ""}]
                    }
                }
                variable canvas_grid; variable canvas_gridcolor; variable canvas_snap
                if {$opt eq "-grid"} { return [expr {[info exists canvas_grid($ptr)] ? $canvas_grid($ptr) : 0}] }
                if {$opt eq "-gridcolor"} { return [expr {[info exists canvas_gridcolor($ptr)] ? $canvas_gridcolor($ptr) : "#444444"}] }
                if {$opt eq "-snap"} { return [expr {[info exists canvas_snap($ptr)] ? $canvas_snap($ptr) : 0}] }
                if {$opt eq "-background" || $opt eq "-bg"} {
                    if {[info exists gcl::canvas_background($ptr)]} { return $gcl::canvas_background($ptr) }
                    # Try getting the command name to use the array with cmd index
                    variable ptr_to_cmd
                    if {[info exists ptr_to_cmd($ptr)]} {
                        set cmd $ptr_to_cmd($ptr)
                        if {[info exists gcl::canvas_background($cmd)]} { return $gcl::canvas_background($cmd) }
                    }
                }
                return [expr {[info exists data_store($ptr,$opt)] ? $data_store($ptr,$opt) : ""}]
            }
        }
        set msg "Unknown option '$opt' for widget type '$type'"
        gcl::show_warning $msg
        error $msg
    }

    proc range_var_trace {ptr varname name1 name2 op} {
        if {[gcl::get_trace_var_exists $varname $name1 $name2]} {
            set val [gcl::get_trace_var_val $varname $name1 $name2]
            set type "scale"
            if {[info exists ::gcl::ptr_to_type($ptr)]} {
                set type $::gcl::ptr_to_type($ptr)
            }
            if {$type eq "spinButton"} {
                set cur [gtk_ffi::call gtk_spin_button_get_value double pointer $ptr]
            } else {
                set cur [gtk_ffi::call gtk_range_get_value double pointer $ptr]
            }
            if {[info exists ::gcl::range_round($ptr)]} {
                set d [set ::gcl::range_round($ptr)]
                catch {
                    set val [format "%.${d}f" $val]
                    set cur [format "%.${d}f" $cur]
                }
            }
            if {$cur != $val} {
                if {$type eq "spinButton"} {
                    gtk_ffi::call gtk_spin_button_set_value void pointer $ptr double $val
                } else {
                    gtk_ffi::call gtk_range_set_value void pointer $ptr double $val
                }
            }
        }
    }
    proc range_value_changed_cb {varname widget} {
        set ptr [gcl::get_ptr $widget]
        set type "scale"
        if {[info exists ::gcl::ptr_to_type($ptr)]} {
            set type $::gcl::ptr_to_type($ptr)
        }
        if {$type eq "spinButton"} {
            set val [gtk_ffi::call gtk_spin_button_get_value double pointer $ptr]
        } else {
            set val [gtk_ffi::call gtk_range_get_value double pointer $ptr]
        }
        if {[info exists ::gcl::range_round($ptr)]} {
            set d [set ::gcl::range_round($ptr)]
            set val [format "%.${d}f" $val]
        }
        set fq_var [gcl::canonical_varname $varname]
        if {[info exists $fq_var]} {
            set cur [set $fq_var]
            if {[info exists ::gcl::range_round($ptr)]} {
                catch { set cur [format "%.${d}f" $cur] }
            }
            if {$cur == $val} { return }
        }
        set $fq_var $val
    }

    ## @brief High-level signal callback dispatcher.
    proc signal_callback {ptr script args} {
        variable ptr_to_cmd; variable signal_trace; variable error_monitor
        
        # puts "DEBUG: signal_callback ptr=$ptr args=$args"
        
        set ptr [gcl::normalize_ptr $ptr]
        
        if {![info exists ptr_to_cmd($ptr)]} {
            return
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
                if {[string match "Gtk*" $gtype_name] && [lsearch -exact {GtkSingleSelection GtkMultiSelection GtkNoSelection GtkStringList GtkFilter GtkSorter GtkCustomFilter GtkCustomSorter GtkMultiSorter GtkDragSource GtkDropTarget} $gtype_name] == -1} {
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
            set sel_str ""
            
            set ::gcl::suppress_warnings 1
            if {$type eq "dropDown"} {
                catch { set val [$cmd cget -selected] }
                catch { set sel_str [$cmd get] }
            } elseif {[catch { set val [$cmd cget -value] }]} {
                if {[catch { set val [$cmd cget -active] }]} {
                    catch { set val [$cmd cget -text] }
                }
            }
            if {$type eq "selectionModel"} { catch { set val [$cmd getSelection] } }
            if {$val eq "" && [lsearch -exact {entry searchEntry text} $type] == -1} { set val "0" }
            lappend map %v $val %s $sel_str
            
            set data_val ""
            catch { set data_val [$cmd cget -data] }
            lappend map %d $data_val
            
            set ::gcl::suppress_warnings 0
        } else {
            lappend map %W $cmd %v 0 %d "" %s ""
        }
        
        set i 0; foreach arg $args { lappend map "%$i" $arg; incr i }
        set status [catch {gcl::eval_callback $script $map} err opts]
        if {$status != 0 && $status != 2} {
            if {$error_monitor} {
                puts "===================================================="
                puts "ERROR in signal callback ($cmd / $signal_name)"
                puts "Script: $script"
                puts "Parameters: $map"
                puts "Error: $err"
                puts "Traceback: [dict get $opts -errorinfo]"
                puts "===================================================="
            }
            return ""
        }
        return $err
    }

    ## @brief Event click callback dispatcher for widgets.
    proc gesture_click_callback {ptr script event_type gesture n_press x y} {
        variable ptr_to_cmd; variable error_monitor
        set ptr [gcl::normalize_ptr $ptr]
        if {![info exists ptr_to_cmd($ptr)]} { return }
        set cmd $ptr_to_cmd($ptr)
        
        # Get dimensions and button
        set w [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
        set h [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
        set button [gtk_ffi::call gtk_gesture_single_get_current_button int pointer $gesture]
        
        set data_val ""
        catch { set data_val [$cmd cget -data] }
        
        set map [list %W $cmd %x $x %y $y %w $w %H $h %b $button %d $data_val]
        set status [catch {gcl::eval_callback $script $map} err opts]
        if {$status != 0 && $status != 2} {
            if {$error_monitor} {
                puts "===================================================="
                puts "ERROR in gesture click callback ($cmd / $event_type)"
                puts "Script: $script"
                puts "Parameters: $map"
                puts "Error: $err"
                puts "Traceback: [dict get $opts -errorinfo]"
                puts "===================================================="
            }
        }
    }

    # @brief Marshals a GtkEventControllerScroll "scroll" signal to a Tcl callback.
    # Reads the active GdkModifierType bitmask via gtk_event_controller_get_current_event_state
    # and converts it to a list of modifier names (shift, lock, control, alt, super, hyper, meta).
    # Returns 1 (GDK_EVENT_STOP) if the callback returns truthy, else 0 (GDK_EVENT_PROPAGATE).
    proc scroll_controller_callback {ptr is_lambda arg_list body_or_cmd controller dx dy} {
        variable ptr_to_cmd; variable error_monitor
        set state_mask [gtk_ffi::call gtk_event_controller_get_current_event_state int pointer $controller]
        set state [list]
        if {$state_mask & 1}         { lappend state shift }
        if {$state_mask & 2}         { lappend state lock }
        if {$state_mask & 4}         { lappend state control }
        if {$state_mask & 8}         { lappend state alt }
        if {$state_mask & 67108864}  { lappend state super }
        if {$state_mask & 134217728} { lappend state hyper }
        if {$state_mask & 268435456} { lappend state meta }

        if {$is_lambda} {
            set status [catch {apply [list $arg_list $body_or_cmd ::] $dx $dy $state} res opts]
        } else {
            set status [catch {uplevel #0 [concat $body_or_cmd [list $dx $dy $state]]} res opts]
        }
        if {$status != 0 && $status != 2} {
            if {$error_monitor} {
                set cmd [expr {[info exists ptr_to_cmd([gcl::normalize_ptr $ptr])] ? $ptr_to_cmd([gcl::normalize_ptr $ptr]) : $ptr}]
                puts "===================================================="
                puts "ERROR in scroll controller callback ($cmd)"
                puts "Error: $res"
                puts "Traceback: [dict get $opts -errorinfo]"
                puts "===================================================="
            }
            return 0
        }
        if {[string is boolean -strict $res] && $res} {
            return 1
        }
        return 0
    }


    ## @brief Translates a Gcl-style position string to a GtkTextIter.
    proc posToIter {buf_ptr pos iter_ptr} {
        set pos [string map {" " ""} $pos] ;# normalize 'selection start' -> 'selectionstart'
        
        # Handle modifiers if present (e.g. 'insert - 1 lines')
        set base $pos
        set modifier ""
        if {[regexp {^([^+-]+)(.*)$} $pos -> base modifier]} {
             set base [string trim $base]
             set modifier [string trim $modifier]
        }

        set found 0
        ::switch -nocase -- $base {
            "start" { gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf_ptr pointer $iter_ptr; set found 1 }
            "end" { gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf_ptr pointer $iter_ptr; set found 1 }
            "insert" - "cursor" {
                set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf_ptr]
                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
                set found 1
            }
            "selection_bound" {
                set mark [gtk_ffi::call gtk_text_buffer_get_selection_bound pointer pointer $buf_ptr]
                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
                set found 1
            }
            "selectionstart" - "selectionend" {
                set it1 [gcl::malloc 80]; set it2 [gcl::malloc 80]
                set has_sel [gtk_ffi::call gtk_text_buffer_get_selection_bounds bool pointer $buf_ptr pointer $it1 pointer $it2]
                if {$has_sel} {
                    set it [expr {[string match -nocase "*start" $base] ? $it1 : $it2}]
                    set offset [gtk_ffi::call gtk_text_iter_get_offset int pointer $it]
                    gtk_ffi::call gtk_text_buffer_get_iter_at_offset void pointer $buf_ptr pointer $iter_ptr int $offset
                    set found 1
                }
                gcl::free $it1; gcl::free $it2
            }
            default {
                if {[regexp {^([0-9]+)\.([0-9]+)$} $base -> line char]} {
                    gtk_ffi::call gtk_text_buffer_get_iter_at_line_offset void pointer $buf_ptr pointer $iter_ptr int $line int $char
                    set found 1
                } elseif {[regexp {^([0-9]+)\.end$} $base -> line]} {
                    gtk_ffi::call gtk_text_buffer_get_iter_at_line void pointer $buf_ptr pointer $iter_ptr int $line
                    gtk_ffi::call gtk_text_iter_forward_to_line_end bool pointer $iter_ptr
                    set found 1
                } else {
                    set mark [gtk_ffi::call gtk_text_buffer_get_mark pointer pointer $buf_ptr string $base]
                    if {$mark != 0} {
                        gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
                        set found 1
                    }
                }
            }
        }

        if {!$found} { return 0 }

        # Apply basic modifiers
        if {$modifier ne ""} {
            if {[regexp {^([+-])\s*([0-9]+)\s*(lines|chars|characters|c|l)$} $modifier -> op val unit]} {
                set delta [expr {$op eq "+" ? $val : -$val}]
                if {[string match "l*" $unit]} {
                    gtk_ffi::call gtk_text_iter_set_line void pointer $iter_ptr int [expr {[gtk_ffi::call gtk_text_iter_get_line int pointer $iter_ptr] + $delta}]
                } else {
                    gtk_ffi::call gtk_text_iter_set_offset void pointer $iter_ptr int [expr {[gtk_ffi::call gtk_text_iter_get_offset int pointer $iter_ptr] + $delta}]
                }
            } elseif {[regexp {^(start|end)$} $modifier -> loc]} {
                 if {$loc eq "start"} { gtk_ffi::call gtk_text_iter_set_line_offset void pointer $iter_ptr int 0 }
                 if {$loc eq "end"} { gtk_ffi::call gtk_text_iter_forward_to_line_end bool pointer $iter_ptr }
            }
        }
        return 1
    }

    proc create_default_tags {ptr} {
        variable default_tag_data
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        set table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer $buf]
        foreach {name props} $default_tag_data {
            set existing [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $name]
            if {$existing != 0} { continue }
            set tag [gtk_ffi::call gtk_text_tag_new pointer string $name]
            foreach {prop type val} $props {
                gtk_ffi::set_property $tag $prop $type $val
            }
            gtk_ffi::call gtk_text_tag_table_add void pointer $table pointer $tag
        }
    }

    ## @brief Converts a Markdown string to Pango markup.
    ##
    ## Supports the following Markdown elements:
    ##   - Headings (# H1, ## H2, ### H3+)
    ##   - Bold (**text** or __text__)
    ##   - Italic (*text* or _text_)
    ##   - Inline code (`code`)
    ##   - Tables (standard pipe syntax | col | col |) — rendered as Unicode
    ##     box-drawing grids wrapped in a monospace Pango span.
    ##
    ## Used by gcl::label (via -useMarkdown, -text, set, and -variable binding)
    ## and gcl::text (when -dynamicMDTable is 0).
    ##
    ## @param str string  The raw Markdown string to convert.
    ## @return string     The resulting Pango markup string.
    proc markdownToPango {str} {
        # 0. Escape Pango-unfriendly characters first
        set str [string map {& &amp; < &lt; > &gt;} $str]
        
        # 1. Handle headings and Tables
        set lines [split $str \n]
        set processedLines {}
        set in_table 0
        set table_matrix {}
        set table_separator_idx -1
        
        proc render_table {matrix sep_idx} {
            if {[llength $matrix] == 0} { return "" }
            set headers [lindex $matrix 0]
            set num_cols [llength $headers]
            if {$sep_idx != -1} {
                set matrix [lreplace $matrix $sep_idx $sep_idx]
            }
            set data_rows [lrange $matrix 1 end]
            
            set col_widths {}
            for {set c 0} {$c < $num_cols} {incr c} {
                set max_len [string length [lindex $headers $c]]
                foreach row $data_rows {
                    set cell_len [string length [lindex $row $c]]
                    if {$cell_len > $max_len} { set max_len $cell_len }
                }
                lappend col_widths $max_len
            }
            
            set top_border "┌"
            set col_idx 0
            foreach w $col_widths {
                append top_border [string repeat "─" [expr {$w + 2}]]
                if {$col_idx < $num_cols - 1} { append top_border "┬" }
                incr col_idx
            }
            append top_border "┐"
            
            set header_line "│"
            set col_idx 0
            foreach header $headers w $col_widths {
                set pad_len [expr {$w - [string length $header]}]
                append header_line " " $header [string repeat " " $pad_len] " │"
                incr col_idx
            }
            
            set mid_border "├"
            set col_idx 0
            foreach w $col_widths {
                append mid_border [string repeat "─" [expr {$w + 2}]]
                if {$col_idx < $num_cols - 1} { append mid_border "┼" }
                incr col_idx
            }
            append mid_border "┤"
            
            set data_lines {}
            foreach row $data_rows {
                set row_line "│"
                set col_idx 0
                foreach cell $row w $col_widths {
                    set pad_len [expr {$w - [string length $cell]}]
                    append row_line " " $cell [string repeat " " $pad_len] " │"
                    incr col_idx
                }
                lappend data_lines $row_line
            }
            
            set bot_border "└"
            set col_idx 0
            foreach w $col_widths {
                append bot_border [string repeat "─" [expr {$w + 2}]]
                if {$col_idx < $num_cols - 1} { append bot_border "┴" }
                incr col_idx
            }
            append bot_border "┘"
            
            set table_text "$top_border\n$header_line\n$mid_border\n"
            foreach line $data_lines { append table_text "$line\n" }
            append table_text "$bot_border"
            
            return "<span font_family='monospace'>$table_text</span>"
        }

        foreach line $lines {
            set trimmed [string trim $line]

            # Detect horizontal rule (e.g. ---, ***, ___)
            set is_hr [regexp {^\s*([-*_])(?:\s*\1){2,}\s*$} $trimmed]

            # Table rows or table separator lines (must not be an HR and must contain pipes)
            set is_table_row [expr {!$is_hr && ([regexp {^\|.*\|$} $trimmed] || ([regexp {^\s*\|?\s*[:\- |]+\s*\|?\s*$} $trimmed] && [string match "*|*" $trimmed]))}]

            if {$is_table_row} {
                if {!$in_table} { set in_table 1; set table_matrix {}; set table_separator_idx -1 }
                
                if {[regexp {^\s*\|?\s*[:\- |]+\s*\|?\s*$} $trimmed]} {
                    if {$table_separator_idx == -1} { set table_separator_idx [llength $table_matrix] }
                }
                
                set t_line $trimmed
                if {[string index $t_line 0] eq "|"} { set t_line [string range $t_line 1 end] }
                if {[string index $t_line end] eq "|"} { set t_line [string range $t_line 0 end-1] }
                set row [split $t_line |]
                set cleanRow {}
                foreach cell $row { lappend cleanRow [string trim $cell] }
                lappend table_matrix $cleanRow
                continue
            } else {
                if {$in_table} {
                    lappend processedLines [render_table $table_matrix $table_separator_idx]
                    set in_table 0
                }
            }

            if {$is_hr} {
                lappend processedLines "<span foreground='#555555'>━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━</span>"
                continue
            }

            if {[regexp {^(#+)\s+(.*)} $line -> hashes content]} {
                set level [string length $hashes]
                set size "large"
                if {$level == 1} { set size "xx-large" }
                if {$level == 2} { set size "x-large" }
                set line "<span size='$size'><b>$content</b></span>"
            }
            lappend processedLines $line
        }
        if {$in_table} {
            lappend processedLines [render_table $table_matrix $table_separator_idx]
        }
        set str [join $processedLines \n]
        
        # 2. Handle bold (**)
        set str [regsub -all {\*\*(.*?)\*\*} $str {<b>\1</b>}]
        # Handle bold (__)
        set str [regsub -all {__(.*?)__} $str {<b>\1</b>}]
        # Handle italic (*)
        set str [regsub -all {\*(.*?)\*} $str {<i>\1</i>}]
        # Handle italic (_)
        set str [regsub -all {_(.*?)_} $str {<i>\1</i>}]
        
        # Handle inline code (`)
        set str [regsub -all {`(.*?)`} $str {<span face='monospace' background='#333333' foreground='#ffffff'> \1 </span>}]

        # Normalize closing order for nested tags if needed
        set str [string map {</b></i> </i></b>} $str]
        return $str
    }

    proc _insert_markup_block {ptr buf text pos} {
        set pango_markup [gcl::markdownToPango $text]
        gcl::insertMarkup $ptr $pango_markup $pos
    }

    proc _textview_resized_tick {ptr widget clock} {
        if {![info exists ::gcl::textview_tables($ptr)]} {
            return 0
        }
        
        set width [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
        if {$width < 100} {
            return 1
        }
        
        # Guard: only resize if the width has actually changed
        if {[info exists ::gcl::textview_last_width($ptr)] && $::gcl::textview_last_width($ptr) == $width} {
            return 1
        }
        set ::gcl::textview_last_width($ptr) $width
        
        set target_width [expr {$width - 35}]
        if {$target_width < 100} { set target_width 100 }
        
        set active_tables {}
        foreach entry $::gcl::textview_tables($ptr) {
            lassign $entry sw cv num_cols col_cmds
            if {[info commands $sw] eq ""} continue
            
            # Check if the widget is still parented by the GtkTextView
            set sw_ptr [$sw pointer]
            if {$sw_ptr == 0 || ![gtk_ffi::is_valid_gobject $sw_ptr]} {
                catch {rename $sw ""}
                catch {rename $cv ""}
                foreach col_cmd $col_cmds { catch {rename $col_cmd ""} }
                continue
            }
            
            set parent [gtk_ffi::call gtk_widget_get_parent pointer pointer $sw_ptr]
            if {$parent != $ptr} {
                catch {rename $sw ""}
                catch {rename $cv ""}
                foreach col_cmd $col_cmds { catch {rename $col_cmd ""} }
                continue
            }
            
            lappend active_tables $entry
            
            $sw configure -widthRequest $target_width
            
            set col_width [expr {$target_width / $num_cols}]
            if {$col_width < 50} { set col_width 50 }
            
            foreach col_cmd $col_cmds {
                if {[info commands $col_cmd] ne ""} {
                    $col_cmd configure -fixedWidth $col_width
                }
            }
        }
        set ::gcl::textview_tables($ptr) $active_tables
        return 1
    }

    proc _insert_table_block {ptr buf table_lines pos} {
        set matrix {}
        set separatorIdx -1
        set rowIdx 0
        foreach line $table_lines {
            set line [string trim $line]
            if {$line eq ""} continue
            
            if {[regexp {^\s*\|?\s*[:\- |]+\s*\|?\s*$} $line]} {
                if {$separatorIdx == -1} { set separatorIdx $rowIdx }
            }

            if {[string index $line 0] eq "|"} { set line [string range $line 1 end] }
            if {[string index $line end] eq "|"} { set line [string range $line 0 end-1] }
            set row [split $line |]
            
            set cleanRow {}
            foreach cell $row {
                lappend cleanRow [string trim $cell]
            }
            lappend matrix $cleanRow
            incr rowIdx
        }
        
        if {[llength $matrix] == 0} return
        set headers [lindex $matrix 0]
        set num_cols [llength $headers]
        
        if {$separatorIdx != -1} {
            set matrix [lreplace $matrix $separatorIdx $separatorIdx]
        }
        
        set data_rows [lrange $matrix 1 end]
        
        # If -dynamicMDTable is disabled (0), render as styled text
        if {![info exists ::gcl::dynamic_md_table($ptr)] || !$::gcl::dynamic_md_table($ptr)} {
            # Calculate maximum character length for each column
            set col_widths {}
            for {set c 0} {$c < $num_cols} {incr c} {
                set max_len [string length [lindex $headers $c]]
                foreach row $data_rows {
                    set cell_len [string length [lindex $row $c]]
                    if {$cell_len > $max_len} {
                        set max_len $cell_len
                    }
                }
                lappend col_widths $max_len
            }
            
            # Build top border
            set top_border "┌"
            set col_idx 0
            foreach w $col_widths {
                append top_border [string repeat "─" [expr {$w + 2}]]
                if {$col_idx < $num_cols - 1} {
                    append top_border "┬"
                }
                incr col_idx
            }
            append top_border "┐"
            
            # Build header line
            set header_line "│"
            set col_idx 0
            foreach header $headers w $col_widths {
                set pad_len [expr {$w - [string length $header]}]
                append header_line " " $header [string repeat " " $pad_len] " │"
                incr col_idx
            }
            
            # Build middle border
            set mid_border "├"
            set col_idx 0
            foreach w $col_widths {
                append mid_border [string repeat "─" [expr {$w + 2}]]
                if {$col_idx < $num_cols - 1} {
                    append mid_border "┼"
                }
                incr col_idx
            }
            append mid_border "┤"
            
            # Build data rows
            set data_lines {}
            foreach row $data_rows {
                set row_line "│"
                set col_idx 0
                foreach cell $row w $col_widths {
                    set pad_len [expr {$w - [string length $cell]}]
                    append row_line " " $cell [string repeat " " $pad_len] " │"
                    incr col_idx
                }
                lappend data_lines $row_line
            }
            
            # Build bottom border
            set bot_border "└"
            set col_idx 0
            foreach w $col_widths {
                append bot_border [string repeat "─" [expr {$w + 2}]]
                if {$col_idx < $num_cols - 1} {
                    append bot_border "┴"
                }
                incr col_idx
            }
            append bot_border "┘"
            
            # Combine everything into standard text representation
            set table_text "$top_border\n$header_line\n$mid_border\n"
            foreach line $data_lines {
                append table_text "$line\n"
            }
            append table_text "$bot_border\n"
            
            # Insert inside the text view with the special <markdown-table> tag
            set iter [gcl::malloc 80]
            if {[gcl::posToIter $buf $pos $iter]} {
                set start_mark [gtk_ffi::call gtk_text_buffer_create_mark pointer pointer $buf string "tmp_tbl_start" pointer $iter bool 1]
                gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $table_text int -1
                
                # Apply the tag to the inserted table text range
                set end_iter [gcl::malloc 80]
                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $start_mark
                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $end_iter pointer [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
                
                # Get tag pointer
                set table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer $buf]
                set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string "<markdown-table>"]
                if {$tag != 0} {
                    gtk_ffi::call gtk_text_buffer_apply_tag void pointer $buf pointer $tag pointer $iter pointer $end_iter
                }
                
                gcl::free $end_iter
                gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer $start_mark
            }
            gcl::free $iter
            return
        }
        
        set store [gcl::listStore]
        foreach row $data_rows {
            while {[llength $row] < $num_cols} { lappend row "" }
            set row [lrange $row 0 [expr {$num_cols - 1}]]
            $store append $row
        }
        
        set tv_width [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
        if {$tv_width < 100} { set tv_width 500 }
        set target_width [expr {$tv_width - 35}]
        if {$target_width < 100} { set target_width 100 }
        
        set col_width [expr {$target_width / $num_cols}]
        if {$col_width < 50} { set col_width 50 }
        
        # Estimate height based on cell content wrapping
        set total_rows_height 0
        foreach row $data_rows {
            set max_lines 1
            for {set c 0} {$c < [llength $row]} {incr c} {
                set cell [lindex $row $c]
                set len [string length $cell]
                set chars_per_line [expr {$col_width / 7.5}]
                if {$chars_per_line < 10} { set chars_per_line 10 }
                set lines [expr {int(ceil(double($len) / $chars_per_line))}]
                if {$lines > $max_lines} { set max_lines $lines }
            }
            # 22px base padding + 18px per line height
            incr total_rows_height [expr {22 + 18 * $max_lines}]
        }
        set height [expr {45 + $total_rows_height + 15}]
        if {$height > 400} { set height 400 }
        if {$height < 80} { set height 80 }
        
        set sw [gcl::scrolledWindow -hexpand 1 -vexpand 0 -hPolicy never -vPolicy automatic -heightRequest $height -widthRequest $target_width]
        set cv [gcl::columnView -model $store -hexpand 1 -vexpand 1 -showColumnSeparators 1]
        $sw configure -child $cv
        
        
        set col_cmds {}
        for {set col_idx 0} {$col_idx < $num_cols} {incr col_idx} {
            set title [lindex $headers $col_idx]
            set col_cmd [gcl::addWrappedColumn $cv $title $col_idx $col_width 1]
            lappend col_cmds $col_cmd
        }
        
        # Register in the text view tables list for dynamic resize tracking
        if {![info exists ::gcl::textview_tables($ptr)]} {
            set ::gcl::textview_tables($ptr) {}
            # Start the tick callback to track size changes
            gtk_ffi::add_tick_callback $ptr [list gcl::signal_callback $ptr "gcl::_textview_resized_tick %P %0 %1"]
        }
        lappend ::gcl::textview_tables($ptr) [list $sw $cv $num_cols $col_cmds]
        
        set iter [gcl::malloc 80]
        if {[gcl::posToIter $buf $pos $iter]} {
            set mark [gtk_ffi::call gtk_text_buffer_create_mark pointer pointer $buf string "tmp_table_mark" pointer $iter bool 1]
            gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string "\n" int 1
            gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark
            set anchor [gtk_ffi::call gtk_text_buffer_create_child_anchor pointer pointer $buf pointer $iter]
            gtk_ffi::call gtk_text_view_add_child_at_anchor void pointer $ptr pointer [$sw pointer] pointer $anchor
            gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark
            gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string "\n" int 1
            gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer $mark
        }
        gcl::free $iter
    }

    proc insertMarkdown {ptr text pos} {
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        set lines [split $text \n]
        set num_lines [llength $lines]
        
        set accum_text {}
        set accum_table {}
        set in_table 0
        
        for {set i 0} {$i < $num_lines} {incr i} {
            set line [lindex $lines $i]
            set is_table_line 0
            if {[regexp {^\s*\|.*\|} $line]} {
                set is_table_line 1
            }
            
            if {$is_table_line} {
                if {!$in_table && [llength $accum_text] > 0} {
                    gcl::_insert_markup_block $ptr $buf [join $accum_text \n] $pos
                    set accum_text {}
                }
                set in_table 1
                lappend accum_table $line
            } else {
                if {$in_table && [llength $accum_table] > 0} {
                    gcl::_insert_table_block $ptr $buf $accum_table $pos
                    set accum_table {}
                }
                set in_table 0
                lappend accum_text $line
            }
        }
        
        if {[llength $accum_text] > 0} {
            gcl::_insert_markup_block $ptr $buf [join $accum_text \n] $pos
        } elseif {[llength $accum_table] > 0} {
            gcl::_insert_table_block $ptr $buf $accum_table $pos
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
                        set table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer $buf]
                        foreach t $active_tags {
                            set existing [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $t]
                            if {$existing == 0} {
                                set tag [gtk_ffi::call gtk_text_tag_new pointer string $t]
                                if {[string match "<span*" $t]} {
                                    set attrs [string range $t 5 end-1]
                                    set re {(\w+)\s*=\s*['"]([^'"]*)['"]}
                                    set start 0
                                    while {[regexp -start $start -indices $re $attrs match idx1 idx2]} {
                                        set key [string range $attrs [lindex $idx1 0] [lindex $idx1 1]]
                                        set val [string range $attrs [lindex $idx2 0] [lindex $idx2 1]]
                                        ::switch -exact -- $key {
                                            face - family { gtk_ffi::set_property $tag "family" string $val }
                                            background { gtk_ffi::set_property $tag "background-rgba" rgba $val }
                                            foreground - color { gtk_ffi::set_property $tag "foreground-rgba" rgba $val }
                                            size {
                                                if {[string is double -strict $val]} {
                                                    gtk_ffi::set_property $tag "scale" double $val
                                                } else {
                                                    ::switch -exact -- $val {
                                                        xx-small { gtk_ffi::set_property $tag "scale" double 0.57 }
                                                        x-small { gtk_ffi::set_property $tag "scale" double 0.64 }
                                                        small { gtk_ffi::set_property $tag "scale" double 0.83 }
                                                        medium { gtk_ffi::set_property $tag "scale" double 1.0 }
                                                        large { gtk_ffi::set_property $tag "scale" double 1.2 }
                                                        x-large { gtk_ffi::set_property $tag "scale" double 1.44 }
                                                        xx-large { gtk_ffi::set_property $tag "scale" double 1.73 }
                                                    }
                                                }
                                            }
                                            weight {
                                                ::switch -exact -- $val {
                                                    light { gtk_ffi::set_property $tag "weight" int 300 }
                                                    normal { gtk_ffi::set_property $tag "weight" int 400 }
                                                    bold { gtk_ffi::set_property $tag "weight" int 700 }
                                                    ultrabold { gtk_ffi::set_property $tag "weight" int 800 }
                                                    heavy { gtk_ffi::set_property $tag "weight" int 900 }
                                                    default {
                                                        if {[string is integer -strict $val]} {
                                                            gtk_ffi::set_property $tag "weight" int $val
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                        set start [expr {[lindex $match 1] + 1}]
                                    }
                                }
                                gtk_ffi::call gtk_text_tag_table_add void pointer $table pointer $tag
                            }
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

    # --- Rich Text Formatting Undo/Redo Engine ---

    proc _on_buffer_changed {buf args} {
        variable tag_user_action_depth; variable tag_action_had_text
        if {[info exists tag_user_action_depth($buf)] && $tag_user_action_depth($buf) > 0} {
            set tag_action_had_text($buf) 1
        }
    }

    proc _on_user_action_begin {buf args} {
        variable tag_user_action_depth; variable tag_user_action_stack; variable tag_action_had_text
        if {![info exists tag_user_action_depth($buf)]} {
            set tag_user_action_depth($buf) 0
        }
        if {$tag_user_action_depth($buf) == 0} {
            set tag_user_action_stack($buf) {}
            set tag_action_had_text($buf) 0
        }
        incr tag_user_action_depth($buf)
    }

    proc _on_user_action_end {buf args} {
        variable tag_user_action_depth; variable tag_user_action_stack; variable tag_undo_stack
        variable tag_action_had_text
        if {![info exists tag_user_action_depth($buf)]} { return }
        incr tag_user_action_depth($buf) -1
        if {$tag_user_action_depth($buf) <= 0} {
            set tag_user_action_depth($buf) 0
            if {[info exists tag_user_action_stack($buf)] && [llength $tag_user_action_stack($buf)] > 0} {
                set had_text [expr {[info exists tag_action_had_text($buf)] && $tag_action_had_text($buf)}]
                set batch [dict create type "batch" items $tag_user_action_stack($buf) had_text $had_text]
                lappend tag_undo_stack($buf) $batch
                set tag_user_action_stack($buf) {}
                if {[llength $tag_undo_stack($buf)] > 100} {
                    set old [lindex $tag_undo_stack($buf) 0]
                    set tag_undo_stack($buf) [lrange $tag_undo_stack($buf) 1 end]
                    if {[dict get $old type] eq "batch"} {
                        foreach sub [dict get $old items] {
                            gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer [dict get $sub mark_start]
                            gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer [dict get $sub mark_end]
                        }
                    } else {
                        gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer [dict get $old mark_start]
                        gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer [dict get $old mark_end]
                    }
                }
            }
        }
    }

    proc _setup_text_buffer_undo {buf} {
        variable tag_undo_stack; variable tag_redo_stack
        set tag_undo_stack($buf) {}
        set tag_redo_stack($buf) {}
        gtk_ffi::signal_connect $buf "begin-user-action" {} [list ::gcl::_on_user_action_begin $buf]
        gtk_ffi::signal_connect $buf "end-user-action" {} [list ::gcl::_on_user_action_end $buf]
        gtk_ffi::signal_connect $buf "changed" {} [list ::gcl::_on_buffer_changed $buf]
    }

    proc _push_tag_undo {buf action tag_name start_iter end_iter} {
        variable tag_undo_stack; variable tag_redo_stack; variable tag_replaying
        variable tag_user_action_depth; variable tag_user_action_stack
        if {[info exists tag_replaying($buf)] && $tag_replaying($buf)} { return }

        # Anchor range boundaries using GtkTextMarks with proper gravity
        set mark_s [gtk_ffi::call gtk_text_buffer_create_mark pointer pointer $buf pointer 0 pointer $start_iter bool 1]
        set mark_e [gtk_ffi::call gtk_text_buffer_create_mark pointer pointer $buf pointer 0 pointer $end_iter bool 0]

        set entry [dict create action $action tag $tag_name mark_start $mark_s mark_end $mark_e]

        # Clear redo stack on any new user action
        if {[info exists tag_redo_stack($buf)] && [llength $tag_redo_stack($buf)] > 0} {
            foreach item $tag_redo_stack($buf) {
                if {[dict get $item type] eq "batch"} {
                    foreach sub [dict get $item items] {
                        gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer [dict get $sub mark_start]
                        gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer [dict get $sub mark_end]
                    }
                } else {
                    gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer [dict get $item mark_start]
                    gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer [dict get $item mark_end]
                }
            }
            set tag_redo_stack($buf) {}
        }

        if {[info exists tag_user_action_depth($buf)] && $tag_user_action_depth($buf) > 0} {
            lappend tag_user_action_stack($buf) $entry
        } else {
            dict set entry type "single"
            lappend tag_undo_stack($buf) $entry
            if {[llength $tag_undo_stack($buf)] > 100} {
                set old [lindex $tag_undo_stack($buf) 0]
                set tag_undo_stack($buf) [lrange $tag_undo_stack($buf) 1 end]
                if {[dict get $old type] eq "batch"} {
                    foreach sub [dict get $old items] {
                        gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer [dict get $sub mark_start]
                        gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer [dict get $sub mark_end]
                    }
                } else {
                    gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer [dict get $old mark_start]
                    gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer [dict get $old mark_end]
                }
            }
        }
    }

    proc _apply_or_remove_tag_record {buf action tag_name mark_s mark_e} {
        set it_s [gcl::malloc 80]; set it_e [gcl::malloc 80]
        gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $it_s pointer $mark_s
        gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $it_e pointer $mark_e
        if {$action eq "add"} {
            gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string $tag_name pointer $it_s pointer $it_e
        } else {
            gtk_ffi::call gtk_text_buffer_remove_tag_by_name void pointer $buf string $tag_name pointer $it_s pointer $it_e
        }
        gcl::free $it_s; gcl::free $it_e
    }

    proc _text_undo_step {buf} {
        variable tag_undo_stack; variable tag_redo_stack; variable tag_replaying
        if {[info exists tag_undo_stack($buf)] && [llength $tag_undo_stack($buf)] > 0} {
            set entry [lindex $tag_undo_stack($buf) end]
            set tag_undo_stack($buf) [lrange $tag_undo_stack($buf) 0 end-1]

            set tag_replaying($buf) 1
            if {[dict get $entry type] eq "batch"} {
                set reversed_items {}
                foreach item [lreverse [dict get $entry items]] {
                    set act [dict get $item action]
                    set inv_act [expr {$act eq "add" ? "remove" : "add"}]
                    set tag [dict get $item tag]
                    set ms [dict get $item mark_start]
                    set me [dict get $item mark_end]
                    _apply_or_remove_tag_record $buf $inv_act $tag $ms $me
                    lappend reversed_items [dict create action $inv_act tag $tag mark_start $ms mark_end $me]
                }
                set had_text [expr {[dict exists $entry had_text] && [dict get $entry had_text]}]
                lappend tag_redo_stack($buf) [dict create type "batch" items $reversed_items had_text $had_text]
                if {$had_text} {
                    gtk_ffi::call gtk_text_buffer_undo void pointer $buf
                }
            } else {
                set act [dict get $entry action]
                set inv_act [expr {$act eq "add" ? "remove" : "add"}]
                set tag [dict get $entry tag]
                set ms [dict get $entry mark_start]
                set me [dict get $entry mark_end]
                _apply_or_remove_tag_record $buf $inv_act $tag $ms $me
                lappend tag_redo_stack($buf) [dict create type "single" action $inv_act tag $tag mark_start $ms mark_end $me]
            }
            set tag_replaying($buf) 0
            return 1
        }
        # Fallback to native GtkTextBuffer undo
        gtk_ffi::call gtk_text_buffer_undo void pointer $buf
        return 0
    }

    proc _text_redo_step {buf} {
        variable tag_undo_stack; variable tag_redo_stack; variable tag_replaying
        if {[info exists tag_redo_stack($buf)] && [llength $tag_redo_stack($buf)] > 0} {
            set entry [lindex $tag_redo_stack($buf) end]
            set tag_redo_stack($buf) [lrange $tag_redo_stack($buf) 0 end-1]

            set tag_replaying($buf) 1
            if {[dict get $entry type] eq "batch"} {
                set had_text [expr {[dict exists $entry had_text] && [dict get $entry had_text]}]
                if {$had_text} {
                    gtk_ffi::call gtk_text_buffer_redo void pointer $buf
                }
                set reversed_items {}
                foreach item [lreverse [dict get $entry items]] {
                    set act [dict get $item action]
                    set inv_act [expr {$act eq "add" ? "remove" : "add"}]
                    set tag [dict get $item tag]
                    set ms [dict get $item mark_start]
                    set me [dict get $item mark_end]
                    _apply_or_remove_tag_record $buf $inv_act $tag $ms $me
                    lappend reversed_items [dict create action $inv_act tag $tag mark_start $ms mark_end $me]
                }
                lappend tag_undo_stack($buf) [dict create type "batch" items $reversed_items had_text $had_text]
            } else {
                set act [dict get $entry action]
                set inv_act [expr {$act eq "add" ? "remove" : "add"}]
                set tag [dict get $entry tag]
                set ms [dict get $entry mark_start]
                set me [dict get $entry mark_end]
                _apply_or_remove_tag_record $buf $inv_act $tag $ms $me
                lappend tag_undo_stack($buf) [dict create type "single" action $inv_act tag $tag mark_start $ms mark_end $me]
            }
            set tag_replaying($buf) 0
            return 1
        }
        # Fallback to native GtkTextBuffer redo
        gtk_ffi::call gtk_text_buffer_redo void pointer $buf
        return 0
    }

    # --- Utility Logic ---
    proc normalize_ptr {val} {
        if {![string match "::*" $val] && [info commands "::$val"] ne ""} { set val "::$val" }
        if {[info commands $val] ne ""} {
            if {[catch {$val pointer} ptr] == 0} {
                set val $ptr
            } else {
                # Fallback: extract hex pointer from the procedure body
                if {[catch {info body $val} body] == 0} {
                    if {[regexp {0x[0-9a-fA-F]+} $body match]} {
                        set val $match
                    }
                }
            }
        }
        if {[catch {expr {wide($val)}} numeric]} {
            return $val
        }
        return [format "0x%016llx" [expr {wide($numeric) & 0xffffffffffffffff}]]
    }

    proc get_ptr {val} {
        return [normalize_ptr $val]
    }

    proc unref {ptr} {
        set ptr [get_ptr $ptr]
        if {$ptr ne "" && $ptr != 0} {
            gtk_ffi::call g_object_unref void pointer $ptr
        }
    }

    proc new_id {prefix} {
        variable widget_count
        set id "gcl_${prefix}[incr widget_count]"
        if {[info exists ::gcl::current_instance_namespace] && $::gcl::current_instance_namespace ne ""} {
            return "${::gcl::current_instance_namespace}::$id"
        }
        return $id
    }

    proc get_id {ptr} {
        variable ptr_to_cmd
        set ptr [gcl::normalize_ptr $ptr]
        if {[info exists ptr_to_cmd($ptr)]} { return [string trimleft $ptr_to_cmd($ptr) ":"] }
        if {![catch {expr {wide($ptr)}} dec]} {
            return "obj_[expr {$dec & 0xffffffffffffffff}]"
        }
        return "obj_$ptr"
    }

    proc _track_rename {ptr old new op} {
        variable ptr_to_cmd
        set ptr [gcl::normalize_ptr $ptr]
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
        if {$cmd eq "get"} {
            set cmd [lindex $args 1]
            set len [expr {$len - 1}]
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

    proc canonical_varname {varname} {
        if {[string match "::*" $varname]} {
            return $varname
        }
        return "::$varname"
    }

    proc get_trace_var_name {varname name1 name2} {
        if {$varname eq ""} {
            set varname $name1
            if {![string match "::*" $varname]} {
                set varname "::$varname"
            }
        }
        if {[string first "(" $varname] != -1} {
            return $varname
        }
        if {$name2 ne ""} {
            return "${varname}(${name2})"
        }
        return $varname
    }

    proc get_trace_var_val {varname name1 name2} {
        set fq_var [get_trace_var_name $varname $name1 $name2]
        return [set $fq_var]
    }

    proc get_trace_var_exists {varname name1 name2} {
        set fq_var [get_trace_var_name $varname $name1 $name2]
        return [info exists $fq_var]
    }

    # --- Trace and Callback Helpers ---
    proc entry_var_trace {ptr varname name1 name2 op} {
        if {[info exists ::gcl::entry_updating($ptr)]} { return }
        set val [gcl::get_trace_var_val $varname $name1 $name2]
        gtk_ffi::call gtk_editable_set_text void pointer $ptr string $val
    }
    proc label_var_trace {ptr varname name1 name2 op} {
        if {[info exists ::gcl::label_updating($ptr)]} { return }
        set val [gcl::get_trace_var_val $varname $name1 $name2]
        if {[info exists ::gcl::use_markdown($ptr)] && $::gcl::use_markdown($ptr)} {
            set val [gcl::markdownToPango $val]
            gtk_ffi::set_property $ptr "use-markup" bool 1
        }
        gtk_ffi::set_property $ptr "label" string $val
    }
    proc entry_changed_cb {var_name cmd_name args} {
        set ptr [$cmd_name pointer]
        if {[info exists ::gcl::entry_updating($ptr)]} { return }
        set text [gtk_ffi::call gtk_editable_get_text string pointer $ptr]
        set ::gcl::entry_updating($ptr) 1
        set fq_var [gcl::canonical_varname $var_name]
        set $fq_var $text
        unset ::gcl::entry_updating($ptr)
    }
    proc combo_var_trace {ptr varname name1 name2 op} {
        if {[info exists ::gcl::combo_updating($ptr)]} { return }
        set val [gcl::get_trace_var_val $varname $name1 $name2]
        gtk_ffi::call gtk_combo_box_set_active void pointer $ptr int $val
    }
    proc combo_changed_cb {var_name cmd_name args} {
        set ptr [$cmd_name pointer]
        if {[info exists ::gcl::combo_updating($ptr)]} { return }
        set idx [gtk_ffi::call gtk_combo_box_get_active int pointer $ptr]
        set ::gcl::combo_updating($ptr) 1
        set fq_var [gcl::canonical_varname $var_name]
        set $fq_var $idx
        unset ::gcl::combo_updating($ptr)
    }
    proc dropDown_var_trace {ptr varname name1 name2 op} {
        if {[info exists ::gcl::dropDown_updating($ptr)]} { return }
        set val [gcl::get_trace_var_val $varname $name1 $name2]
        if {$val ne ""} {
            gtk_ffi::call gtk_drop_down_set_selected void pointer $ptr int $val
        }
    }
    proc dropDown_changed_cb {var_name cmd_name args} {
        set ptr [$cmd_name pointer]
        if {[info exists ::gcl::dropDown_updating($ptr)]} { return }
        set idx [gtk_ffi::call gtk_drop_down_get_selected int pointer $ptr]
        if {$idx == -1 || $idx == 4294967295} { return }
        set ::gcl::dropDown_updating($ptr) 1
        set fq_var [gcl::canonical_varname $var_name]
        set $fq_var $idx
        unset ::gcl::dropDown_updating($ptr)
    }
    proc check_var_trace {ptr varname name1 name2 op} {
        if {[gcl::get_trace_var_exists $varname $name1 $name2]} {
            set val [gcl::get_trace_var_val $varname $name1 $name2]
            set is_on [expr {$val eq $::gcl::check_on($ptr)}]
            gtk_ffi::set_property $ptr "active" bool $is_on
        }
    }
    proc check_toggled_cb {var_name cmd_name args} {
        set ptr [$cmd_name pointer]
        set is_active [gtk_ffi::get_property $ptr "active" bool]
        set val [expr {$is_active ? $::gcl::check_on($ptr) : $::gcl::check_off($ptr)}]
        set fq_var [gcl::canonical_varname $var_name]
        trace remove variable $fq_var write [list gcl::check_var_trace $ptr $fq_var]
        set $fq_var $val
        trace add variable $fq_var write [list gcl::check_var_trace $ptr $fq_var]
    }

    # --- Core Lifecycle ---
    proc init {} { 
        gtk_ffi::call gtk_init void 
        catch { gcl::apply_platform_css }

        # Try loading WebKitGTK for webView support
        gcl::load_native_lib webkit

        # Load GtkSourceView
        if {[gcl::load_native_lib gtksourceview]} {
            set lm [gtk_ffi::call gtk_source_language_manager_get_default pointer]
            set local_lang [file normalize [file join [file dirname [info script]] .. resources languages]]
            catch { gtk_ffi::call gtk_source_language_manager_append_search_path void pointer $lm string $local_lang }
        }

        # Load and init GStreamer for multimedia
        if {[gcl::load_native_lib gstreamer]} {
            gtk_ffi::call gst_init void pointer 0 pointer 0
        }

        # Define common GTK constants in gcl::const namespace
        namespace eval const {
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
            # GtkResponseType constants (mirrors GTK3/GTK4 response IDs)
            variable RESPONSE_NONE         -1
            variable RESPONSE_REJECT       -2
            variable RESPONSE_ACCEPT       -3
            variable RESPONSE_DELETE_EVENT -4
            variable RESPONSE_OK           -5
            variable RESPONSE_CANCEL       -6
            variable RESPONSE_CLOSE        -7
            variable RESPONSE_YES          -8
            variable RESPONSE_NO           -9
            variable RESPONSE_APPLY        -10
            variable RESPONSE_HELP         -11
        }
        
        # Legacy support: export to global namespace
        export_constants GL_
        export_constants GTK_

        gcl::_process_events
        gtk_ffi::set_main_loop

        # Eagerly load keyfile and source modules to prevent intermittent load-time hangs
        catch { _load_module keyfile Gtk4Tcl_KeyFile.tcl "" }
        catch { _load_module source Gtk4Tcl_Source.tcl "" }
        catch { _load_module timer Gtk4Tcl_Timer.tcl "" }
        catch { gcl::apply_global_css "* { font-family: Cantarell, sans-serif; }" }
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
        if {[info commands ::gcl::tcl_exit] ne ""} {
            ::gcl::tcl_exit $code
        } else {
            ::exit $code
        }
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
        if {[is_windows]} {
            if {[info commands ::gtk_ffi::win_move] ne ""} {
                catch { gtk_ffi::win_move $surface $x $y }
            }
            return
        }
        if {[catch {set xid [gtk_ffi::call gdk_x11_surface_get_xid ulong pointer $surface]}]} { return }
        if {$xid != 0} {
            set xdisplay [gtk_ffi::call XOpenDisplay pointer pointer 0]
            if {$xdisplay != 0} { gtk_ffi::call XMoveWindow void pointer $xdisplay ulong $xid int $x int $y; gtk_ffi::call XFlush void pointer $xdisplay; gtk_ffi::call XCloseDisplay void pointer $xdisplay }
        }
    }
    # --- CSS Nesting Preprocessor ---

    ## @brief Combines a parent selector list and a child selector list, supporting ampersand (&) replacements.
    proc combine_selectors {parent child} {
        if {$parent eq ""} { set parent_parts [list ""] } else { set parent_parts [split $parent ","] }
        set child_parts [split $child ","]
        set combined {}
        foreach p $parent_parts {
            set p [string trim $p]
            foreach c $child_parts {
                set c [string trim $c]
                if {$p eq ""} {
                    set item [string map [list "&" ""] $c]
                    lappend combined [string trim $item]
                } elseif {[string first "&" $c] != -1} {
                    set item [string map [list "&" $p] $c]
                    lappend combined [string trim $item]
                } else {
                    lappend combined "$p $c"
                }
            }
        }
        return [join $combined ", "]
    }

    ## @brief Recursively parses a CSS block, extracting declarations and nested child blocks.
    proc parse_css_block {css_ref index_ref} {
        upvar 1 $css_ref css
        upvar 1 $index_ref index
        set len [string length $css]
        set declarations {}
        set children {}
        set accumulator ""
        
        while {$index < $len} {
            set char [string index $css $index]
            incr index
            
            if {$char eq "\{"} {
                set selector [string trim $accumulator]
                set accumulator ""
                lassign [parse_css_block css index] sub_decls sub_children
                lappend children [list $selector $sub_decls $sub_children]
            } elseif {$char eq "\}"} {
                break
            } elseif {$char eq ";"} {
                append accumulator ";"
                lappend declarations [string trim $accumulator]
                set accumulator ""
            } else {
                append accumulator $char
            }
        }
        
        set leftover [string trim $accumulator]
        if {$leftover ne ""} {
            if {[string first ":" $leftover] != -1} {
                lappend declarations $leftover
            }
        }
        return [list $declarations $children]
    }

    ## @brief Flatten a parsed CSS tree structure recursively.
    proc flatten_css_tree {declarations children parent_selector} {
        set lines {}
        set decls {}
        foreach d $declarations {
            set d [string trim $d]
            if {$d ne ""} { lappend decls $d }
        }
        
        if {[llength $decls] > 0 && $parent_selector ne ""} {
            lappend lines "$parent_selector \{"
            foreach d $decls {
                lappend lines "    $d"
            }
            lappend lines "\}"
        }
        
        foreach child $children {
            lassign $child child_sel child_decls child_children
            set combined_sel [combine_selectors $parent_selector $child_sel]
            lappend lines {*}[flatten_css_tree $child_decls $child_children $combined_sel]
        }
        return $lines
    }

    ## @brief Flattens a nested CSS rule string into standard, flat CSS.
    proc flatten_css {css {default_selector ""}} {
        regsub -all {/\*.*?\*/} $css "" css
        set index 0
        lassign [parse_css_block css index] declarations children
        
        set lines {}
        set root_decls {}
        foreach d $declarations {
            set d [string trim $d]
            if {$d ne ""} { lappend root_decls $d }
        }
        
        if {[llength $root_decls] > 0} {
            set sel $default_selector
            if {$sel eq ""} { set sel "*" }
            lappend lines "$sel \{"
            foreach d $root_decls {
                lappend lines "    $d"
            }
            lappend lines "\}"
        }
        
        foreach child $children {
            lassign $child child_sel child_decls child_children
            set combined_sel [combine_selectors $default_selector $child_sel]
            lappend lines {*}[flatten_css_tree $child_decls $child_children $combined_sel]
        }
        return [join $lines "\n"]
    }

    proc apply_css {wid css} {
        set ptr [gcl::get_ptr $wid]
        if {![string match "*\{*" $css]} { 
            set node [gtk_ffi::call gtk_widget_get_css_name string pointer $ptr]
            set css "$node { $css }" 
        }
        
        # Flatten nested CSS rules
        set css [gcl::flatten_css $css]
        
        set ::gcl::widget_css($ptr) $css
        set provider [gtk_ffi::call gtk_css_provider_new pointer]
        if {$provider == 0} { return }
        gtk_ffi::call gtk_css_provider_load_from_data void pointer $provider string $css ssize -1
        set context [gtk_ffi::call gtk_widget_get_style_context pointer pointer $ptr]
        if {$context != 0} {
            if {[info exists ::gcl::widget_provider($ptr)]} {
                set old_provider $::gcl::widget_provider($ptr)
                gtk_ffi::call gtk_style_context_remove_provider void pointer $context pointer $old_provider
                gtk_ffi::call g_object_unref void pointer $old_provider
            }
            gtk_ffi::call gtk_style_context_add_provider void pointer $context pointer $provider int 600
            set ::gcl::widget_provider($ptr) $provider
        } else {
            gtk_ffi::call g_object_unref void pointer $provider
        }
    }

    variable global_css_provider 0
    proc apply_global_css {css {priority 600}} {
        variable global_css_provider
        set display [gtk_ffi::call gdk_display_get_default pointer]
        if {$display != 0 && $global_css_provider != 0} {
            gtk_ffi::call gtk_style_context_remove_provider_for_display void pointer $display pointer $global_css_provider
            gtk_ffi::call g_object_unref void pointer $global_css_provider
            set global_css_provider 0
        }
        
        # Flatten nested CSS rules globally
        set css [gcl::flatten_css $css]
        
        set provider [gtk_ffi::call gtk_css_provider_new pointer]
        gtk_ffi::call gtk_css_provider_load_from_data void pointer $provider string $css ssize -1
        if {$display != 0 && $provider != 0} {
            gtk_ffi::call gtk_style_context_add_provider_for_display void pointer $display pointer $provider int $priority
            set global_css_provider $provider
        } else {
            gtk_ffi::call g_object_unref void pointer $provider
        }
    }
    proc apply_platform_css {} {
        if {$::tcl_platform(platform) ne "windows"} { return }
        set display [gtk_ffi::call gdk_display_get_default pointer]
        if {$display == 0} { return }
        set css {
            @define-color accent_bg_color #0078d4;
            @define-color accent_color #0078d4;
            @define-color accent_fg_color #ffffff;
            @define-color window_bg_color #f3f3f3;
            @define-color window_fg_color #1a1a1a;
            @define-color view_bg_color #ffffff;
            @define-color view_fg_color #1a1a1a;
            @define-color headerbar_bg_color #f3f3f3;
            @define-color headerbar_fg_color #1a1a1a;
            @define-color headerbar_border_color #d9d9d9;
            @define-color dialog_bg_color #f3f3f3;
            @define-color dialog_fg_color #1a1a1a;
            @define-color popover_bg_color #ffffff;
            @define-color popover_fg_color #1a1a1a;
            @define-color theme_bg_color #f3f3f3;
            @define-color theme_fg_color #1a1a1a;
            @define-color theme_base_color #ffffff;
            @define-color theme_text_color #1a1a1a;
            @define-color theme_selected_bg_color #0078d4;
            @define-color theme_selected_fg_color #ffffff;
            @define-color borders #cccccc;

            window, window.background, dialog {
                background-color: #f3f3f3;
                color: #1a1a1a;
                font-family: "Segoe UI", system-ui, sans-serif;
                font-size: 9.5pt;
            }
            window.csd {
                border-radius: 0;
            }
            popover, tooltip {
                font-family: "Segoe UI", system-ui, sans-serif;
                font-size: 9.5pt;
            }
            tooltip.background {
                background-color: #ffffff;
                color: #1a1a1a;
                border: 1px solid #767676;
                border-radius: 2px;
                box-shadow: 0 2px 6px rgba(0, 0, 0, 0.14);
            }
            popover > contents {
                background-color: #ffffff;
                color: #1a1a1a;
                border: 1px solid #cccccc;
                border-radius: 2px;
                box-shadow: 0 4px 12px rgba(0, 0, 0, 0.14);
            }

            headerbar {
                background-color: #ffffff;
                background-image: none;
                color: #1a1a1a;
                border-bottom: 1px solid #d9d9d9;
                border-radius: 0;
                box-shadow: none;
                min-height: 32px;
                padding: 0 6px;
            }
            headerbar:backdrop {
                background-color: #f3f3f3;
                color: #666666;
            }
            headerbar .title, headerbar label {
                color: #1a1a1a;
                font-weight: 600;
                font-size: 9.5pt;
            }
            headerbar:backdrop .title, headerbar:backdrop label {
                color: #666666;
            }
            headerbar windowcontrols button {
                background-color: transparent;
                background-image: none;
                border: none;
                border-radius: 0;
                box-shadow: none;
                color: #1a1a1a;
                min-width: 34px;
                min-height: 28px;
                padding: 0;
                margin: 0;
            }
            headerbar windowcontrols button:hover {
                background-color: #e5e5e5;
                border: none;
            }
            headerbar windowcontrols button:active {
                background-color: #cccccc;
                border: none;
            }
            headerbar windowcontrols button.close:hover {
                background-color: #e81123;
                color: #ffffff;
            }
            headerbar windowcontrols button.close:active {
                background-color: #c50f1f;
                color: #ffffff;
            }

            button {
                background-color: #fdfdfd;
                background-image: none;
                color: #1a1a1a;
                border: 1px solid #adadad;
                border-radius: 2px;
                box-shadow: none;
                padding: 4px 12px;
                min-height: 24px;
                transition: background-color 80ms ease-out, border-color 80ms ease-out;
            }
            button:hover {
                background-color: #e5f1fb;
                border-color: #0078d4;
            }
            button:active, button:checked {
                background-color: #cce4f7;
                border-color: #005499;
            }
            button:focus {
                outline-color: #0078d4;
                outline-style: solid;
                outline-width: 1px;
                outline-offset: -2px;
            }
            button:disabled {
                background-color: #f3f3f3;
                color: #838383;
                border-color: #cccccc;
            }
            button.flat {
                background-color: transparent;
                border-color: transparent;
                box-shadow: none;
            }
            button.flat:hover {
                background-color: #e5e5e5;
                border-color: #d0d0d0;
            }
            button.flat:active, button.flat:checked {
                background-color: #cce4f7;
                border-color: #0078d4;
            }
            button.suggested-action {
                background-color: #0078d4;
                background-image: none;
                color: #ffffff;
                border: 1px solid #005a9e;
            }
            button.suggested-action:hover {
                background-color: #106ebe;
                border-color: #005a9e;
            }
            button.suggested-action:active {
                background-color: #005a9e;
                border-color: #004578;
            }
            button.destructive-action {
                background-color: #d13438;
                background-image: none;
                color: #ffffff;
                border: 1px solid #a4262c;
            }
            button.destructive-action:hover {
                background-color: #c50f1f;
                border-color: #8e0b16;
            }

            entry, spinbutton {
                background-color: #ffffff;
                background-image: none;
                color: #1a1a1a;
                border: 1px solid #8a8a8a;
                border-radius: 2px;
                box-shadow: none;
                min-height: 24px;
                padding: 2px 6px;
            }
            entry:hover, spinbutton:hover {
                border-color: #333333;
            }
            entry:focus-within, spinbutton:focus-within {
                border-color: #0078d4;
                box-shadow: inset 0 0 0 1px #0078d4;
                outline-style: none;
            }
            entry:disabled, spinbutton:disabled {
                background-color: #f3f3f3;
                color: #838383;
                border-color: #cccccc;
            }
            spinbutton {
                padding: 0;
            }
            spinbutton > text {
                padding: 2px 6px;
            }
            spinbutton > button {
                border: none;
                border-left: 1px solid #d0d0d0;
                border-radius: 0;
                min-height: 20px;
                padding: 2px 6px;
            }
            selection, textview text selection, entry > text > selection {
                background-color: #0078d4;
                color: #ffffff;
            }

            notebook {
                background-color: #f3f3f3;
            }
            notebook > header {
                background-color: #f3f3f3;
                border-color: #cccccc;
                box-shadow: none;
            }
            notebook > header.top {
                border-bottom: 1px solid #cccccc;
            }
            notebook > header.bottom {
                border-top: 1px solid #cccccc;
            }
            notebook > header > tabs > tab {
                background-color: transparent;
                background-image: none;
                color: #333333;
                border: 1px solid transparent;
                border-radius: 0;
                box-shadow: none;
                padding: 5px 12px;
                min-height: 24px;
            }
            notebook > header > tabs > tab:hover {
                background-color: #e5f1fb;
                color: #000000;
            }
            notebook > header > tabs > tab:checked {
                background-color: #ffffff;
                color: #0078d4;
                font-weight: 600;
                border-color: #cccccc;
                border-bottom-color: #0078d4;
                box-shadow: inset 0 -2px #0078d4;
            }
            notebook > stack {
                background-color: #ffffff;
                border: 1px solid #cccccc;
                border-top: none;
            }

            checkbutton check, checkbutton radio {
                background-color: #ffffff;
                background-image: none;
                border: 1px solid #666666;
                box-shadow: none;
                min-width: 14px;
                min-height: 14px;
            }
            checkbutton check {
                border-radius: 2px;
            }
            checkbutton:hover check, checkbutton:hover radio {
                border-color: #0078d4;
            }
            checkbutton check:checked, checkbutton check:indeterminate,
            checkbutton radio:checked {
                background-color: #0078d4;
                border-color: #0078d4;
                color: #ffffff;
            }

            switch {
                background-color: #ffffff;
                background-image: none;
                border: 1px solid #666666;
                border-radius: 12px;
                box-shadow: none;
                min-width: 40px;
                min-height: 20px;
            }
            switch:checked {
                background-color: #0078d4;
                border-color: #0078d4;
            }
            switch > slider {
                background-color: #333333;
                background-image: none;
                border: none;
                border-radius: 999px;
                box-shadow: none;
                min-width: 12px;
                min-height: 12px;
                margin: 3px;
            }
            switch:checked > slider {
                background-color: #ffffff;
            }

            scale > trough {
                background-color: #cccccc;
                border: none;
                border-radius: 2px;
                min-height: 4px;
                min-width: 4px;
            }
            scale > trough > highlight {
                background-color: #0078d4;
                border: none;
                border-radius: 2px;
                margin: 0;
                min-height: 4px;
                min-width: 4px;
            }
            scale > trough > slider {
                background-color: #0078d4;
                background-image: none;
                border: 1px solid #005a9e;
                border-radius: 2px;
                box-shadow: none;
                margin: 0;
            }
            scale.horizontal > trough > slider {
                min-width: 10px;
                min-height: 18px;
                margin: -7px 0;
            }
            scale.vertical > trough > slider {
                min-width: 18px;
                min-height: 10px;
                margin: 0 -7px;
            }
            scale > trough > slider:hover {
                background-color: #106ebe;
            }

            progressbar > trough {
                background-color: #e6e6e6;
                border: 1px solid #cccccc;
                border-radius: 2px;
            }
            progressbar > trough > progress {
                background-color: #0078d4;
                background-image: none;
                border-radius: 1px;
            }

            scrollbar {
                background-color: #f0f0f0;
                border: none;
            }
            scrollbar > range > trough > slider {
                background-color: #cdcdcd;
                border-radius: 0;
                min-width: 10px;
                min-height: 10px;
                margin: 2px;
            }
            scrollbar > range > trough > slider:hover {
                background-color: #a6a6a6;
            }
            scrollbar > range > trough > slider:active {
                background-color: #606060;
            }

            frame > border, scrolledwindow.frame {
                border: 1px solid #cccccc;
                border-radius: 2px;
            }
            separator {
                background-color: #d9d9d9;
            }
            listview row:selected, list row:selected {
                background-color: #0078d4;
                color: #ffffff;
            }
            listview row:hover:not(:selected), list row:hover:not(:selected) {
                background-color: #e5f1fb;
            }
        }
        set provider [gtk_ffi::call gtk_css_provider_new pointer]
        gtk_ffi::call gtk_css_provider_load_from_data void pointer $provider string $css ssize -1
        # Priority 800 (USER) so Windows defaults take visible effect over theme/app CSS
        gtk_ffi::call gtk_style_context_add_provider_for_display void pointer $display pointer $provider int 800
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
        if {$sub eq "append"} {
            set wid [lindex $args 0]; set new_css [lindex $args 1]; set ptr [gcl::get_ptr $wid]
            set existing_css ""
            if {[info exists ::gcl::widget_css($ptr)]} { set existing_css $::gcl::widget_css($ptr) }
            gcl::apply_css $ptr "$existing_css\n$new_css"
            return
        }
        if {$sub eq "remove"} {
            set wid [lindex $args 0]; set remove_css [lindex $args 1]; set ptr [gcl::get_ptr $wid]
            if {[info exists ::gcl::widget_css($ptr)]} {
                set existing_css $::gcl::widget_css($ptr)
                set flat_remove [gcl::flatten_css $remove_css]
                set cleaned_css [string map [list $flat_remove ""] $existing_css]
                gcl::apply_css $ptr $cleaned_css
            }
            return
        }
        if {$sub eq "reset"} {
            set wid [lindex $args 0]; set ptr [gcl::get_ptr $wid]
            set context [gtk_ffi::call gtk_widget_get_style_context pointer pointer $ptr]
            if {$context != 0 && [info exists ::gcl::widget_provider($ptr)]} {
                set provider $::gcl::widget_provider($ptr)
                gtk_ffi::call gtk_style_context_remove_provider void pointer $context pointer $provider
                gtk_ffi::call g_object_unref void pointer $provider
                unset ::gcl::widget_provider($ptr)
            }
            unset -nocomplain ::gcl::widget_css($ptr)
            return
        }
        if {$sub eq "node"} { set wid [lindex $args 0]; set ptr [gcl::get_ptr $wid]; return [gtk_ffi::call gtk_widget_get_css_name string pointer $ptr] }
        if {$sub eq "node_class"} {
            set type [lindex $args 0]
            variable class_selectors
            if {[info exists class_selectors($type)]} { return $class_selectors($type) }
            return ""
        }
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
        if {$sub eq "commands"} { 
            if {$type eq "fileDialog"} { return [list commands options] }
            set res $commands(universal); if {[info exists commands($type)]} { return [lsort -unique [concat $res $commands($type)]] }; return [lsort -unique $res] 
        }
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
    proc commands {} { set res {init mainLoop widgets update dialog signalEmit commands monitors version clipboard selection assets css registerAction bindShortcut showShortcutsDialog log screenshot unref}; return [lsort [concat $res [widgets]]] }
    ## @brief Displays a dialog with configurable buttons.
    ## @param -title string       Window title (default: "Dialog").
    ## @param -text string        Text message shown in the body.
    ## @param -child widget       Custom child widget; overrides -text.
    ## @param -buttons list       Flat list of {label responseId} pairs.
    ##                            Defaults to a single OK (-5) button.
    ## @param -onResponse script  Script called when any button is clicked.
    ##                            Substitutions: %r (response ID), %W (window), %l (label).
    ## @param -defaultResponse int Response ID of the button activated by Enter.
    ## @param -modal bool         If 1 (default), blocks and returns the response ID.
    ##                            If 0, returns the window command immediately.
    proc dialog {args} {
        # --- Parse options ---
        set title "Dialog"; set text ""; set child ""
        set buttons {}; set onResponse ""; set defaultResponse -5; set modal 1; set transient ""; set titlebar ""
        set setSize 0.1
        set homogeneous 1
        foreach {o v} $args {
            ::switch -- $o {
                -title           { set title $v }
                -text            { set text $v }
                -child           { set child $v }
                -buttons         { set buttons $v }
                -onResponse      { set onResponse $v }
                -defaultResponse { set defaultResponse $v }
                -modal           { set modal $v }
                -transient       { set transient $v }
                -setSize         { set setSize $v }
                -homogeneous     { set homogeneous $v }
                -titlebar        { set titlebar $v }
            }
        }

        # Default button list: single OK
        if {[llength $buttons] == 0} { set buttons [list "OK" -5] }

        # --- Build window + content area ---
        set win_args [list -title $title -setSize $setSize]
        if {$transient eq ""} {
            set parent [find_parent_window]
            if {$parent != 0} {
                set transient $parent
            }
        }
        if {$transient ne ""} { lappend win_args -transient $transient }
        if {$titlebar ne ""} { lappend win_args -titlebar $titlebar }
        set win [window {*}$win_args]
        set outer [box -orientation vertical -spacing 15 -style "box { padding: 20px; }"]

        if {$child ne ""} {
            $outer add $child -expand 1 -fill 1
        } elseif {$text ne ""} {
            $outer add [label -text $text -wrap 1]
        } else {
            $outer add [label -text "Message" -wrap 1]
        }

        # --- Button row ---
        set btnbox [box -orientation horizontal -spacing 8 -halign end -homogeneous $homogeneous]

        # Per-dialog scalar variables (safe vwait pattern, matches fileDialog)
        set rid_var  "::gcl::_dlg_rid_${win}"
        set done_var "::gcl::_dlg_done_${win}"
        set $rid_var  ""
        set $done_var 0
        set ::gcl::dialog_responses($win) $onResponse

        foreach {lbl rid} $buttons {
            set b [button -text $lbl]

            # Build the per-button click handler.
            # IMPORTANT: never call $win destroy from inside a GTK click-event
            # callback — GTK is still traversing the widget tree at that point.
            # For modal dialogs, proc dialog destroys the window after vwait returns.
            # For non-modal dialogs, after 0 defers the destroy past the event.
            set clickScript [list apply [list {win rid lbl rid_var done_var modal} {
                # Defer the entire response logic to the idle loop.
                # This guarantees the GTK button click signal is completely finished
                # and GTK has unwound its stack before we unblock vwait or destroy the window.
                after 0 [list apply [list {win rid lbl rid_var done_var modal} {
                    if {[set $done_var]} { return }
                    set onResponse ""
                    catch { set onResponse $::gcl::dialog_responses($win) }
                    set code 0
                    if {$onResponse ne ""} {
                        set code [catch { gcl::eval_callback $onResponse [list %%r $rid %%W $win %%l $lbl] } err]
                        if {$code == 1} {
                            puts "DIALOG RESPONSE ERROR: $err"
                            puts $::errorInfo
                        }
                    }
                    # If the callback returns break, do not dismiss the dialog
                    if {$code == 3} { return }

                    set $rid_var $rid
                    set $done_var 1

                    if {!$modal} {
                        catch { unset -nocomplain ::gcl::dialog_responses($win) }
                        catch { $win hide }
                        after 100 [list catch [list $win destroy]]
                    }
                }] $win $rid $lbl $rid_var $done_var $modal]
            }] $win $rid $lbl $rid_var $done_var $modal]

            $b configure -onClicked $clickScript

            # Mark the default button
            if {$rid == $defaultResponse} {
                $b configure -receivesDefault 1
            }
            $btnbox add $b
        }
        $outer add $btnbox
        $win configure -child $outer

        # Catch title-bar close (DELETE_EVENT) as response -4.
        # GTK handles actual window destruction; we just record the response.
        set deleteScript [list apply [list {win rid_var done_var modal} {
            after 0 [list apply [list {win rid_var done_var modal} {
                if {[set $done_var]} { return }
                set $rid_var -4
                set $done_var 1
                set onResponse ""
                catch { set onResponse $::gcl::dialog_responses($win) }
                if {$onResponse ne ""} {
                    if {[catch { gcl::eval_callback $onResponse [list %%r -4 %%W $win %%l ""] } err]} {
                        puts "DIALOG DELETE RESPONSE ERROR: $err"
                        puts $::errorInfo
                    }
                }
                catch { unset -nocomplain ::gcl::dialog_responses($win) }
            }] $win $rid_var $done_var $modal]
        }] $win $rid_var $done_var $modal]
        $win configure -onClose $deleteScript

        $win show

        # --- Modal: block until dialog is dismissed ---
        if {$modal} {
            vwait $done_var
            set r [set $rid_var]
            unset -nocomplain $done_var $rid_var
            catch { unset -nocomplain ::gcl::dialog_responses($win) }
            # Safe to destroy here — we are no longer inside a GTK event handler,
            # but hide first and defer destruction to satisfy Wayland requirements.
            catch { $win hide }
            after 100 [list catch [list $win destroy]]
            return $r
        }
        return $win
    }
    if {![info exists selection_handler_id]} {
        variable selection_handler_id 0
    }
    proc _clipboard_read_complete {source async_result} {
        set err_ptr [gcl::malloc 8]
        set text_ptr [gtk_ffi::call gdk_clipboard_read_text_finish string pointer $source pointer $async_result pointer $err_ptr]
        set ::gcl::_clip_val $text_ptr
        gcl::free $err_ptr
        set ::gcl::_clip_done 1
    }
    proc clipboard {sub args} {
        ::switch -exact -- $sub {
            set {
                set text [lindex $args 0]
                set display [gtk_ffi::call gdk_display_get_default pointer]
                set clipboard [gtk_ffi::call gdk_display_get_clipboard pointer pointer $display]
                gtk_ffi::call gdk_clipboard_set_text void pointer $clipboard string $text
            }
            get {
                set display [gtk_ffi::call gdk_display_get_default pointer]
                set clipboard [gtk_ffi::call gdk_display_get_clipboard pointer pointer $display]
                set ::gcl::_clip_done 0
                set ::gcl::_clip_val ""
                set cb_data [gtk_ffi::new_async_data "::gcl::_clipboard_read_complete"]
                set async_cb_ptr [gtk_ffi::get_async_cb]
                gtk_ffi::call gdk_clipboard_read_text_async void pointer $clipboard pointer 0 pointer $async_cb_ptr pointer $cb_data
                while {!$::gcl::_clip_done} {
                    gtk_ffi::call g_main_context_iteration int pointer 0 int 1
                }
                return $::gcl::_clip_val
            }
            clear {
                set display [gtk_ffi::call gdk_display_get_default pointer]
                set clipboard [gtk_ffi::call gdk_display_get_clipboard pointer pointer $display]
                gtk_ffi::call gdk_clipboard_set_text void pointer $clipboard string ""
            }
            default { error "Unknown clipboard subcommand: $sub" }
        }
    }
    proc _selection_monitor_read_complete {user_script source async_result} {
        set err_ptr [gcl::malloc 8]
        set text_ptr [gtk_ffi::call gdk_clipboard_read_text_finish string pointer $source pointer $async_result pointer $err_ptr]
        gcl::free $err_ptr
        if {$text_ptr ne ""} {
            uplevel #0 [list {*}$user_script $text_ptr]
        }
    }
    proc _selection_monitor_cb {user_script args} {
        set display [gtk_ffi::call gdk_display_get_default pointer]
        set clipboard [gtk_ffi::call gdk_display_get_primary_clipboard pointer pointer $display]
        set cb_data [gtk_ffi::new_async_data [list ::gcl::_selection_monitor_read_complete $user_script]]
        set async_cb_ptr [gtk_ffi::get_async_cb]
        gtk_ffi::call gdk_clipboard_read_text_async void pointer $clipboard pointer 0 pointer $async_cb_ptr pointer $cb_data
    }
    proc selection {sub args} {
        ::switch -exact -- $sub {
            get {
                set display [gtk_ffi::call gdk_display_get_default pointer]
                set clipboard [gtk_ffi::call gdk_display_get_primary_clipboard pointer pointer $display]
                set ::gcl::_clip_done 0
                set ::gcl::_clip_val ""
                set cb_data [gtk_ffi::new_async_data "::gcl::_clipboard_read_complete"]
                set async_cb_ptr [gtk_ffi::get_async_cb]
                gtk_ffi::call gdk_clipboard_read_text_async void pointer $clipboard pointer 0 pointer $async_cb_ptr pointer $cb_data
                while {!$::gcl::_clip_done} {
                    gtk_ffi::call g_main_context_iteration int pointer 0 int 1
                }
                return $::gcl::_clip_val
            }
            set {
                set text [lindex $args 0]
                set display [gtk_ffi::call gdk_display_get_default pointer]
                set clipboard [gtk_ffi::call gdk_display_get_primary_clipboard pointer pointer $display]
                gtk_ffi::call gdk_clipboard_set_text void pointer $clipboard string $text
            }
            monitor {
                variable selection_handler_id
                set script [lindex $args 0]
                set display [gtk_ffi::call gdk_display_get_default pointer]
                set clipboard [gtk_ffi::call gdk_display_get_primary_clipboard pointer pointer $display]
                if {[info exists selection_handler_id] && $selection_handler_id != 0} {
                    gcl::selection cancel
                }
                set selection_handler_id [gtk_ffi::signal_connect $clipboard "changed" {pointer} [list ::gcl::_selection_monitor_cb $script]]
            }
            cancel {
                variable selection_handler_id
                if {[info exists selection_handler_id] && $selection_handler_id != 0} {
                    set display [gtk_ffi::call gdk_display_get_default pointer]
                    set clipboard [gtk_ffi::call gdk_display_get_primary_clipboard pointer pointer $display]
                    gtk_ffi::call g_signal_handler_disconnect void pointer $clipboard ulong $selection_handler_id
                    set selection_handler_id 0
                }
            }
            default { error "Unknown selection subcommand: $sub" }
        }
    }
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
    proc doubleArray {list} {
        set len [llength $list]
        set ptr [gtk_ffi::malloc [expr {$len * 8}]]
        set i 0
        foreach v $list {
            if {[string is double -strict $v]} {
                gtk_ffi::memset $ptr [expr {$i * 8}] double $v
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
        gtk_ffi::call gtk_builder_add_from_string int pointer $ptr string $xml ssize -1 pointer $err_ptr
        gcl::free $err_ptr
        
        set objects [gtk_ffi::builder_get_objects $ptr]; set res_dict {}
        dict for {id obj_ptr} $objects {
            set cmd [_wrap_pointer $obj_ptr]
            dict set res_dict $id $cmd
            if {$expose} {
                catch { rename ::$id "" }
                interp alias {} ::$id {} $cmd
            }
        }
        return $res_dict
    }
    proc bind {var widget {script ""}} {
        set fq_var [gcl::canonical_varname $var]
        _sync_binding $fq_var $widget $script
        trace remove variable $fq_var write [list gcl::_sync_binding_cb $widget $script $fq_var]
        trace add variable $fq_var write [list gcl::_sync_binding_cb $widget $script $fq_var]
    }
    proc _sync_binding_cb {widget script varname name1 name2 op} {
        set var [gcl::get_trace_var_name $varname $name1 $name2]
        _sync_binding $var $widget $script
    }
    proc _sync_binding {var widget script} {
        set fq_var [gcl::canonical_varname $var]
        if {![info exists $fq_var]} { return }
        $widget clear
        foreach item [set $fq_var] {
            if {$script ne ""} {
                set child [apply $script $item]
                $widget add $child
            } else {
                $widget add [gcl::label -text $item -xalign 0]
            }
        }
    }
    # Base TclOO Megawidget class
    oo::class create Megawidget {
        variable container components state
        
        constructor {args} {
            set components [dict create]
            set state [dict create]
            
            set prev_ns [expr {[info exists ::gcl::current_instance_namespace] ? $::gcl::current_instance_namespace : ""}]
            set ::gcl::current_instance_namespace "::gcl::[namespace tail [info object class [self]]]::inst[incr ::gcl::instance_count]"
            
            set container [my Construct]
            
            set ::gcl::current_instance_namespace $prev_ns
            
            # Map widget pointer back to this object instance command
            set ptr [gcl::normalize_ptr [$container pointer]]
            set ::gcl::ptr_to_cmd($ptr) [self]
            
            my configure {*}$args
        }
        
        destructor {
            if {[info exists container] && [info commands $container] ne ""} {
                $container destroy
            }
        }
        
        method pointer {} {
            return [$container pointer]
        }
        
        method configure {args} {
            foreach {opt val} $args {
                set method_name "set[string totitle [string trimleft $opt -]]"
                if {[lsearch -exact [info object methods [self] -all] $method_name] != -1} {
                    my $method_name $val
                } else {
                    $container configure $opt $val
                }
                dict set state $opt $val
            }
        }
        
        method cget {opt} {
            set method_name "get[string totitle [string trimleft $opt -]]"
            if {[lsearch -exact [info object methods [self] -all] $method_name] != -1} {
                return [my $method_name]
            }
            if {[dict exists $state $opt]} {
                return [dict get $state $opt]
            }
            return [$container cget $opt]
        }
        
        method registerComponent {name widget} {
            dict set components $name $widget
        }
        
        method component {name} {
            return [dict get $components $name]
        }
        
        method unknown {subcommand args} {
            return [$container $subcommand {*}$args]
        }
    }
    
    proc defineOOWidget {name spec body} {
        variable custom_widgets
        set custom_widgets($name,spec) $spec
        set custom_widgets($name,body) $body
        
        set defaults [dict create]
        foreach {opt val} $spec {
            dict set defaults $opt $val
        }
        
        # Create class in oo sub-namespace to avoid collision with factory helper proc
        namespace eval ::gcl::oo {}
        oo::class create ::gcl::oo::$name {
            superclass ::gcl::Megawidget
        }
        
        # Define Construct method
        oo::define ::gcl::oo::$name method Construct {} $body
        
        # Create default setters
        foreach {opt val} $spec {
            set method_name "set[string totitle [string trimleft $opt -]]"
            oo::define ::gcl::oo::$name method $method_name {val} "dict set state $opt \$val"
        }
        
        # Create constructor helper function
        proc ::gcl::$name {args} "return \[::gcl::oo::${name} new {*}\$args\]"
    }

    # Base TclOO CustomDrawWidget class
    oo::class create CustomDrawWidget {
        superclass ::gcl::Megawidget
        
        constructor {args} {
            next {*}$args
        }
        
        method Construct {} {
            set root [gcl::drawingArea]
            set ptr [$root pointer]
            
            # Setup draw callback dispatcher back to this OO instance
            gtk_ffi::set_draw_func $ptr [list ::gcl::signal_callback $ptr "[self] drawCallback %W %1 %2 %3"]
            
            return $root
        }
        
        method configure {args} {
            next {*}$args
            # Queue a redraw of the drawing area
            gtk_ffi::call gtk_widget_queue_draw void pointer [my pointer]
        }
        
        method drawCallback {wid cr w h} {
            # Setup DSL context variables
            set ::gcl::cairo_dsl::cr $cr
            set ::gcl::cairo_dsl::surface 0
            set ::gcl::cairo_dsl::width $w
            set ::gcl::cairo_dsl::height $h
            set ::gcl::cairo_dsl::w $w
            set ::gcl::cairo_dsl::h $h
            
            # Bind all our instance state options as variables inside the DSL namespace
            my DrawVars
            
            set ::gcl::cairo_dsl::widget [self]
            set ::gcl::cairo_dsl::self [self]
            
            if {[catch { my Draw } err]} {
                puts "Cairo DSL Error in custom draw widget [self]: $err"
            }
        }
        
        method DrawVars {} {
            variable state
            dict for {opt val} $state {
                set varName [string range $opt 1 end]
                set ::gcl::cairo_dsl::$varName $val
            }
        }
    }

    proc defineCustomWidget {name spec body} {
        set spec_keys {}
        set defaults [dict create]
        set handlers [dict create]
        
        foreach {opt val} $spec {
            lappend spec_keys $opt
            if {[llength $val] == 2 && [llength [lindex $val 0]] == 1 && [string match "-*" [lindex $val 0]] == 0} {
                dict set defaults $opt [lindex $val 0]
                dict set handlers $opt [lindex $val 1]
            } else {
                dict set defaults $opt $val
            }
        }
        
        # Create class in oo sub-namespace to avoid collision with factory helper proc
        namespace eval ::gcl::oo {}
        oo::class create ::gcl::oo::$name {
            superclass ::gcl::CustomDrawWidget
        }
        
        # Define Draw method
        oo::define ::gcl::oo::$name method Draw {} [list namespace eval ::gcl::cairo_dsl $body]
        
        # Create default setters (with option handlers if present)
        foreach {opt defVal} $defaults {
            set method_name "set[string totitle [string trimleft $opt -]]"
            if {[dict exists $handlers $opt]} {
                set handler [dict get $handlers $opt]
                oo::define ::gcl::oo::$name method $method_name {val} [subst -nocommands {
                    dict set state $opt \$val
                    apply [list {val ptr} {$handler}] \$val [my pointer]
                }]
            } else {
                oo::define ::gcl::oo::$name method $method_name {val} "dict set state $opt \$val"
            }
        }
        
        # Create constructor helper function (factory procedure)
        proc ::gcl::$name {args} [subst -nocommands {
            # Instantiate the OO class
            set obj [::gcl::oo::${name} new]
            
            # Initialize option defaults first
            foreach {opt def} [list $defaults] {
                \$obj configure \$opt \$def
            }
            
            # Apply user constructor arguments
            if {[llength \$args] \u003e 0} {
                \$obj configure {*}\$args
            }
            
            return \$obj
        }]
    }

    proc drawingArea_draw_actions_cb {wid cr w h} {
        set ptr [$wid pointer]
        if {[info exists ::gcl::drawingarea_actions($ptr)]} {
            set script $::gcl::drawingarea_actions($ptr)
            
            set ::gcl::cairo_dsl::cr $cr
            set ::gcl::cairo_dsl::surface 0
            set ::gcl::cairo_dsl::width $w
            set ::gcl::cairo_dsl::height $h
            set ::gcl::cairo_dsl::w $w
            set ::gcl::cairo_dsl::h $h
            
            if {[catch { namespace eval ::gcl::cairo_dsl $script } err]} {
                puts "Cairo DSL Error in drawingArea actions: $err"
            }
        }
    }

    proc winfo {cmd args} {
        if {$cmd eq "geometry"} {
            set widget [lindex $args 0]
            if {[info commands $widget] ne ""} {
                set ptr [$widget pointer]
            } else {
                set ptr $widget
            }
            set w [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
            set h [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
            return [list 0 0 $w $h]
        }
        error "Unknown winfo command: $cmd"
    }

    proc _wrap_pointer {ptr} {
        set ptr [gcl::normalize_ptr $ptr]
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
            foreach k [array names ::gcl::model_registry "*,$row_idx"] {
                return [set ::gcl::model_registry($k)]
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
        set key [string trim [expr {$store_ptr + 0}]]
        set row_idx [string trim $row_idx]
        if {[info exists ::gcl::model_registry($key,$row_idx)]} { 
            return [set ::gcl::model_registry($key,$row_idx)]
        }
        # Fallback exact match search
        foreach {k v} [array get ::gcl::model_registry] {
            if {$k eq "$key,$row_idx"} { 
                return $v 
            }
        }
        return ""
    }
    
    proc _cv_setup {script factory_ptr list_item_ptr} { 
        set item_cmd [gcl::new_id lit]
        gcl::create_widget_command $item_cmd $list_item_ptr listItem
        
        set map [list \$item $item_cmd %I $item_cmd]
        set status [catch {gcl::eval_callback $script $map} child_cmd options]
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
        
        set child_ptr [gcl::normalize_ptr $child_ptr]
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
        
        # %i: ListItem, %I: TreeRow (or item), %v: data, %1: row alias, %0: factory alias
        set map [list %W $child_cmd %c $cv_cmd %i $li_ptr %I [expr {$tree_row ? $tree_row : $item_obj}] %k [list $components] %v $::gcl::v %0 $factory_ptr %1 [expr {$tree_row ? $tree_row : $item_obj}]]
        if {[catch {gcl::eval_callback $script $map} err]} {
            puts "GCL_BIND_ERROR: $err"
            puts "Script: $script"
        }
    }
    proc recursive_delete_cmd {ptr} {
        set ptr [gcl::normalize_ptr $ptr]
        if {[catch {gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr} child] == 0 && $child != 0} {
            while {$child != 0} {
                set next 0
                catch {gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $child} next
                recursive_delete_cmd $child
                set child $next
            }
        }
        if {[info exists ::gcl::ptr_to_cmd($ptr)]} {
            set cmd $::gcl::ptr_to_cmd($ptr)
            if {[info commands ::$cmd] ne ""} {
                rename ::$cmd ""
            }
            unset ::gcl::ptr_to_cmd($ptr)
        }
        foreach k [array names ::gcl::signal_handlers "$ptr,*"] { unset ::gcl::signal_handlers($k) }
        unset -nocomplain ::gcl::data_store($ptr)
    }

    proc _cv_teardown {script factory_ptr list_item_ptr} {
        set li_ptr [gcl::get_ptr $list_item_ptr]
        set child_ptr [gtk_ffi::call gtk_list_item_get_child pointer pointer $li_ptr]
        
        # Execute custom teardown if provided
        if {$script ne ""} {
            set map [list %i $li_ptr %0 $factory_ptr]
            if {[catch {gcl::eval_callback $script $map} err]} {
                puts "GCL_TEARDOWN_ERROR: $err"
            }
        }

        # Safe list-item child lifecycle cleanup
        if {$child_ptr != 0} {
            # Recursively delete Tcl commands and cleanup registries without touching C widgets
            gcl::recursive_delete_cmd $child_ptr
        }

        # Cleanup the listItem command itself
        if {[info exists ::gcl::ptr_to_cmd($li_ptr)]} {
            set li_cmd $::gcl::ptr_to_cmd($li_ptr)
            if {[info commands ::$li_cmd] ne ""} {
                rename ::$li_cmd ""
            }
            unset ::gcl::ptr_to_cmd($li_ptr)
        }
    }
    proc _cleanup_columnview_models {cv_cmd} {
        if {[info exists ::gcl::cv_selections($cv_cmd)]} {
            set old_sel $::gcl::cv_selections($cv_cmd)
            gtk_ffi::call g_object_unref void pointer $old_sel
            unset ::gcl::cv_selections($cv_cmd)
        }
        if {[info exists ::gcl::cv_models($cv_cmd)]} {
            set old_sl $::gcl::cv_models($cv_cmd)
            set old_key [expr {$old_sl + 0}]
            array unset ::gcl::model_registry "$old_key,*"
            gtk_ffi::call g_object_unref void pointer $old_sl
            unset ::gcl::cv_models($cv_cmd)
        }
    }
    proc _cleanup_columnview_sync {cv_cmd} {
        if {[info exists ::gcl::cv_vars($cv_cmd)]} {
            set var $::gcl::cv_vars($cv_cmd)
            set fq_var [gcl::canonical_varname $var]
            catch { trace remove variable $fq_var write [list gcl::_sync_columnview_trace $cv_cmd $fq_var] }
            unset ::gcl::cv_vars($cv_cmd)
        }
        _cleanup_columnview_models $cv_cmd
    }
    proc _sync_columnview {cv_cmd var} {
        set ptr [gcl::get_ptr $cv_cmd]
        _cleanup_columnview_models $cv_cmd
        set fq_var [gcl::canonical_varname $var]
        set items [set $fq_var]
        set len [llength $items]
        set sl [gtk_ffi::call gtk_string_list_new pointer pointer 0]
        set ::gcl::cv_models($cv_cmd) $sl
        set key [expr {$sl + 0}]
        for {set i 0} {$i < $len} {incr i} { 
            gtk_ffi::call gtk_string_list_append void pointer $sl string "$i" 
            set item [gtk_ffi::call g_list_model_get_item pointer pointer $sl int $i]
            if {$item != 0} {
                gtk_ffi::call g_object_set_data void pointer $item string "gcl_store" pointer $sl
                gtk_ffi::call g_object_set_data void pointer $item string "gcl_index" int $i
                gtk_ffi::call g_object_unref void pointer $item
            }
            set ::gcl::model_registry($key,$i) [lindex $items $i]
        }
        set sel [gtk_ffi::call gtk_single_selection_new pointer pointer $sl]
        set ::gcl::cv_selections($cv_cmd) $sel
        gtk_ffi::call gtk_column_view_set_model void pointer $ptr pointer $sel
    }
    proc _sync_columnview_trace {cv_cmd varname name1 name2 op} {
        set var [gcl::get_trace_var_name $varname $name1 $name2]
        gcl::_sync_columnview $cv_cmd $var
    }
    proc file_dialog_complete {user_callback mode source res} {
        set gfile 0; if {$mode eq "open"} { set gfile [gtk_ffi::call gtk_file_dialog_open_finish pointer pointer $source pointer $res pointer 0] } elseif {$mode eq "save"} { set gfile [gtk_ffi::call gtk_file_dialog_save_finish pointer pointer $source pointer $res pointer 0] } elseif {$mode eq "selectFolder"} { set gfile [gtk_ffi::call gtk_file_dialog_select_folder_finish pointer pointer $source pointer $res pointer 0] }
        set path ""; if {$gfile != 0} { set path [gtk_ffi::call g_file_get_path string pointer $gfile]; gtk_ffi::call g_object_unref void pointer $gfile }
        if {$user_callback ne ""} {
            if {[catch {gcl::eval_callback $user_callback [list %v $path %f $path]} err]} {
                puts stderr "fileDialog completion callback error: $err"
                puts stderr $::errorInfo
            }
        }
        return $path
    }
    ## @brief Registers a named GAction on a window and binds a Tcl script to its activate signal.
    ## The action is added to the window's GActionGroup and can be referenced in menus and
    ## keyboard shortcuts using the "win.<name>" prefix (e.g. "win.quit").
    proc registerAction {win_cmd name script} { set group [set ::${win_cmd}_group]; set action [gtk_ffi::call g_simple_action_new pointer string $name pointer 0]; gtk_ffi::call g_action_map_add_action void pointer $group pointer $action; gtk_ffi::signal_connect $action activate {pointer pointer} "gcl::signal_callback {$win_cmd} {$script}"; gtk_ffi::call g_object_unref void pointer $action }
    
    ## @brief Registers a stateful toggle GAction on a window.
    proc registerToggleAction {win_cmd name initial_state script} {
        set group [set ::${win_cmd}_group]
        set state_var [gtk_ffi::call g_variant_new_boolean pointer int $initial_state]
        set action [gtk_ffi::call g_simple_action_new_stateful pointer string $name pointer 0 pointer $state_var]
        gtk_ffi::call g_action_map_add_action void pointer $group pointer $action
        set wrapped_script "
            set action_ptr $action
            set old_var \[gtk_ffi::call g_action_get_state pointer pointer \$action_ptr\]
            set is_true \[gtk_ffi::call g_variant_get_boolean bool pointer \$old_var\]
            gtk_ffi::call g_variant_unref void pointer \$old_var
            set state_bool \[expr {!\$is_true}\]
            set new_var \[gtk_ffi::call g_variant_new_boolean pointer int \$state_bool\]
            gtk_ffi::call g_simple_action_set_state void pointer \$action_ptr pointer \$new_var
            $script
        "
        gtk_ffi::signal_connect $action "change-state" {} "gcl::signal_callback {$win_cmd} {$wrapped_script}"
        gtk_ffi::call g_object_unref void pointer $action 
    }

    ## @brief Registers a stateful radio GAction on a window.
    proc registerRadioAction {win_cmd name initial_state script} {
        set group [set ::${win_cmd}_group]
        set state_var [gtk_ffi::call g_variant_new_string pointer string $initial_state]
        set type_sig [gtk_ffi::call g_variant_type_new pointer string "s"]
        set action [gtk_ffi::call g_simple_action_new_stateful pointer string $name pointer $type_sig pointer $state_var]
        gtk_ffi::call g_variant_type_free void pointer $type_sig
        gtk_ffi::call g_action_map_add_action void pointer $group pointer $action
        set wrapped_script "
            set action_ptr %0
            set new_state_var %1
            set state_str \[gtk_ffi::call g_variant_get_string string pointer \$new_state_var pointer 0\]
            gtk_ffi::call g_simple_action_set_state void pointer \$action_ptr pointer \$new_state_var
            set state_val \$state_str
            $script
        "
        gtk_ffi::signal_connect $action "change-state" {pointer pointer} "gcl::signal_callback {$win_cmd} {$wrapped_script}"
        gtk_ffi::call g_object_unref void pointer $action
    }
    
    ## @brief Builds a complete menu model (GMenu) from a nested Tcl dictionary.
    ## Registers all defined actions and keyboard shortcuts to the provided window.
    ## @return The generated main menu command string.
    proc buildMenuModel {win_cmd menu_dict} {
        set main_menu [gcl::menu]
        dict for {menuName items} $menu_dict {
            set menu [gcl::menu -label $menuName]
            set current_section [gcl::menu]
            set has_items 0
            
            dict for {actionName props} $items {
                if {[dict exists $props type] && [dict get $props type] eq "separator"} { 
                    if {$has_items} {
                        $menu add $current_section -type section
                        set current_section [gcl::menu]
                        set has_items 0
                    }
                    continue 
                }
                
                set label [dict get $props label]
                set script [dict get $props script]
                
                if {[dict exists $props type] && [dict get $props type] eq "toggle"} {
                    set initial_state 0
                    if {[dict exists $props state]} { catch { set initial_state [uplevel #0 [list expr [dict get $props state]]] } }
                    gcl::registerToggleAction $win_cmd $actionName $initial_state $script
                    set opts [list -label $label -action "win.$actionName"]
                    set shortcut_action "win.$actionName"
                } elseif {[dict exists $props type] && [dict get $props type] eq "radio"} {
                    set grp [dict get $props group]
                    set target [dict get $props target]
                    if {![info exists ::gcl::radio_registered($win_cmd,$grp)]} {
                        set initial_state "continuous"
                        dict for {k p} $items {
                            if {[dict exists $p type] && [dict get $p type] eq "radio" && [dict get $p group] eq $grp} {
                                set p_state 0
                                if {[dict exists $p state]} { catch { set p_state [uplevel #0 [list expr [dict get $p state]]] } }
                                if {$p_state} {
                                    set initial_state [dict get $p target]
                                    break
                                }
                            }
                        }
                        gcl::registerRadioAction $win_cmd $grp $initial_state $script
                        set ::gcl::radio_registered($win_cmd,$grp) 1
                    }
                    set opts [list -label $label -action "win.${grp}('$target')"]
                    set shortcut_action "win.${grp}('$target')"
                } else {
                    gcl::registerAction $win_cmd $actionName $script
                    set opts [list -label $label -action "win.$actionName"]
                    set shortcut_action "win.$actionName"
                }
                
                if {[dict exists $props accel]} {
                    set accel [dict get $props accel]
                    lappend opts -accel $accel
                    gcl::bindShortcut $win_cmd $accel $shortcut_action
                }
                
                $current_section add [gcl::menuItem {*}$opts]
                set has_items 1
            }
            
            # Append the final trailing section if it has items
            if {$has_items} {
                $menu add $current_section -type section
            }
            
            $main_menu add $menu
        }
        return $main_menu
    }

    ## @brief Binds a keyboard shortcut to a registered GAction on a window.
    ## The action must be registered on the window using registerAction.
    proc bindShortcut {win_cmd keyspec action_name {description ""}} {
        set win_ptr [gcl::get_ptr $win_cmd]
        if {![string match "win.*" $action_name]} { set action_name "win.$action_name" }
        set trigger [gtk_ffi::call gtk_shortcut_trigger_parse_string pointer string $keyspec]
        if {$trigger == 0} { error "Invalid keyspec: $keyspec" }
        set action [gtk_ffi::call gtk_named_action_new pointer string $action_name]
        set shortcut [gtk_ffi::call gtk_shortcut_new pointer pointer $trigger pointer $action]
        set ctrl [gtk_ffi::call gtk_shortcut_controller_new pointer]
        gtk_ffi::call gtk_shortcut_controller_set_scope void pointer $ctrl int 2 ;# GTK_SHORTCUT_SCOPE_GLOBAL
        gtk_ffi::call gtk_shortcut_controller_add_shortcut void pointer $ctrl pointer $shortcut
        gtk_ffi::call gtk_widget_add_controller void pointer $win_ptr pointer $ctrl
        if {![info exists ::gcl::shortcuts_registry($win_cmd)]} { set ::gcl::shortcuts_registry($win_cmd) {} }
        lappend ::gcl::shortcuts_registry($win_cmd) [list $keyspec $action_name $description]
    }
    ## @brief Shows a GtkShortcutsWindow populated with all shortcuts registered via bindShortcut.
    proc showShortcutsDialog {win_cmd {title "Keyboard Shortcuts"}} {
        if {![info exists ::gcl::shortcuts_registry($win_cmd)] || [llength $::gcl::shortcuts_registry($win_cmd)] == 0} { return }
        set swin [gcl::shortcutsWindow -title $title]
        # ShortcutsWindow operates essentially as a top-level window but needs a parent window for modality if desired
        gtk_ffi::call gtk_window_set_transient_for void pointer [gcl::get_ptr $swin] pointer [gcl::get_ptr $win_cmd]
        gtk_ffi::call gtk_window_set_modal void pointer [gcl::get_ptr $swin] int 1
        set section [gcl::shortcutsSection -title "Shortcuts" -maxHeight 15]
        $swin add $section
        set group [gcl::shortcutsGroup -title "General"]
        $section add $group
        foreach entry $::gcl::shortcuts_registry($win_cmd) {
            lassign $entry keyspec action_name description
            if {$description eq ""} { set description $action_name }
            set shrt [gcl::shortcutsShortcut -accelerator $keyspec -title $description -actionName $action_name]
            $group add $shrt
        }
        $swin show
        return $swin
    }

    ## @brief Recursively disconnects tracked GObject signal handlers on a widget tree.
    proc _disconnect_tree_signals {ptr} {
        set ptr [gcl::normalize_ptr $ptr]
        if {$ptr == 0 || ![gtk_ffi::is_valid_gobject $ptr]} { return }
        foreach _k [array names ::gcl::signal_handlers "$ptr,*"] {
            catch { gtk_ffi::call g_signal_handler_disconnect void pointer $ptr ulong $::gcl::signal_handlers($_k) }
            unset -nocomplain ::gcl::signal_handlers($_k)
        }
        set child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
        while {$child != 0} {
            set next [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $child]
            _disconnect_tree_signals $child
            set child $next
        }
    }

    ## @brief Deferred teardown for GtkWindow instances so active GTK event stacks unwind first.
    proc _deferred_window_destroy {ptr cmd_name type} {
        set ptr [gcl::normalize_ptr $ptr]
        if {[gtk_ffi::is_valid_gobject $ptr]} {
            if {[gcl::is_widget_type $type]} {
                set _child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
                while {$_child != 0} {
                    set _next [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $_child]
                    gcl::_cleanup_subtree_tcl_only $_child
                    set _child $_next
                }
            }
        }
        gcl::_cleanup_tcl_resources $ptr $cmd_name $type 0
        if {[info exists ::${cmd_name}_group]} {
            catch { gtk_ffi::call g_object_unref void pointer [set ::${cmd_name}_group] }
            unset -nocomplain ::${cmd_name}_group
        }
        if {[gtk_ffi::is_valid_gobject $ptr]} {
            catch { gtk_ffi::call gtk_window_destroy void pointer $ptr }
        }
        unset -nocomplain ::gcl::destroying_window($ptr)
    }

    ## @brief Recursively cleans up Tcl commands and resources for a widget subtree
    ##        WITHOUT calling gtk_widget_unparent on children, letting GTK4 tear down
    ##        its own widget tree cleanly (prevents dangling pointers and segfaults).
    proc _cleanup_subtree_tcl_only {ptr} {
        set ptr [gcl::normalize_ptr $ptr]
        if {![gtk_ffi::is_valid_gobject $ptr]} { return }

        # Traverse children first while the GTK tree is intact
        set child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
        while {$child != 0} {
            set next [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $child]
            _cleanup_subtree_tcl_only $child
            set child $next
        }

        if {[info exists ::gcl::ptr_to_cmd($ptr)]} {
            set cmd $::gcl::ptr_to_cmd($ptr)
            set wtype ""
            if {[info exists ::gcl::ptr_to_type($ptr)]} {
                set wtype $::gcl::ptr_to_type($ptr)
            }
            unset -nocomplain ::gcl::ptr_to_cmd($ptr)
            unset -nocomplain ::gcl::ptr_to_type($ptr)
            if {"$wtype" eq "video" || "$wtype" eq "audio"} {
                catch {
                    set _s [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]
                    if {$_s != 0} { gtk_ffi::set_property $_s "playing" bool 0 }
                }
            }
            gcl::_cleanup_tcl_resources $ptr $cmd $wtype 0
            if {[gtk_ffi::is_valid_gobject $ptr]} {
                catch { gtk_ffi::call g_object_unref void pointer $ptr }
            }
        }
    }

    ## @brief Recursively cleans up Tcl commands for a widget and all its descendants.
    proc recursive_cleanup {ptr} {
        set ptr [gcl::normalize_ptr $ptr]
        # If this pointer has a Tcl command, let its 'destroy' logic handle it and its children
        if {[info exists ::gcl::ptr_to_cmd($ptr)]} {
            set cmd $::gcl::ptr_to_cmd($ptr)
            if {[info commands ::$cmd] ne ""} {
                $cmd destroy
                return
            }
        }

        # Otherwise, manually traverse children to find any descendants with Tcl commands
        set child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
        while {$child != 0} {
            # Capture next sibling before possible destruction of 'child'
            set next [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $child]
            recursive_cleanup $child
            set child $next
        }
    }

    proc _cleanup_tcl_resources {ptr cmd_name type {unref 1}} {
        set ptr [gcl::normalize_ptr $ptr]
        
        # 1. Cleanup ColumnView sync if applicable
        if {"$type" eq "columnView"} {
            catch { gcl::_cleanup_columnview_sync $cmd_name }
        }
        
        # 2. Cleanup CSS style provider if exists
        if {[info exists ::gcl::widget_provider($ptr)]} {
            catch {
                set _context [gtk_ffi::call gtk_widget_get_style_context pointer pointer $ptr]
                if {$_context != 0} {
                    gtk_ffi::call gtk_style_context_remove_provider void pointer $_context pointer $::gcl::widget_provider($ptr)
                }
                gtk_ffi::call g_object_unref void pointer $::gcl::widget_provider($ptr)
            }
            unset -nocomplain ::gcl::widget_provider($ptr)
        }
        unset -nocomplain ::gcl::widget_css($ptr)
        if {[info exists ::gcl::label_angle_provider($ptr)]} {
            catch {
                set _context [gtk_ffi::call gtk_widget_get_style_context pointer pointer $ptr]
                if {$_context != 0} {
                    gtk_ffi::call gtk_style_context_remove_provider void pointer $_context pointer $::gcl::label_angle_provider($ptr)
                }
                gtk_ffi::call g_object_unref void pointer $::gcl::label_angle_provider($ptr)
            }
            unset -nocomplain ::gcl::label_angle_provider($ptr)
        }
        unset -nocomplain ::gcl::label_angle($ptr)

        # 3. Canvas/SourceView specific cleanup
        if {"$type" eq "canvas"} {
            if {[info commands ::gcl::canvas_cleanup] ne ""} {
                catch { ::gcl::canvas_cleanup $cmd_name }
            }
        }
        if {"$type" eq "fontDialog"} {
            if {[info exists ::gcl::font_dialog_filter($ptr)]} {
                catch { $::gcl::font_dialog_filter($ptr) destroy }
                unset -nocomplain ::gcl::font_dialog_filter($ptr)
            }
        }
        if {"$type" eq "sourceView" || "$type" eq "sourceMap"} {
            if {[info exists ::gcl::source_search_context($ptr)]} {
                catch { $::gcl::source_search_context($ptr) destroy }
                catch { $::gcl::source_search_settings($ptr) destroy }
                unset -nocomplain ::gcl::source_search_context($ptr)
                unset -nocomplain ::gcl::source_search_settings($ptr)
            }
        }
        if {[info exists ::gcl::smart_quotes_ctrl($ptr)]} {
            catch {
                lassign $::gcl::smart_quotes_ctrl($ptr) ec sig_id
                gtk_ffi::call g_signal_handler_disconnect void pointer $ec ulong $sig_id
                gtk_ffi::call gtk_widget_remove_controller void pointer $ptr pointer $ec
            }
            unset -nocomplain ::gcl::smart_quotes_ctrl($ptr)
        }
        unset -nocomplain ::gcl::smart_quotes($ptr)
        unset -nocomplain ::gcl::smart_quote_style($ptr)
        unset -nocomplain ::gcl::smart_quotes_wrap($ptr)
        unset -nocomplain ::gcl::smart_quotes_last_quote($ptr)
        
        # 4. Cleanup traces and variables
        foreach _a {label_vars entry_vars searchEntry_vars combo_vars check_vars dropDown_vars range_vars} {
            if {[info exists ::gcl::${_a}($ptr)]} {
                set _v [set ::gcl::${_a}($ptr)]
                set _t [expr {$_a eq "label_vars" ? "label_var_trace" : ($_a eq "combo_vars" ? "combo_var_trace" : ($_a eq "dropDown_vars" ? "dropDown_var_trace" : "entry_var_trace"))}]
                if {$_a eq "check_vars"} { set _t "check_var_trace" }
                if {$_a eq "range_vars"} { set _t "range_var_trace" }
                set _fq [gcl::canonical_varname $_v]
                catch { trace remove variable $_fq write [list gcl::$_t $ptr $_fq] }
                unset -nocomplain ::gcl::${_a}($ptr)
            }
        }
        
        # 5. Global state cleanup
        unset -nocomplain ::gcl::data_store($ptr)
        unset -nocomplain ::gcl::widget_size_group($ptr,1)
        unset -nocomplain ::gcl::widget_size_group($ptr,2)
        unset -nocomplain ::gcl::ptr_to_cmd($ptr)
        unset -nocomplain ::gcl::ptr_to_type($ptr)
        foreach _k [array names ::gcl::signal_handlers "$ptr,*"] {
            if {[gtk_ffi::is_valid_gobject $ptr]} {
                catch { gtk_ffi::call g_signal_handler_disconnect void pointer $ptr ulong $::gcl::signal_handlers($_k) }
            }
            unset -nocomplain ::gcl::signal_handlers($_k)
        }
        foreach _k [array names ::gcl::active_signals "$ptr,*"] { unset -nocomplain ::gcl::active_signals($_k) }
        
        # 6. Command cleanup
        if {[info commands $cmd_name] ne ""} {
            rename $cmd_name ""
        }
        
        # 7. Unref Tcl's reference to GObject
        if {$unref && [gtk_ffi::is_valid_gobject $ptr]} {
            catch { gtk_ffi::call g_object_unref void pointer $ptr }
        }
    }

    proc _on_widget_destroyed {ptr args} {
        set ptr [gcl::normalize_ptr $ptr]
        if {[info exists ::gcl::ptr_to_cmd($ptr)]} {
            set cmd_name $::gcl::ptr_to_cmd($ptr)
            set type [expr {[info exists ::gcl::ptr_to_type($ptr)] ? $::gcl::ptr_to_type($ptr) : ""}]
            
            if {$type eq "window"} {
                variable shutdown_scripts
                foreach script $shutdown_scripts {
                    catch { uplevel #0 $script }
                }
            }

            # Unset mappings first to prevent re-entry
            unset -nocomplain ::gcl::ptr_to_cmd($ptr)
            unset -nocomplain ::gcl::ptr_to_type($ptr)
            
            # Traverse children
            if {[is_widget_type $type] && $ptr != 0} {
                set child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
                while {$child != 0} {
                    set next [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $child]
                    _on_widget_destroyed $child
                    set child $next
                }
            }
            
            # Clean up Tcl resources
            _cleanup_tcl_resources $ptr $cmd_name $type
        } else {
            # Manually traverse children in case a descendant has a Tcl command
            set child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
            while {$child != 0} {
                set next [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $child]
                _on_widget_destroyed $child
                set child $next
            }
        }
    }
    proc _on_widget_finalized {ptr args} {
        set ptr [gcl::normalize_ptr $ptr]
        if {[info exists ::gcl::ptr_to_cmd($ptr)]} {
            set cmd_name $::gcl::ptr_to_cmd($ptr)
            set type [expr {[info exists ::gcl::ptr_to_type($ptr)] ? $::gcl::ptr_to_type($ptr) : ""}]
            
            # Unset mappings first to prevent re-entry
            unset -nocomplain ::gcl::ptr_to_cmd($ptr)
            unset -nocomplain ::gcl::ptr_to_type($ptr)
            
            # Clean up Tcl resources without calling unref
            _cleanup_tcl_resources $ptr $cmd_name $type 0
        }
    }
    proc is_widget_type {type} {
        if {[lsearch -exact {textTag textMark listStore filterListModel sortListModel selectionModel listItem treeListModel _treeListModel tree managedTree columnViewColumn customFilter stringSorter numericSorter fileDialog dragSource dropTarget dropTargetAsync menu menuItem printOperation colorDialog fontDialog keyFile sourceSearchSettings sourceSearchContext sourceFile sourceFileLoader sourceFileSaver timer pixbuf sourceHoverProvider completionProposal completionProvider sourceSnippet gutterRendererPixbuf gutterRendererText} $type] != -1} {
            return 0
        }
        return 1
    }
    proc is_window_ptr {ptr} {
        if {$ptr == 0 || $ptr eq ""} { return 1 }
        if {![gtk_ffi::is_valid_gobject $ptr]} { return 0 }
        set typename [gtk_ffi::call g_type_name_from_instance string pointer $ptr]
        if {$typename eq ""} { return 0 }
        set type [gtk_ffi::call g_type_from_name gtype string $typename]
        set win_type [gtk_ffi::call g_type_from_name gtype string "GtkWindow"]
        return [gtk_ffi::call g_type_is_a bool gtype $type gtype $win_type]
    }
    proc is_window_type {type} {
        return [expr {$type eq "window" || $type eq "aboutDialog" || $type eq "shortcutsWindow"}]
    }
    proc find_parent_window {} {
        variable ptr_to_type
        if {![info exists ptr_to_type]} { return 0 }
        # First priority: Mapped/visible windows
        foreach {ptr type} [array get ptr_to_type] {
            if {[is_window_type $type]} {
                if {[gtk_ffi::call gtk_widget_get_mapped bool pointer $ptr]} {
                    return $ptr
                }
            }
        }
        # Second priority: Any window (e.g. if we are in startup but not realized yet)
        foreach {ptr type} [array get ptr_to_type] {
            if {[is_window_type $type]} {
                return $ptr
            }
        }
        return 0
    }
    proc get_parent_type {type} {
        if {$type eq "aboutDialog" || $type eq "shortcutsWindow"} {
            return "window"
        }
        if {$type eq "sourceMap"} {
            return "sourceView"
        }
        if {$type eq "sourceView"} {
            return "text"
        }
        return ""
    }

    ## @brief Internal callback bridge for GtkSourceGutterRenderer query-data signal.
    ## The signal fires once per visible line with (renderer, lines_obj, line_num).
    ## The user script receives: %R=renderer_cmd %L=line_number
    proc _gutter_query_data_cb {ptr script renderer lines line} {
        variable ptr_to_cmd
        set renderer [gcl::normalize_ptr $renderer]
        set renderer_cmd [expr {[info exists ptr_to_cmd($renderer)] ? $ptr_to_cmd($renderer) : $renderer}]
        catch {gcl::eval_callback $script [list %R $renderer_cmd %L $line]}
    }

    ## @brief Configures or queries logging options.
    ## Subcommands:
    ##   gcl::log suppress ?boolean?
    ##   gcl::log configure -suppress ?boolean?
    ##   gcl::log cget -suppress
    proc log {cmd args} {
        if {$cmd eq "suppress"} {
            return [gtk_ffi::log suppress {*}$args]
        } elseif {$cmd eq "cget"} {
            set opt [lindex $args 0]
            if {$opt eq "-suppress"} {
                return [gtk_ffi::log suppress]
            }
            error "unknown option \"$opt\": must be -suppress"
        } elseif {$cmd eq "configure"} {
            if {[llength $args] == 0} {
                return [list -suppress [gtk_ffi::log suppress]]
            }
            if {[llength $args] == 1} {
                set opt [lindex $args 0]
                if {$opt eq "-suppress"} {
                    return [gtk_ffi::log suppress]
                }
                error "unknown option \"$opt\": must be -suppress"
            }
            foreach {opt val} $args {
                if {$opt eq "-suppress"} {
                    gtk_ffi::log suppress $val
                } else {
                    error "unknown option \"$opt\": must be -suppress"
                }
            }
            return
        }
        error "unknown command \"$cmd\": must be suppress, configure, or cget"
    }

    ## @brief Appends a directory to the default display's GtkIconTheme search path.
    proc addIconSearchPath {dir} {
        set display [gtk_ffi::call gdk_display_get_default pointer]
        if {$display == 0 || $display eq "0x0000000000000000"} { return }
        set theme [gtk_ffi::call gtk_icon_theme_get_for_display pointer pointer $display]
        if {$theme != 0 && $theme ne "0x0000000000000000"} {
            gtk_ffi::call gtk_icon_theme_add_search_path void pointer $theme string $dir
        }
    }
}

# Override global exit to ensure shutdown scripts are executed on exit
if {[info commands ::gcl::tcl_exit] eq ""} {
    rename ::exit ::gcl::tcl_exit
    proc ::exit {{code 0}} {
        ::gcl::exit $code
    }
}

# --- End of Module ---
