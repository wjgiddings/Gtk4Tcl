#!/usr/bin/tclsh
# Gtk4Tcl Demo: Interactive Audio Waveform Widget (gcl::waveform)
# High-fidelity demonstration showcasing Cairo-based waveform rendering,
# GStreamer asynchronous audio decoding/peak extraction, custom styling controls,
# and mouse seek action logging.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# Create the main window
set win [gcl::window -title "Gtk4Tcl Audio Waveform Premium Visualizer" -width 950 -height 650]
$win signal_connect "close-request" {} { exit }

# Set dark theme styling for the demo components
gcl::apply_global_css {
    window {
        background-color: #0d0d0f;
    }
    .demo-header {
        background-color: #16161a;
        padding: 4px;
        border-radius: 6px;
        margin-bottom: 10px;
    }
    .demo-header-title {
        color: #ffffff;
        font-size: 14pt;
        font-weight: bold;
        padding: 6px 12px;
        background-color: #0d0d0f;
        border-radius: 4px;
    }
    .demo-section-title {
        color: #888899;
        font-size: 10pt;
        font-weight: bold;
        margin-top: 6px;
        margin-bottom: 4px;
    }
    .demo-panel {
        background-color: #16161a;
        padding: 12px;
        border-radius: 8px;
        border: 1px solid #22222a;
    }
    .log-view {
        background-color: #0d0d0f;
        color: #00f6ff;
        font-family: monospace;
        font-size: 8pt;
        padding: 6px;
    }
    .file-entry {
        background-color: #0d0d0f;
        color: #ffffff;
        border: 1px solid #33333f;
        padding: 4px 8px;
        border-radius: 4px;
    }
    .color-entry {
        background-color: #0d0d0f;
        color: #ffffff;
        border: 1px solid #33333f;
        padding: 4px;
        border-radius: 4px;
    }
    .action-btn {
        background-color: #00d2ff;
        color: #0d0d0f;
        font-weight: bold;
        border-radius: 6px;
        padding: 6px 12px;
    }
    .action-btn:hover {
        background-color: #00b9e0;
    }
    .clear-btn {
        background-color: #ff0055;
        color: #ffffff;
        font-weight: bold;
        border-radius: 6px;
        padding: 6px 12px;
    }
    .clear-btn:hover {
        background-color: #e0004b;
    }
}

# --- Layout ---
set mainBox [gcl::box -orientation vertical -spacing 10 -margin 12]
$win configure -child $mainBox

# 1. Header Bar
set headerBox [gcl::box -orientation horizontal -spacing 10]
$headerBox configure -cssClasses "demo-header"
set headerTitle [gcl::label -text "GCL::WAVEFORM WIDGET DEMO" -xalign 0.0]
$headerTitle configure -cssClasses "demo-header-title"
$headerBox add $headerTitle -expand 1 -fill 1
$mainBox add $headerBox -expand 0 -fill 1

# 2. Main Workspace (Two-column layout)
set workspace [gcl::box -orientation horizontal -spacing 12 -vexpand 1]
$mainBox add $workspace -expand 1 -fill 1

# --- LEFT COLUMN: Settings & Controls ---
set leftPanel [gcl::box -orientation vertical -spacing 12 -widthRequest 320]
$leftPanel configure -cssClasses "demo-panel"
$workspace add $leftPanel -expand 0 -fill 1

# Audio File Loader Group
set fileTitle [gcl::label -text "AUDIO SOURCE FILE" -xalign 0.0]
$fileTitle configure -cssClasses "demo-section-title"
$leftPanel add $fileTitle -expand 0 -fill 0

set fileBox [gcl::box -orientation horizontal -spacing 6]
set fileEntry [gcl::entry]
$fileEntry configure -cssClasses "file-entry" -hexpand 1
# Check if a default recording exists in the demos directory
set default_file [file normalize [file join [file dirname [info script]] .. recordings recording_1781370250.mkv]]
if {[file exists $default_file]} {
    $fileEntry configure -text [file normalize $default_file]
}
$fileBox add $fileEntry -expand 1 -fill 1

