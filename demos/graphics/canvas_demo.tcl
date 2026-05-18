set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# Main Window
set win [gcl::window -title "Gtk4Tcl Canvas Demo" -width 600 -height 500]
$win signal_connect "close-request" {} { exit }

set box [gcl::box -orientation vertical -spacing 10]
$win add $box

# Toolbar
set tb [gcl::box -orientation horizontal -spacing 5]
$box add $tb

set btn_clear [gcl::button -label "Clear"]
$tb add $btn_clear

set btn_rect [gcl::button -label "Add Rectangle"]
$tb add $btn_rect

set btn_oval [gcl::button -label "Add Oval"]
$tb add $btn_oval

set btn_line [gcl::button -label "Add Line"]
$tb add $btn_line

set btn_text [gcl::button -label "Add Text"]
$tb add $btn_text


# Canvas
set cv [gcl::canvas]
$box add $cv -expand 1 -fill 1

# Initial items
set r1 [$cv create rect {50 50 150 150} -fill "#0000FF" -outline "black" -width 2.0 -tags "shape"]
set o1 [$cv create oval {200 50 300 150} -fill "red" -outline "yellow" -width 3.0 -tags "shape"]
set l1 [$cv create line {50 200 300 300} -outline "green" -width 5.0 -tags "line"]
set p1 [$cv create polygon {350 200 450 200 400 300} -fill "#FFA500" -outline "black" -tags "shape"]

set tx [$cv create text {100 100} -text "ABC" -font "Serif Bold 24" -outline "black"]


# Text and Image
set t1 [$cv create text {50 350} -text "Gtk4Tcl Canvas" -font "Sans Bold 24" -outline "white"]
# set i1 [$cv create image {400 50} -image "path/to/image.png" -tags "icon"]

# Interactivity with Tags
$cv bind "shape" motion {
    %W itemconfigure %id -fill "yellow"
}

$cv bind "icon" pressed {
    %W move %id 10 10
}

$cv bind $t1 pressed {
    puts "Clicked text: [%W itemcget %id -text]"
}

# Button actions
$btn_clear signal_connect "clicked" {} {
    $cv delete all
}


set clr [list red orange yellow green blue indigo violet]

$btn_rect signal_connect "clicked" {} {
    set x [expr {rand()*400}]
    set y [expr {rand()*300}]

    set fill [lindex $clr [expr {int(rand() * 8)}]]
    set outline [lindex $clr [expr {int(rand() * 8)}]]
  
    set fill [lindex $clr [expr {int(rand() * 8)}]]
    set outline [lindex $clr [expr {int(rand() * 8)}]]   

    $cv create rect [list $x $y [expr {$x+50}] [expr {$y+50}]] -fill $fill -outline $outline -width 0.2 -tags "shape"
}



$btn_oval signal_connect "clicked" {} {
    set x [expr {rand()*800}]
    set y [expr {rand()*400}]
    set r [expr  {rand()*50}]
    
    set fill [lindex $clr [expr {int(rand() * 8)}]]
    set outline [lindex $clr [expr {int(rand() * 8)}]]
     
    $cv create oval [list $x $y [expr {$x+$r}] [expr {$y+$r}]]  -fill $fill -outline $outline -width 0.1 -tags "shape"

}

$btn_line signal_connect "clicked" {} {
    set x1 [expr {rand()*800}]
    set y1 [expr {rand()*400}]
    set x2 [expr {rand()*800}]
    set y2 [expr {rand()*400}]

    set fill [lindex $clr [expr {int(rand() * 8)}]]
    set outline [lindex $clr [expr {int(rand() * 8)}]]
     
	$cv create line [list $x1 $y1 $x2 $y2] -outline $outline -fill $fill -width 5.0 -tags "line"

}

$btn_text signal_connect "clicked" {} {
    set x1 [expr {rand()*800}]
    set y1 [expr {rand()*400}]
	set h  [expr {rand()*60}]
	set h [expr $h+5]

    set outline [lindex $clr [expr {int(rand() * 8)}]]
	set fill [lindex $clr [expr {int(rand() * 8)}]]
     
	[$cv create text [list $x1 $y1] -text "ABC" -font "Serif Bold $h" -fill $fill -outline $outline]

}


$win show
gcl::mainLoop
