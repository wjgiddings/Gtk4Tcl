#!/usr/bin/tclsh
# demos/columnView_table_demo.tcl

# Add the project root to auto_path to find the Gtk4Tcl package
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

# --- 1. UI Setup ---
set win [gcl::window -title "Gtk4Tcl | Project Dashboard (ColumnView)" -width 750 -height 500]
$win configure -onClose { exit }

set mainBox [gcl::box -orientation vertical -spacing 0]
$win add $mainBox

# Header info
set info [gcl::box -orientation vertical -spacing 5 -style "box { padding: 20px; background: #2c3e50; color: white; }"]
$info add [gcl::label -text "<b>Project Tracker</b>" -useMarkup 1 -style "label { font-size: 1.8em; }"]
$info add [gcl::label -text "Modern GTK4 Table Implementation" -style "label { opacity: 0.7; }"]
$mainBox add $info

# Table scroll window
set scroll [gcl::scrolledWindow -vexpand 1 -hPolicy automatic -vPolicy automatic -style "scrolledwindow { border: 1px solid #ddd; }"]
$mainBox add $scroll

# --- 2. Model & Selection ---
set store [gcl::listStore]
set projects {
    { "P001" "System Upgrade" "2024-05-12" "Completed" "Alice" }
    { "P002" "Database Migration" "2024-06-01" "In Progress" "Bob" }
    { "P003" "Security Audit" "2024-06-15" "Pending" "Charlie" }
    { "P004" "API Integration" "2024-07-10" "In Progress" "Diana" }
    { "P005" "UI/UX Refresh" "2024-08-05" "Completed" "Eve" }
    { "P006" "Performance Optimization" "2024-09-12" "Delayed" "Frank" }
}
foreach p $projects { $store append $p }

set sel [gcl::selectionModel $store single]
set cv [gcl::columnView -model $sel -showColumnSeparators 1 -showRowSeparators 1 -style "
    columnview { background: white; }
    columnview header { background: #f8f9fa; border-bottom: 2px solid #ddd; padding: 5px; }
    columnview listview row { border-bottom: 1px solid #eee; }
    columnview listview row:selected { background: #e3f2fd; color: #1976d2; }
"]
$scroll add $cv

# --- 3. Add Columns ---

# Column: ID
$cv addColumn "ID" -fixedWidth 60 -setup {
    return [gcl::label -xalign 0.5 -style "label { color: #888; font-family: monospace; }"]
} -bind {
    %W configure -text [lindex %v 0]
}

# Column: Project Name (Flexible)
$cv addColumn "Project Name" -expand 1 -resizable 1 -setup {
    return [gcl::label -xalign 0 -style "label { font-weight: bold; }"]
} -bind {
    %W configure -text [lindex %v 1]
}

# Column: Owner
$cv addColumn "Owner" -fixedWidth 120 -resizable 1 -setup {
    return [gcl::label -xalign 0]
} -bind {
    %W configure -text [lindex %v 4]
}

# Column: Due Date
$cv addColumn "Due Date" -fixedWidth 110 -setup {
    return [gcl::label -xalign 0.5]
} -bind {
    %W configure -text [lindex %v 2]
}

# Column: Status (With Custom Styling)
$cv addColumn "Status" -fixedWidth 120 -setup {
    return [gcl::label -xalign 0.5 -style "label { border-radius: 4px; padding: 4px 10px; font-weight: bold; font-size: 0.85em; }"]
} -bind {
    set status [lindex %v 3]
    set bg "#ddd"; set fg "white"
    if {$status eq "Completed"} { set bg "#27ae60" }
    if {$status eq "In Progress"} { set bg "#3498db" }
    if {$status eq "Pending"} { set bg "#f39c12" }
    if {$status eq "Delayed"} { set bg "#e74c3c" }
    %W configure -text [string toupper $status] -style "label { background: $bg; color: $fg; }"
}

# Footer Status
set footer [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 10px; background: #f8f9fa; border-top: 1px solid #ddd; }"]
set statusLbl [gcl::label -text "Ready" -style "label { font-size: 0.9em; opacity: 0.6; }"]
$footer add $statusLbl
$mainBox add $footer

# Interaction
$sel configure -onSelectionChanged {
    set data [$sel getSelectedData]
    if {$data ne ""} {
        $statusLbl configure -text "Selected: [lindex $data 1] (ID: [lindex $data 0])"
    } else {
        $statusLbl configure -text "Ready"
    }
}

$win show
gcl::mainLoop
