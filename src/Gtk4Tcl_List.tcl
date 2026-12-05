# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl List & Tree Model Infrastructure
# Virtualized data handling for ColumnView and ListView

namespace eval gcl {
    variable model_registry
    array set model_registry {}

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
                    if {[info exists ::gcl::model_registry(\$key,\$idx)]} { return \$::gcl::model_registry(\$key,\$idx) }
                    return ""
                }
                append {
                    set data [lindex \$args 0]
                    set native [lindex \$args 1]
                    set idx [gtk_ffi::call g_list_model_get_n_items int pointer \$ptr]
                    if {\$native eq ""} { set native \$idx }
                    set ::gcl::model_registry(\$key,\$idx) \$data
                    gtk_ffi::call gtk_string_list_append void pointer \$ptr string "\$native"
                    set item [gtk_ffi::call g_list_model_get_item pointer pointer \$ptr int \$idx]
                    if {\$item != 0} {
                        gtk_ffi::call g_object_set_data void pointer \$item string "gcl_store" pointer \$ptr
                        gtk_ffi::call g_object_set_data void pointer \$item string "gcl_index" int \$idx
                        gtk_ffi::call g_object_unref void pointer \$item
                    }
                    return \$idx
                }
                insert {
                    set idx  [lindex \$args 0]
                    set data [lindex \$args 1]
                    set native [lindex \$args 2]
                    set n    [gtk_ffi::call g_list_model_get_n_items int pointer \$ptr]
                    if {\$idx < 0 || \$idx > \$n} { error "gcl::listStore insert: index out of range" }
                    if {\$native eq ""} { set native \$idx }
                    
                    # Shift registry items BEFORE splicing to prevent race condition during synchronous bind signal
                    for {set i [expr {\$n - 1}]} {\$i >= \$idx} {set i [expr {\$i - 1}]} {
                        set next [expr {\$i + 1}]
                        if {[info exists ::gcl::model_registry(\$key,\$i)]} {
                            set ::gcl::model_registry(\$key,\$next) \$::gcl::model_registry(\$key,\$i)
                            unset ::gcl::model_registry(\$key,\$i)
                        }
                    }
                    set ::gcl::model_registry(\$key,\$idx) \$data
                    
                    gtk_ffi::string_list_splice \$ptr \$idx 0 [list \$native]
                    
                    for {set i \$idx} {\$i <= \$n} {incr i} {
                        set item [gtk_ffi::call g_list_model_get_item pointer pointer \$ptr int \$i]
                        if {\$item != 0} {
                            gtk_ffi::call g_object_set_data void pointer \$item string "gcl_store" pointer \$ptr
                            gtk_ffi::call g_object_set_data void pointer \$item string "gcl_index" int \$i
                            gtk_ffi::call g_object_unref void pointer \$item
                        }
                    }
                    return \$idx
                }
                clear {
                    array unset ::gcl::model_registry "\$key,*"
                    gtk_ffi::string_list_splice \$ptr 0 [gtk_ffi::call g_list_model_get_n_items int pointer \$ptr] {}
                }
                count {
                    return [gtk_ffi::call g_list_model_get_n_items int pointer \$ptr]
                }
                remove {
                    set idx [lindex \$args 0]
                    set n   [gtk_ffi::call g_list_model_get_n_items int pointer \$ptr]
                    if {\$idx < 0 || \$idx >= \$n} { error "gcl::listStore remove: index out of range" }
                    
                    # Shift registry items BEFORE splicing to prevent race condition during synchronous bind signal
                    unset -nocomplain ::gcl::model_registry(\$key,\$idx)
                    for {set i [expr {\$idx + 1}]} {\$i < \$n} {incr i} {
                        set prev [expr {\$i - 1}]
                        if {[info exists ::gcl::model_registry(\$key,\$i)]} {
                            set ::gcl::model_registry(\$key,\$prev) \$::gcl::model_registry(\$key,\$i)
                            unset ::gcl::model_registry(\$key,\$i)
                        }
                    }
                    
                    gtk_ffi::string_list_splice \$ptr \$idx 1 {}
                    
                    for {set i \$idx} {\$i < [expr {\$n - 1}]} {incr i} {
                        set item [gtk_ffi::call g_list_model_get_item pointer pointer \$ptr int \$i]
                        if {\$item != 0} {
                            gtk_ffi::call g_object_set_data void pointer \$item string "gcl_index" int \$i
                            gtk_ffi::call g_object_unref void pointer \$item
                        }
                    }
                }
                set {
                    set idx  [lindex \$args 0]
                    set data [lindex \$args 1]
                    set ::gcl::model_registry(\$key,\$idx) \$data
                }
                destroy {
                    array unset ::gcl::model_registry "\$key,*"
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
                        set bitset [gtk_ffi::call gtk_selection_model_get_selection pointer pointer \$ptr]
                        set size [gtk_ffi::call gtk_bitset_get_size int pointer \$bitset]
                        set res {}
                        for {set i 0} {\$i < \$size} {incr i} {
                            lappend res [gtk_ffi::call gtk_bitset_get_nth int pointer \$bitset int \$i]
                        }
                        gtk_ffi::call gtk_bitset_unref void pointer \$bitset
                        return \$res
                    }
                    return ""
                }
                getSelectedData {
                    if {"$type" eq "single"} {
                        set thisCmd \[lindex \[::info level 0\] 0\]
                        set idx \[\$thisCmd getSelection\]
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
                    array unset ::gcl::signal_handlers "\$ptr,*"
                    array unset ::gcl::signal_scripts "\$ptr,*"
                    array unset ::gcl::active_signals "\$ptr,*"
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

    ## @brief Creates a hierarchical tree list model (internalized).
    proc _treeListModel {root script args} {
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
        gtk_ffi::call g_object_ref pointer pointer $root_ptr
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

    # Backward compatibility wrapper for treeListModel
    proc treeListModel {root script args} {
        gcl::deprecate treeListModel tree
        return [_treeListModel $root $script {*}$args]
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

    # ---------------------------------------------------------------------------
    ## @brief Managed hierarchical tree — minimal add/remove API.
    #
    # Owns the full GTK model stack (listStore + treeListModel + selectionModel)
    # and performs all signal-safe model rebuilds internally.
    #
    # Usage:
    #   set tree [gcl::tree ?-onChanged script? ?-onSelected script?]
    #
    #   $tree add              ;# append a new root node
    #   $tree add -under $path ;# append a child under the node at $path
    #   $tree remove           ;# remove the currently selected node
    #   $tree remove $path     ;# remove the node at $path
    #   $tree set $path $data  ;# update data in place (no rebuild)
    #   $tree model            ;# GtkSingleSelection pointer → pass to -model
    # ---------------------------------------------------------------------------
    proc tree {args} {
        set cmd [gcl::new_id tre]

        # Centralized model registry setup for this tree instance
        array set ::gcl::model_registry_node_${cmd} {}
        array set ::gcl::model_registry_children_${cmd} {}

        # Per-instance state lives in a private namespace
        namespace eval ::gcl::_tree::$cmd {
            variable sel_ptr    0
            variable sel_cmd    ""
            variable view_cmd   ""
            variable on_changed ""
            variable on_selected ""
            variable autoexpand 0
            variable sub_stores ; array set sub_stores {}
            variable root_store
        }

        # Parse constructor options
        foreach {opt val} $args {
            ::switch -- $opt {
                -onChanged  { set ::gcl::_tree::${cmd}::on_changed  $val }
                -onSelected { set ::gcl::_tree::${cmd}::on_selected $val }
                -autoexpand { set ::gcl::_tree::${cmd}::autoexpand  $val }
                default     { error "gcl::tree: unknown option $opt" }
            }
        }

        proc ::$cmd {sub args} [subst -nocommands {
            set cmd $cmd
            ::switch -- \$sub {
                add    { return [gcl::_tree_add    $cmd {*}\$args] }
                insert { return [gcl::_tree_add    $cmd {*}\$args] }
                append { return [gcl::_tree_add    $cmd {*}\$args] }
                remove { gcl::_tree_remove $cmd {*}\$args }
                set    { gcl::_tree_set    $cmd {*}\$args }
                get    { return [gcl::_tree_get    $cmd {*}\$args] }
                load   { return [gcl::_tree_load   $cmd {*}\$args] }
                move   { return [gcl::_tree_move   $cmd {*}\$args] }
                prompt { return [gcl::_tree_prompt $cmd {*}\$args] }
                columns { return [gcl::_tree_columns $cmd {*}\$args] }
                dndRow { return [gcl::_tree_dnd_row $cmd {*}\$args] }
                model  { return \$::gcl::_tree::${cmd}::sel_ptr }
                count  { return [array size ::gcl::model_registry_node_${cmd}] }
                configure {
                    if {[llength \$args] == 0} {
                        return [list -onChanged \$::gcl::_tree::${cmd}::on_changed -onSelected \$::gcl::_tree::${cmd}::on_selected -autoexpand \$::gcl::_tree::${cmd}::autoexpand]
                    }
                    if {[llength \$args] == 1} {
                        set opt [lindex \$args 0]
                        ::switch -- \$opt {
                            -onChanged  { return \$::gcl::_tree::${cmd}::on_changed }
                            -onSelected { return \$::gcl::_tree::${cmd}::on_selected }
                            -autoexpand { return \$::gcl::_tree::${cmd}::autoexpand }
                            default     { error "gcl::tree: unknown option \$opt" }
                        }
                    }
                    foreach {opt val} \$args {
                        ::switch -- \$opt {
                            -onChanged  { set ::gcl::_tree::${cmd}::on_changed  \$val }
                            -onSelected { set ::gcl::_tree::${cmd}::on_selected \$val }
                            -autoexpand { set ::gcl::_tree::${cmd}::autoexpand  \$val }
                            default     { error "gcl::tree: unknown option \$opt" }
                        }
                    }
                }
                cget {
                    set opt [lindex \$args 0]
                    ::switch -- \$opt {
                        -onChanged  { return \$::gcl::_tree::${cmd}::on_changed }
                        -onSelected { return \$::gcl::_tree::${cmd}::on_selected }
                        -autoexpand { return \$::gcl::_tree::${cmd}::autoexpand }
                        default     { error "gcl::tree: unknown option \$opt" }
                    }
                }
                clear  {
                    array unset ::gcl::model_registry_node_${cmd} *
                    array unset ::gcl::model_registry_children_${cmd} *
                    foreach {p sub} [array get ::gcl::_tree::${cmd}::sub_stores] { catch { \$sub destroy } }
                    array unset ::gcl::_tree::${cmd}::sub_stores *
                    if {[info exists ::gcl::_tree::${cmd}::root_store]} { catch { \$::gcl::_tree::${cmd}::root_store destroy } }
                    gcl::_tree_rebuild $cmd 0
                }
                attach {
                    set ::gcl::_tree::${cmd}::view_cmd [lindex \$args 0]
                    [lindex \$args 0] configure -model \$::gcl::_tree::${cmd}::sel_ptr
                }
                destroy {
                    if {\$::gcl::_tree::${cmd}::sel_cmd ne ""} { catch { \$::gcl::_tree::${cmd}::sel_cmd destroy } }
                    if {[info exists ::gcl::_tree::${cmd}::root_store]} { catch { \$::gcl::_tree::${cmd}::root_store destroy } }
                    foreach {p sub} [array get ::gcl::_tree::${cmd}::sub_stores] { catch { \$sub destroy } }
                    unset -nocomplain ::gcl::model_registry_node_${cmd}
                    unset -nocomplain ::gcl::model_registry_children_${cmd}
                    catch { array unset ::gcl::_tree_dnd_row * }
                    catch { array unset ::gcl::_tree_dnd_attached * }
                    namespace delete ::gcl::_tree::${cmd}
                    rename ::$cmd ""
                }
                default { error "gcl::tree: unknown subcommand \$sub" }
            }
        }]
        return $cmd
    }

    # Backward compatibility alias
    proc managedTree {args} {
        gcl::deprecate managedTree tree
        return [tree {*}$args]
    }

    # --- tree internal helpers (gcl namespace, prefixed _tree_) ---

    proc _tree_rebuild {cmd {selectIdx 0}} {
        if {[info exists ::gcl::_tree::${cmd}::suppress_rebuild] && [set ::gcl::_tree::${cmd}::suppress_rebuild]} {
            return
        }
        upvar #0 ::gcl::model_registry_node_${cmd}      nd
        upvar #0 ::gcl::model_registry_children_${cmd}  tc
        upvar #0 ::gcl::_tree::${cmd}::sel_ptr        sel_ptr
        upvar #0 ::gcl::_tree::${cmd}::sel_cmd        sel_cmd
        upvar #0 ::gcl::_tree::${cmd}::view_cmd       view_cmd
        upvar #0 ::gcl::_tree::${cmd}::on_selected    on_selected
        upvar #0 ::gcl::_tree::${cmd}::autoexpand     autoexpand
        upvar #0 ::gcl::_tree::${cmd}::sub_stores    sub_stores
        upvar #0 ::gcl::_tree::${cmd}::root_store    root_store

        if {$sel_cmd ne ""} {
            catch { $sel_cmd destroy }
            set sel_cmd ""
        }
        if {[info exists sub_stores]} {
            foreach {p sub} [array get sub_stores] {
                catch { $sub destroy }
            }
            array unset sub_stores *
        }
        if {[info exists root_store]} {
            catch { $root_store destroy }
            unset -nocomplain root_store
        }

        set rootPaths {}
        foreach path [array names nd] {
            if {[llength $path] == 1} { lappend rootPaths $path }
        }
        set rootPaths [lsort -integer -index 0 $rootPaths]

        set root_store [gcl::listStore]
        foreach path $rootPaths {
            set data $nd([list $path])
            $root_store append [list {*}$data $path]
        }
        if {[llength $rootPaths] == 0} {
            set p {0}
            set num_cols [llength [_tree_columns $cmd]]
            set def_data [lrepeat $num_cols ""]
            if {$num_cols > 0} {
                set def_data [lreplace $def_data 0 0 "New Item"]
            } else {
                set def_data [list "New Item"]
            }
            set nd($p) $def_data
            $root_store append [list {*}$def_data $p]
            set rootPaths [list $p]
        }

        set treeModel [gcl::_treeListModel $root_store \
            [list ::gcl::_tree_expander $cmd] -autoexpand $autoexpand]
        set sel_cmd [gcl::selectionModel $treeModel single]
        set sel_ptr [$sel_cmd pointer]

        if {$view_cmd ne ""} {
            catch { $view_cmd configure -model $sel_ptr }
        }

        if {$on_selected ne ""} {
            $sel_cmd configure -onSelectionChanged $on_selected
        }

        set n [llength $rootPaths]
        if {$n > 0} {
            set idx [expr {$selectIdx >= $n ? $n-1 : ($selectIdx < 0 ? 0 : $selectIdx)}]
            after idle [list catch [list $sel_cmd setSelection $idx]]
        }
    }

    proc _tree_expander {cmd item} {
        upvar #0 ::gcl::model_registry_node_${cmd}     nd
        upvar #0 ::gcl::model_registry_children_${cmd} tc
        upvar #0 ::gcl::_tree::${cmd}::sub_stores    sub_stores
        set data [gcl::_cv_get_data $item]
        set path [lindex $data end]
        set pathKey $path
        if {![info exists tc($pathKey)] || [llength $tc($pathKey)] == 0} { return 0 }
        
        if {[info exists sub_stores($pathKey)]} {
            set sub $sub_stores($pathKey)
        } else {
            set sub [gcl::listStore]
            set sub_stores($pathKey) $sub
            foreach childPath $tc($pathKey) {
                if {[info exists nd($childPath)]} {
                    set cd $nd($childPath)
                    $sub append [list {*}$cd $childPath]
                }
            }
        }
        set p [$sub pointer]
        gtk_ffi::call g_object_ref pointer pointer $p
        return $p
    }

    proc _tree_renumber_roots {cmd} {
        upvar #0 ::gcl::model_registry_node_${cmd}     nd
        upvar #0 ::gcl::model_registry_children_${cmd} tc
        set roots {}
        foreach path [array names nd] {
            if {[llength $path] == 1} { lappend roots [list [lindex $path 0] $path] }
        }
        set roots [lsort -integer -index 0 $roots]
        set newIdx 0
        foreach entry $roots {
            set oldPath [lindex $entry 1]
            set newPath [list $newIdx]
            if {$oldPath ne $newPath} {
                set nd($newPath) $nd($oldPath)
                unset nd($oldPath)
                if {[info exists tc($oldPath)]} {
                    set oldChildren $tc($oldPath)
                    set newChildren {}
                    foreach cp $oldChildren {
                        set newCp [lreplace $cp 0 0 $newIdx]
                        if {[info exists nd($cp)]} {
                            set nd($newCp) $nd($cp)
                            unset nd($cp)
                        }
                        lappend newChildren $newCp
                    }
                    set tc($newPath) $newChildren
                    unset tc($oldPath)
                }
            }
            incr newIdx
        }
    }

    proc _tree_resolve_path {cmd idx_or_path} {
        upvar #0 ::gcl::_tree::${cmd}::sel_ptr sel_ptr
        upvar #0 ::gcl::model_registry_node_${cmd} nd

        if {$idx_or_path eq "selected" || $idx_or_path eq ""} {
            if {$sel_ptr == 0} { return "" }
            set idx [gtk_ffi::call gtk_single_selection_get_selected int pointer $sel_ptr]
            if {$idx == 4294967295 || $idx < 0} { return "" }
            set idx_or_path $idx
        } else {
            return $idx_or_path
        }

        if {$sel_ptr != 0} {
            set row [gtk_ffi::call g_list_model_get_item pointer pointer $sel_ptr int $idx_or_path]
            if {$row != 0} {
                set item [gtk_ffi::call gtk_tree_list_row_get_item pointer pointer $row]
                if {$item != 0} {
                    set data [gcl::_cv_get_data $item]
                    set path [lindex $data end]
                    gtk_ffi::call g_object_unref void pointer $row
                    return $path
                }
                gtk_ffi::call g_object_unref void pointer $row
            }
        }

        return ""
    }

    proc _tree_add {cmd args} {
        upvar #0 ::gcl::model_registry_node_${cmd}     nd
        upvar #0 ::gcl::model_registry_children_${cmd} tc
        upvar #0 ::gcl::_tree::${cmd}::sub_stores    sub_stores
        upvar #0 ::gcl::_tree::${cmd}::root_store    root_store

        set underPath ""
        set beforePath ""
        set afterPath ""
        set remaining {}
        set i 0
        while {$i < [llength $args]} {
            set arg [lindex $args $i]
            if {$arg eq "-under"} {
                set underPath [lindex $args [expr {$i+1}]]
                incr i 2
            } elseif {$arg eq "-before"} {
                set beforePath [lindex $args [expr {$i+1}]]
                incr i 2
            } elseif {$arg eq "-after"} {
                set afterPath [lindex $args [expr {$i+1}]]
                incr i 2
            } else {
                lappend remaining [lindex $args $i]
                incr i
            }
        }

        set data $remaining
        if {[llength $data] == 0} {
            set data [list "New Item" ""]
        }

        set targetPath ""
        set insertMode ""
        if {$beforePath ne ""} {
            set targetPath [_tree_resolve_path $cmd $beforePath]
            set insertMode "before"
        } elseif {$afterPath ne ""} {
            set targetPath [_tree_resolve_path $cmd $afterPath]
            set insertMode "after"
        }

        set parentPath ""
        set insertIdx 0
        set isRoot 1

        if {$targetPath ne ""} {
            if {[llength $targetPath] == 1} {
                set isRoot 1
                set targetIdx [lindex $targetPath 0]
                set insertIdx [expr {$insertMode eq "after" ? $targetIdx + 1 : $targetIdx}]
            } else {
                set isRoot 0
                set parentPath [lrange $targetPath 0 end-1]
                set targetIdx [lindex $targetPath end]
                set insertIdx [expr {$insertMode eq "after" ? $targetIdx + 1 : $targetIdx}]
            }
        } elseif {$underPath ne ""} {
            set parentPath [_tree_resolve_path $cmd $underPath]
            if {$parentPath eq ""} { return "" }
            set isRoot 0
            set existing {}
            if {[info exists tc($parentPath)]} { set existing $tc($parentPath) }
            set insertIdx [llength $existing]
        } else {
            set isRoot 1
            set maxIdx -1
            foreach path [array names nd] {
                if {[llength $path] == 1 && [lindex $path 0] > $maxIdx} {
                    set maxIdx [lindex $path 0]
                }
            }
            set insertIdx [expr {$maxIdx + 1}]
        }

        # Check total roots/children before adding
        set rootPaths {}
        foreach path [array names nd] {
            if {[llength $path] == 1} { lappend rootPaths $path }
        }
        set rootPaths [lsort -integer -index 0 $rootPaths]

        set existing {}
        if {$parentPath ne "" && [info exists tc($parentPath)]} {
            set existing $tc($parentPath)
        }

        set isAppend 0
        if {$isRoot} {
            if {$insertIdx == [llength $rootPaths]} { set isAppend 1 }
        } else {
            if {$insertIdx == [llength $existing]} { set isAppend 1 }
        }

        if {$isRoot} {
            if {!$isAppend} {
                set rootsToShift {}
                foreach path [array names nd] {
                    if {[llength $path] == 1 && [lindex $path 0] >= $insertIdx} {
                        lappend rootsToShift [lindex $path 0]
                    }
                }
                set rootsToShift [lsort -integer -decreasing $rootsToShift]
                foreach rIdx $rootsToShift {
                    set oldPath [list $rIdx]
                    set newPath [list [expr {$rIdx + 1}]]
                    
                    foreach p [array names nd] {
                        if {[lindex $p 0] == $rIdx} {
                            set suffix [lrange $p 1 end]
                            set target [concat $newPath $suffix]
                            set nd($target) $nd($p)
                            unset nd($p)
                        }
                    }
                    foreach p [array names tc] {
                        if {[lindex $p 0] == $rIdx} {
                            set suffix [lrange $p 1 end]
                            set target [concat $newPath $suffix]
                            set updatedChildren {}
                            foreach cp $tc($p) {
                                set cpSuffix [lrange $cp 1 end]
                                lappend updatedChildren [concat $newPath $cpSuffix]
                            }
                            set tc($target) $updatedChildren
                            unset tc($p)
                        }
                    }
                }
            }

            set newPath [list $insertIdx]
            set nd($newPath) $data
            
            if {[info exists root_store]} {
                if {$isAppend} {
                    $root_store append [list {*}$data $newPath]
                } else {
                    $root_store insert $insertIdx [list {*}$data $newPath]
                    set n [$root_store count]
                    for {set i [expr {$insertIdx + 1}]} {$i < $n} {incr i} {
                        set siblingPath [list $i]
                        if {[info exists nd($siblingPath)]} {
                            set siblingData $nd($siblingPath)
                            $root_store set $i [list {*}$siblingData $siblingPath]
                        }
                    }
                }
            } else {
                _tree_rebuild $cmd $insertIdx
            }
            return $newPath
        } else {
            if {!$isAppend} {
                set siblingIdxsToShift {}
                foreach sib $existing {
                    set sibIdx [lindex $sib end]
                    if {$sibIdx >= $insertIdx} {
                        lappend siblingIdxsToShift $sibIdx
                    }
                }
                set siblingIdxsToShift [lsort -integer -decreasing $siblingIdxsToShift]
                foreach sIdx $siblingIdxsToShift {
                    set oldSib [concat $parentPath $sIdx]
                    set newSib [concat $parentPath [expr {$sIdx + 1}]]
                    
                    set sibPrefixLen [llength $oldSib]
                    foreach p [array names nd] {
                        if {[lrange $p 0 [expr {$sibPrefixLen - 1}]] eq $oldSib} {
                            set suffix [lrange $p $sibPrefixLen end]
                            set target [concat $newSib $suffix]
                            set nd($target) $nd($p)
                            unset nd($p)
                        }
                    }
                    foreach p [array names tc] {
                        if {[lrange $p 0 [expr {$sibPrefixLen - 1}]] eq $oldSib} {
                            set suffix [lrange $p $sibPrefixLen end]
                            set target [concat $newSib $suffix]
                            set updatedChildren {}
                            foreach cp $tc($p) {
                                set cpSuffix [lrange $cp $sibPrefixLen end]
                                lappend updatedChildren [concat $newSib $cpSuffix]
                            }
                            set tc($target) $updatedChildren
                            unset tc($p)
                        }
                    }
                }
            }
            
            set newChildPath [concat $parentPath $insertIdx]
            set nd($newChildPath) $data
            
            set newChildren {}
            set inserted 0
            foreach sib $existing {
                set sibIdx [lindex $sib end]
                if {$sibIdx < $insertIdx} {
                    lappend newChildren $sib
                } else {
                    if {!$inserted} {
                        lappend newChildren $newChildPath
                        set inserted 1
                    }
                    lappend newChildren [concat $parentPath [expr {$sibIdx + 1}]]
                }
            }
            if {!$inserted} {
                lappend newChildren $newChildPath
            }
            set tc($parentPath) $newChildren
            
            if {[llength $existing] > 0 && [info exists sub_stores($parentPath)]} {
                if {$isAppend} {
                    $sub_stores($parentPath) append [list {*}$data $newChildPath]
                } else {
                    $sub_stores($parentPath) insert $insertIdx [list {*}$data $newChildPath]
                    set n [$sub_stores($parentPath) count]
                    for {set i [expr {$insertIdx + 1}]} {$i < $n} {incr i} {
                        set siblingPath [concat $parentPath $i]
                        if {[info exists nd($siblingPath)]} {
                            set siblingData $nd($siblingPath)
                            $sub_stores($parentPath) set $i [list {*}$siblingData $siblingPath]
                        }
                    }
                }
            } else {
                _tree_rebuild $cmd [lindex $parentPath 0]
            }
            return $newChildPath
        }
    }

    proc _tree_remove {cmd args} {
        upvar #0 ::gcl::model_registry_node_${cmd}     nd
        upvar #0 ::gcl::model_registry_children_${cmd} tc
        upvar #0 ::gcl::_tree::${cmd}::sub_stores    sub_stores
        upvar #0 ::gcl::_tree::${cmd}::root_store    root_store
        upvar #0 ::gcl::_tree::${cmd}::sel_ptr       sel_ptr

        set path [lindex $args 0]
        set path [_tree_resolve_path $cmd $path]
        if {$path eq ""} return

        set rootCount 0
        foreach k [array names nd] {
            if {[llength $k] == 1} { incr rootCount }
        }
        if {$rootCount <= 1 && [llength $path] == 1} return

        set rootPaths {}
        foreach p [array names nd] {
            if {[llength $p] == 1} { lappend rootPaths $p }
        }
        set rootPaths [lsort -integer -index 0 $rootPaths]

        if {[llength $path] == 1} {
            set delIdx [lindex $path 0]
            set isLast [expr {$delIdx == [expr {[llength $rootPaths] - 1}]}]
            
            foreach p [array names nd] {
                if {[lindex $p 0] == $delIdx} { unset -nocomplain nd($p) }
            }
            foreach p [array names tc] {
                if {[lindex $p 0] == $delIdx} { unset -nocomplain tc($p) }
            }
            
            _tree_renumber_roots $cmd
            set newSel [expr {$delIdx > 0 ? $delIdx - 1 : 0}]
            
            if {[info exists root_store]} {
                if {$isLast} {
                    $root_store remove $delIdx
                } else {
                    $root_store remove $delIdx
                    set n [$root_store count]
                    for {set i $delIdx} {$i < $n} {incr i} {
                        set siblingPath [list $i]
                        if {[info exists nd($siblingPath)]} {
                            set siblingData $nd($siblingPath)
                            $root_store set $i [list {*}$siblingData $siblingPath]
                        }
                    }
                }
            } else {
                _tree_rebuild $cmd $newSel
            }
        } else {
            set parentPath [lrange $path 0 end-1]
            set rootIdx [lindex $path 0]
            set siblings {}
            if {[info exists tc($parentPath)]} { set siblings $tc($parentPath) }
            set delIdx [lindex $path end]
            set isLast [expr {$delIdx == [expr {[llength $siblings] - 1}]}]
            
            set prefixLen [llength $path]
            foreach p [array names nd] {
                if {[lrange $p 0 [expr {$prefixLen - 1}]] eq $path} {
                    unset -nocomplain nd($p)
                }
            }
            foreach p [array names tc] {
                if {[lrange $p 0 [expr {$prefixLen - 1}]] eq $path} {
                    unset -nocomplain tc($p)
                }
            }

            if {[info exists tc($parentPath)]} {
                set newSiblings {}
                foreach sib $siblings {
                    set sibIdx [lindex $sib end]
                    if {$sibIdx < $delIdx} {
                        lappend newSiblings $sib
                    } elseif {$sibIdx > $delIdx} {
                        set newSibIdx [expr {$sibIdx - 1}]
                        set newSib [concat $parentPath $newSibIdx]
                        
                        set sibPrefixLen [llength $sib]
                        foreach p [array names nd] {
                            if {[lrange $p 0 [expr {$sibPrefixLen - 1}]] eq $sib} {
                                set suffix [lrange $p $sibPrefixLen end]
                                set target [concat $newSib $suffix]
                                set nd($target) $nd($p)
                                unset nd($p)
                            }
                        }
                        foreach p [array names tc] {
                            if {[lrange $p 0 [expr {$sibPrefixLen - 1}]] eq $sib} {
                                set suffix [lrange $p $sibPrefixLen end]
                                set target [concat $newSib $suffix]
                                set updatedChildren {}
                                foreach cp $tc($p) {
                                    set cpSuffix [lrange $cp $sibPrefixLen end]
                                    lappend updatedChildren [concat $newSib $cpSuffix]
                                }
                                set tc($target) $updatedChildren
                                unset tc($p)
                            }
                        }
                        lappend newSiblings $newSib
                    }
                }
                if {[llength $newSiblings] > 0} {
                    set tc($parentPath) $newSiblings
                } else {
                    unset -nocomplain tc($parentPath)
                }
            }
            
            if {[info exists sub_stores($parentPath)]} {
                if {[llength $siblings] == 1} {
                    _tree_rebuild $cmd $rootIdx
                } else {
                    if {$isLast} {
                        $sub_stores($parentPath) remove $delIdx
                    } else {
                        $sub_stores($parentPath) remove $delIdx
                        set n [$sub_stores($parentPath) count]
                        for {set i $delIdx} {$i < $n} {incr i} {
                            set siblingPath [concat $parentPath $i]
                            if {[info exists nd($siblingPath)]} {
                                set siblingData $nd($siblingPath)
                                $sub_stores($parentPath) set $i [list {*}$siblingData $siblingPath]
                            }
                        }
                    }
                }
            } else {
                _tree_rebuild $cmd $rootIdx
            }
        }
    }

    proc _tree_set {cmd path data} {
        upvar #0 ::gcl::model_registry_node_${cmd} nd
        upvar #0 ::gcl::_tree::${cmd}::sub_stores sub_stores
        upvar #0 ::gcl::_tree::${cmd}::root_store root_store
        
        set nd($path) $data
        
        if {[llength $path] == 1} {
            set idx [lindex $path 0]
            if {[info exists root_store]} {
                $root_store set $idx [list {*}$data $path]
            }
        } else {
            set parent [lrange $path 0 end-1]
            set idx [lindex $path end]
            if {[info exists sub_stores($parent)]} {
                $sub_stores($parent) set $idx [list {*}$data $path]
            }
        }
    }

    proc _tree_get {cmd {path ""}} {
        upvar #0 ::gcl::model_registry_node_${cmd} nd
        upvar #0 ::gcl::model_registry_children_${cmd} tc

        if {$path ne ""} {
            set resolved [_tree_resolve_path $cmd $path]
            if {$resolved eq "" || ![info exists nd($resolved)]} { return "" }
            return [list path $resolved data $nd($resolved)]
        }

        set roots {}
        foreach p [array names nd] {
            if {[llength $p] == 1} { lappend roots $p }
        }
        set roots [lsort -integer -index 0 $roots]
        
        set result {}
        foreach r $roots {
            lappend result [_tree_get_subtree $cmd $r]
        }
        return $result
    }

    proc _tree_get_subtree {cmd path} {
        upvar #0 ::gcl::model_registry_node_${cmd} nd
        upvar #0 ::gcl::model_registry_children_${cmd} tc
        set data $nd($path)
        set children {}
        if {[info exists tc($path)]} {
            foreach cp $tc($path) {
                lappend children [_tree_get_subtree $cmd $cp]
            }
        }
        return [list path $path data $data children $children]
    }

    proc _tree_load {cmd treeData} {
        upvar #0 ::gcl::model_registry_node_${cmd} nd
        upvar #0 ::gcl::model_registry_children_${cmd} tc
        
        set maxFields [_tree_max_fields $treeData]
        set cv [set ::gcl::_tree::${cmd}::view_cmd]
        if {$cv ne "" && $maxFields > 0} {
            set cv_ptr [gcl::get_ptr $cv]
            set cols_model [gtk_ffi::call gtk_column_view_get_columns pointer pointer $cv_ptr]
            set num_cols [gtk_ffi::call g_list_model_get_n_items int pointer $cols_model]
            
            for {set i $num_cols} {$i < $maxFields} {incr i} {
                $cv addColumn "Field [expr {$i + 1}]" -expand 1 -setup {
                    set lbl [gcl::label -xalign 0 -hexpand 1]
                    return $lbl
                } -bind [subst -nocommands {
                    set lbl %W
                    set row_data [gcl::_cv_get_data %I]
                    \$lbl configure -text [lindex \$row_data $i]
                }]
            }
        }

        array unset nd *
        array unset tc *
        
        _tree_load_subtree $cmd $treeData ""
        _tree_rebuild $cmd 0
    }

    proc _tree_max_fields {items} {
        set max 0
        foreach item $items {
            set data [dict get $item data]
            set children [dict get $item children]
            set len [llength $data]
            if {$len > $max} { set max $len }
            set childMax [_tree_max_fields $children]
            if {$childMax > $max} { set max $childMax }
        }
        return $max
    }

    proc _tree_load_subtree {cmd items parentPath} {
        upvar #0 ::gcl::model_registry_node_${cmd} nd
        upvar #0 ::gcl::model_registry_children_${cmd} tc
        
        set idx 0
        foreach item $items {
            set data [dict get $item data]
            set children [dict get $item children]
            
            if {$parentPath eq ""} {
                set newPath [list $idx]
            } else {
                set newPath [concat $parentPath $idx]
            }
            
            set nd($newPath) $data
            
            if {$parentPath ne ""} {
                lappend tc($parentPath) $newPath
            }
            
            if {[llength $children] > 0} {
                _tree_load_subtree $cmd $children $newPath
            }
            incr idx
        }
    }

    proc _tree_move {cmd args} {
        upvar #0 ::gcl::model_registry_node_${cmd} nd
        upvar #0 ::gcl::model_registry_children_${cmd} tc
        
        if {[llength $args] != 3} {
            error "usage: \$tree move <srcPath> -before|-after|-under <destPath>"
        }
        
        set srcPath [lindex $args 0]
        set mode [lindex $args 1]
        set destPath [lindex $args 2]
        
        if {$mode ne "-before" && $mode ne "-after" && $mode ne "-under"} {
            error "invalid move option '$mode': must be -before, -after, or -under"
        }
        
        set srcResolved [_tree_resolve_path $cmd $srcPath]
        set destResolved [_tree_resolve_path $cmd $destPath]
        
        if {$srcResolved eq "" || ![info exists nd($srcResolved)]} {
            error "gcl::tree move: source path '$srcPath' not found"
        }
        if {$destResolved eq "" && $destPath ne ""} {
            error "gcl::tree move: destination path '$destPath' not found"
        }
        
        if {[string match "$srcResolved*" $destResolved]} {
            error "gcl::tree move: cannot move a node under itself or one of its descendants"
        }
        
        set subtreeData [_tree_get_subtree $cmd $srcResolved]
        
        set ::gcl::_tree::${cmd}::suppress_rebuild 1
        
        _tree_remove $cmd $srcResolved
        
        set adjustedDest [_tree_adjust_path_after_remove $srcResolved $destResolved]
        
        set newRootPath [_tree_add $cmd $mode $adjustedDest {*}[dict get $subtreeData data]]
        
        if {[dict exists $subtreeData children]} {
            _tree_load_subtree $cmd [dict get $subtreeData children] $newRootPath
        }
        
        set ::gcl::_tree::${cmd}::suppress_rebuild 0
        _tree_rebuild $cmd 0
    }

    proc _tree_adjust_path_after_remove {src dest} {
        set lenSrc [llength $src]
        set lenDest [llength $dest]
        
        set p [expr {$lenSrc - 1}]
        if {$lenDest > $p} {
            if {[lrange $src 0 [expr {$p - 1}]] eq [lrange $dest 0 [expr {$p - 1}]]} {
                set sVal [lindex $src end]
                set dVal [lindex $dest $p]
                if {$sVal < $dVal} {
                    lset dest $p [expr {$dVal - 1}]
                }
            }
        }
        return $dest
    }

    proc _tree_path_compare {p1 p2} {
        set len1 [llength $p1]
        set len2 [llength $p2]
        set minLen [expr {$len1 < $len2 ? $len1 : $len2}]
        for {set i 0} {$i < $minLen} {incr i} {
            set v1 [lindex $p1 $i]
            set v2 [lindex $p2 $i]
            if {$v1 < $v2} { return -1 }
            if {$v1 > $v2} { return 1 }
        }
        if {$len1 < $len2} { return -1 }
        if {$len1 > $len2} { return 1 }
        return 0
    }

    proc _tree_dnd_execute_move {cmd srcPath destPath} {
        upvar #0 ::gcl::model_registry_node_${cmd} nd
        
        set srcName "Selected Node"
        if {[info exists nd($srcPath)]} {
            set srcName [lindex $nd($srcPath) 0]
        }
        set destName "Target Node"
        if {[info exists nd($destPath)]} {
            set destName [lindex $nd($destPath) 0]
        }
        
        if {[string match "$srcPath*" $destPath]} {
            gcl::dialog -title "Move Error" -text "Cannot move a node under itself or one of its descendants!" -buttons [list "OK" -5]
            return
        }
        
        gcl::dialog \
            -title "Move Node" \
            -text "Where would you like to place '$srcName' relative to '$destName'?" \
            -buttons [list "Before" -1 "After" -2 "As Sub-point" -3 "Cancel" -4] \
            -modal 0 \
            -onResponse [list ::gcl::_tree_dnd_handle_response $cmd $srcPath $destPath %r]
    }

    proc _tree_dnd_handle_response {cmd srcPath destPath response} {
        if {$response == -1} {
            catch { $cmd move $srcPath -before $destPath } err
            if {$err ne ""} { gcl::dialog -title "Error" -text $err -buttons {OK -5} }
        } elseif {$response == -2} {
            catch { $cmd move $srcPath -after $destPath } err
            if {$err ne ""} { gcl::dialog -title "Error" -text $err -buttons {OK -5} }
        } elseif {$response == -3} {
            catch { $cmd move $srcPath -under $destPath } err
            if {$err ne ""} { gcl::dialog -title "Error" -text $err -buttons {OK -5} }
        }
    }

    proc _tree_dnd_row {cmd cellWidget listRow} {
        set ptr [gcl::get_ptr $cellWidget]
        
        set ::gcl::_tree_dnd_row($ptr) $listRow
        
        if {[info exists ::gcl::_tree_dnd_attached($ptr)]} {
            return
        }
        set ::gcl::_tree_dnd_attached($ptr) 1
        
        set ds [gcl::dnd::source $cellWidget -actions {move}]
        $ds configure -onPrepare [subst -nocommands {
            set li \$::gcl::_tree_dnd_row($ptr)
            if {\$li == 0} {
                return 0
            }
            set row_data [gcl::_cv_get_data \$li]
            set path [lindex \$row_data end]
            return [gtk_ffi::content_provider_new_for_string "TREE_DND:$cmd:\$path"]
        }]
        
        set dt [gcl::dnd::target $cellWidget -actions {move} -formatTypes string -preload 1]
        $dt configure -onDrop [subst -nocommands {
            set val {%1}
            if {[string match "TREE_DND:$cmd:*" \$val]} {
                set srcPath [string range \$val [string length "TREE_DND:$cmd:"] end]
                set li \$::gcl::_tree_dnd_row($ptr)
                if {\$li == 0} {
                    return 0
                }
                set dest_data [gcl::_cv_get_data \$li]
                set destPath [lindex \$dest_data end]
                if {\$srcPath ne \$destPath} {
                    after 100 [list ::gcl::_tree_dnd_execute_move $cmd \$srcPath \$destPath]
                }
                return 1
            }
            return 0
        }]
    }

    proc _tree_prompt {cmd field_names field_values callback} {
        upvar #0 ::gcl::_tree::${cmd}::view_cmd view_cmd
        set transient_win ""
        if {[info exists view_cmd] && $view_cmd ne ""} {
            set cv_ptr [gcl::get_ptr $view_cmd]
            if {$cv_ptr != 0} {
                set root_ptr [gtk_ffi::call gtk_widget_get_root pointer pointer $cv_ptr]
                if {$root_ptr != 0} {
                    if {[info exists ::gcl::ptr_to_cmd($root_ptr)]} {
                        set transient_win $::gcl::ptr_to_cmd($root_ptr)
                    }
                }
            }
        }
        after idle [list apply {{field_names field_values callback transient_win} {
            set entries {}
            set box [gcl::box -orientation vertical -spacing 8]
            
            foreach name $field_names val $field_values {
                $box add [gcl::label -text "${name}:" -xalign 0]
                set ent [gcl::entry -text $val -placeholder "Enter $name"]
                $box add $ent
                lappend entries $ent
            }
            
            set dlg_args [list \
                -title "Node Editor" \
                -child $box \
                -buttons [list "OK" 1 "Cancel" 0] \
                -modal 1]
            if {$transient_win ne ""} {
                lappend dlg_args -transient $transient_win
            }
            
            gcl::dialog {*}$dlg_args \
                -onResponse [list apply {{entries callback response} {
                    if {$response == 1} {
                        set values {}
                        foreach ent $entries {
                            lappend values [$ent get]
                        }
                        after idle [list apply {{callback values} {
                            uplevel #0 [list {*}$callback {*}$values]
                        }} $callback $values]
                    }
                }} $entries $callback %r]
        }} $field_names $field_values $callback $transient_win]
    }

    proc _tree_columns {cmd} {
        upvar #0 ::gcl::_tree::${cmd}::view_cmd view_cmd
        if {![info exists view_cmd] || $view_cmd eq ""} {
            return [list "Section" "Description"]
        }
        set cv_ptr [gcl::get_ptr $view_cmd]
        if {$cv_ptr == 0} {
            return [list "Section" "Description"]
        }
        set cols_model [gtk_ffi::call gtk_column_view_get_columns pointer pointer $cv_ptr]
        if {$cols_model == 0} {
            return [list "Section" "Description"]
        }
        set num_cols [gtk_ffi::call g_list_model_get_n_items int pointer $cols_model]
        set titles {}
        for {set i 0} {$i < $num_cols} {incr i} {
            set col [gtk_ffi::call g_list_model_get_item pointer pointer $cols_model int $i]
            if {$col != 0} {
                lappend titles [gtk_ffi::get_property $col "title" string]
                gtk_ffi::call g_object_unref void pointer $col
            }
        }
        return $titles
    }
}
