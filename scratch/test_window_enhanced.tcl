package require Gtk4Tcl
gcl::init

set width 400

set win1 [gcl::window -title "Main Window" -width $width -height 300]
set box [gcl::vBox]
$win1 add $box

set btn_max [gcl::button -text "Maximize" -onClicked { $win1 maximize }]
set btn_unmax [gcl::button -text "Unmaximize" -onClicked { $win1 unmaximize }]
set btn_full [gcl::button -text "Toggle Fullscreen" -onClicked { 
    set is_full [$win1 cget -fullscreen]
    $win1 configure -fullscreen [expr {!$is_full}]
}]
set btn_beep [gcl::button -text "Beep" -onClicked { $win1 beep }]
set btn_min [gcl::button -text "Minimize" -onClicked { $win1 minimize }]

set btn_1000 [gcl::button -text "Set width 1000" -onClicked { puts [%w cget -width ] ; %w configure -width 1000} ]
set btn_default [gcl::button -text "Set width default" -onClicked { %w configure -width $width } ]


$box add $btn_max
$box add $btn_unmax
$box add $btn_full
$box add $btn_beep
$box add $btn_min
$box add $btn_1000
$box add $btn_default

# Test Transient window
set btn_trans [gcl::button -text "Open Transient" -onClicked {
    set win2 [gcl::window -title "Transient Window" -width 200 -height 150 -transient $win1]
    set box2 [gcl::vBox]
    $win2 add $box2
    $box2 add [gcl::label -text "I am transient for 'Main Window'"]
    $win2 show
}]
$box add $btn_trans

$win1 show
gcl::mainLoop