set browseBtn [gcl::button -label "Browse"]
$browseBtn configure -onClicked { choose_file }
$fileBox add $browseBtn -expand 0 -fill 0
$leftPanel add $fileBox -expand 0 -fill 1

set loadBtn [gcl::button -label "Decode & Load Waveform" -cssClasses "action-btn"]
$loadBtn configure -onClicked { load_selected_file }
$leftPanel add $loadBtn -expand 0 -fill 1

# Styling Parameters Group
set styleTitle [gcl::label -text "WIDGET STYLE PROPERTIES" -xalign 0.0]
$styleTitle configure -cssClasses "demo-section-title"
$leftPanel add $styleTitle -expand 0 -fill 0

set styleGrid [gcl::grid -rowSpacing 8 -columnSpacing 8]
$leftPanel add $styleGrid -expand 0 -fill 1

# Row 0: Wave Color
set lblWaveColor [gcl::label -text "Wave Color:" -xalign 0.0]
set entWaveColor [gcl::entry]
$entWaveColor configure -cssClasses "color-entry" -text "#4a4a5a"
$styleGrid attach $lblWaveColor 0 0 1 1
$styleGrid attach $entWaveColor 1 0 1 1

# Row 1: Progress Color
set lblProgressColor [gcl::label -text "Progress Color:" -xalign 0.0]
set entProgressColor [gcl::entry]
$entProgressColor configure -cssClasses "color-entry" -text "#00d2ff"
$styleGrid attach $lblProgressColor 0 1 1 1
$styleGrid attach $entProgressColor 1 1 1 1

# Row 2: Playhead Color
set lblPlayheadColor [gcl::label -text "Playhead Color:" -xalign 0.0]
set entPlayheadColor [gcl::entry]
$entPlayheadColor configure -cssClasses "color-entry" -text "#ff007f"
$styleGrid attach $lblPlayheadColor 0 2 1 1
$styleGrid attach $entPlayheadColor 1 2 1 1

# Row 3: Bar Width
set lblBarWidth [gcl::label -text "Bar Width (px):" -xalign 0.0]
set entBarWidth [gcl::entry]
$entBarWidth configure -cssClasses "color-entry" -text "3"
$styleGrid attach $lblBarWidth 0 3 1 1
$styleGrid attach $entBarWidth 1 3 1 1

# Row 4: Bar Spacing
set lblBarSpacing [gcl::label -text "Bar Spacing (px):" -xalign 0.0]
set entBarSpacing [gcl::entry]
$entBarSpacing configure -cssClasses "color-entry" -text "2"
$styleGrid attach $lblBarSpacing 0 4 1 1
$styleGrid attach $entBarSpacing 1 4 1 1

set applyStyleBtn [gcl::button -label "Apply Style Changes"]
$applyStyleBtn configure -onClicked { apply_styles }
$leftPanel add $applyStyleBtn -expand 0 -fill 1

# Playback / Seek Group
set playTitle [gcl::label -text "PLAYBACK CONTROLS" -xalign 0.0]
$playTitle configure -cssClasses "demo-section-title"
$leftPanel add $playTitle -expand 0 -fill 0

set playScale [gcl::scale -from 0.0 -to 1.0 -value 0.0 -step 0.01]
$playScale configure -onChanged { on_slider_changed %v }
$leftPanel add $playScale -expand 0 -fill 1

set btnBox [gcl::box -orientation horizontal -spacing 6]
set playBtn [gcl::button -label "Play"]
$playBtn configure -onClicked { play_audio }
set pauseBtn [gcl::button -label "Pause"]
$pauseBtn configure -onClicked { pause_audio }
set stopBtn [gcl::button -label "Stop"]
$stopBtn configure -onClicked { stop_audio }
$btnBox add $playBtn -expand 1 -fill 1
$btnBox add $pauseBtn -expand 1 -fill 1
$btnBox add $stopBtn -expand 1 -fill 1
$leftPanel add $btnBox -expand 0 -fill 1

