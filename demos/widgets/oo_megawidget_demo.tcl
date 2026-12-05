#!/usr/bin/tclsh
# Gtk4Tcl Demo: Object-Oriented Megawidgets using TclOO
# Demonstrates:
#   1. Creating custom OOP megawidgets via gcl::defineOOWidget
#   2. Extending the class dynamically using standard oo::define methods
#   3. Using dynamic option setter delegation (setTitle, etc.)
#   4. Seamless integration of TclOO instances in standard Gtk4Tcl layouts
#   5. Lifecycle management (destructor auto-cleanup)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# ==============================================================================
# 1. Define the TitledProgressCard megawidget class
# ==============================================================================
gcl::defineOOWidget TitledProgressCard {
    -title "Default Task"
    -progress 0
} {
    # Construction block: returns the root container widget
    # All child widgets are created inside an instance-isolated namespace path
    set root [gcl::box -orientation vertical -spacing 10 -style "box { background-color: #1e2130; border-radius: 12px; padding: 18px; border: 1px solid rgba(255,255,255,0.08); }"]
    
    # Header row
    set header_box [gcl::box -orientation horizontal -spacing 10 -hexpand 1]
    set lbl_title [gcl::label -hexpand 1 -xalign 0 -style "label { font-size: 16px; font-weight: bold; color: #ffffff; }"]
    $header_box add $lbl_title
    
    # Progress row
    set prog_box [gcl::box -orientation horizontal -spacing 12 -hexpand 1]
    set progress_bar [gcl::progressBar -hexpand 1 -style "progressbar trough { background-color: #2d3436; border-radius: 4px; min-height: 8px; } progressbar progress { background-color: #0984e3; border-radius: 4px; }"]
    set lbl_percent [gcl::label -style "label { color: #0984e3; font-weight: bold; font-size: 14px; }"]
    $prog_box add $progress_bar
    $prog_box add $lbl_percent
    
    # Assemble
    $root add $header_box
    $root add $prog_box
    
    # Register components so we can access them in custom methods/setters
    my registerComponent titleLabel $lbl_title
    my registerComponent bar $progress_bar
    my registerComponent percentLabel $lbl_percent
    
    return $root
}

# ==============================================================================
# 2. Add custom setter/getter methods and business logic using oo::define
# ==============================================================================
oo::define ::gcl::oo::TitledProgressCard {
    # Custom option setter for -title
    method setTitle {val} {
        [my component titleLabel] configure -text $val
    }
    
    # Custom option setter for -progress
    method setProgress {val} {
        set pct [expr {$val / 100.0}]
        if {$pct < 0.0} { set pct 0.0 }
        if {$pct > 1.0} { set pct 1.0 }
        [my component bar] configure -fraction $pct
        [my component percentLabel] configure -text "[format "%d" $val]%"
    }
    
    # Custom method to complete task directly
    method completeTask {} {
        my configure -progress 100
        [my component titleLabel] configure -style "label { color: #00b894; text-decoration: line-through; }"
        puts "Taskcompleted: [my cget -title]"
    }
}

# ==============================================================================
# 3. Main GUI Setup
# ==============================================================================
set win [gcl::window -title "OOP Megawidget Dashboard" -defaultSize {600 500}]
set main_box [gcl::box -orientation vertical -spacing 15 -style "box { background-color: #0f111a; padding: 25px; }"]
$win configure -child $main_box

# Title Header
set lbl_header [gcl::label -text "TclOO Megawidget Demo" -style "label { font-size: 20px; font-weight: bold; color: #ffffff; margin-bottom: 5px; }"]
$main_box add $lbl_header

# Create instance 1 (using options in constructor)
set card1 [gcl::TitledProgressCard -title "Refactor Core to TclOO" -progress 45]
$main_box add $card1

# Create instance 2
set card2 [gcl::TitledProgressCard -title "Write validation unit tests" -progress 10]
$main_box add $card2

# Controls Box
set ctrl_box [gcl::box -orientation horizontal -spacing 15]
$main_box add $ctrl_box

set btn_step [gcl::button -text "Step card 1 (+10%)" -style "button { background-color: #0984e3; color: white; padding: 6px 12px; border-radius: 6px; }"]
set btn_done [gcl::button -text "Complete card 2" -style "button { background-color: #00b894; color: white; padding: 6px 12px; border-radius: 6px; }"]
$ctrl_box add $btn_step
$ctrl_box add $btn_done

# Wire controllers
$btn_step configure -onClicked {
    set cur [$::card1 cget -progress]
    $::card1 configure -progress [expr {($cur + 10) > 100 ? 100 : ($cur + 10)}]
}

$btn_done configure -onClicked {
    # Call the custom method defined via oo::define
    $::card2 completeTask
}

$win show
gcl::mainLoop
