#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

set auto_path [list [pwd] {*}$auto_path]
package require Gtk4Tcl
gcl::init

# 1. Setup Theme
gcl::theme::use_dark_palette
gcl::theme::apply

# 2. Create UI Container
# 2. Create UI Container
set win [gcl::window -title "Weightless Engineering: Wrapped Column" -width 800 -height 500 -resizable 1]
set box [gcl::box -orientation vertical -spacing 10 -hexpand 1 -vexpand 1]
$win add $box

$box add [gcl::label -text "ColumnView Wrapped Content Demo" -style "font-size: 20px; font-weight: bold; margin: 15px;"]

# 3. Define Shadow Data
set store [gcl::listStore]
$store append {
    "Deep Dive into Core Architecture and Namespace Management" 
    "The Shadow Data Pattern is a fundamental architectural choice in Gtk4Tcl that prioritizes performance and memory efficiency by decoupling C-level indices from Tcl row data."
    "The GtkListStore only tracks numeric indices, while the ::gcl::model_data array holds the rich Tcl dictionaries. This allows for extremely large datasets (millions of rows) without the overhead of heavy GObject wrappers for every single row in the system."
}
$store append {
    "Modern UI Philosophy and Weightless Engineering Principles" 
    "Weightless Engineering dictates that the developer should never be forced to interact with raw pointers, memory addresses, or complex FFI calls within their application logic."
    "Instead, Gtk4Tcl provides polymorphic commands like 'add' and 'configure' that provide a pure, idiomatic Tcl interface. This approach feels native to the language while leveraging the full performance of the underlying GTK4 C-library."
}
$store append {
    "Rich Text Styling and Advanced Pango Markup Integration" 
    "Gtk4Tcl fully integrates Pango Markup support into its label and text widgets, allowing for granular control over typography and color directly from Tcl strings."
    "You are now seeing Pango Markup in action across all three columns. This behavior is achieved using GtkLabel's 'use-markup' property. You can combine <b>bold</b>, <i>italic</i>, <span strikethrough='true'>strikethrough</span>, and <span foreground='cyan'>vibrant colors</span> seamlessly without complex API calls."
}

# 4. Create ColumnView
set sw [gcl::scrolledWindow -hexpand 1 -vexpand 1 -hPolicy never -vPolicy automatic]
$box add $sw -expand 1

# Ensure the ColumnView fills the width
set cv [gcl::columnView -model $store -hexpand 1 -vexpand 1]
$sw configure -child $cv

# Column 1: Topic (Now Wrapped, fixed, resizable)
set col1 [gcl::addWrappedColumn $cv "Topic" 0 150 0]

# Column 2: Summary (Wrapped, resizable, fixed)
set col2 [gcl::addWrappedColumn $cv "Summary" 1 250 0]

# Column 3: Details (Wrapped, resizable, Fixed)
set col3 [gcl::addWrappedColumn $cv "Detailed Explanation" 2 370 0]

# --- Monitor Logic ---
proc update_debug {args} {
    global col1 col2 col3 win
    
    set w1 [gtk_ffi::call gtk_column_view_column_get_fixed_width int pointer [gcl::get_ptr $col1]]
    set w2 [gtk_ffi::call gtk_column_view_column_get_fixed_width int pointer [gcl::get_ptr $col2]]
    set w3 [gtk_ffi::call gtk_column_view_column_get_fixed_width int pointer [gcl::get_ptr $col3]]
    
    set ww [gtk_ffi::call gtk_widget_get_width int pointer [gcl::get_ptr $win]]
    set wh [gtk_ffi::call gtk_widget_get_height int pointer [gcl::get_ptr $win]]
    
    puts "DEBUG: Win=${ww}x${wh} | C1=${w1} | C2=${w2} | C3=${w3}"
}

# --- Pairwise Sync Logic ---
set ::prev_widths {150 250 370}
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
    update_debug
    set ::resizing 0
}

# Connect property notifications for sync
foreach i {0 1 2} {
    set col [set col[expr {$i+1}]]
    gtk_ffi::signal_connect [gcl::get_ptr $col] "notify::fixed-width" {pointer pointer} [list sync_cols $i]
}

# Monitor window resize
gtk_ffi::signal_connect [gcl::get_ptr $win] "notify::default-width" {pointer pointer} {update_debug}
gtk_ffi::signal_connect [gcl::get_ptr $win] "notify::default-height" {pointer pointer} {update_debug}

$win show
update_debug
gcl::mainLoop

puts "FINALIZATION & PREVIEW"