set clearBtn [gcl::button -label "Clear Waveform" -cssClasses "clear-btn"]
$clearBtn configure -onClicked { clear_waveform }
$leftPanel add $clearBtn -expand 0 -fill 1

# Zoom & Scroll Group
set zoomTitle [gcl::label -text "ZOOM & SCROLL" -xalign 0.0]
$zoomTitle configure -cssClasses "demo-section-title"
$leftPanel add $zoomTitle -expand 0 -fill 0

set zoomGrid [gcl::grid -rowSpacing 8 -columnSpacing 8]
$leftPanel add $zoomGrid -expand 0 -fill 1

set lblZoom [gcl::label -text "Zoom:" -xalign 0.0]
set scaleZoom [gcl::scale -from 1.0 -to 10.0 -value 1.0 -step 0.1]
$scaleZoom configure -onChanged { on_zoom_changed %v }
$zoomGrid attach $lblZoom 0 0 1 1
$zoomGrid attach $scaleZoom 1 0 1 1
$scaleZoom configure -hexpand 1

set lblScroll [gcl::label -text "Scroll:" -xalign 0.0]
set scaleScroll [gcl::scale -from 0.0 -to 1.0 -value 0.0 -step 0.01]
$scaleScroll configure -onChanged { on_scroll_changed %v }
$zoomGrid attach $lblScroll 0 1 1 1
$zoomGrid attach $scaleScroll 1 1 1 1
$scaleScroll configure -hexpand 1

# Audio widget instantiation (hidden)
set aud [gcl::audio -autoplay 0 -loop 0]
$mainBox add $aud -expand 0 -fill 0


# --- RIGHT COLUMN: Waveform & Event Log ---
set rightPanel [gcl::box -orientation vertical -spacing 12 -hexpand 1]
$workspace add $rightPanel -expand 1 -fill 1

# Waveform Container
set wfTitle [gcl::label -text "WAVEFORM DISPLAY" -xalign 0.0]
$wfTitle configure -cssClasses "demo-section-title"
$rightPanel add $wfTitle -expand 0 -fill 0

# Instantiate our custom waveform widget!
set wf [gcl::waveform -waveColor "#4a4a5a" -progressColor "#00d2ff" -playheadColor "#ff007f" -barWidth 3 -barSpacing 2 -onSeek { on_seek_event %v }]
$rightPanel add $wf -expand 1 -fill 1

# Event Log Container
set logBox [gcl::box -orientation vertical -spacing 6]
$logBox configure -cssClasses "demo-panel"
set logTitle [gcl::label -text "EVENT LOGGER" -xalign 0.0]
$logTitle configure -cssClasses "demo-section-title"
$logBox add $logTitle -expand 0 -fill 0

set log_scr [gcl::scrolledWindow -heightRequest 150 -vexpand 0]
set log_txt [gcl::text -editable 0 -wrapMode word]
$log_txt configure -cssClasses "log-view"
$log_scr configure -child $log_txt
$logBox add $log_scr -expand 1 -fill 1
$rightPanel add $logBox -expand 0 -fill 1


# --- Helper Procedures ---

proc log_message {msg} {
    set timeStr [clock format [clock seconds] -format "%H:%M:%S"]
    $::log_txt insert "end" "\[$timeStr\] $msg\n"
    puts "\[$timeStr\] $msg"
    flush stdout
}

proc choose_file {} {
    set file [gcl::fileDialog -title "Select Audio File" -action open]
    if {$file ne ""} {
        $::fileEntry configure -text $file
        log_message "Selected file: [file tail $file]"
        load_selected_file
    }
}

