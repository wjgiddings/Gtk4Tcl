#!/usr/bin/tclsh
# Gtk4Tcl Demo: Elaborate Composite Widgets
# Demonstrates:
#   1. Defining highly interactive composite widgets with gcl::defineWidget
#   2. Option-to-child shadow property mappings
#   3. Dynamic custom CSS updates inside composite widgets
#   4. Signal callback delegation and state manipulation

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# ==============================================================================
# 1. Define the TaskProgressCard composite widget using TclOO
# ==============================================================================
gcl::defineOOWidget TaskProgressCard {
    -title "Default Task"
    -progress 0
    -assignee ""
    -status "Normal"
    -onAction ""
} {
    # Constructor
    # Main container: Deep background, rounded corners, sleek border
    set root [gcl::box -orientation vertical -spacing 12 -style "box { background-color: #1e2130; border-radius: 12px; padding: 18px; border: 1px solid rgba(255,255,255,0.08); }"]
    
    # 1. Header row (Title and Status badge)
    set header_box [gcl::box -orientation horizontal -spacing 10 -hexpand 1]
    set lbl_title [gcl::label -hexpand 1 -xalign 0 -style "label { font-size: 16px; font-weight: bold; color: #ffffff; }"]
    set lbl_status [gcl::label -xalign 1 -style "label { margin-left: 10px; }"]
    $header_box add $lbl_title
    $header_box add $lbl_status
    
    # 2. Progress row (ProgressBar and percentage label)
    set prog_box [gcl::box -orientation horizontal -spacing 12 -hexpand 1]
    set progress_bar [gcl::progressBar -hexpand 1 -style "progressbar trough { background-color: #2d3436; border-radius: 4px; min-height: 8px; } progressbar progress { background-color: #0984e3; border-radius: 4px; }"]
    set lbl_percent [gcl::label -style "label { color: #0984e3; font-weight: bold; font-size: 14px; }"]
    $prog_box add $progress_bar
    $prog_box add $lbl_percent
    
    # 3. Footer row (Assignee name and Action Button)
    set footer_box [gcl::box -orientation horizontal -spacing 10 -hexpand 1]
    set lbl_assignee [gcl::label -hexpand 1 -xalign 0 -style "label { color: #a0a5c0; font-size: 13px; }"]
    set btn_action [gcl::button -text "Review" -style "button { background-color: #2d3436; color: white; border-radius: 6px; padding: 5px 12px; } button:hover { background-color: #0984e3; }"]
    $footer_box add $lbl_assignee
    $footer_box add $btn_action
    
    # Assemble
    $root add $header_box
    $root add $prog_box
    $root add $footer_box
    
    # Delegate action button onClicked
    set self [self]
    $btn_action configure -onClicked [list $self performAction]
    
    # Register components so we can access them in custom methods/setters
    my registerComponent lbl_title $lbl_title
    my registerComponent lbl_status $lbl_status
    my registerComponent progress_bar $progress_bar
    my registerComponent lbl_percent $lbl_percent
    my registerComponent lbl_assignee $lbl_assignee
    my registerComponent btn_action $btn_action
    
    return $root
}

oo::define ::gcl::oo::TaskProgressCard {
    method setTitle {val} {
        [my component lbl_title] configure -text $val
    }
    
    method setProgress {val} {
        set pct [expr {$val / 100.0}]
        if {$pct < 0.0} { set pct 0.0 }
        if {$pct > 1.0} { set pct 1.0 }
        [my component progress_bar] configure -fraction $pct
        [my component lbl_percent] configure -text "[format "%d" $val]%"
    }
    
    method setAssignee {val} {
        [my component lbl_assignee] configure -text "Assign: $val"
    }
    
    method setStatus {val} {
        [my component lbl_status] configure -text [string toupper $val]
        
        # Color based on priority/status
        set color "#e17055"
        if {$val eq "High" || $val eq "high" || $val eq "CRITICAL"} {
            set color "#d63031"
        } elseif {$val eq "Low" || $val eq "low"} {
            set color "#00b894"
        } elseif {$val eq "Medium" || $val eq "medium"} {
            set color "#fdcb6e"
        }
        gcl::apply_css [my component lbl_status] "label { background-color: $color; color: white; border-radius: 4px; padding: 2px 8px; font-size: 11px; font-weight: bold; }"
    }
    
    method setOnAction {val} {
        # Managed automatically in state dictionary
    }
    
    method performAction {} {
        set script [my cget -onAction]
        if {$script ne ""} {
            uplevel #0 $script
        }
    }
}

