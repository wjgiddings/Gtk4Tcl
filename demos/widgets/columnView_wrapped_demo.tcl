#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# 1. Setup Theme
gcl::theme::use_dark_palette
gcl::theme::apply

# 2. Create UI Container
set win [gcl::window -title "Weightless Engineering: Pairwise Resizing" -width 900 -height 600]
set box [gcl::box -orientation vertical -spacing 15 -hexpand 1 -vexpand 1 -style "padding: 20px;"]
$win add $box

$box add [gcl::label -text "ColumnView Wrapped Content & Pairwise Resize" -style "font-size: 24px; font-weight: bold; margin-bottom: 10px; color: #6366f1;"]
$box add [gcl::label -text "Move separators to see neighbor-only resizing. Text reflows automatically." -style "opacity: 0.7; margin-bottom: 20px;"]

# 3. Define Shadow Data
set store [gcl::listStore]
$store append {
    "Deep Dive into Core Architecture" 
    "Shadow Data Pattern"
    "The Shadow Data Pattern decouples the heavy GTK C-objects from the lightweight Tcl data structures. This allows for extremely large datasets (millions of rows) without the overhead of heavy GObject wrappers for every single row in the system."
}
$store append {
    "Modern UI Philosophy" 
    "Weightless Engineering"
    "Weightless Engineering dictates that the developer should never be forced to interact with raw pointers or FFI calls in application logic. Instead, Gtk4Tcl provides polymorphic commands like 'add' that feel native to the language."
}
$store append {
    "Rich Text and Styling" 
    "Pango Markup Integration"
    "You are now seeing Pango Markup in action across all columns. This behavior is achieved using GtkLabel's use-markup property. You can combine <b>bold</b>, <i>italic</i>, and <span foreground='cyan'>vibrant colors</span> seamlessly without complex API calls."
}

# 4. Create ColumnView
set sw [gcl::scrolledWindow -hexpand 1 -vexpand 1 -hPolicy never -vPolicy automatic]
$box add $sw -expand 1

set cv [gcl::columnView -model $store -hexpand 1 -vexpand 1 -showColumnSeparators 1]
$sw configure -child $cv

# Column 1: Topic (Wrapped, resizable)
set col1 [gcl::addWrappedColumn $cv "Topic" 0 200 0]

# Column 2: Summary (Wrapped, resizable, fixed)
set col2 [gcl::addWrappedColumn $cv "Summary" 1 300 0]

# Column 3: Details (Wrapped, resizable, Fixed)
set col3 [gcl::addWrappedColumn $cv "Detailed Explanation" 2 400 0]

# --- Pairwise Sync Logic ---
set ::prev_widths {200 300 400}
set ::resizing 0

proc sync_cols {idx args} {
    if {$::resizing} return
    set ::resizing 1
    
    global col1 col2 col3 prev_widths
    set cmds [list $col1 $col2 $col3]
    
    set target_col [lindex $cmds $idx]
    set new_w [gtk_ffi::call gtk_column_view_column_get_fixed_width int pointer [gcl::get_ptr $target_col]]
    set old_w [lindex $prev_widths $idx]
    set delta [expr {$new_w - $old_w}]
    
    if {$delta != 0} {
        set next_idx [expr {$idx + 1}]
        if {$next_idx < 3} {
            set next_col [lindex $cmds $next_idx]
            set next_w [gtk_ffi::call gtk_column_view_column_get_fixed_width int pointer [gcl::get_ptr $next_col]]
            set target_next [expr {$next_w - $delta}]
            
            if {$target_next > 50} {
                $next_col configure -fixedWidth $target_next
                lset prev_widths $idx $new_w
                lset prev_widths $next_idx $target_next
            } else {
                $target_col configure -fixedWidth $old_w
            }
        }
    }
    set ::resizing 0
}

# Connect property notifications for sync
foreach i {0 1 2} {
    set col [set col[expr {$i+1}]]
    gtk_ffi::signal_connect [gcl::get_ptr $col] "notify::fixed-width" {pointer pointer} [list sync_cols $i]
}

$win show
gcl::mainLoop
