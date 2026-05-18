#!/usr/bin/tclsh
# demos/file_explorer_demo.tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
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

# 1. Root Model (Starting at the current directory)
set rootStore [gcl::listStore]
set startDir [pwd]
$rootStore append [list [file tail $startDir] $startDir 1]

# 2. Tree Create Function
# This proc is called when a row is expanded. 
# It must return a GListModel pointer for the children.
proc create_child_model {item_ptr} {
    set data [gcl::_cv_get_data $item_ptr]
    set path [lindex $data 1]
    set is_dir [lindex $data 2]
    
    if {!$is_dir} { return 0 }
    
    # Create a new store for this directory
    set store [gcl::listStore]
    set files [lsort -dictionary [glob -nocomplain -directory $path *]]
    foreach f $files {
        set name [file tail $f]
        set is_sub_dir [file isdirectory $f]
        $store append [list $name $f $is_sub_dir]
    }
    
    # Return the raw pointer. GtkTreeListModel will take ownership.
    return [$store pointer]
}

# 3. Create the Tree Model
set treeModel [gcl::treeListModel $rootStore create_child_model -passthrough 1]
set sel [gcl::selectionModel $treeModel single]

# --- UI View ---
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
    set icon [gcl::label -text "📁"]
    set name [gcl::label -text "File"]
    $box add $icon
    $box add $name
    $exp add $box
    # Store references for binding
    gcl::assets set $exp [list icon $icon name $name]
    return $exp
} -bind {
    # %1 is the GtkTreeListRow
    # %v is the data: {name path is_dir}
    
    # Bind the expander to the row state
    %W setRow %1
    
    set refs [gcl::assets get %W]
    set icon [lindex $refs 1]
    set name [lindex $refs 3]
    
    set is_dir [lindex %v 2]
    $name configure -text [lindex %v 0]
    if {$is_dir} {
        $icon configure -text "📁" -style "label { color: #f59e0b; font-size: 1.1em; }"
    } else {
        $icon configure -text "📄" -style "label { color: #94a3b8; font-size: 1.1em; }"
    }
}

# Second Column: Type/Size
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