# ==============================================================================
# 2. Main Window GUI Setup
# ==============================================================================
set win [gcl::window -title "Task Management Dashboard" -defaultSize {800 650}]
set main_box [gcl::box -orientation vertical -spacing 20 -style "box { background-color: #0f111a; padding: 25px; }"]
$win configure -child $main_box

# Title Header
set lbl_header [gcl::label -text "DevOps Sprint Taskboard" -style "label { font-size: 24px; font-weight: bold; color: #ffffff; }"]
$main_box add $lbl_header

# Grid for multiple Task Cards
set grid [gcl::grid -columnSpacing 20 -rowSpacing 20 -hexpand 1 -vexpand 1]
$main_box add $grid

# Define Action scripts
proc on_task_action {task_name status} {
    puts "Action invoked for task: $task_name ($status)"
    # Show dynamic modal or details
}

# Instantiate composite cards
set card1 [gcl::TaskProgressCard \
    -title "Migrate Gauge Widget FFI" \
    -progress 75 \
    -assignee "William G." \
    -status "High" \
    -onAction { on_task_action "Migrate Gauge Widget FFI" "In Progress" }]

set card2 [gcl::TaskProgressCard \
    -title "Refactor Cairo DSL parser" \
    -progress 95 \
    -assignee "DeepMind Agent" \
    -status "Critical" \
    -onAction { on_task_action "Refactor Cairo DSL parser" "Code Review" }]

set card3 [gcl::TaskProgressCard \
    -title "Update API documentation stubs" \
    -progress 40 \
    -assignee "Alice S." \
    -status "Medium" \
    -onAction { on_task_action "Update API documentation stubs" "In Progress" }]

set card4 [gcl::TaskProgressCard \
    -title "Fix -onValueChanged warning alias" \
    -progress 100 \
    -assignee "Bob L." \
    -status "Low" \
    -onAction { on_task_action "Fix -onValueChanged warning alias" "Completed" }]

# Grid placement (col, row, col_span, row_span)
$grid attach $card1 0 0 1 1
$grid attach $card2 1 0 1 1
$grid attach $card3 0 1 1 1
$grid attach $card4 1 1 1 1

# Controls / Interactive Updates Panel
set ctrl_panel [gcl::box -orientation horizontal -spacing 15 -style "box { background-color: #1e2130; padding: 15px; border-radius: 8px; }"]
$main_box add $ctrl_panel

set btn_step [gcl::button -text "Step Progress (+5%)" -style "button { background-color: #0984e3; color: white; padding: 8px 15px; border-radius: 6px; }"]
$ctrl_panel add $btn_step

# Interactively modify composite widget properties at runtime
$btn_step configure -onClicked {
    # 1. Retrieve current progress
    set p1 [$::card1 cget -progress]
    set p2 [$::card2 cget -progress]
    set p3 [$::card3 cget -progress]
    
    # 2. Increment and update progress dynamically
    $::card1 configure -progress [expr {($p1 + 5) > 100 ? 100 : ($p1 + 5)}]
    $::card2 configure -progress [expr {($p2 + 5) > 100 ? 100 : ($p2 + 5)}]
    $::card3 configure -progress [expr {($p3 + 5) > 100 ? 100 : ($p3 + 5)}]
    
    # If a task reaches 100%, update status to "low" priority
    if {[$::card1 cget -progress] == 100} { $::card1 configure -status "Low" }
    if {[$::card2 cget -progress] == 100} { $::card2 configure -status "Low" }
    if {[$::card3 cget -progress] == 100} { $::card3 configure -status "Low" }
}

$win show
gcl::mainLoop
