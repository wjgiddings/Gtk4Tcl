# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_Builder.tcl - GtkBuilder XML Export Utilities
namespace eval gcl {
    
    ## @brief Exports a live widget tree to GtkBuilder XML format.
    # @param cmd_or_ptr The root widget command or pointer.
    # @return A string containing the XML definition.
    proc export_xml {cmd_or_ptr} {
        set ptr [get_ptr $cmd_or_ptr]
        set xml "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
        append xml "<interface>\n"
        append xml "  <requires lib=\"gtk\" version=\"4.0\"/>\n"
        append xml [ctx_get_object_xml $ptr "  "]
        append xml "</interface>\n"
        return $xml
    }

    ## @brief Internal helper for XML generation.
    proc ctx_get_object_xml {ptr indent} {
        set ptr [gcl::normalize_ptr $ptr]
        if {$ptr == 0 || $ptr eq "0x0000000000000000"} { return "" }
        set class [gtk_ffi::get_type_name $ptr]
        if {![catch {expr {wide($ptr)}} dec]} {
            set id "obj_[expr {$dec & 0xffffffffffffffff}]"
        } else {
            set id "obj_$ptr"
        }
        if {[info exists ::gcl::ptr_to_cmd($ptr)]} { set id [string trimleft $::gcl::ptr_to_cmd($ptr) ":"] }
        
        set xml "${indent}<object class=\"$class\" id=\"$id\">\n"
        set next_indent "$indent  "
        
        set type "widget"
        if {[info exists ::gcl::ptr_to_type($ptr)]} { set type $::gcl::ptr_to_type($ptr) }
        
        # 1. CSS Classes
        set classes [gtk_ffi::call gtk_widget_get_css_classes pointer pointer $ptr]
        if {$classes != 0} {
            set i 0; set found 0; set cls_xml ""
            while {1} {
                set cls [gtk_ffi::get_strv_item $classes $i]
                if {$cls eq ""} break
                # Skip default GTK classes that are noisy
                if {[lsearch {background csd horizontal vertical titlebar} $cls] != -1} { incr i; continue }
                append cls_xml "${next_indent}  <class name=\"$cls\"/>\n"
                set found 1; incr i
            }
            if {$found} {
                append xml "${next_indent}<style>\n"
                append xml $cls_xml
                append xml "${next_indent}</style>\n"
            }
        }

        # 1b. Custom CSS Rules
        if {[info exists ::gcl::widget_css($ptr)]} {
            set css_val $::gcl::widget_css($ptr)
            set css_val [string map {& &amp; < &lt; > &gt; \" &quot; ' &apos;} $css_val]
            append xml "${next_indent}<style>\n"
            append xml "${next_indent}  <property name=\"css\">$css_val</property>\n"
            append xml "${next_indent}</style>\n"
        }

        # 2. Signals
        foreach key [array names ::gcl::signal_scripts "$ptr,*"] {
            set opt [lindex [split $key ","] 1]
            set handler $::gcl::signal_scripts($key)
            # Find the actual signal name from options
            if {[info exists ::gcl::options($type)] && [dict exists $::gcl::options($type) $opt]} {
                set sig_name [lindex [dict get $::gcl::options($type) $opt] 1]
                set handler [string map {& &amp; < &lt; > &gt; \" &quot; ' &apos;} $handler]
                append xml "${next_indent}<signal name=\"$sig_name\" handler=\"$handler\"/>\n"
            }
        }
        # Also check active_signals for manual connections
        foreach key [array names ::gcl::active_signals "$ptr,*"] {
            lassign $::gcl::active_signals($key) sig_name handler
            set handler [string map {& &amp; < &lt; > &gt; \" &quot; ' &apos;} $handler]
            append xml "${next_indent}<signal name=\"$sig_name\" handler=\"$handler\"/>\n"
        }
        
        # 3. Layout & Children
        set children {}
        if {$class eq "GtkNotebook"} {
            set n [gtk_ffi::call gtk_notebook_get_n_pages int pointer $ptr]
            for {set i 0} {$i < $n} {incr i} {
                lappend children [gtk_ffi::call gtk_notebook_get_nth_page pointer pointer $ptr int $i]
            }
        } elseif {$class eq "GtkStack"} {
            # In GTK4, stack pages are best found via the pages model
            set pages_model [gtk_ffi::call gtk_stack_get_pages pointer pointer $ptr]
            if {$pages_model != 0} {
                set n [gtk_ffi::call g_list_model_get_n_items int pointer $pages_model]
                for {set i 0} {$i < $n} {incr i} {
                    set page [gtk_ffi::call g_list_model_get_item pointer pointer $pages_model int $i]
                    if {$page != 0} {
                        lappend children [gtk_ffi::call gtk_stack_page_get_child pointer pointer $page]
                        gtk_ffi::call g_object_unref void pointer $page
                    }
                }
                gtk_ffi::call g_object_unref void pointer $pages_model
            }
        } else {
            set child [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
            while {$child != 0} {
                lappend children $child
                set child [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $child]
            }
        }

        foreach child $children {
            set child [gcl::normalize_ptr $child]
            set child_class [gtk_ffi::get_type_name $child]
            set has_cmd [info exists ::gcl::ptr_to_cmd($child)]
            
            # Skip noise like GtkWindowHandle in HeaderBar if it's not a user widget
            if {!$has_cmd && [lsearch {GtkWindowHandle GtkCenterLayout GtkBox} $child_class] != -1} continue

            if {$has_cmd} {
                # --- Container Specific Child Wrapper ---
                if {$class eq "GtkStack"} {
                    set page [gtk_ffi::call gtk_stack_get_page pointer pointer $ptr pointer $child]
                    if {$page != 0} {
                        append xml "${next_indent}<child>\n"
                        append xml "${next_indent}  <object class=\"GtkStackPage\">\n"
                        foreach p {name title icon-name needs-attention} {
                            # GtkStackPage properties are mostly strings or bools
                            set v [gtk_ffi::get_property $page $p string]
                            if {$v ne ""} {
                                append xml "${next_indent}    <property name=\"$p\">[string map {& &amp; < &lt; > &gt; \" &quot; ' &apos;} $v]</property>\n"
                            }
                        }
                        append xml "${next_indent}    <property name=\"child\">\n"
                        append xml [ctx_get_object_xml $child "${next_indent}      "]
                        append xml "${next_indent}    </property>\n"
                        append xml "${next_indent}  </object>\n"
                        append xml "${next_indent}</child>\n"
                    }
                } elseif {$class eq "GtkNotebook"} {
                    # Page Content
                    append xml "${next_indent}<child>\n"
                    append xml [ctx_get_object_xml $child "${next_indent}  "]
                    append xml "${next_indent}</child>\n"
                    
                    # Tab Label
                    set tab_label_ptr [gtk_ffi::call gtk_notebook_get_tab_label pointer pointer $ptr pointer $child]
                    if {$tab_label_ptr != 0} {
                        append xml "${next_indent}<child type=\"tab\">\n"
                        append xml [ctx_get_object_xml $tab_label_ptr "${next_indent}  "]
                        append xml "${next_indent}</child>\n"
                    }
                } elseif {$class eq "GtkGrid"} {
                    append xml "${next_indent}<child>\n"
                    set layout_manager [gtk_ffi::call gtk_widget_get_layout_manager pointer pointer $ptr]
                    if {$layout_manager != 0} {
                        set layout_child [gtk_ffi::call gtk_layout_manager_get_layout_child pointer pointer $layout_manager pointer $child]
                        if {$layout_child != 0} {
                            append xml "${next_indent}  <layout>\n"
                            foreach p {row column row-span column-span} {
                                set v [gtk_ffi::get_property $layout_child $p int]
                                append xml "${next_indent}    <property name=\"$p\">$v</property>\n"
                            }
                            append xml "${next_indent}  </layout>\n"
                        }
                    }
                    append xml [ctx_get_object_xml $child "${next_indent}  "]
                    append xml "${next_indent}</child>\n"
                } elseif {$class eq "GtkHeaderBar"} {
                    set side "start"
                    # We can't easily query the packing side in GTK4 without internal knowledge
                    # but we can check if it's the title widget
                    set title_wid [gtk_ffi::call gtk_header_bar_get_title_widget pointer pointer $ptr]
                    if {$child == $title_wid} {
                        append xml "${next_indent}<child type=\"title\">\n"
                    } else {
                        # Default to start, users can fix if wrong, or we could track it
                        append xml "${next_indent}<child>\n"
                    }
                    append xml [ctx_get_object_xml $child "${next_indent}  "]
                    append xml "${next_indent}</child>\n"
                } elseif {$class eq "GtkCenterBox"} {
                    set type "center"
                    if {$child == [gtk_ffi::call gtk_center_box_get_start_widget pointer pointer $ptr]} { set type "start" }
                    if {$child == [gtk_ffi::call gtk_center_box_get_end_widget pointer pointer $ptr]} { set type "end" }
                    append xml "${next_indent}<child type=\"$type\">\n"
                    append xml [ctx_get_object_xml $child "${next_indent}  "]
                    append xml "${next_indent}</child>\n"
                } elseif {$class eq "GtkPaned"} {
                    set type "start"
                    if {$child == [gtk_ffi::call gtk_paned_get_end_child pointer pointer $ptr]} { set type "end" }
                    append xml "${next_indent}<child type=\"$type\">\n"
                    append xml [ctx_get_object_xml $child "${next_indent}  "]
                    append xml "${next_indent}</child>\n"
                } elseif {$class eq "GtkOverlay"} {
                    if {$child == [gtk_ffi::call gtk_overlay_get_child pointer pointer $ptr]} {
                        append xml "${next_indent}<child>\n"
                    } else {
                        append xml "${next_indent}<child type=\"overlay\">\n"
                    }
                    append xml [ctx_get_object_xml $child "${next_indent}  "]
                    append xml "${next_indent}</child>\n"
                } else {
                    # Generic Container
                    append xml "${next_indent}<child>\n"
                    append xml [ctx_get_object_xml $child "${next_indent}  "]
                    append xml "${next_indent}</child>\n"
                }
            }
        }
        
        # 4. Properties (Last to avoid ordering issues with children)
        set prop_specs {}
        if {[info exists ::gcl::options($type)]} {
            set prop_specs [dict filter $::gcl::options($type) script {key val} {expr {[lindex $val 0] eq "property"}}]
        }
        
        # Add common properties that are usually handled specially but can be exported as properties
        set common_props {
            visible bool sensitive bool opacity double name string
            halign int valign int hexpand bool vexpand bool
            width-request int height-request int
            margin-top int margin-bottom int margin-start int margin-end int
            tooltip-text string
        }
        
        set seen_props {parent root scale-factor mapped realized focus-on-click display is-active}
        
        # Merge lists for iteration
        set all_props {}
        dict for {opt spec} $prop_specs { lappend all_props [lindex $spec 1] [lindex $spec 2] }
        foreach {p t} $common_props { lappend all_props $p $t }

        foreach {prop_name prop_type} $all_props {
            if {[lsearch $seen_props $prop_name] != -1} continue
            lappend seen_props $prop_name
            
            if {[catch {gtk_ffi::get_property $ptr $prop_name $prop_type} val] == 0} {
                # Heuristic: skip defaults to keep XML clean
                if {$val eq "" || $val == 0} {
                     if {[lsearch {title text label icon-name} $prop_name] == -1} continue
                }
                
                # Special handling for common boolean defaults that are True
                if {$prop_type eq "bool" && $val && [lsearch {visible sensitive can-focus} $prop_name] != -1} {
                    # Usually True by default, but let's see if we should export anyway
                    # For now, export everything that isn't empty or 0 to be safe
                }

                set xml_val $val
                if {$prop_type eq "bool"} { 
                    set xml_val [expr {$val ? "True" : "False"}] 
                } elseif {$prop_type eq "object" && $val != 0} {
                    set id [gcl::get_id $val]
                    if {[string match "obj_*" $id]} {
                        # If it's a raw pointer ID, it means the object isn't tracked/exported
                        # Exporting it will likely cause GtkBuilder to fail or complain
                        continue
                    }
                    set xml_val [string trimleft $id ":"]
                }
                
                set xml_val [string map {& &amp; < &lt; > &gt; \" &quot; ' &apos;} $xml_val]
                append xml "${next_indent}<property name=\"$prop_name\">$xml_val</property>\n"
            }
        }
        
        append xml "${indent}</object>\n"
        return $xml
    }
}
