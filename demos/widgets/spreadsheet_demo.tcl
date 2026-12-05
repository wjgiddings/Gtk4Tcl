#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 "/home/wjgiddings"]
package require Gtk4Tcl

package require spreadsheet_engine

proc recalculate_grid {table} {
    for {set r 1} {$r <= 15} {incr r} {
        for {set c 1} {$c <= 14} {incr c} {
            set id [spreadsheet::get_id $r $c]
            set result [spreadsheet::eval_cell $id]
            
            # Update the cell display
            if {[string match "#ERR*" $result]} {
                set display "<span color='red' weight='bold'>$result</span>"
            } else {
                if {$r == 11 && $result ne ""} {
                    if {[string is double -strict $result] && $result < 0} {
                        set display "<span color='red' weight='bold'>$result</span>"
                    } else {
                        set display "<span color='darkgreen' weight='bold'>$result</span>"
                    }
                } elseif {$r >= 2 && $r <= 5 && $result ne ""} {
                    if {$r == 5} {
                        set display "<span color='blue' weight='bold'>$result</span>"
                    } else {
                        set display "<span color='blue'>$result</span>"
                    }
                } elseif {$r >= 6 && $r <= 10 && $result ne ""} {
                    if {$r == 10} {
                        set display "<span color='darkorange' weight='bold'>$result</span>"
                    } else {
                        set display "<span color='darkorange'>$result</span>"
                    }
                } else {
                    set display $result
                }
            }
            if {$id eq "A1" || $id eq "B1"} {
                puts "Setting $id (r=$r c=$c) to '$display'"
            }
            # row_idx and col_idx are 0-based
            # Headers are row 0, col 0. Data starts at row 1, col 1
            $table setMarkup $r $c $display
        }
    }
}

proc on_cell_edited {table row col text} {
    # Skip headers
    if {$row == 0 || $col == 0} return
    
    set id [spreadsheet::get_id $row $col]
    spreadsheet::set_cell $id $text
    
    # Also update raw text in the C widget so it appears when re-focused
    $table set_raw_text $row $col $text
    
    recalculate_grid $table
}

proc main {} {
    gcl::init
    
    set table [gcl::table new -border 1 -cellpadding 8]
    
    # Create Headers
    set header_row [$table addRow]
    $header_row addCell -text "" -background "#E0E0E0"
    for {set c 1} {$c <= 14} {incr c} {
        set letter [spreadsheet::col_to_letter $c]
        $header_row addCell -text "<b>$letter</b>" -background "#E0E0E0"
    }
    
    # Create Grid
    for {set r 1} {$r <= 15} {incr r} {
        set data_row [$table addRow]
        set num [spreadsheet::row_to_num $r]
        $data_row addCell -text "<b>$num</b>" -background "#E0E0E0"
        
        for {set c 1} {$c <= 14} {incr c} {
            if {$r == 11} {
                $data_row addCell -text "" -background "#F5F5F5"
            } elseif {$r == 5 || $r == 10} {
                $data_row addCell -text "" -background "#FAFAFA"
            } else {
                $data_row addCell -text "" -background "#FFFFFF"
            }
        }
    }
    
    # Bind the signal
    $table bindCellEdited { on_cell_edited %W %r %c %t }
    
    # Populate some initial data
    set cols {"B" "C" "D" "E" "F" "G" "H" "I" "J" "K" "L" "M"}
    set months {"Jan" "Feb" "Mar" "Apr" "May" "Jun" "Jul" "Aug" "Sep" "Oct" "Nov" "Dec"}
    
    spreadsheet::set_cell "A1" "Category"
    $table set_raw_text 1 1 "Category"
    spreadsheet::set_cell "A2" "Product Sales"
    $table set_raw_text 2 1 "Product Sales"
    spreadsheet::set_cell "A3" "Services"
    $table set_raw_text 3 1 "Services"
    spreadsheet::set_cell "A4" "Licensing"
    $table set_raw_text 4 1 "Licensing"
    spreadsheet::set_cell "A5" "Subtotal Revenue"
    $table set_raw_text 5 1 "Subtotal Revenue"
    spreadsheet::set_cell "A6" "Salaries"
    $table set_raw_text 6 1 "Salaries"
    spreadsheet::set_cell "A7" "Rent"
    $table set_raw_text 7 1 "Rent"
    spreadsheet::set_cell "A8" "Utilities"
    $table set_raw_text 8 1 "Utilities"
    spreadsheet::set_cell "A9" "Marketing"
    $table set_raw_text 9 1 "Marketing"
    spreadsheet::set_cell "A10" "Subtotal Expenses"
    $table set_raw_text 10 1 "Subtotal Expenses"
    spreadsheet::set_cell "A11" "Net"
    $table set_raw_text 11 1 "Net"

    set c_idx 2
    foreach col $cols month $months {
        spreadsheet::set_cell "${col}1" $month
        $table set_raw_text 1 $c_idx $month
        
        # Revenue
        set p_sales [expr {1000 + ($c_idx - 2) * 100}]
        set services [expr {500 + ($c_idx - 2) * 50}]
        set licensing 200
        spreadsheet::set_cell "${col}2" $p_sales
        $table set_raw_text 2 $c_idx $p_sales
        spreadsheet::set_cell "${col}3" $services
        $table set_raw_text 3 $c_idx $services
        spreadsheet::set_cell "${col}4" $licensing
        $table set_raw_text 4 $c_idx $licensing
        spreadsheet::set_cell "${col}5" "=SUM(${col}2:${col}4)"
        $table set_raw_text 5 $c_idx "=SUM(${col}2:${col}4)"
        
        # Expenses
        set salaries 800
        set rent 300
        set util 100
        set marketing [expr {100 + ($c_idx - 2) * 20}]
        
        spreadsheet::set_cell "${col}6" $salaries
        $table set_raw_text 6 $c_idx $salaries
        spreadsheet::set_cell "${col}7" $rent
        $table set_raw_text 7 $c_idx $rent
        spreadsheet::set_cell "${col}8" $util
        $table set_raw_text 8 $c_idx $util
        spreadsheet::set_cell "${col}9" $marketing
        $table set_raw_text 9 $c_idx $marketing
        spreadsheet::set_cell "${col}10" "=SUM(${col}6:${col}9)"
        $table set_raw_text 10 $c_idx "=SUM(${col}6:${col}9)"
        
        spreadsheet::set_cell "${col}11" "=${col}5 - ${col}10"
        $table set_raw_text 11 $c_idx "=${col}5 - ${col}10"
        
        incr c_idx
    }
    
    recalculate_grid $table
    
    set win [gcl::window -title "Tcl Spreadsheet Engine" -width 1000 -height 400]
    set sw [gcl::scrolledWindow]
    
    set sw_ptr [$sw pointer]
    set handle [$table getHandle]
    gtk_ffi::call gtk_scrolled_window_set_child void pointer $sw_ptr pointer $handle
    
    $win add $sw
    $win show
    gcl::mainLoop
}

main