proc load_selected_file {} {
    set file [$::fileEntry cget -text]
    if {$file eq ""} {
        log_message "Error: No file selected."
        return
    }
    log_message "Initializing asynchronous decode pipeline..."
    log_message "Extracting audio peaks from [file tail $file]..."
    
    # Configure the audio widget to load the file for playback
    if {[catch {$::aud configure -filename $file} err]} {
        log_message "Error loading audio player: $err"
    }
    
    # Asynchronously load audio peaks
    if {[catch {$::wf configure -file $file} err]} {
        log_message "Error initializing decoder: $err"
    } else {
        log_message "Decoding started. Check element message queue..."
    }
}

proc apply_styles {} {
    set wc [$::entWaveColor cget -text]
    set pc [$::entProgressColor cget -text]
    set phc [$::entPlayheadColor cget -text]
    set bw [$::entBarWidth cget -text]
    set bs [$::entBarSpacing cget -text]

    $::wf configure -waveColor $wc -progressColor $pc -playheadColor $phc -barWidth $bw -barSpacing $bs
    log_message "Applied new styles: Wave=$wc, Progress=$pc, Playhead=$phc, Width=$bw, Spacing=$bs"
}

proc on_slider_changed {val} {
    if {[info exists ::in_timer_update] && $::in_timer_update} {
        return
    }
    # Seek the audio player
    if {[catch {
        set dur_us [$::aud getDuration]
        if {$dur_us > 0} {
            set seek_us [expr {wide($val * $dur_us)}]
            $::aud seek $seek_us
        }
    } err]} {
        # ignore or log
    }
    # Update playhead position on waveform
    $::wf configure -position $val
}

proc on_seek_event {pos} {
    # Update slider to match click position
    set ::in_timer_update 1
    $::playScale configure -value $pos
    unset ::in_timer_update
    
    # Seek the audio player
    if {[catch {
        set dur_us [$::aud getDuration]
        if {$dur_us > 0} {
            set seek_us [expr {wide($pos * $dur_us)}]
            $::aud seek $seek_us
        }
    } err]} {
        # ignore or log
    }
    $::wf configure -position $pos
    log_message "User Seek Event -> New Position: [expr {round($pos * 100)}]%"
}

proc clear_waveform {} {
    catch { $::aud stop }
    $::wf configure -zoom 1.0 -scroll 0.0
    $::wf clear
    $::playScale configure -value 0.0
    $::scaleZoom configure -value 1.0
    $::scaleScroll configure -value 0.0
    log_message "Cleared waveform data and reset zoom."
}

proc on_zoom_changed {val} {
    $::wf configure -zoom $val
    log_message "Zoom changed to: ${val}x"
}

proc on_scroll_changed {val} {
    $::wf configure -scroll $val
    log_message "Scroll position changed to: [expr {round($val * 100)}]%"
}

proc play_audio {} {
    if {[catch {$::aud play} err]} {
        log_message "Playback error: $err"
    } else {
        log_message "Playback started."
        start_playback_timer
    }
}

proc pause_audio {} {
    $::aud pause
    log_message "Playback paused."
}

proc stop_audio {} {
    $::aud stop
    $::wf configure -position 0.0
    set ::in_timer_update 1
    $::playScale configure -value 0.0
    unset ::in_timer_update
    log_message "Playback stopped."
}

proc update_playback_position {} {
    if {[catch {set playing [$::aud getPlaying]} err] || !$playing} {
        set ::playback_timer_active 0
        return
    }
    set pos_us [$::aud getPosition]
    set dur_us [$::aud getDuration]
    if {$dur_us > 0} {
        set pct [expr {double($pos_us) / double($dur_us)}]
        set ::in_timer_update 1
        $::playScale configure -value $pct
        unset ::in_timer_update
        $::wf configure -position $pct
    }
    after 100 update_playback_position
}

proc start_playback_timer {} {
    if {![info exists ::playback_timer_active] || !$::playback_timer_active} {
        set ::playback_timer_active 1
        update_playback_position
    }
}

# --- Initialization Log ---
log_message "Waveform visualizer loaded successfully."
if {[file exists $default_file]} {
    log_message "Found default recording in recordings directory."
    load_selected_file
} else {
    log_message "No default recording found. Please browse to select a media file."
}

$win show
gcl::mainLoop
