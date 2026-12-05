#!/usr/bin/tclsh
# demos/widgets/tree_demo.tcl
# Demonstrates gcl::tree and gcl::listStore remove/set
#
# Controls:
#   [+] Add Section    — appends a new root node
#   [v] Add Sub-point  — appends a child under the selected root
#   [-] Remove         — removes the selected node (root or child)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# ---------------------------------------------------------------------------
# Window & layout
# ---------------------------------------------------------------------------
set win [gcl::window -title "Tree Demo" -width 800 -height 500]
$win configure -onClose { exit }

set mainBox [gcl::box -orientation vertical -spacing 0]
$win add $mainBox

# Toolbar
set toolbar [gcl::box -orientation horizontal -spacing 4 \
    -style "box { padding: 6px 8px; background: #2d3436; }"]

set btnAddSection [gcl::button \
    -iconName "list-add-symbolic" \
    -tooltip  "Add Section" \
    -style    "button { color: white; }"]

set btnAddPoint [gcl::button \
    -iconName "format-indent-more-symbolic" \
    -tooltip  "Add Sub-point under selected section" \
    -style    "button { color: white; }"]

set btnAddBefore [gcl::button \
    -iconName "go-up-symbolic" \
    -tooltip  "Insert node before selected" \
    -style    "button { color: white; }"]

set btnAddAfter [gcl::button \
    -iconName "go-down-symbolic" \
    -tooltip  "Insert node after selected" \
    -style    "button { color: white; }"]

set btnEdit [gcl::button \
    -iconName "document-properties-symbolic" \
    -tooltip  "Edit selected node" \
    -style    "button { color: white; }"]

set btnGetSelected [gcl::button \
    -iconName "dialog-information-symbolic" \
    -tooltip  "Get selected node data" \
    -style    "button { color: white; }"]

set btnDumpTree [gcl::button \
    -iconName "view-list-symbolic" \
    -tooltip  "Print entire tree structure to console" \
    -style    "button { color: white; }"]

set btnSaveTree [gcl::button \
    -iconName "document-save-symbolic" \
    -tooltip  "Save tree to tree_dump.dat" \
    -style    "button { color: white; }"]

set btnLoadTree [gcl::button \
    -iconName "document-open-symbolic" \
    -tooltip  "Load tree from tree_dump.dat" \
    -style    "button { color: white; }"]

set btnAddColumn [gcl::button \
    -iconName "view-column-symbolic" \
    -tooltip  "Add new column to view" \
    -style    "button { color: white; }"]

set btnRemove [gcl::button \
    -iconName "list-remove-symbolic" \
    -tooltip  "Remove selected node" \
    -style    "button { color: #e17055; }"]

set lblStatus [gcl::label -text "Select a node" \
    -hexpand 1 -halign start \
    -style "label { color: #dfe6e9; padding: 0 12px; }"]

$toolbar add $btnAddSection
$toolbar add $btnAddPoint
$toolbar add $btnAddBefore
$toolbar add $btnAddAfter
$toolbar add [gcl::separator -orientation vertical]
$toolbar add $btnEdit
$toolbar add $btnGetSelected
$toolbar add $btnDumpTree
$toolbar add $btnSaveTree
$toolbar add $btnLoadTree
$toolbar add $btnAddColumn
$toolbar add [gcl::separator -orientation vertical]
$toolbar add $btnRemove
$toolbar add $lblStatus

$mainBox add $toolbar -expand 0 -fill 1

# ---------------------------------------------------------------------------
# Tree + column view
# ---------------------------------------------------------------------------
set tree [gcl::tree -autoexpand 1 -onSelected {
    global tree lblStatus
    set sel [$tree model]
    # Status shows which row index is selected — the -bind callback
    # will display the actual label text in the view itself.
    $lblStatus configure -text "Row selected"
}]

proc path_to_numbering {path} {
    set parts {}
    foreach p $path {
        lappend parts [expr {$p + 1}]
    }
    return [join $parts "."]
}

# Seed the tree: add creates each node with initial data.
$tree add "Introduction"   "Opening paragraph..."
$tree add "Body Paragraph" "Main argument..."
$tree add "Conclusion"     "Summary..."
$tree add "Appendix"       "Extras..."

set cv [gcl::columnView -showRowSeparators 1 \
    -style "columnview { background: white; }"]

$cv addColumn "Section" -expand 1 -setup {
    set exp [gcl::treeExpander]
    set lbl [gcl::label -xalign 0 -hexpand 1]
    $exp configure -child $lbl
    return $exp
} -bind {
    set exp %W
    set lbl [$exp child]
    set row_data [gcl::_cv_get_data %I]
    set title [lindex $row_data 0]
    set path [lindex $row_data end]
    set prefix [path_to_numbering $path]
    $lbl configure -text "$prefix. $title"
    $exp configure -listRow %I
    global tree
    $tree dndRow $exp %I
}

$cv addColumn "Description" -expand 1 -setup {
    set lbl [gcl::label -xalign 0 -hexpand 1]
    return $lbl
} -bind {
    set lbl %W
    set row_data [gcl::_cv_get_data %I]
    $lbl configure -text [lindex $row_data 1]
}

# Attach tree to view — this triggers the first GTK model build.
$tree attach $cv

