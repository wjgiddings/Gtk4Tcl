#!/usr/bin/env tclsh
# Gtk4Tcl Master List & Tree Demo (Refactored)
# Demonstrates advanced data binding, hierarchy, and multimedia dashboard.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic (Catppuccin Macchiato inspired) ---
set css {
    /* Main Theme */
    window { background: #24273a; color: #cad3f5; }
    .sidebar { background: #1e2030; border-right: 1px solid #363a4f; min-width: 200px; }
    .main-content { background: #24273a; padding: 20px; }
    
    /* Navigation Sidebar */
    .nav-row { padding: 12px 15px; border-radius: 8px; margin: 2px 8px; transition: all 0.2s; color: #b8c0e0; }
    .nav-row:hover { background: rgba(255,255,255,0.05); }
    .nav-row:selected { background: #8aadf4; color: #181926; font-weight: bold; }
    
    /* Headers & Labels */
    .header-text { font-family: "Outfit", "Inter", sans-serif; font-size: 24px; font-weight: 700; color: #8aadf4; margin-bottom: 20px; }
    .section-title { font-size: 14px; font-weight: bold; color: #ed8796; opacity: 0.8; margin: 15px 15px 5px 15px; }
    
    /* ColumnView & ListBox Styling */
    columnview { background: #1e2030; border-radius: 12px; border: 1px solid #363a4f; }
    columnview row { border-bottom: 1px solid rgba(255,255,255,0.02); }
    columnview row:selected { background: rgba(138, 173, 244, 0.15); }
    
    /* Dashboard Cards */
    .dashboard-card { background: #363a4f; border-radius: 16px; padding: 20px; margin-bottom: 20px; }
    .viz-bar { background: #f5bde6; border-radius: 4px; }
    .viz-bar-alt { background: #8bd5ca; border-radius: 4px; }
    
    /* Buttons */
    button { border-radius: 8px; padding: 8px 16px; font-weight: bold; transition: all 0.2s; }
    button.suggested-action { background: #8aadf4; color: #181926; }
    button.suggested-action:hover { background: #b7bdf8; }
}

# --- Data Models ---

# 1. Organization Hierarchy
set tree_root [gcl::listStore]
$tree_root append {"Engineering" "dept"}
$tree_root append {"Sales" "dept"}
$tree_root append {"Marketing" "dept"}

proc expand_org {item} {
    set data [gcl::_cv_get_data $item]
    lassign $data name type
    
    if {$type eq "dept"} {
        set sub [gcl::listStore]
        if {$name eq "Engineering"} {
            $sub append {"Frontend Team" "team"}
            $sub append {"Backend Team" "team"}
        } elseif {$name eq "Sales"} {
            $sub append {"Direct Sales" "team"}
            $sub append {"Channel Sales" "team"}
        }
        return [$sub pointer]
    }
    
    if {$type eq "team"} {
        set sub [gcl::listStore]
        $sub append {"Alice (Lead)" "employee"}
        $sub append {"Bob" "employee"}
        return [$sub pointer]
    }
    return 0
}

set org_model [gcl::treeListModel $tree_root expand_org -autoexpand 1]
set org_selection [gcl::selectionModel $org_model single]

# 2. File System Model (Simulated)
set file_root [gcl::listStore]
$file_root append [list [file normalize .] "dir"]

proc expand_fs {item} {
    set data [gcl::_cv_get_data $item]
    lassign $data path type
    
    if {$type eq "dir"} {
        set sub [gcl::listStore]
        foreach f [lsort -dictionary [glob -nocomplain -directory $path *]] {
            set ftype [expr {[file isdirectory $f] ? "dir" : "file"}]
            $sub append [list $f $ftype]
        }
        return [$sub pointer]
    }
    return 0
}

set fs_model [gcl::treeListModel $file_root expand_fs]
set fs_selection [gcl::selectionModel $fs_model single]

# --- UI Setup ---

set win [gcl::window -title "List Tree Master" -defaultSize {1000 750}]
gcl::css set $win -data $css

set root_box [gcl::box -orientation horizontal]
$win add $root_box

# --- Sidebar Navigation ---
set sidebar [gcl::box -orientation vertical -classes "sidebar"]
$root_box add $sidebar

$sidebar add [gcl::label -text "GTK4TCL MASTER" -classes "section-title"]
set nav_list [gcl::listBox -classes "nav-list"]
$sidebar add $nav_list

set nav_items {
    { "Organization" "system-users-symbolic" "org" }
    { "File Browser" "folder-symbolic" "files" }
}

foreach item $nav_items {
    lassign $item title icon name
    set row [gcl::box -orientation horizontal -spacing 12 -classes "nav-row"]
    $row add [gcl::image -iconName $icon]
    $row add [gcl::label -text $title]
    $nav_list add $row
}

# --- Main Content Stack ---
set stack [gcl::stack -transitionType "slide-left-right"]
$root_box add $stack -expand 1 -fill 1

# Page 1: Organization
set page1 [gcl::box -orientation vertical -spacing 10 -classes "main-content"]
$page1 add [gcl::label -text "Company Hierarchy" -classes "header-text"]
set scr1 [gcl::scrolledWindow -hexpand 1 -vexpand 1]
set cv1 [gcl::columnView -model $org_selection -hexpand 1 -vexpand 1]
$cv1 addColumn "Entity" -expand 1 -setup {
    set box [gcl::box -orientation horizontal -spacing 8]
    set img [gcl::image -iconName "folder-symbolic"]
    set lbl [gcl::label -align left]
    set exp [gcl::treeExpander -child $box]
    $box add $img
    $box add $lbl
    gcl::assets set $exp [list img $img lbl $lbl]
    return $exp
} -bind {
    lassign [gcl::assets %W] _ img _ lbl
    lassign {%v} name type
    $lbl configure -text $name
    ::switch -- $type {
        dept { $img configure -iconName "system-users-symbolic" }
        team { $img configure -iconName "folder-remote-symbolic" }
        employee { $img configure -iconName "avatar-default-symbolic" }
    }
    %W configure -listRow %I
}
$scr1 add $cv1
$page1 add $scr1
$stack add $page1 -name "org"

# Page 2: Files
set page2 [gcl::box -orientation vertical -spacing 10 -classes "main-content"]
$page2 add [gcl::label -text "Project Explorer" -classes "header-text"]
set scr2 [gcl::scrolledWindow -hexpand 1 -vexpand 1]
set cv2 [gcl::columnView -model $fs_selection -hexpand 1 -vexpand 1]
$cv2 addColumn "Path" -expand 1 -setup {
    set box [gcl::box -orientation horizontal -spacing 8]
    set img [gcl::image -iconName "text-x-generic-symbolic"]
    set lbl [gcl::label -align left]
    set exp [gcl::treeExpander -child $box]
    $box add $img
    $box add $lbl
    gcl::assets set $exp [list img $img lbl $lbl]
    return $exp
} -bind {
    lassign [gcl::assets %W] _ img _ lbl
    lassign {%v} path type
    $lbl configure -text [file tail $path]
    $img configure -iconName [expr {$type eq "dir" ? "folder-symbolic" : "text-x-generic-symbolic"}]
    %W configure -listRow %I
}
$scr2 add $cv2
$page2 add $scr2
$stack add $page2 -name "files"


# --- Interactivity ---
$nav_list signal_connect "row-selected" {pointer} [subst -nocommands {
    set row %1
    if {\$row == 0} return
    set idx [gtk_ffi::call gtk_list_box_row_get_index int pointer \$row]
    set name [lindex {$nav_items} \$idx 2]
    $stack configure -visibleChild \$name
}]

# Select first item
set first_row [gtk_ffi::call gtk_widget_get_first_child pointer pointer [$nav_list pointer]]
if {$first_row != 0} { gtk_ffi::call gtk_list_box_select_row void pointer [$nav_list pointer] pointer $first_row }

$win show
gcl::mainLoop
