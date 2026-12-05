#!/usr/bin/tclsh
# demos/integration/file_explorer_demo.tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl | Hierarchical File Explorer" -width 600 -height 700]
$win configure -onClose { exit }

set mainBox [gcl::box -orientation vertical -spacing 0]
$win add $mainBox

# Header
set header [gcl::box -orientation vertical -spacing 5 -style "box { padding: 20px; background: linear-gradient(135deg, #1e293b 0%, #0f172a 100%); color: white; border-bottom: 1px solid #334155; }"]
$header add [gcl::label -text "<b>GCL File Explorer</b>" -useMarkup 1 -style "label { font-size: 1.6em; font-family: 'Outfit', sans-serif; letter-spacing: -0.5px; }"]
$header add [gcl::label -text "Browsing local filesystem" -opacity 0.6 -style "label { font-size: 0.9em; }"]
$mainBox add $header

# --- Tree Logic ---

set rootStore [gcl::listStore]
set startDir [pwd]
$rootStore append [list [file tail $startDir] $startDir 1]

proc create_child_model {item_ptr} {
    set data [gcl::_cv_get_data $item_ptr]
    set path [lindex $data 1]
    set is_dir [lindex $data 2]
    if {!$is_dir} { return 0 }
    set store [gcl::listStore]
    set files [lsort -dictionary [glob -nocomplain -directory $path *]]
    foreach f $files {
        set name [file tail $f]
        set is_sub_dir [file isdirectory $f]
        $store append [list $name $f $is_sub_dir]
    }
    return [$store pointer]
}

# passthrough 0 (default): items from the model are GtkTreeListRow objects.
# The treeExpander needs a real GtkTreeListRow to manage expand/collapse.
set treeModel [gcl::treeListModel $rootStore create_child_model -passthrough 0]
set sel [gcl::selectionModel $treeModel single]

# Click handler: get widget from the gesture, then get its bound row
proc gcl::_expander_click_cb {gesture_ptr n_press x y} {
    set exp_ptr [gtk_ffi::call gtk_event_controller_get_widget pointer pointer $gesture_ptr]
    set row [gtk_ffi::call gtk_tree_expander_get_list_row pointer pointer $exp_ptr]
    if {$row != 0} {
        set is_expandable [gtk_ffi::call gtk_tree_list_row_is_expandable int pointer $row]
        if {$is_expandable} {
            set expanded [gtk_ffi::call gtk_tree_list_row_get_expanded int pointer $row]
            gtk_ffi::call gtk_tree_list_row_set_expanded void pointer $row int [expr {!$expanded}]
        }
    }
}

set cv [gcl::columnView -model $sel -showRowSeparators 0 -style "
    columnview { background: #0f172a; color: #f8fafc; }
    columnview row { padding: 4px; border-bottom: 1px solid #1e293b; }
    columnview row:hover { background: #1e293b; }
    columnview row:selected { background: #334155; }
    columnview header { background: #1e293b; color: #94a3b8; padding: 10px; font-weight: bold; border-bottom: 2px solid #334155; }
"]

# First Column: Name with Expander
$cv addColumn "Name" -expand 1 -setup {
    set exp [gcl::treeExpander]
    set box [gcl::box -orientation horizontal -spacing 5]
    set icon [gcl::image -iconName "folder-symbolic"]
    set name [gcl::label -text "File" -hexpand 1 -xalign 0]
    $box add $icon
    $box add $name
    $exp add $box

    # Attach a CAPTURE-phase gesture so clicks reach us before the expander's own handler
    set exp_ptr [gcl::get_ptr $exp]
    set gesture [gtk_ffi::call gtk_gesture_click_new pointer]
    gtk_ffi::call gtk_event_controller_set_propagation_phase void pointer $gesture int 1
    gtk_ffi::call gtk_widget_add_controller void pointer $exp_ptr pointer $gesture
    gtk_ffi::signal_connect $gesture "pressed" {int double double} \
        [list gcl::_expander_click_cb $gesture]

    gcl::assets set $exp [list icon $icon name $name]
    return $exp
} -bind {
    # With passthrough=0, %1 IS the GtkTreeListRow — exactly what setRow needs
    %W setRow %1

    set refs [gcl::assets get %W]
    set icon [lindex $refs 1]
    set name  [lindex $refs 3]

    # %v is already unwrapped by _cv_get_data: {filename path is_dir}
    set is_dir [lindex %v 2]
    $name configure -text [lindex %v 0]
    if {$is_dir} {
        $icon configure -iconName "folder-symbolic" -style "image { color: #f59e0b; }"
    } else {
        $icon configure -iconName "text-x-generic-symbolic" -style "image { color: #94a3b8; }"
    }
}

# Second Column: Type
$cv addColumn "Type" -fixedWidth 100 -setup {
    return [gcl::label -style "label { opacity: 0.5; font-size: 0.9em; }"]
} -bind {
    set is_dir [lindex %v 2]
    if {$is_dir} {
        %W configure -text "Folder"
    } else {
        %W configure -text [string range [file extension [lindex %v 1]] 1 end]
    }
}

set scroll [gcl::scrolledWindow -vexpand 1]
$scroll add $cv
$mainBox add $scroll

$win show
gcl::mainLoop
