# Gtk4Tcl_Table.tcl
# Tcl wrappers for GtkTable (HTML-style hardware-accelerated grid)
#
# Class: gcl::table
# Description: Provides a high-performance, GPU-accelerated grid for complex tabular layouts.
# Supports HTML-style rowspan, colspan, and CSS backgrounds without Cairo overhead.
#

namespace eval gtk_ffi {
    proc table_new {} {
        return [gtk_ffi::call gtk_table_new pointer]
    }

    proc table_set_cell_padding {table padding} {
        gtk_ffi::call gtk_table_set_cell_padding void pointer $table int $padding
    }

    proc table_set_border {table border} {
        gtk_ffi::call gtk_table_set_border void pointer $table int $border
    }

    proc table_add_row {table} {
        return [gtk_ffi::call gtk_table_add_row int pointer $table]
    }
    
    proc table_remove_row {table row_idx} {
        gtk_ffi::call gtk_table_remove_row void pointer $table int $row_idx
    }
    
    proc table_clear {table clear_headers} {
        gtk_ffi::call gtk_table_clear void pointer $table int $clear_headers
    }
    
    proc table_set_fixed_header_rows {table rows} {
        gtk_ffi::call gtk_table_set_fixed_header_rows void pointer $table int $rows
    }

    proc table_add_cell {table row_idx text colspan bg_color} {
        # Note: If text is 0, we can pass it as a pointer? gtk_ffi likely supports 'string'
        set c_text [expr {$text eq "" ? 0 : $text}]
        set c_bg   [expr {$bg_color eq "" ? 0 : $bg_color}]
        # passing '0' as string might not work if gtk_ffi expects string. Let's just pass empty string.
        gtk_ffi::call gtk_table_add_cell void pointer $table int $row_idx string $text int $colspan string $bg_color
    }

    proc table_add_image_cell {table row_idx filepath colspan bg_color} {
        gtk_ffi::call gtk_table_add_image_cell void pointer $table int $row_idx string $filepath int $colspan string $bg_color
    }

    proc table_set_markup {table row_idx col_idx text} {
        # This calls the C function that sets the Pango markup directly
        gtk_ffi::call gtk_table_cell_set_text void pointer $table int $row_idx int $col_idx string $text
    }

