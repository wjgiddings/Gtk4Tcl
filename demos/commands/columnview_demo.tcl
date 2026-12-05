#!/usr/bin/tclsh
# Gtk4Tcl Demo: ColumnView (Multi-column list)
# Demonstrates advanced MVC binding for tables using GtkColumnView.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Premium Global CSS Stylesheet ---
set css {
    window { background-color: #0f172a; }
    label { color: #f8fafc; font-family: system-ui, -apple-system, sans-serif; }
    
    .header-card {
        background-color: #1e293b;
        padding: 24px;
        border-bottom: 1px solid #334155;
    }
    .header-title {
        font-size: 24px;
        font-weight: 800;
        color: #38bdf8;
    }
    .header-subtitle {
        font-size: 13px;
        color: #94a3b8;
    }
    
    columnview {
        background-color: #0f172a;
        color: #f8fafc;
    }
    columnview header {
        background-color: #1e293b;
        border-bottom: 2px solid #334155;
        padding: 10px;
        color: #38bdf8;
        font-weight: bold;
    }
    columnview listview row {
        border-bottom: 1px solid #1e293b;
    }
    columnview listview row:hover {
        background-color: #1e293b;
    }
    columnview listview row:selected {
        background-color: #334155;
    }
    
    .col-id {
        color: #38bdf8;
        font-family: monospace;
        font-weight: bold;
    }
    .col-name {
        font-weight: bold;
        color: #f8fafc;
    }
    .col-role {
        color: #cbd5e1;
    }
    .col-status-active {
        background-color: #065f46;
        color: #34d399;
        padding: 4px 10px;
        border-radius: 6px;
        font-weight: bold;
        font-size: 11px;
    }
    .col-status-inactive {
        background-color: #7f1d1d;
        color: #f87171;
        padding: 4px 10px;
        border-radius: 6px;
        font-weight: bold;
        font-size: 11px;
    }
    
    .footer-card {
        background-color: #1e293b;
        padding: 16px 24px;
        border-top: 1px solid #334155;
    }
    .footer-text {
        font-size: 13px;
        color: #94a3b8;
        font-weight: bold;
    }
    
    button {
        font-weight: bold;
        border-radius: 6px;
        padding: 6px 16px;
    }
    .btn-primary {
        background-color: #0284c7;
        color: #ffffff;
    }
    .btn-danger {
        background-color: #be123c;
        color: #ffffff;
    }
}

gcl::apply_global_css $css

# --- UI Setup ---
set win [gcl::window -title "Gtk4Tcl | Employee Registry" -width 700 -height 480]
$win configure -onClose { exit }

set mainBox [gcl::box -orientation vertical -spacing 0]
$win add $mainBox

# Header info
set info [gcl::box -orientation vertical -spacing 5 -classes "header-card"]
$info add [gcl::label -text "Employee Registry" -classes "header-title" -halign start]
$info add [gcl::label -text "Real-time MVC data binding between Tcl list variables and GtkColumnView" -classes "header-subtitle" -halign start]
$mainBox add $info

# Table scroll window
set scroll [gcl::scrolledWindow -vexpand 1 -hPolicy automatic -vPolicy automatic]
$mainBox add $scroll

# The Tcl Data Model: A list of dictionaries
set employees {
    { id 101 name "Alice Smith" role "Developer" active 1 }
    { id 102 name "Bob Jones" role "Designer" active 0 }
    { id 103 name "Charlie Brown" role "Manager" active 1 }
}

# Create the ColumnView and bind it to the Tcl variable
set cv [gcl::columnView -variable employees]
$scroll configure -child $cv

# Column 1: ID
$cv addColumn "ID" -fixedWidth 80 -setup {
    return [gcl::label -xalign 0.5 -classes "col-id"]
} -bind {
    %W configure -text [dict get %v id]
}

# Column 2: Name
$cv addColumn "Name" -expand 1 -resizable 1 -setup {
    return [gcl::label -xalign 0 -classes "col-name"]
} -bind {
    %W configure -text [dict get %v name]
}

# Column 3: Role
$cv addColumn "Role" -fixedWidth 150 -resizable 1 -setup {
    return [gcl::label -xalign 0 -classes "col-role"]
} -bind {
    %W configure -text [dict get %v role]
}

# Column 4: Status (Badged)
$cv addColumn "Status" -fixedWidth 120 -setup {
    return [gcl::label -xalign 0.5]
} -bind {
    set active [dict get %v active]
    if {$active} {
        %W configure -text "ACTIVE" -classes "col-status-active"
    } else {
        %W configure -text "INACTIVE" -classes "col-status-inactive"
    }
}

# Footer Controls & Status Card
set footer [gcl::box -orientation horizontal -spacing 15 -classes "footer-card"]
$mainBox add $footer

set btn_add [gcl::button -text "Hire Dave" -classes "btn-primary"]
$btn_add configure -onClicked {
    lappend ::employees { id 104 name "Dave Miller" role "Intern" active 1 }
}
$footer add $btn_add

set btn_del [gcl::button -text "Fire Last" -classes "btn-danger"]
$btn_del configure -onClicked {
    if {[llength $::employees] > 0} {
        set ::employees [lrange $::employees 0 end-1]
    }
}
$footer add $btn_del

# Spacer between buttons and status text
set spacer [gcl::box -orientation horizontal -hexpand 1]
$footer add $spacer

set statusLbl [gcl::label -text "Total: 3 employees" -classes "footer-text"]
$footer add $statusLbl

# Reactive trace to update the footer label automatically on model changes
proc update_footer {args} {
    global employees statusLbl
    $statusLbl configure -text "Total: [llength $employees] employees"
}
trace add variable ::employees write update_footer

$win show
gcl::mainLoop
