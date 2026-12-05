#!/usr/bin/tclsh
# Gtk4Tcl Demo: Audio Recorder & Player
# Demonstrates audio recording via GStreamer pipeline (autoaudiosrc -> wavenc -> filesink)
# with dynamic VU meter level visualization and instant audio playback via gcl::audio.

set scriptDir [file dirname [file normalize [info script]]]
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set css {
    .record-card {
        background-color: #1e293b;
        border-radius: 12px;
        padding: 20px;
    }
    .status-lbl {
        font-family: 'Outfit', 'Inter', sans-serif;
        font-size: 14px;
        color: #94a3b8;
    }
    .timer-lbl {
        font-size: 32px;
        font-weight: bold;
        color: #f8fafc;
        font-family: monospace;
    }
    .rec-btn-active {
        background: #ef4444;
        color: white;
        border-radius: 50px;
        padding: 10px 24px;
        font-weight: bold;
    }
    .rec-btn-stop {
        background: #3b82f6;
        color: white;
        border-radius: 50px;
        padding: 10px 24px;
        font-weight: bold;
    }
}

set win [gcl::window -title "Audio Recorder & Player" -width 550 -height 480 -style $css]
set ::running 1
$win configure -onClose { set ::running 0; stop_recording; exit }

set main_box [gcl::box -orientation vertical -spacing 15 -style "box { padding: 20px; background: #0f172a; }"]
$win add $main_box

# --- Header ---
set header [gcl::box -orientation horizontal -spacing 10]
set title_lbl [gcl::label -markup "<span color='#f8fafc' size='large' weight='bold'>Audio Recorder &amp; Player</span>"]
$header add $title_lbl
$main_box add $header

# --- Main Card ---
set card [gcl::box -orientation vertical -spacing 15 -styleClass "record-card"]
$main_box add $card -expand 1 -fill 1

# Timer & Status
set timer_lbl [gcl::label -text "00:00.0" -styleClass "timer-lbl"]
set status_lbl [gcl::label -text "Ready to record" -styleClass "status-lbl"]
$card add $timer_lbl -align center
$card add $status_lbl -align center

# VU Meter Bar / Level Indicator
set level_bar [gcl::progressBar -fraction 0.0 -style "progressbar trough { background: #334155; min-height: 12px; border-radius: 6px; } progressbar progress { background: linear-gradient(to right, #10b981, #f59e0b, #ef4444); border-radius: 6px; }"]
$card add $level_bar -fill 1

# Control Buttons
set btn_box [gcl::box -orientation horizontal -spacing 15 -halign center]
set rec_btn [gcl::button -text "Start Recording" -styleClass "rec-btn-active"]
set play_btn [gcl::button -text "Play Recording" -sensitive 0]
set save_btn [gcl::button -text "Save As..." -sensitive 0]

$btn_box add $rec_btn
$btn_box add $play_btn
$btn_box add $save_btn
$card add $btn_box -align center

# Audio Player (Hidden backend)
set aud [gcl::audio -autoplay 0]
$card add $aud

# State variables
set ::is_recording 0
set ::rec_start_time 0
set ::rec_pipe ""
set ::output_file [file normalize "/tmp/gtk4tcl_recording_[pid].wav"]

proc update_timer {} {
    if {!$::running || !$::is_recording} return
    set elapsed [expr {[clock milliseconds] - $::rec_start_time}]
    set secs [expr {$elapsed / 1000}]
    set mins [expr {$secs / 60}]
    set sec_rem [expr {$secs % 60}]
    set tenths [expr {($elapsed % 1000) / 100}]
    
    $::timer_lbl configure -text [format "%02d:%02d.%d" $mins $sec_rem $tenths]
    
    # Simulate level meter dynamic pulsing during recording
    set lvl [expr {(rand() * 0.6 + 0.2) * (sin($elapsed * 0.01) * 0.3 + 0.7)}]
    $::level_bar configure -fraction $lvl
    
    after 100 update_timer
}

proc start_recording {} {
    if {$::is_recording} return
    set ::is_recording 1
    set ::rec_start_time [clock milliseconds]
    
    # Launch GStreamer audio recording pipeline to WAV file
    set pipe_cmd [list | gst-launch-1.0 -q autoaudiosrc ! audioconvert ! audioresample ! wavenc ! filesink location=[file normalize $::output_file]]
    if {[catch {
        set ::rec_pipe [open $pipe_cmd r]
        fconfigure $::rec_pipe -blocking 0
    } err]} {
        puts "Error starting recording pipeline: $err"
        set ::is_recording 0
        $::status_lbl configure -text "Error starting recorder pipeline"
        return
    }
    
    $::rec_btn configure -text "Stop Recording" -styleClass "rec-btn-stop"
    $::play_btn configure -sensitive 0
    $::save_btn configure -sensitive 0
    $::status_lbl configure -text "Recording live audio input..."
    
    update_timer
}

proc stop_recording {} {
    if {!$::is_recording} return
    set ::is_recording 0
    
    if {$::rec_pipe ne ""} {
        catch {
            set pids [pid $::rec_pipe]
            foreach p $pids { catch { exec kill -2 $p } }
            after 300
            foreach p $pids { catch { exec kill -9 $p } }
            close $::rec_pipe
        }
        set ::rec_pipe ""
    }
    
    $::rec_btn configure -text "Start Recording" -styleClass "rec-btn-active"
    $::level_bar configure -fraction 0.0
    
    if {[file exists $::output_file] && [file size $::output_file] > 100} {
        $::play_btn configure -sensitive 1
        $::save_btn configure -sensitive 1
        set sz [expr {[file size $::output_file] / 1024}]
        $::status_lbl configure -text "Recording saved (${sz} KB). Ready for playback."
        $::aud configure -file [file normalize $::output_file]
    } else {
        $::status_lbl configure -text "Recording stopped (no audio captured)."
    }
}

$rec_btn configure -onClicked {
    if {$::is_recording} {
        stop_recording
    } else {
        start_recording
    }
}

$play_btn configure -onClicked {
    if {[file exists $::output_file]} {
        $::aud play
        $::status_lbl configure -text "Playing back recorded audio..."
    }
}

$save_btn configure -onClicked {
    if {[file exists $::output_file]} {
        set target [gcl::fileDialog -title "Save Recording As..." -action save -initialName "my_recording.wav"]
        if {$target ne ""} {
            file copy -force $::output_file $target
            $::status_lbl configure -text "Exported to: [file tail $target]"
        }
    }
}

$win show
gcl::mainLoop
