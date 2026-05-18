#!/usr/bin/tclsh
# demos/sorting_filtering_demo.tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

# --- 1. UI Architecture ---
set win [gcl::window -title "Gtk4Tcl | Advanced Sorting & Filtering" -width 800 -height 600]
$win configure -onClose { exit }

set mainBox [gcl::box -orientation vertical -spacing 0]
$win add $mainBox

# Tool Bar
set toolBar [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 10px; background: #f1f2f6; border-bottom: 1px solid #dfe4ea; }"]
$mainBox add $toolBar

$toolBar add [gcl::label -text "Filter:"]
set search [gcl::entry -placeholder "Search by name..." -style "entry { min-width: 200px; }"]
$toolBar add $search

# --- 2. Data & Model Stack ---
set store [gcl::listStore]
set data {
    { 101 "Alice Johnson" "Admin" 5400 }
    { 105 "Bob Smith" "User" 3200 }
    { 102 "Charlie Davis" "Editor" 4100 }
    { 108 "Diana Prince" "Admin" 6200 }
    { 104 "Edward Norton" "User" 2800 }
    { 103 "Fiona Gallagher" "Editor" 3900 }
    { 107 "George Clooney" "User" 4500 }
    { 106 "Hannah Arendt" "Admin" 5100 }
}
foreach d $data { $store append $d }

# A. Filtering Layer
proc run_filter {item} {
    global search_text
    set data [gcl::_cv_get_data $item]
    set name [lindex $data 1]
    if {$search_text eq ""} { return 1 }
    return [string match -nocase "*$search_text*" $name]
}
set filter [gcl::customFilter run_filter]
set filterModel [gcl::filterListModel $store $filter]

# B. Sorting Layer (Link to ColumnView later)
# We create the columnView FIRST to get its sorter
set cv [gcl::columnView -showColumnSeparators 1 -showRowSeparators 1 -style "
    columnview { background: white; }
    columnview header { font-weight: bold; }
"]

set sortModel [gcl::sortListModel $filterModel [$cv getSorter]]

# C. Selection Layer
set sel [gcl::selectionModel $sortModel single]
$cv configure -model $sel

# --- 3. UI Interactions ---
set search_text ""
$search signal_connect "changed" {} {
    global search_text filter
    set search_text [[lindex [info level 0] 0] get]
    # In GTK4, changing a filter property triggers a re-filter.
    # For GtkCustomFilter, we call gtk_filter_changed.
    set f_ptr [$filter pointer]
    gtk_ffi::call gtk_filter_changed void pointer $f_ptr int 0
}

# --- 4. Columns ---
$cv addColumn "ID" -fixedWidth 60 -sorter [gcl::numericSorter 0] -setup {
    return [gcl::label -xalign 0.5 -style "label { color: #888; }"]
} -bind { %W configure -text [lindex %v 0] }

$cv addColumn "Name" -expand 1 -sorter [gcl::stringSorter 1] -setup {
    return [gcl::label -xalign 0 -style "label { font-weight: bold; }"]
} -bind { %W configure -text [lindex %v 1] }

$cv addColumn "Role" -fixedWidth 100 -sorter [gcl::stringSorter 2] -setup {
    return [gcl::label -xalign 0.5]
} -bind { %W configure -text [lindex %v 2] }

$cv addColumn "Score" -fixedWidth 100 -sorter [gcl::numericSorter 3] -setup {
    return [gcl::label -xalign 1 -style "label { font-family: monospace; }"]
} -bind { %W configure -text [lindex %v 3] }

# Main View
set scroll [gcl::scrolledWindow -vexpand 1]
$scroll add $cv
$mainBox add $scroll

# Footer
set footer [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 5px 10px; background: #f8f9fa; border-top: 1px solid #ddd; }"]
set countLbl [gcl::label -text "Items: [llength $data]"]
$footer add $countLbl
$mainBox add $footer

$win show
gcl::mainLoop