set scroll [gcl::scrolledWindow -vexpand 1 -hexpand 1]
$scroll configure -child $cv
$mainBox add $scroll -expand 1

# ---------------------------------------------------------------------------
# Button callbacks
# ---------------------------------------------------------------------------
$btnAddSection configure -onClicked {
    global tree
    set fields [$tree columns]
    set values [lrepeat [llength $fields] ""]
    $tree prompt $fields $values [list apply {{tree args} {
        if {[lindex $args 0] ne ""} {
            $tree add {*}$args
        }
    }} $tree]
}

$btnAddPoint configure -onClicked {
    global tree
    set sel [$tree get selected]

    if {$sel ne ""} {
        set path [dict get $sel path]
        set fields [$tree columns]
        set values [lrepeat [llength $fields] ""]
        $tree prompt $fields $values [list apply {{tree path args} {
            if {[lindex $args 0] ne ""} {
              $tree add -under $path {*}$args
            }
        }} $tree $path]
    }
}

$btnAddBefore configure -onClicked {
    global tree
    set sel [$tree get selected]
    if {$sel ne ""} {
        set path [dict get $sel path]
        set fields [$tree columns]
        set values [lrepeat [llength $fields] ""]
        $tree prompt $fields $values [list apply {{tree path args} {
            if {[lindex $args 0] ne ""} {
                $tree add -before $path {*}$args
            }
        }} $tree $path]
    }
}

$btnAddAfter configure -onClicked {
    global tree
    set sel [$tree get selected]
    if {$sel ne ""} {
        set path [dict get $sel path]
        set fields [$tree columns]
        set values [lrepeat [llength $fields] ""]
        $tree prompt $fields $values [list apply {{tree path args} {
            if {[lindex $args 0] ne ""} {
                $tree add -after $path {*}$args
            }
        }} $tree $path]
    }
}

$btnEdit configure -onClicked {
    global tree
    set sel [$tree get selected]
    if {$sel ne ""} {
        set path [dict get $sel path]
        set data [dict get $sel data]
        set fields [$tree columns]
        set values $data
        while {[llength $values] < [llength $fields]} {
            lappend values ""
        }
        set values [lrange $values 0 [expr {[llength $fields] - 1}]]
        $tree prompt $fields $values [list apply {{tree path args} {
            $tree set $path {*}$args
        }} $tree $path]
    }
}

$btnRemove configure -onClicked {
    global tree
    set sel [$tree get selected]
    if {$sel ne ""} {
        $tree remove
    }
}

proc print_subtree_indented {item indent} {
    set path [dict get $item path]
    set data [dict get $item data]
    set children [dict get $item children]
    puts "${indent}- Title: [lindex $data 0], Extra: [lindex $data 1] (Path: $path)"
    foreach child $children {
        print_subtree_indented $child "$indent  "
    }
}

$btnGetSelected configure -onClicked {
    global tree
    set sel [$tree get selected]
    if {$sel ne ""} {
        puts "SELECTED NODE DATA: $sel"
    } else {
        puts "NO NODE SELECTED"
    }
}

$btnDumpTree configure -onClicked {
    global tree
    set data [$tree get]
    puts "--- TREE CONTENTS DUMP ---"
    foreach item $data {
        print_subtree_indented $item ""
    }
    puts "--------------------------"
}

$btnSaveTree configure -onClicked {
    global tree lblStatus
    set data [$tree get]
    set fd [open "tree_dump.dat" w]
    puts $fd $data
    close $fd
    $lblStatus configure -text "Saved tree to tree_dump.dat"
}

$btnLoadTree configure -onClicked {
    global tree lblStatus
    if {[file exists "tree_dump.dat"]} {
        set fd [open "tree_dump.dat" r]
        set data [read $fd]
        close $fd
        $tree load $data
        $lblStatus configure -text "Loaded tree from tree_dump.dat"
    } else {
        $lblStatus configure -text "No tree_dump.dat found to load"
    }
}

$btnAddColumn configure -onClicked {
    global cv
    set cv_ptr [gcl::get_ptr $cv]
    set cols_model [gtk_ffi::call gtk_column_view_get_columns pointer pointer $cv_ptr]
    set num_cols [gtk_ffi::call g_list_model_get_n_items int pointer $cols_model]

    set box [gcl::box -orientation vertical -spacing 8]
    $box add [gcl::label -text "Column Title:" -xalign 0]
    set ent [gcl::entry -text "Field [expr {$num_cols + 1}]" -placeholder "Enter column title"]
    $box add $ent

    gcl::dialog \
        -title "Add Column" \
        -child $box \
        -buttons [list "OK" 1 "Cancel" 0] \
        -modal 0 \
        -transient $win \
        -onResponse [list apply {{cv ent num_cols response} {
            if {$response == 1} {
                set title [$ent get]
                if {$title ne ""} {
                    set w_placeholder "%"
                    append w_placeholder "W"
                    set bindScript [subst -nocommands {
                        set lbl $w_placeholder
                        set row_data [gcl::_cv_get_data %I]
                        \$lbl configure -text [lindex \$row_data $num_cols]
                    }]
                    $cv addColumn $title -expand 1 -setup {
                        set lbl [gcl::label -xalign 0 -hexpand 1]
                        return $lbl
                    } -bind $bindScript
                }
            }
        }} $cv $ent $num_cols %r]
}

$win show
gcl::mainLoop
