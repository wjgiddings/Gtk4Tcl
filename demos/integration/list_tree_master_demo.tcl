#!/usr/bin/tclsh
# demos/list_tree_master_dashboard.tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- 1. Main UI Framework ---
set win [gcl::window -title "Gtk4Tcl | List & Tree Master Dashboard" -width 1100 -height 750]
$win configure -onClose { exit }

set mainBox [gcl::box -orientation horizontal -spacing 0]
$win add $mainBox

# Sidebar
set sidebar [gcl::box -orientation vertical -spacing 0 -style "box { background: #2f3640; min-width: 200px; color: white; }"]
$mainBox add $sidebar

$sidebar add [gcl::label -text "COMPONENTS" -style "label { padding: 20px 15px 10px 15px; font-weight: bold; opacity: 0.5; font-size: 0.8em; }"]

set menuList [gcl::listBox -style "
    listbox { background: transparent; }
    listbox row { padding: 12px 15px; color: #dcdde1; border-left: 4px solid transparent; transition: all 0.2s; }
    listbox row:hover { background: rgba(255,255,255,0.05); }
    listbox row:selected { background: rgba(255,255,255,0.1); color: white; border-left-color: #3498db; }
"]
$sidebar add $menuList

# Content Stack
set stack [gcl::stack -transitionType 4]
$mainBox add $stack -expand 1

# --- 2. View 1: Contacts (Premium Table) ---
set contactPage [gcl::box -orientation vertical -spacing 0]
set contactTop [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 15px; background: #f5f6fa; border-bottom: 1px solid #dcdde1; }"]
$contactTop add [gcl::label -text "<b>Contacts Dashboard</b>" -useMarkup 1 -style "label { font-size: 1.2em; color: #2c3e50; }"]
$contactTop add [gcl::box -spacing 0] -expand 1 ;# Spacer
set search [gcl::entry -placeholder "Filter contacts..." -style "entry { min-width: 250px; }"]
$contactTop add $search
$contactPage add $contactTop

set contactStore [gcl::listStore]
set contacts {
    { "Alice Johnson" "alice@corp.com" "Active" "Admin" "2m ago" }
    { "Bob Smith" "bob.s@webmail.co" "Pending" "User" "15m ago" }
    { "Charlie Davis" "charlie.d@host.net" "Inactive" "Editor" "1h ago" }
    { "Diana Prince" "diana.p@themis.io" "Active" "Admin" "Now" }
    { "Edward Norton" "ed.n@fightclub.com" "Active" "User" "3h ago" }
}
foreach c $contacts { $contactStore append $c }

proc run_contact_filter {item} {
    global contact_filter_text
    set name [lindex [gcl::_cv_get_data $item] 0]
    if {$contact_filter_text eq ""} { return 1 }
    return [string match -nocase "*$contact_filter_text*" $name]
}
set contactFilter [gcl::customFilter run_contact_filter]
set contactFilterModel [gcl::filterListModel $contactStore $contactFilter]

set contactCV [gcl::columnView -showRowSeparators 1 -style "columnview { background: white; }"]
set contactSortModel [gcl::sortListModel $contactFilterModel [$contactCV getSorter]]
set contactSel [gcl::selectionModel $contactSortModel single]
$contactCV configure -model $contactSel

$contactCV addColumn "Name" -expand 1 -sorter [gcl::stringSorter 0] -setup {
    set box [gcl::box -orientation horizontal -spacing 10]
    set icon [gcl::image -iconName "avatar-default-symbolic" -style "image { opacity: 0.5; }"]
    set name [gcl::label -style "label { font-weight: bold; }"]
    $box add $icon; $box add $name
    gcl::assets set $box [list name $name]
    return $box
} -bind {
    set name [lindex [gcl::assets %W] 1]
    $name configure -text [lindex $::gcl::v 0]
}

$contactCV addColumn "Status" -fixedWidth 100 -setup {
    return [gcl::label -style "label { border-radius: 20px; padding: 2px 10px; font-size: 0.8em; font-weight: bold; color: white; }"]
} -bind {
    set s [lindex $::gcl::v 2]
    set bg "#7f8c8d"
    if {$s eq "Active"} { set bg "#2ecc71" }
    if {$s eq "Pending"} { set bg "#f1c40f" }
    if {$s eq "Inactive"} { set bg "#e74c3c" }
    %W configure -text $s -style "label { background: $bg; }"
}

$contactCV addColumn "Last Active" -fixedWidth 120 -setup {
    return [gcl::label -style "label { opacity: 0.5; }"]
} -bind { %W configure -text [lindex $::gcl::v 4] }

set contactScroll [gcl::scrolledWindow -vexpand 1 -hexpand 1]
$contactScroll add $contactCV
$contactPage add $contactScroll -expand 1
$stack add $contactPage -name "contacts" -title "Contacts"

# --- 3. View 2: 10k Records (Stress Test) ---
set perfPage [gcl::box -orientation vertical -spacing 0]
set perfTop [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 15px; background: #f5f6fa; border-bottom: 1px solid #dcdde1; }"]
$perfTop add [gcl::label -text "<b>Performance Stress Test</b> (10,000 Records)" -useMarkup 1]
$perfPage add $perfTop

set perfStore [gcl::listStore]
for {set i 1} {$i <= 10000} {incr i} {
    $perfStore append [list $i "Automated Record #$i" [expr {int(rand()*1000)}]] "Record #$i"
}

set perfCV [gcl::columnView -showRowSeparators 1]
set perfSortModel [gcl::sortListModel $perfStore [$perfCV getSorter]]
$perfCV configure -model [gcl::selectionModel $perfSortModel single]

$perfCV addColumn "ID" -fixedWidth 80 -sorter [gcl::numericSorter 0] -setup { gcl::label -xalign 0.5 } -bind { %W configure -text [lindex $::gcl::v 0] }
$perfCV addColumn "Description" -expand 1 -sorter [gcl::nativeStringSorter] -setup { gcl::label -xalign 0 } -bind { %W configure -text [lindex $::gcl::v 1] }

set perfScroll [gcl::scrolledWindow -vexpand 1 -hexpand 1]
$perfScroll add $perfCV
$perfPage add $perfScroll -expand 1
$stack add $perfPage -name "perf" -title "10k Rows"

# --- 4. View 3: File Explorer (Tree) ---
set treePage [gcl::box -orientation vertical -spacing 0]
set treeTop [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 15px; background: #f5f6fa; border-bottom: 1px solid #dcdde1; }"]
$treeTop add [gcl::label -text "<b>System File Explorer</b>" -useMarkup 1 -style "label { color: #2c3e50; }"]
$treePage add $treeTop

set treeRoot [gcl::listStore]
$treeRoot append [list [file tail [pwd]] [pwd] 1]

proc master_tree_cb {item} {
    set d [gcl::_cv_get_data $item]; set path [lindex $d 1]; set is_dir [lindex $d 2]
    if {!$is_dir} { return 0 }
    set s [gcl::listStore]
    foreach f [lsort -dictionary [glob -nocomplain -directory $path *]] {
        $s append [list [file tail $f] $f [file isdirectory $f]]
    }
    return [$s pointer]
}

set treeModel [gcl::treeListModel $treeRoot master_tree_cb -passthrough 0]
set treeCV [gcl::columnView -model [gcl::selectionModel $treeModel single]]

$treeCV addColumn "Name" -expand 1 -setup {
    set exp [gcl::treeExpander]; set box [gcl::box -orientation horizontal -spacing 8]
    set icon [gcl::image -iconName "folder-symbolic" -style "image { opacity: 0.6; }"]
    set name [gcl::label]
    $box add $icon; $box add $name; $exp add $box
    gcl::assets set $exp [list icon $icon name $name]
    return $exp
} -bind {
    %W setRow %I; set refs [gcl::assets %W]
    set icon [lindex $refs 1]
    set name [lindex $refs 3]
    set is_dir [lindex $::gcl::v 2]
    $icon configure -iconName [expr {$is_dir ? "folder-symbolic" : "text-x-generic-symbolic"}]
    $name configure -text [lindex $::gcl::v 0]
}

set treeScroll [gcl::scrolledWindow -vexpand 1 -hexpand 1]
$treeScroll add $treeCV
$treePage add $treeScroll -expand 1
$stack add $treePage -name "files" -title "File Explorer"

# --- 5. Navigation & Sidebar Logic ---
set sidebar_items {
    { "system-users-symbolic" "Contacts" "contacts" }
    { "utilities-terminal-symbolic" "10k Records" "perf" }
    { "folder-symbolic" "File Explorer" "files" }
}

foreach item $sidebar_items {
    set row [gcl::box -orientation horizontal -spacing 12]
    $row add [gcl::image -iconName [lindex $item 0] -style "image { opacity: 0.7; }"]
    $row add [gcl::label -text [lindex $item 1] -xalign 0]
    $menuList add $row
}

set contact_filter_text ""
$search signal_connect "changed" {} {
    global contact_filter_text contactFilter
    set contact_filter_text [[lindex [info level 0] 0] get]
    gtk_ffi::call gtk_filter_changed void pointer [$contactFilter pointer] int 0
}

$menuList signal_connect "row-selected" {pointer} [subst {
    set row_idx \[gtk_ffi::call gtk_list_box_row_get_index int pointer %1\]
    if {\$row_idx == -1} return
    set page_name \[lindex \[lindex {$sidebar_items} \$row_idx\] 2\]
    $stack configure -visibleChild \$page_name
}]

# Initial selection
set first_row [gtk_ffi::call gtk_widget_get_first_child pointer pointer [$menuList pointer]]
gtk_ffi::call gtk_list_box_select_row void pointer [$menuList pointer] pointer $first_row

$win show
gcl::mainLoop
