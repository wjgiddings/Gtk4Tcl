#!/usr/bin/tclsh
# demos/performance_sorter_demo.tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Gtk4Tcl | 10k Record Performance Demo" -width 900 -height 600]
$win configure -onClose { exit }

set mainBox [gcl::box -orientation vertical -spacing 0]
$win add $mainBox

# Status Area
set toolBar [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 10px; background: #2c3e50; color: white; }"]
$mainBox add $toolBar
$toolBar add [gcl::label -text "<b>Dataset Size:</b> 10,000 Records" -useMarkup 1]
set timeLbl [gcl::label -text "Ready"]
$toolBar add $timeLbl

# --- 1. Data Generation ---
set store [gcl::listStore]
set names {Alice Bob Charlie Diana Edward Fiona George Hannah Ivan Julia Kevin Laura Mike Nina Oscar Paula Quinn Ryan Sarah Tom Ursula Victor Wendy Xander York Zara}
set roles {Admin User Editor Manager Guest Lead Developer Designer}

set start [clock milliseconds]
for {set i 1} {$i <= 10000} {incr i} {
    set name "[lindex $names [expr {int(rand()*[llength $names])}]] [lindex $names [expr {int(rand()*[llength $names])}]]"
    set role [lindex $roles [expr {int(rand()*[llength $roles])}]]
    set score [expr {int(rand()*10000)}]
    set data [list $i $name $role $score]
    # We pass the 'name' as the native sort key for high-speed native sorting
    $store append $data $name
}
set end [clock milliseconds]
$timeLbl configure -text "Loaded in [expr {$end - $start}]ms"

# --- 2. Model View Stack ---
set cv [gcl::columnView -showRowSeparators 1 -reorderable 1 -style "columnview { background: white; }"]
set sortModel [gcl::sortListModel $store [$cv getSorter]]
set sel [gcl::selectionModel $sortModel single]
$cv configure -model $sel

# --- 3. Columns ---

# Column 1: ID (Tcl Custom Sorter)
$cv addColumn "ID" -fixedWidth 80 -sorter [gcl::numericSorter 0] -setup {
    return [gcl::label -xalign 0.5 -style "label { color: #888; font-family: monospace; }"]
} -bind { %W configure -text [lindex %v 0] }

# Column 2: Name (NATIVE SORTER - ZERO OVERHEAD)
$cv addColumn "Name (Native Sort)" -expand 1 -sorter [gcl::nativeStringSorter] -setup {
    return [gcl::label -xalign 0 -style "label { font-weight: bold; }"]
} -bind { %W configure -text [lindex %v 1] }

# Column 3: Role (Tcl String Sorter)
$cv addColumn "Role" -fixedWidth 120 -sorter [gcl::stringSorter 2] -setup {
    return [gcl::label -xalign 0.5]
} -bind { %W configure -text [lindex %v 2] }

# Column 4: Score (Tcl Numeric Sorter)
$cv addColumn "Score" -fixedWidth 100 -sorter [gcl::numericSorter 3] -setup {
    return [gcl::label -xalign 1]
} -bind { %W configure -text [lindex %v 3] }

set scroll [gcl::scrolledWindow -vexpand 1]
$scroll add $cv
$mainBox add $scroll

$win show
gcl::mainLoop
