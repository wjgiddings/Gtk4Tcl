# gridview_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

# Data model: A list of colors and names
set items {
    {Red #ff0000} {Green #00ff00} {Blue #0000ff}
    {Yellow #ffff00} {Cyan #00ffff} {Magenta #ff00ff}
    {Orange #ffa500} {Purple #800080} {Brown #a52a2a}
    {Pink #ffc0cb} {Lime #00ff00} {Teal #008080}
    {Indigo #4b0082} {Violet #ee82ee} {Gold #ffd700}
    {Silver #c0c0c0} {Gray #808080} {Black #000000}
}

# Create a StringList model for the indices
set model [gcl::stringList {}]
for {set i 0} {$i < [llength $items]} {incr i} {
    $model append $i
}

# Create the main window
set win [gcl::window -title "Gtk4Tcl GridView Demo" -defaultSize {600 400}]

set box [gcl::box -orientation vertical -spacing 10 -margin 10]
$win configure -child $box

# Controls for GridView properties
set controls [gcl::box -orientation horizontal -spacing 10]
$box add $controls

$controls add [gcl::label -text "Max Columns:"]
set max_spin [gcl::spinButton -from 1 -to 10 -value 4 -onChanged {
    grv1 configure -maxColumns [%W get]
}]
$controls add $max_spin

$controls add [gcl::label -text "Min Columns:"]
set min_spin [gcl::spinButton -from 1 -to 10 -value 2 -onChanged {
    grv1 configure -minColumns [%W get]
}]
$controls add $min_spin

set rubber_check [gcl::checkButton -label "Enable Rubberband" -active 1 -onToggled {
    grv1 configure -enableRubberband [%W cget -active]
}]
$controls add $rubber_check

# The GridView
set sw [gcl::scrolledWindow -vexpand 1 -hexpand 1 -style "scrolledwindow { background: #222; border-radius: 8px; }"]
$box add $sw

# Note: GtkGridView needs a MultiSelection for rubberband to work properly if we want to select multiple items.
set multi [gcl::multiSelection $model]

set grv1 [gcl::gridView -model $multi -maxColumns 4 -minColumns 2 -enableRubberband 1]
$sw configure -child $grv1

# Factory scripts
set setup {
    # This runs once per GtkListItem created
    set frame [gcl::box -orientation vertical -spacing 5 -style "box { padding: 10px; border: 1px solid #444; border-radius: 5px; margin: 5px; background: #333; transition: background 0.2s; } box:hover { background: #444; }"]
    
    set color_box [gcl::box -widthRequest 80 -heightRequest 80 -style "box { border-radius: 4px; }"]
    set label [gcl::label -style "label { color: #fff; font-weight: bold; }"]
    
    $frame add $color_box
    $frame add $label
    
    # Return the root widget and a dict of components
    return [list $frame [dict create cbox $color_box lbl $label]]
}

set bind {
    # This runs when a listItem is bound to a data item
    # %v is the data (the index from our stringList)
    # %k is the components dict
    global items
    set idx %v
    lassign [lindex $items $idx] name color
    
    set cbox [dict get %k cbox]
    set lbl [dict get %k lbl]
    
    $cbox configure -style "box { background-color: $color; border-radius: 4px; }"
    $lbl configure -text $name
}

set teardown {
    # This runs when a listItem is destroyed or recycled
    # puts "Tearing down item %i"
}

$grv1 setFactory -setup $setup -bind $bind -teardown $teardown

$win show
gcl::mainLoop