    proc table_set {table row_idx col_idx text} {
        # Escape for Pango and set the display text
        set escaped [string map {& &amp; < &lt; > &gt; \" &quot;} $text]
        gtk_ffi::call gtk_table_cell_set_text void pointer $table int $row_idx int $col_idx string $escaped
        # Set the raw text for the cell editor
        gtk_ffi::call gtk_table_cell_set_raw_text void pointer $table int $row_idx int $col_idx string $text
    }

    proc table_set_image {table row_idx col_idx filepath} {
        gtk_ffi::call gtk_table_cell_set_image void pointer $table int $row_idx int $col_idx string $filepath
    }

    proc table_set_raw_text {table row_idx col_idx text} {
        gtk_ffi::call gtk_table_cell_set_raw_text void pointer $table int $row_idx int $col_idx string $text
    }
}

namespace eval gcl {
    
    proc table_cell_edited_cb {table_obj script instance row col text} {
        # Build the command safely
        set cmd $script
        set cmd [string map [list %r $row %c $col %W $table_obj] $cmd]
        
        # Replace %t manually to preserve quoting
        if {[set idx [string first "%t" $cmd]] != -1} {
            set cmd [string replace $cmd $idx [expr {$idx+1}] [list $text]]
        }
        
        uplevel #0 $cmd
    }
    
    proc table_cell_selected_cb {table_obj script instance row col} {
        set cmd $script
        set cmd [string map [list %r $row %c $col %W $table_obj] $cmd]
        uplevel #0 $cmd
    }
    
    oo::class create table {
        variable handle
        variable rows
        
        constructor {args} {
            set handle [gtk_ffi::table_new]
            set rows [list]
            
            # Parse args (-border, -cellpadding, -onCellSelected)
            foreach {key val} $args {
                switch -- $key {
                    "-border" {
                        gtk_ffi::table_set_border $handle $val
                    }
                    "-cellpadding" {
                        gtk_ffi::table_set_cell_padding $handle $val
                    }
                    "-onCellSelected" {
                        gtk_ffi::signal_connect $handle "cell-selected" {int int} [list ::gcl::table_cell_selected_cb [self] $val]
                    }
                }
            }
        }
        
        ## @brief Retrieves the underlying GTK widget pointer.
        ## @return The raw GTK pointer string.
        method getHandle {} {
            return $handle
        }
        
        ## @brief Retrieves the underlying GTK widget pointer. (Alias for getHandle)
        ## @return The raw GTK pointer string.
        method pointer {} {
            return $handle
        }

        ## @brief Returns the widget type identifier for container compatibility.
        method type {} {
            return "table"
        }
        
        ## @brief Sets the text of a cell using Pango markup, allowing rich formatting.
        ## @param row_idx 0-based row index.
        ## @param col_idx 0-based column index.
        ## @param text The Pango markup string.
        method setMarkup {row_idx col_idx text} {
            gtk_ffi::table_set_markup $handle $row_idx $col_idx $text
        }

        ## @brief Sets plain text for a cell. HTML entities will be escaped.
        ## @param row_idx 0-based row index.
        ## @param col_idx 0-based column index.
        ## @param text The plain text string.
        method set {row_idx col_idx text} {
            gtk_ffi::table_set $handle $row_idx $col_idx $text
        }
        
        ## @brief Sets plain text for a cell. (Alias for set)
        ## @param row_idx 0-based row index.
        ## @param col_idx 0-based column index.
        ## @param text The plain text string.
        method set_text {row_idx col_idx text} {
            gtk_ffi::table_set $handle $row_idx $col_idx $text
        }
        
        ## @brief Sets the raw internal text for the cell, primarily for the inline editor.
        ## @param row_idx 0-based row index.
        ## @param col_idx 0-based column index.
        ## @param text The raw text string.
        method set_raw_text {row_idx col_idx text} {
            gtk_ffi::table_set_raw_text $handle $row_idx $col_idx $text
        }
        
        ## @brief Sets an image for a cell from a local file path.
        ## @param row_idx 0-based row index.
        ## @param col_idx 0-based column index.
        ## @param filepath The absolute path to the image file.
        method setImage {row_idx col_idx filepath} {
            gtk_ffi::table_set_image $handle $row_idx $col_idx $filepath
        }
        
        ## @brief Binds a Tcl script to be evaluated when a cell's text is edited.
        ## @param script The Tcl script. %W is replaced by the table, %r by row, %c by col, and %t by the new text.
        method bindCellEdited {script} {
            # 3 args: row, col, string
            gtk_ffi::signal_connect $handle "cell-edited" {int int pointer} [list ::gcl::table_cell_edited_cb [self] $script]
        }
        
        ## @brief Removes a row from the table and shifts subsequent rows up.
        ## @param row_idx The 0-based index of the row to remove.
        method removeRow {row_idx} {
            gtk_ffi::table_remove_row $handle $row_idx
        }
        
        ## @brief Clears all data rows from the table.
        ## @param -clearHeaders Optional. If provided, also removes all header rows. By default, leaves headers intact.
        method clear {args} {
            set clear_headers 0
            foreach arg $args {
                if {$arg eq "-clearHeaders"} {
                    set clear_headers 1
                }
            }
            gtk_ffi::table_clear $handle $clear_headers
        }
        
        ## @brief Configures how many top rows are locked as headers and immune to normal clear operations.
        ## @param rows The number of header rows.
        method setHeaderRows {rows} {
            gtk_ffi::table_set_fixed_header_rows $handle $rows
        }
        
        ## @brief Appends a new, empty row to the bottom of the table.
        ## @return A new table_row object representing the appended row.
        method addRow {} {
            set row_idx [gtk_ffi::table_add_row $handle]
            lappend rows $row_idx
            
            set row_obj [gcl::table_row new [self] $row_idx]
            return $row_obj
        }
    }
    
    oo::class create table_row {
        variable table
        variable row_idx
        
        constructor {tbl idx} {
            set table $tbl
            set row_idx $idx
        }
        
        method addCell {args} {
            set text ""
            set bg ""
            set colspan 1
            set image ""
            
            foreach {key val} $args {
                switch -- $key {
                    "-text" { set text $val }
                    "-background" { set bg $val }
                    "-colspan" { set colspan $val }
                    "-image" { set image $val }
                }
            }
            
            set handle [$table getHandle]
            if {$image ne ""} {
                gtk_ffi::table_add_image_cell $handle $row_idx $image $colspan $bg
            } else {
                gtk_ffi::table_add_cell $handle $row_idx $text $colspan $bg
            }
        }
    }
}
