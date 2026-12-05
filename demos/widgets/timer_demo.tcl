#!/usr/bin/tclsh
# Gtk4Tcl Demo: high-precision monotonic timer
# Demonstrates gcl::timer with a real-time UI display.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# Create global timer object
set t [gcl::timer]
set timer_running 0
set update_after_id ""

# Update loop to refresh the label text in real-time
proc update_timer {} {
    global t timer_running update_after_id lblTime
    if {!$timer_running} { return }
    
    set elapsed [$t elapsed]
    set min [expr {int($elapsed / 60)}]
    set sec [expr {int($elapsed) % 60}]
    set ms  [expr {int(($elapsed - int($elapsed)) * 1000)}]
    
    set text [format "%02d:%02d.%03d" $min $sec $ms]
    $lblTime configure -text $text
    
    set update_after_id [after 30 update_timer]
}

# Button callbacks
proc start_timer {} {
    global t timer_running update_after_id
    if {$timer_running} { return }
    $t start
    set timer_running 1
    update_timer
}

proc pause_timer {} {
    global t timer_running update_after_id
    if {!$timer_running} { return }
    $t stop
    set timer_running 0
    after cancel $update_after_id
}

proc resume_timer {} {
    global t timer_running
    if {$timer_running} { return }
    $t continue
    set timer_running 1
    update_timer
}

proc reset_timer {} {
    global t timer_running update_after_id lblTime
    pause_timer
    $t start
    $t stop
    $lblTime configure -text "00:00.000"
}

# Create UI
set win [gcl::window -title "Precision Timer Demo" -width 450 -height 250]
$win configure -style "window { background-color: #0f172a; }"

set mainBox [gcl::box -orientation vertical -spacing 20 \
    -style "box { padding: 30px; }"]
$win add $mainBox

# Timer display card
set card [gcl::box -orientation vertical -spacing 10 \
    -style "
    box {
        background-color: #1e293b;
        border-radius: 16px;
        padding: 24px;
        border: 1px solid #334155;
    }"]
$mainBox add $card -expand 1 -fill 1

set lblTitle [gcl::label -text "<span color='#94a3b8'><b>GLIB MONOTONIC CLOCK</b></span>" -useMarkup 1 -justify center]
$card add $lblTitle

set lblTime [gcl::label -text "00:00.000" -justify center \
    -style "
    label {
        font-family: 'Fira Code', monospace;
        font-size: 42pt;
        font-weight: bold;
        color: #10b981;
    }"]
$card add $lblTime

# Control Buttons
set btnBox [gcl::box -orientation horizontal -spacing 12]
$mainBox add $btnBox -expand 0 -fill {1 0}

set btnStart [gcl::button -text "Start" -onClicked start_timer \
    -style "button { background-color: #059669; color: white; font-weight: bold; border-radius: 8px; padding: 8px 16px; }"]
set btnPause [gcl::button -text "Pause" -onClicked pause_timer \
    -style "button { background-color: #d97706; color: white; font-weight: bold; border-radius: 8px; padding: 8px 16px; }"]
set btnResume [gcl::button -text "Resume" -onClicked resume_timer \
    -style "button { background-color: #2563eb; color: white; font-weight: bold; border-radius: 8px; padding: 8px 16px; }"]
set btnReset [gcl::button -text "Reset" -onClicked reset_timer \
    -style "button { background-color: #dc2626; color: white; font-weight: bold; border-radius: 8px; padding: 8px 16px; }"]

$btnBox add $btnStart  -expand 1 -fill 1
$btnBox add $btnPause  -expand 1 -fill 1
$btnBox add $btnResume -expand 1 -fill 1
$btnBox add $btnReset  -expand 1 -fill 1

# Cleanup on window close
$win configure -onDelete {
    global update_after_id t
    catch { after cancel $update_after_id }
    catch { $t destroy }
    exit
}

$win show
gcl::mainLoop
