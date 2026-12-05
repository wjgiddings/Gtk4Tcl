#!/usr/bin/tclsh
# Gtk4Tcl Demo: progressBar (Animated, Pulsing, and Interactive Properties)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# Create main window
set win [gcl::window -title "ProgressBar & PulseBar Interactive Demo" -width 720 -height 650]

# Configure CSS for modern dark-themed styling
$win configure -style "
    window {
        background-color: #1e1e2e;
    }
    label.title {
        font-size: 20px;
        font-weight: 800;
        color: #cdd6f4;
        margin-bottom: 10px;
    }
    frame {
        background-color: #252538;
        border: 1px solid #45475a;
        border-radius: 12px;
        padding: 15px;
    }
    frame > label {
        font-weight: bold;
        color: #89b4fa;
        font-size: 13px;
    }
    button {
        background: #313244;
        color: #cdd6f4;
        border: 1px solid #45475a;
        border-radius: 8px;
        padding: 6px 12px;
        font-weight: bold;
    }
    button:hover {
        background: #89b4fa;
        color: #11111b;
        border-color: #89b4fa;
    }
    progressbar trough {
        background-color: #313244;
        border-radius: 8px;
    }
    progressbar.horizontal trough {
        min-height: 20px;
    }
    progressbar.vertical trough {
        min-width: 20px;
        min-height: 120px;
    }
    progressbar.horizontal progress {
        background: linear-gradient(to right, #89b4fa, #f5c2e7);
        border-radius: 8px;
    }
    progressbar.vertical progress {
        background: linear-gradient(to top, #89b4fa, #f5c2e7);
        border-radius: 8px;
    }
    progressbar text {
        font-weight: bold;
        color: #cdd6f4;
        font-size: 11px;
    }
    entry {
        background-color: #313244;
        color: #cdd6f4;
        border: 1px solid #45475a;
        border-radius: 6px;
        padding: 6px;
    }
    scale trough {
        background-color: #313244;
        border-radius: 4px;
        min-height: 8px;
    }
    scale slider {
        background-color: #89b4fa;
        border-radius: 50%;
        min-width: 16px;
        min-height: 16px;
    }
"

set mainBox [gcl::box -orientation vertical -spacing 15 -margin 20]
$win add $mainBox

# Header Label
set lbl_title [gcl::label -text "ProgressBar & PulseBar Interactive Dashboard" -halign center]
$lbl_title configure -styleClass "title"
$mainBox add $lbl_title

# Horizontal split for Standard vs Pulsing columns
set hb_bars [gcl::box -orientation horizontal -spacing 15 -homogeneous 1]
$mainBox add $hb_bars -expand 1 -fill 1

# Helper function to add metadata status lines to grid panels
proc add_meta_row {grid row label} {
    set lbl_name [gcl::label -text "$label:" -halign start]
    $lbl_name configure -style "label { color: #a6adc8; font-family: monospace; font-size: 12px; }"
    set lbl_val [gcl::label -text "-" -halign start]
    $lbl_val configure -style "label { color: #f9e2af; font-family: monospace; font-weight: bold; font-size: 12px; }"
    
    $grid attach $lbl_name 0 $row 1 1
    $grid attach $lbl_val 1 $row 1 1
    
    return $lbl_val
}

# ----------------- 1. STANDARD PROGRESS BAR COLUMN -----------------
set vb_std [gcl::box -orientation vertical -spacing 12]
set frame_std [gcl::frame -label "Standard Progress Bar" -child $vb_std]
$hb_bars add $frame_std -expand 1 -fill 1

# Horizontal layout for both horizontal and vertical standard bars side by side
set hb_std_bars [gcl::box -orientation horizontal -spacing 15]
$vb_std add $hb_std_bars

set pb_std [gcl::progressBar -fraction 0.0 -text "Idle" -showText 1 -orientation horizontal -inverted 0 -pulseStep 0.1 -hexpand 1 -valign center]
$hb_std_bars add $pb_std -expand 1 -fill 1

set pb_std_v [gcl::progressBar -fraction 0.0 -text "Idle" -showText 1 -orientation vertical -inverted 0 -pulseStep 0.1 -heightRequest 120 -halign center]
$hb_std_bars add $pb_std_v

set btn_std [gcl::button -label "Start Progress" -halign center]
$vb_std add $btn_std

# Meta/cget values grid for Standard Progress Bar
set grid_std [gcl::grid -rowSpacing 6 -columnSpacing 12]
$vb_std add $grid_std

set lbl_std_frac       [add_meta_row $grid_std 0 "fraction"]
set lbl_std_text       [add_meta_row $grid_std 1 "text"]
set lbl_std_showtext   [add_meta_row $grid_std 2 "showText"]
set lbl_std_inverted   [add_meta_row $grid_std 3 "inverted"]
set lbl_std_pulse_step [add_meta_row $grid_std 4 "pulseStep"]
set lbl_std_orient     [add_meta_row $grid_std 5 "orientation"]

# ----------------- 2. PULSING PROGRESS BAR COLUMN -----------------
set vb_pulse [gcl::box -orientation vertical -spacing 12]
set frame_pulse [gcl::frame -label "Pulsing Progress Bar" -child $vb_pulse]
$hb_bars add $frame_pulse -expand 1 -fill 1

# Horizontal layout for both horizontal and vertical pulsing bars side by side
set hb_pulse_bars [gcl::box -orientation horizontal -spacing 15]
$vb_pulse add $hb_pulse_bars

set pb_pulse [gcl::progressBar -fraction 0.0 -text "Pulsing..." -showText 1 -orientation horizontal -inverted 0 -pulseStep 0.1 -hexpand 1 -valign center]
$hb_pulse_bars add $pb_pulse -expand 1 -fill 1

set pb_pulse_v [gcl::progressBar -fraction 0.0 -text "Pulsing..." -showText 1 -orientation vertical -inverted 0 -pulseStep 0.1 -heightRequest 120 -halign center]
$hb_pulse_bars add $pb_pulse_v

set btn_pulse [gcl::button -label "Start Pulsing" -halign center]
$vb_pulse add $btn_pulse

# Meta/cget values grid for Pulsing Progress Bar
set grid_pulse [gcl::grid -rowSpacing 6 -columnSpacing 12]
$vb_pulse add $grid_pulse

set lbl_pls_frac       [add_meta_row $grid_pulse 0 "fraction"]
set lbl_pls_text       [add_meta_row $grid_pulse 1 "text"]
set lbl_pls_showtext   [add_meta_row $grid_pulse 2 "showText"]
set lbl_pls_inverted   [add_meta_row $grid_pulse 3 "inverted"]
set lbl_pls_pulse_step [add_meta_row $grid_pulse 4 "pulseStep"]
set lbl_pls_orient     [add_meta_row $grid_pulse 5 "orientation"]

# ----------------- 3. INTERACTIVE CONTROLS PANEL -----------------
set vb_ctrl [gcl::box -orientation vertical -spacing 10]
set frame_ctrl [gcl::frame -label "Interactive Property Modifiers" -child $vb_ctrl]
$mainBox add $frame_ctrl

# Row 1: Text Entry & Show Text Toggle
set hb_ctrl_row1 [gcl::box -orientation horizontal -spacing 15]
$vb_ctrl add $hb_ctrl_row1

$hb_ctrl_row1 add [gcl::label -text "Progress Text:" -halign start]
set ent_text [gcl::entry -placeholder "Change text..."]
$hb_ctrl_row1 add $ent_text -expand 1 -fill 1

set chk_showtext [gcl::checkButton -label "Show Text" -active 1]
$hb_ctrl_row1 add $chk_showtext

# Row 2: Pulse Step Slider & Inverted Toggle
set hb_ctrl_row2 [gcl::box -orientation horizontal -spacing 15]
$vb_ctrl add $hb_ctrl_row2

$hb_ctrl_row2 add [gcl::label -text "Pulse Step (0.01 - 0.5):" -halign start]
set scl_pulse_step [gcl::scale -orientation horizontal -from 0.01 -to 0.5 -value 0.1]
$hb_ctrl_row2 add $scl_pulse_step -expand 1 -fill 1

set chk_inverted [gcl::checkButton -label "Inverted" -active 0]
$hb_ctrl_row2 add $chk_inverted


# ----------------- LOGIC & ANIMATION LOOPS -----------------

# Procedure to query and display properties in real time
proc update_meta_labels {} {
    global pb_std pb_std_v pb_pulse pb_pulse_v lbl_std_frac lbl_std_text lbl_std_showtext lbl_std_inverted lbl_std_pulse_step lbl_std_orient
    global lbl_pls_frac lbl_pls_text lbl_pls_showtext lbl_pls_inverted lbl_pls_pulse_step lbl_pls_orient
    
    # Query Standard Progress Bar properties
    set s_frac [$pb_std cget -fraction]
    set s_text [$pb_std cget -text]
    set s_show [$pb_std cget -showText]
    set s_inv  [$pb_std cget -inverted]
    set s_step [$pb_std cget -pulseStep]
    set s_ori  [$pb_std cget -orientation]
    set s_ori_v [$pb_std_v cget -orientation]
    
    $lbl_std_frac configure -text [format "%.2f" $s_frac]
    $lbl_std_text configure -text [expr {$s_text eq "" ? "\"\"" : "\"$s_text\""}]
    $lbl_std_showtext configure -text [expr {$s_show ? "true" : "false"}]
    $lbl_std_inverted configure -text [expr {$s_inv ? "true" : "false"}]
    $lbl_std_pulse_step configure -text [format "%.2f" $s_step]
    $lbl_std_orient configure -text "${s_ori}/${s_ori_v}"
    
    # Query Pulsing Progress Bar properties
    set p_frac [$pb_pulse cget -fraction]
    set p_text [$pb_pulse cget -text]
    set p_show [$pb_pulse cget -showText]
    set p_inv  [$pb_pulse cget -inverted]
    set p_step [$pb_pulse cget -pulseStep]
    set p_ori  [$pb_pulse cget -orientation]
    set p_ori_v [$pb_pulse_v cget -orientation]
    
    # Under GTK, progress bar pulse mode is indeterminate and does not use the fraction property.
    $lbl_pls_frac configure -text "N/A"
    $lbl_pls_text configure -text [expr {$p_text eq "" ? "\"\"" : "\"$p_text\""}]
    $lbl_pls_showtext configure -text [expr {$p_show ? "true" : "false"}]
    $lbl_pls_inverted configure -text [expr {$p_inv ? "true" : "false"}]
    $lbl_pls_pulse_step configure -text [format "%.2f" $p_step]
    $lbl_pls_orient configure -text "${p_ori}/${p_ori_v}"
}

# Standard animation loop
set standard_active 0
set standard_val 0.0
proc toggle_standard {pb pb_v btn} {
    global standard_active standard_val
    if {$standard_active} {
        set standard_active 0
        $btn configure -label "Start Progress"
    } else {
        set standard_active 1
        $btn configure -label "Stop Progress"
        standard_loop $pb $pb_v $btn
    }
}

proc standard_loop {pb pb_v btn} {
    global standard_active standard_val
    if {!$standard_active} return
    
    set standard_val [expr {$standard_val + 0.01}]
    if {$standard_val > 1.0} {
        set standard_val 0.0
    }
    $pb configure -fraction $standard_val
    $pb_v configure -fraction $standard_val
    
    # Set dynamic percentage text if user hasn't typed anything
    set custom_txt [$::ent_text get]
    set pct [expr {int($standard_val * 100)}]
    if {$custom_txt eq ""} {
        $pb configure -text "Processing... $pct%"
        $pb_v configure -text "$pct%"
    } else {
        $pb configure -text "$custom_txt ($pct%)"
        $pb_v configure -text "$pct%"
    }
    
    update_meta_labels
    after 50 [list standard_loop $pb $pb_v $btn]
}

# Pulsing animation loop
set pulsing_active 0
set pulsing_val 0.0
proc toggle_pulse {pb pb_v btn} {
    global pulsing_active pulsing_val
    if {$pulsing_active} {
        set pulsing_active 0
        $btn configure -label "Start Pulsing"
    } else {
        set pulsing_active 1
        $btn configure -label "Stop Pulsing"
        pulse_loop $pb $pb_v
    }
}

proc pulse_loop {pb pb_v} {
    global pulsing_active pulsing_val
    if {!$pulsing_active} return
    
    $pb pulse
    $pb_v pulse
    
    set step [$pb cget -pulseStep]
    set pulsing_val [expr {$pulsing_val + $step}]
    if {$pulsing_val > 1.0} {
        set pulsing_val [expr {$pulsing_val - 1.0}]
    }
    
    update_meta_labels
    after 100 [list pulse_loop $pb $pb_v]
}

# ----------------- EVENT BINDINGS -----------------

$btn_std configure -onClicked [list toggle_standard $pb_std $pb_std_v $btn_std]
$btn_pulse configure -onClicked [list toggle_pulse $pb_pulse $pb_pulse_v $btn_pulse]

# text modifier callback
proc on_text_changed {ent} {
    set val [$ent get]
    $::pb_std configure -text $val
    $::pb_std_v configure -text $val
    $::pb_pulse configure -text $val
    $::pb_pulse_v configure -text $val
    update_meta_labels
}
$ent_text configure -onChanged "on_text_changed $ent_text"

# showText modifier callback
proc on_showtext_toggled {chk} {
    set val [$chk cget -active]
    $::pb_std configure -showText $val
    $::pb_std_v configure -showText $val
    $::pb_pulse configure -showText $val
    $::pb_pulse_v configure -showText $val
    update_meta_labels
}
$chk_showtext configure -onToggled "on_showtext_toggled $chk_showtext"

# inverted modifier callback
proc on_inverted_toggled {chk} {
    set val [$chk cget -active]
    $::pb_std configure -inverted $val
    $::pb_std_v configure -inverted $val
    $::pb_pulse configure -inverted $val
    $::pb_pulse_v configure -inverted $val
    update_meta_labels
}
$chk_inverted configure -onToggled "on_inverted_toggled $chk_inverted"

# pulseStep modifier callback
proc on_pulsestep_changed {scl} {
    set val [$scl get]
    $::pb_std configure -pulseStep $val
    $::pb_std_v configure -pulseStep $val
    $::pb_pulse configure -pulseStep $val
    $::pb_pulse_v configure -pulseStep $val
    update_meta_labels
}
$scl_pulse_step configure -onChanged "on_pulsestep_changed $scl_pulse_step"


# Initialize metadata outputs on startup
update_meta_labels

$win show
gcl::mainLoop
