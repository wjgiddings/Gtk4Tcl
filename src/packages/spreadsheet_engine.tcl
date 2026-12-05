package provide spreadsheet_engine 1.0

namespace eval spreadsheet {
    variable cells
    array set cells {}

    # Helper: Convert col index (1-based GTK logical col) to letter (A, B, C...)
    proc col_to_letter {col_idx} {
        # 1 -> A, 2 -> B, etc.
        return [format "%c" [expr {65 + $col_idx - 1}]]
    }
    
    # Helper: Convert row index (1-based GTK logical row) to number
    proc row_to_num {row_idx} {
        return $row_idx
    }
    
    # Generate ID like A1, B2
    proc get_id {row_idx col_idx} {
        return "[col_to_letter $col_idx][row_to_num $row_idx]"
    }

    # Set a cell's raw value
    proc set_cell {id value} {
        variable cells
        set id [string toupper $id]
        set cells($id) $value
    }

    # Expand a range like A1:C3 into a list of cells
    proc expand_range {start end} {
        regexp {([A-Z]+)([0-9]+)} $start -> start_col start_row
        regexp {([A-Z]+)([0-9]+)} $end -> end_col end_row
        
        scan $start_col %c start_c
        scan $end_col %c end_c
        
        set cells {}
        set r_step [expr {$start_row <= $end_row ? 1 : -1}]
        set c_step [expr {$start_c <= $end_c ? 1 : -1}]
        
        for {set c $start_c} {[expr {$c_step > 0 ? $c <= $end_c : $c >= $end_c}]} {incr c $c_step} {
            set col_letter [format %c $c]
            for {set r $start_row} {[expr {$r_step > 0 ? $r <= $end_row : $r >= $end_row}]} {incr r $r_step} {
                lappend cells "${col_letter}${r}"
            }
        }
        return $cells
    }

    # Evaluate a cell's formula and return the calculated result
    proc eval_cell {id {visited {}}} {
        variable cells
        set id [string toupper $id]

        if {$id in $visited} {
            return "#ERR:CIRCULAR!"
        }

        if {![info exists cells($id)]} {
            return ""
        }

        set raw_value $cells($id)

        if {[string index $raw_value 0] ne "="} {
            return $raw_value
        }

        set formula [string range $raw_value 1 end]
        
        # Pre-process range functions like SUM(A1:C3)
        while {[regexp -nocase -indices {(sum|average)\(([a-z]+[0-9]+):([a-z]+[0-9]+)\)} $formula match func_idx start_idx end_idx]} {
            set func [string tolower [string range $formula {*}$func_idx]]
            set start_ref [string toupper [string range $formula {*}$start_idx]]
            set end_ref [string toupper [string range $formula {*}$end_idx]]
            
            set range_cells [expand_range $start_ref $end_ref]
            if {[llength $range_cells] == 0} {
                set replacement "0"
            } else {
                set sum_expr "([join $range_cells {+}])"
                if {$func eq "sum"} {
                    set replacement $sum_expr
                } elseif {$func eq "average"} {
                    set replacement "($sum_expr / double([llength $range_cells]))"
                }
            }
            set formula [string replace $formula {*}$match $replacement]
        }

        set cell_refs [regexp -all -inline {[A-Z]+[0-9]+} [string toupper $formula]]
        
        set computed_formula $formula
        lappend visited $id

        foreach ref $cell_refs {
            set ref_val [eval_cell $ref $visited]
            if {$ref_val eq ""} { set ref_val 0 }
            if {[string match "#ERR*" $ref_val]} {
                return $ref_val
            }
            regsub -all "\\y$ref\\y" $computed_formula $ref_val computed_formula
        }

        if {[catch {expr $computed_formula} result]} {
            return "#ERR:MATH!"
        }

        return $result
    }
}
