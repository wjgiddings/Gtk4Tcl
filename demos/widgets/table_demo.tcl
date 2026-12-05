#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 "/home/wjgiddings"]
package require Gtk4Tcl

# Load our module
# (GtkTable is now part of Gtk4Tcl core)

# ------------------------------------------------------------------------
# HTML Parser to GtkTable (Robust Regex)
# ------------------------------------------------------------------------
proc parse_table {table_obj html_string} {
    # Isolate the table contents by removing newlines and redundant spaces
    regsub -all {\s+} $html_string " " html_string
    
    set start 0
    # Find all TRs
    while {[regexp -start $start -indices -nocase {<tr([^>]*)>((?:(?!</tr>).)*)</tr>} $html_string match tr_attr_idx tr_inner_idx]} {
        set tr_inner [string range $html_string {*}$tr_inner_idx]
        set start [lindex $match 1]
        
        set row_obj [$table_obj addRow]
        
        # Find all TD/THs in this TR
        set cstart 0
        while {[regexp -start $cstart -indices -nocase {<(td|th)([^>]*)>((?:(?!</(?:td|th)>).)*)</(?:td|th)>} $tr_inner cmatch tag_idx attr_idx inner_idx]} {
            set tag [string tolower [string range $tr_inner {*}$tag_idx]]
            set attrs [string range $tr_inner {*}$attr_idx]
            set inner [string range $tr_inner {*}$inner_idx]
            set cstart [lindex $cmatch 1]
            
            set colspan 1
            if {[regexp -nocase {colspan\s*=\s*['"]?([0-9]+)['"]?} $attrs -> cs]} {
                set colspan $cs
            }
            
            set bgcolor ""
            if {[regexp -nocase {bgcolor\s*=\s*['"]?([^'"\s>]+)['"]?} $attrs -> bg]} {
                set bgcolor $bg
            }
            
            set image ""
            if {[regexp -nocase {<img[^>]+src\s*=\s*['"]?([^'"\s>]+)['"]?} $inner -> src]} {
                set image $src
                $row_obj addCell -image $image -colspan $colspan -background $bgcolor
            } else {
                set clean_inner [string trim $inner]
                if {$tag eq "th"} {
                    set clean_inner "<b>$clean_inner</b>"
                }
                set clean_inner "<span size=\"x-large\">$clean_inner</span>"
                $row_obj addCell -text $clean_inner -colspan $colspan -background $bgcolor
            }
        }
    }
}

proc on_promote_jane {table img_path new_img_path} {
    puts "Promote Jane clicked!"
    $table setMarkup 3 1 "<span size=\"x-large\"><b>Jane Smith-Doe</b></span>"
    $table setMarkup 3 2 "<span size=\"x-large\"><big>VP of Marketing</big></span>"
    $table setImage 3 0 $new_img_path
    puts "Update applied!"
}

proc on_cell_selected {table row col} {
    puts "Cell selected: Row $row, Col $col"
}

proc on_clear_table {table} {
    puts "Clearing data rows (leaving headers intact)..."
    $table clear
}

proc on_remove_john {table} {
    puts "Removing John Doe (Row 2)..."
    $table removeRow 2
}

proc main {} {
    # Initialize GTK application
    gcl::init
    
    # 1. Instantiate our widget
    set table [gcl::table new -border 1 -cellpadding 16 -onCellSelected on_cell_selected]
    
    set img_path [file normalize [file join [file dirname [info script]] "../assets/dashboard_logo_original_cropped.png"]]
    
    # 2. Define our HTML snippet
    set html_data "
        <table border=\"1\">
            <tr bgcolor=\"#2c3e50\">
                <th colspan=\"3\"><span color=\"#ffffff\">Employee Directory</span></th>
            </tr>
            <tr bgcolor=\"#ecf0f1\">
                <th><span color=\"#34495e\">Avatar</span></th>
                <th><span color=\"#34495e\">Name</span></th>
                <th><span color=\"#34495e\">Role</span></th>
            </tr>
            <tr bgcolor=\"#ffffff\">
                <td bgcolor=\"#f8f9fa\"><img src=\"$img_path\" /></td>
                <td><b>John Doe</b>\n<i><small><span color=\"#7f8c8d\">Senior Dev</span></small></i></td>
                <td bgcolor=\"#e8f4f8\"><b>Engineering</b></td>
            </tr>
            <tr bgcolor=\"#ffffff\">
                <td bgcolor=\"#f8f9fa\"><img src=\"$img_path\" /></td>
                <td>Jane Smith</td>
                <td bgcolor=\"#f9f0f6\"><b>Marketing</b></td>
            </tr>
            <tr bgcolor=\"#fff9c4\">
                <td colspan=\"2\"><span color=\"#d35400\"><i>Company wide meeting at 3 PM</i></span></td>
                <td><tt><b>Room A</b></tt></td>
            </tr>
        </table>
    "
    
    puts "Parsing HTML and populating GtkTable..."
    
    # 3. Parse the HTML and populate the table
    parse_table $table $html_data
    $table setHeaderRows 2
    
    # 4. Display it
    set win [gcl::window -title "HTML Table Parser Demo" -width 600 -height 400]
    set sw [gcl::scrolledWindow]
    
    set sw_ptr [$sw pointer]
    set handle [$table getHandle]
    gtk_ffi::call gtk_scrolled_window_set_child void pointer $sw_ptr pointer $handle
    
    set box [gcl::box -orientation vertical -spacing 5]
    $box add $sw -expand 1 -fill 1
    
    set new_img_path [file normalize [file join [file dirname [info script]] "../assets/sample_logo.png"]]
    set btn_jane [gcl::button -text "Promote Jane (Test setMarkup & setImage)" -onClicked [list on_promote_jane $table $img_path $new_img_path]]
    set btn_remove [gcl::button -text "Remove John Doe (Test removeRow)" -onClicked [list on_remove_john $table]]
    set btn_clear [gcl::button -text "Clear Data Rows (Test clear preserving headers)" -onClicked [list on_clear_table $table]]
    
    $box add $btn_jane
    $box add $btn_remove
    $box add $btn_clear
    $win add $box
    
    $win show
    gcl::mainLoop
}

main
