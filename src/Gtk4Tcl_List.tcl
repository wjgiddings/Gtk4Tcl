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

# Gtk4Tcl List & Tree Model Infrastructure
# Virtualized data handling for ColumnView and ListView

namespace eval gcl {
    variable model_data
    array set model_data {}

    ## @brief Creates a simple GtkListStore wrapper.
    proc listStore {args} {
        set ptr [gtk_ffi::call gtk_string_list_new pointer pointer 0]
        set cmd [gcl::new_id lst]
        set key [expr {$ptr + 0}]
        
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr
            set key $key
            ::switch -- \$sub {
                pointer { return \$ptr }
                get {
                    set idx [lindex \$args 0]
                    if {[info exists ::gcl::model_data(\$key,\$idx)]} { return \$::gcl::model_data(\$key,\$idx) }
                    return ""
                }
                append {
                    set data [lindex \$args 0]
                    set native [lindex \$args 1]
                    set idx [gtk_ffi::call g_list_model_get_n_items int pointer \$ptr]
                    if {\$native eq ""} { set native \$idx }
                    gtk_ffi::call gtk_string_list_append void pointer \$ptr string "\$native"
                    set item [gtk_ffi::call g_list_model_get_item pointer pointer \$ptr int \$idx]
                    gtk_ffi::call g_object_set_data void pointer \$item string "gcl_store" pointer \$ptr
                    gtk_ffi::call g_object_set_data void pointer \$item string "gcl_index" int \$idx
                    set ::gcl::model_data(\$key,\$idx) \$data
                    return \$idx
                }
                clear {
                    # Actually clearing a StringList is tricky in GTK4 FFI, 
                    # usually easier to just replace the model.
                    array unset ::gcl::model_data "\$key,*"
                }
                count {
                    return [gtk_ffi::call g_list_model_get_n_items int pointer $ptr]
                }
                destroy {
                    array unset ::gcl::model_data "\$key,*"
                    gtk_ffi::call g_object_unref void pointer \$ptr
                    rename ::$cmd ""
                }
            }
        }]
        return $cmd
    }

    ## @brief Creates a simple native GtkStringList from a Tcl list of strings.
    proc stringList {strings} {
        set ptr [gtk_ffi::call gtk_string_list_new pointer pointer 0]
        foreach s $strings {
            gtk_ffi::call gtk_string_list_append void pointer $ptr string $s
        }
        set cmd [gcl::new_id sls]
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr
            ::switch -- \$sub {
                pointer { return \$ptr }
                destroy { gtk_ffi::call g_object_unref void pointer \$ptr; rename ::$cmd "" }
            }
        }]
        return $cmd
    }

    ## @brief Creates a selection model wrapper.
    proc selectionModel {model {type "single"}} {
        set model_ptr [gcl::get_ptr $model]
        ::switch -- $type {
            single { set ptr [gtk_ffi::call gtk_single_selection_new pointer pointer $model_ptr] }
            multi { set ptr [gtk_ffi::call gtk_multi_selection_new pointer pointer $model_ptr] }
            none { set ptr [gtk_ffi::call gtk_no_selection_new pointer pointer $model_ptr] }
            default { error "Unknown selection type: $type" }
        }
        set cmd [gcl::new_id sel]
        gcl::create_widget_command $cmd $ptr selectionModel
        
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr
            ::switch -- \$sub {
                configure { return [gcl::configure_widget $cmd $ptr selectionModel \$args] }
                cget { return [gcl::cget_widget \$ptr selectionModel [lindex \$args 0]] }
                pointer { return \$ptr }
                getSelection {
                    if {"$type" eq "single"} { return [gtk_ffi::call gtk_single_selection_get_selected int pointer \$ptr] }
                    if {"$type" eq "multi"} {
                        set bitset [gtk_ffi::call gtk_multi_selection_get_selection pointer pointer \$ptr]
                        # Convert bitset to Tcl list of indices (simplified)
                        return \$bitset
                    }
                    return ""
                }
                getSelectedData {
                    if {"$type" eq "single"} {
                        set idx [\$cmd getSelection]
                        if {\$idx == -1 || \$idx == 4294967295} { return "" }
                        set m_ptr [gtk_ffi::call gtk_single_selection_get_model pointer pointer \$ptr]
                        set item [gtk_ffi::call g_list_model_get_item pointer pointer \$m_ptr int \$idx]
                        if {\$item == 0} { return "" }
                        set data [gcl::_cv_get_data \$item]
                        gtk_ffi::call g_object_unref void pointer \$item
                        return \$data
                    }
                    return ""
                }
                setSelection {
                    if {"$type" eq "single"} { gtk_ffi::call gtk_single_selection_set_selected void pointer \$ptr int [lindex \$args 0] }
                }
                destroy {
                    gtk_ffi::call g_object_unref void pointer \$ptr
                    rename ::$cmd ""
                }
            }
        }]
        return $cmd
    }

    proc singleSelection {model} { return [gcl::selectionModel $model single] }
    proc multiSelection {model} { return [gcl::selectionModel $model multi] }
    proc noSelection {model} { return [gcl::selectionModel $model none] }

    ## @brief Creates a hierarchical tree list model.
    proc treeListModel {root script args} {
        set root_ptr [gcl::get_ptr $root]
        set passthrough 0
        set autoexpand 0
        foreach {opt val} $args {
            ::switch -- $opt {
                -passthrough { set passthrough $val }
                -autoexpand { set autoexpand $val }
            }
        }
        set cb_ptr [gtk_ffi::get_tree_cb]
        set sd_ptr [gtk_ffi::new_async_data $script]
        set ptr [gtk_ffi::call gtk_tree_list_model_new pointer pointer $root_ptr bool $passthrough bool $autoexpand pointer $cb_ptr pointer $sd_ptr pointer [gtk_ffi::get_free_cb]]
        set cmd [gcl::new_id tre]
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr
            ::switch -- \$sub {
                pointer { return \$ptr }
                destroy {
                    gtk_ffi::call g_object_unref void pointer \$ptr
                    rename ::$cmd ""
                }
            }
        }]
        return $cmd
    }

    ## @brief Creates a sort list model.
    proc sortListModel {model sorter} {
        set m_ptr [gcl::get_ptr $model]
        set s_ptr [gcl::get_ptr $sorter]
        set ptr [gtk_ffi::call gtk_sort_list_model_new pointer pointer $m_ptr pointer $s_ptr]
        set cmd [gcl::new_id slm]
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr
            ::switch -- \$sub {
                pointer { return \$ptr }
                destroy {
                    gtk_ffi::call g_object_unref void pointer \$ptr
                    rename ::$cmd ""
                }
            }
        }]
        return $cmd
    }

    ## @brief Creates a filter list model.
    proc filterListModel {model filter} {
        set m_ptr [gcl::get_ptr $model]
        set f_ptr [gcl::get_ptr $filter]
        set ptr [gtk_ffi::call gtk_filter_list_model_new pointer pointer $m_ptr pointer $f_ptr]
        set cmd [gcl::new_id flm]
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr
            ::switch -- \$sub {
                pointer { return \$ptr }
                destroy {
                    gtk_ffi::call g_object_unref void pointer \$ptr
                    rename ::$cmd ""
                }
            }
        }]
        return $cmd
    }

    ## @brief Creates a custom filter using a Tcl callback.
    proc customFilter {script} {
        set cb_ptr [gtk_ffi::get_filter_cb]
        set sd_ptr [gtk_ffi::new_async_data $script]
        set ptr [gtk_ffi::call gtk_custom_filter_new pointer pointer $cb_ptr pointer $sd_ptr pointer [gtk_ffi::get_free_cb]]
        set cmd [gcl::new_id flt]
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr
            ::switch -- \$sub {
                pointer { return \$ptr }
                destroy {
                    gtk_ffi::call g_object_unref void pointer \$ptr
                    rename ::$cmd ""
                }
            }
        }]
        return $cmd
    }

    ## @brief Creates a custom sorter using a Tcl callback.
    proc customSorter {script} {
        set cb_ptr [gtk_ffi::get_compare_cb]
        set sd_ptr [gtk_ffi::new_async_data $script]
        set ptr [gtk_ffi::call gtk_custom_sorter_new pointer pointer $cb_ptr pointer $sd_ptr pointer [gtk_ffi::get_free_cb]]
        set cmd [gcl::new_id srt]
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr
            ::switch -- \$sub {
                pointer { return \$ptr }
                destroy {
                    gtk_ffi::call g_object_unref void pointer \$ptr
                    rename ::$cmd ""
                }
            }
        }]
        return $cmd
    }

    ## @brief Creates a multi sorter that combines multiple sorters.
    proc multiSorter {args} {
        set ptr [gtk_ffi::call gtk_multi_sorter_new pointer]
        foreach s $args {
            set s_ptr [gcl::get_ptr $s]
            gtk_ffi::call gtk_multi_sorter_append void pointer $ptr pointer $s_ptr
        }
        set cmd [gcl::new_id mlt]
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr
            ::switch -- \$sub {
                pointer { return \$ptr }
                destroy {
                    gtk_ffi::call g_object_unref void pointer \$ptr
                    rename ::$cmd ""
                }
            }
        }]
        return $cmd
    }

    ## @brief Creates a string sorter for a specific column index.
    proc stringSorter {col_idx} {
        return [gcl::customSorter [list gcl::_string_compare $col_idx]]
    }

    ## @brief Creates a native string sorter using the GtkStringObject's string property.
    proc nativeStringSorter {} {
        set ptr [gtk_ffi::new_string_object_sorter]
        set cmd [gcl::new_id srt]
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr
            ::switch -- \$sub {
                pointer { return \$ptr }
                destroy { gtk_ffi::call g_object_unref void pointer \$ptr; rename ::$cmd "" }
            }
        }]
        return $cmd
    }

    ## @brief Creates a numeric sorter for a specific column index.
    proc numericSorter {col_idx} {
        return [gcl::customSorter [list gcl::_numeric_compare $col_idx]]
    }

    # --- Internal Helpers ---
    proc _string_compare {col_idx a b} {
        set data1 [gcl::_cv_get_data $a]
        set data2 [gcl::_cv_get_data $b]
        return [string compare [lindex $data1 $col_idx] [lindex $data2 $col_idx]]
    }

    proc _native_string_compare {col_idx a b} {
        set v1 [gtk_ffi::call gtk_string_object_get_string pointer pointer $a]
        set v2 [gtk_ffi::call gtk_string_object_get_string pointer pointer $b]
        return [string compare $v1 $v2]
    }

    proc _numeric_compare {col_idx a b} {
        set data1 [gcl::_cv_get_data $a]
        set data2 [gcl::_cv_get_data $b]
        set v1 [lindex $data1 $col_idx]; set v2 [lindex $data2 $col_idx]
        if {$v1 < $v2} { return -1 }
        if {$v1 > $v2} { return 1 }
        return 0
    }

    ## @brief Modern high-performance multi-column ColumnView.
    proc columnView {args} { set ptr [gtk_ffi::call gtk_column_view_new pointer pointer 0]; set cmd [new_id clv]; create_widget_command $cmd $ptr columnView; $cmd configure {*}$args; return $cmd }

    ## @brief Modern high-performance ListView.
    proc listView {args} { set ptr [gtk_ffi::call gtk_list_view_new pointer pointer 0 pointer 0]; set cmd [new_id liv]; create_widget_command $cmd $ptr listView; $cmd configure {*}$args; return $cmd }

    ## @brief Modern high-performance GridView.
    proc gridView {args} { set ptr [gtk_ffi::call gtk_grid_view_new pointer pointer 0 pointer 0]; set cmd [new_id gdv]; create_widget_command $cmd $ptr gridView; $cmd configure {*}$args; return $cmd }

    ## @brief Adds a column with line-wrapping support to a ColumnView.
    # This uses the "Weightless Engineering" pattern where widgets are attached via $item add.
    proc addWrappedColumn {cv title data_idx args} {
        set width 200; set expand 0
        if {[llength $args] >= 1} { set width [lindex $args 0] }
        if {[llength $args] >= 2} { set expand [lindex $args 1] }

        set col [$cv addColumn $title \
            -setup {
                set lbl [gcl::label -wrap 1 -wrapMode word -justify left -xalign 0 -yalign 0 -useMarkup 1]
                %I add $lbl
                return $lbl
            } \
            -bind "set data \[gcl::_cv_get_data %I\]; %W configure -text \[lindex \$data $data_idx\]" \
            -resizable 1 -fixedWidth $width -expand $expand]
        return $col
    }
}
