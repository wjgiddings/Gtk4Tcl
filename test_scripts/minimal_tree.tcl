# Minimal Tree Test for Gtk4Tcl
set auto_path [linsert $auto_path 0 [file join [file dirname [info script]] ../../]]
package require Gtk4Tcl

# 1. Data Model
puts "DEBUG: Creating root store..."
set root [gcl::listStore]
$root append {Engineering dept}
$root append {Sales dept}

proc expander {item} {
    set data [gcl::_cv_get_data $item]
    set name [lindex $data 0]
    if {$name ne "Engineering"} { return 0 }
    
    set sub [gcl::listStore]
    $sub append {Frontend team}
    $sub append {Backend team}
    return [$sub pointer]
}

puts "DEBUG: Creating tree model..."
set tree_model [gcl::treeListModel $root expander -autoexpand 1]
set selection [gcl::selectionModel $tree_model single]

# 2. UI
puts "DEBUG: Creating window..."
set win [gcl::window -title "Minimal Tree Test" -defaultSize {400 300}]
set scr [gcl::scrolledWindow -hexpand 1 -vexpand 1]
set cv [gcl::columnView -model $selection -hexpand 1 -vexpand 1]

$cv addColumn "Hierarchy" -expand 1 -setup {
    set exp [gcl::treeExpander]
    $exp configure -child [gcl::label -align left]
    return $exp
} -bind {
    set exp %w
    set lbl [$exp child]
    set data %v
    
    # Debug print to terminal
    puts "BINDING: $data"
    
    $lbl configure -text [lindex $data 0]
    
    # Link to row for expansion
    set item_obj [gtk_ffi::call gtk_list_item_get_item pointer pointer %i]
    $exp configure -listRow $item_obj
}

$scr add $cv
$win add $scr
$win show

puts "Model Size: [gtk_ffi::call g_list_model_get_n_items int pointer [$tree_model pointer]]"

gcl::mainLoop
