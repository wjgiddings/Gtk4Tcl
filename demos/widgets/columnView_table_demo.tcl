#!/usr/bin/tclsh
# demos/columnView_table_demo.tcl

# Add the project root to auto_path to find the Gtk4Tcl package
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Premium Global CSS Stylesheet ---
set css {
    window { background-color: #0f172a; }
    label { color: #f8fafc; }
    
    /* Header card */
    .header-card {
        padding: 20px;
        background-color: #1e293b;
        border-bottom: 1px solid #334155;
    }
    .header-title {
        font-size: 24px;
        font-weight: bold;
        color: #38bdf8;
    }
    .header-subtitle {
        font-size: 14px;
        color: #94a3b8;
    }
    
    /* ColumnView styling */
    columnview {
        background-color: #0f172a;
        color: #f8fafc;
    }
    columnview header {
        background-color: #1e293b;
        border-bottom: 2px solid #334155;
        padding: 8px;
        color: #f8fafc;
        font-weight: bold;
    }
    columnview listview row {
        border-bottom: 1px solid #334155;
        background-color: #0f172a;
    }
    columnview listview row:hover {
        background-color: #1e293b;
    }
    columnview listview row:selected {
        background-color: #334155;
        color: #38bdf8;
    }
    
    /* Scrolled Window */
    scrolledwindow {
        border: 1px solid #334155;
    }
    
    /* Footer */
    .footer-card {
        padding: 12px;
        background-color: #1e293b;
        border-top: 1px solid #334155;
    }
    .footer-text {
        font-size: 13px;
        color: #94a3b8;
    }
    
    /* Custom Column classes */
    .col-id {
        color: #94a3b8;
        font-family: monospace;
    }
    .col-name {
        font-weight: bold;
        color: #f8fafc;
    }
    .col-status {
        border-radius: 6px;
        padding: 4px 10px;
        font-weight: bold;
        font-size: 11px;
    }
}

gcl::apply_global_css $css

# --- 1. UI Setup ---
set win [gcl::window -title "Gtk4Tcl | Project Dashboard (ColumnView)" -width 750 -height 500]
$win configure -onClose { exit }

set mainBox [gcl::box -orientation vertical -spacing 0]
$win add $mainBox

# Header info
set info [gcl::box -orientation vertical -spacing 5 -classes "header-card"]
$info add [gcl::label -text "Project Tracker" -classes "header-title" -halign start]
$info add [gcl::label -text "Modern GTK4 Table Implementation" -classes "header-subtitle" -halign start]
$mainBox add $info

# Table scroll window
set scroll [gcl::scrolledWindow -vexpand 1 -hPolicy automatic -vPolicy automatic]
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
set cv [gcl::columnView -model $sel -showColumnSeparators 1 -showRowSeparators 1]
$scroll add $cv

# --- 3. Add Columns ---

# Column: ID
$cv addColumn "ID" -fixedWidth 60 -setup {
    return [gcl::label -xalign 0.5 -classes "col-id"]
} -bind {
    %W configure -text [lindex %v 0]
}

# Column: Project Name (Flexible)
$cv addColumn "Project Name" -expand 1 -resizable 1 -setup {
    return [gcl::label -xalign 0 -classes "col-name"]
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
    return [gcl::label -xalign 0.5 -classes "col-status"]
} -bind {
    set status [lindex %v 3]
    set bg "#334155"; set fg "#f8fafc"
    if {$status eq "Completed"} { set bg "#065f46"; set fg "#34d399" }
    if {$status eq "In Progress"} { set bg "#1e3a8a"; set fg "#60a5fa" }
    if {$status eq "Pending"} { set bg "#78350f"; set fg "#fbbf24" }
    if {$status eq "Delayed"} { set bg "#7f1d1d"; set fg "#f87171" }
    %W configure -text [string toupper $status] -style "label { background-color: $bg; color: $fg; }"
}

# Footer Status
set footer [gcl::box -orientation horizontal -spacing 10 -classes "footer-card"]
set statusLbl [gcl::label -text "Ready" -classes "footer-text"]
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
