#!/usr/bin/tclsh
# demos/sortable_table_demo.tcl
# High-level helper demonstration for GtkColumnView sorting.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl | Smart Sortable Table" -width 800 -height 500]

set mainBox [gcl::box -orientation vertical -spacing 0]
$win add $mainBox

# Header
set info [gcl::box -orientation vertical -spacing 5 -style "box { padding: 20px; background: linear-gradient(135deg, #4f46e5, #06b6d4); color: white; }"]
$info add [gcl::label -text "<b>Sortable Data Dashboard</b>" -useMarkup 1 -style "label { font-size: 1.8em; }"]
$info add [gcl::label -text "Click column headers to sort by string or number" -style "label { opacity: 0.8; }"]
$mainBox add $info

# Table scroll window
set scroll [gcl::scrolledWindow -vexpand 1 -style "scrolledwindow { border-top: 1px solid #ddd; }"]
$mainBox add $scroll

# 1. Prepare Model
set store [gcl::listStore]
set inventory {
    { 101 "MacBook Pro 14\"" "Hardware" 1999.99 15 }
    { 105 "Dell XPS 15" "Hardware" 1750.00 8 }
    { 202 "Visual Studio Code" "Software" 0.00 1000 }
    { 305 "Ergonomic Chair" "Furniture" 350.50 22 }
    { 110 "iPad Air" "Hardware" 599.00 45 }
    { 215 "Slack Subscription" "Software" 12.50 500 }
    { 401 "Standing Desk" "Furniture" 850.00 5 }
}
foreach item $inventory { $store append $item }

# 2. Setup Selection & View
set sel [gcl::selectionModel $store single]
set cv [gcl::columnView -model $sel -showColumnSeparators 1 -showRowSeparators 1]
$scroll add $cv

# 3. Add Columns using High-Level Helpers
# -dataIndex links to the model index, -sort enables header sorting

$cv addColumn "SKU" -dataIndex 0 -sort numeric -fixedWidth 80 -setup {
    return [gcl::label -xalign 0.5 -style "label { color: #6366f1; font-family: monospace; }"]
} -bind { %W configure -text [lindex %v 0] }

$cv addColumn "Product Name" -dataIndex 1 -sort string -expand 1 -resizable 1 -setup {
    return [gcl::label -xalign 0 -style "label { font-weight: 600; }"]
} -bind { %W configure -text [lindex %v 1] }

$cv addColumn "Category" -dataIndex 2 -sort string -fixedWidth 120 -setup {
    return [gcl::label -xalign 0 -style "label { color: #64748b; font-size: 0.9em; }"]
} -bind { %W configure -text [lindex %v 2] }

$cv addColumn "Price" -dataIndex 3 -sort numeric -fixedWidth 100 -setup {
    return [gcl::label -xalign 1.0]
} -bind { %W configure -text [format "$%.2f" [lindex %v 3]] }

$cv addColumn "Stock" -dataIndex 4 -sort numeric -fixedWidth 80 -setup {
    return [gcl::label -xalign 0.5]
} -bind { %W configure -text [lindex %v 4] }

# 4. ONE-LINE SORTING MAGIC
# This wraps the model in a SortListModel and binds it to the view's sorter.
$cv enableSorting

# Footer
set footer [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 10px; background: #f8fafc; border-top: 1px solid #e2e8f0; }"]
set statusLbl [gcl::label -text "Click any column header to sort the inventory." -style "label { font-size: 0.85em; color: #64748b; }"]
$footer add $statusLbl
$mainBox add $footer

$win show
gcl::mainLoop
