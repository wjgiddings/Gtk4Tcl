package require Gtk4Tcl
gcl::init

set myVar "Initial Value"

set win [gcl::window -title "Entry Variable Test"]
set box [gcl::vBox]
$win add $box

set ent [gcl::entry -variable myVar]
$box add $ent

set lbl [gcl::label -text "Variable Value: $myVar"]
$box add $lbl

# Trace myVar to update label
proc update_lbl {args} {
    global myVar lbl
    $lbl configure -text "Variable Value: $myVar"
}
trace add variable myVar write update_lbl

set btn [gcl::button -text "Change Variable in Tcl" -onClicked {
    set ::myVar "Changed in Tcl!"
}]
$box add $btn

$win show
gcl::mainLoop
