#!/usr/bin/tclsh
# Gtk4Tcl Demo: Webcam Widget (gcl::webcam)
# High-fidelity demonstration showcasing GStreamer-backed webcam streaming,
# real-time parameter configuration, built-in control overlays, and snapshot preview gallery.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
# Force GStreamer v4l2src to use libv4l2 for transparent format conversion and MJPEG decoding
set ::env(GST_V4L2_USE_LIBV4L2) 1
# Force legacy GL renderer to prevent ngl renderer async buffer flipping flicker
set ::env(GSK_RENDERER) "gl"
package require Gtk4Tcl

gcl::init

# Create the main window
set win [gcl::window -title "Gtk4Tcl Webcam Streamer & Gallery" -width 950 -height 650]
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
    .preview-box {
        background-color: #0d0d0f;
        border: 1px dashed #33333f;
        border-radius: 6px;
    }
}

# Main layout
set mainBox [gcl::box -orientation vertical -spacing 10]
$win add $mainBox

# Header title
set hdrContainer [gcl::box -orientation horizontal]
$hdrContainer configure -cssClasses "demo-header" -hexpand 1
set hdrTitle [gcl::label -text "GTK4 WEBCAM CAPTURE STATION" -xalign 0.5]
$hdrTitle configure -cssClasses "demo-header-title" -hexpand 1
$hdrContainer add $hdrTitle -expand 1 -fill 1
$mainBox add $hdrContainer -expand 0 -fill {1 0}

# 2-Column Pane layout (Webcam view on the left, controls/preview on the right)
set paneBox [gcl::box -orientation horizontal -spacing 12]
$mainBox add $paneBox -expand 1 -fill 1

# ================= Left Column: Webcam Viewer =================
set leftPanel [gcl::box -orientation vertical -spacing 6 -hexpand 1 -vexpand 1]
$leftPanel configure -cssClasses "demo-panel"
set leftTitle [gcl::label -text "LIVE VIEWER" -xalign 0.0]
$leftTitle configure -cssClasses "demo-section-title"
$leftPanel add $leftTitle -expand 0 -fill 0

# Instantiate our custom webcam widget
set webCam [gcl::webcam -device "/dev/video0" -controls 1 -onChanged {demo_callback %b %v}]
$leftPanel add $webCam -expand 1 -fill 1
$paneBox add $leftPanel -expand 1 -fill 1

# ================= Right Column: Controls & Preview =================
set rightPanel [gcl::box -orientation vertical -spacing 10 -widthRequest 380 -hexpand 0]
$paneBox add $rightPanel -expand 0 -fill {0 1}

# 1. Parameter Settings
set settingsBox [gcl::box -orientation vertical -spacing 6]
$settingsBox configure -cssClasses "demo-panel"
set settingsTitle [gcl::label -text "CAMERA PARAMETERS" -xalign 0.0]
$settingsTitle configure -cssClasses "demo-section-title"
$settingsBox add $settingsTitle -expand 0 -fill 0

# Resolution select row
set rowRes [gcl::box -orientation horizontal -spacing 10]
set lblRes [gcl::label -text "Resolution:" -xalign 0.0 -widthRequest 100]
set resList [list "Default" "640x480" "1280x720" "1920x1080"]
set selectRes [gcl::dropDown -model $resList -selected 0 -hexpand 1]
$selectRes configure -onChanged {apply_resolution %s}
$rowRes add $lblRes -expand 0 -fill 0
$rowRes add $selectRes -expand 1 -fill 1
$settingsBox add $rowRes -expand 0 -fill 1

# FPS select row
set rowFps [gcl::box -orientation horizontal -spacing 10]
set lblFps [gcl::label -text "Target FPS:" -xalign 0.0 -widthRequest 100]
set fpsList [list "Default" "15" "30" "60"]
set selectFps [gcl::dropDown -model $fpsList -selected 0 -hexpand 1]
$selectFps configure -onChanged {apply_fps %s}
$rowFps add $lblFps -expand 0 -fill 0
$rowFps add $selectFps -expand 1 -fill 1
$settingsBox add $rowFps -expand 0 -fill 1

# Overlay controls toggle row
set rowOverlay [gcl::box -orientation horizontal -spacing 10]
set lblOverlay [gcl::label -text "Show Overlay:" -xalign 0.0 -widthRequest 100]
set toggleOverlay [gcl::checkButton -label "Active controls on stream view"]
$toggleOverlay configure -active 1 -onToggled {apply_overlay %v}
$rowOverlay add $lblOverlay -expand 0 -fill 0
$rowOverlay add $toggleOverlay -expand 1 -fill 1
$settingsBox add $rowOverlay -expand 0 -fill 1

# Webcam Power Switch row (On/Off)
set rowPower [gcl::box -orientation horizontal -spacing 10]
set lblPower [gcl::label -text "Webcam Power:" -xalign 0.0 -widthRequest 100]
set btnPower [gcl::button -label "Turn Off" -hexpand 1]
$btnPower configure -onClicked {toggle_power}
$rowPower add $lblPower -expand 0 -fill 0
$rowPower add $btnPower -expand 1 -fill 1
$settingsBox add $rowPower -expand 0 -fill 1

$rightPanel add $settingsBox -expand 0 -fill 1

# 2. Latest Snapshot Gallery
set galleryBox [gcl::box -orientation vertical -spacing 6]
$galleryBox configure -cssClasses "demo-panel"
set galleryTitle [gcl::label -text "LATEST SNAPSHOT PREVIEW" -xalign 0.0]
$galleryTitle configure -cssClasses "demo-section-title"
$galleryBox add $galleryTitle -expand 0 -fill 0

set snapFrame [gcl::box -orientation vertical -heightRequest 180 -hexpand 1]
$snapFrame configure -cssClasses "preview-box"
set snapPic [gcl::picture -keepAspectRatio 1]
$snapFrame add $snapPic -expand 1 -fill 1

$galleryBox add $snapFrame -expand 1 -fill 1
$rightPanel add $galleryBox -expand 1 -fill 1

# 3. Log Console
set logBox [gcl::box -orientation vertical -spacing 6]
$logBox configure -cssClasses "demo-panel"
set logTitle [gcl::label -text "EVENT LOGGER" -xalign 0.0]
$logTitle configure -cssClasses "demo-section-title"
$logBox add $logTitle -expand 0 -fill 0

set log_scr [gcl::scrolledWindow -heightRequest 120 -vexpand 0]
set log_txt [gcl::text -editable 0 -wrapMode word]
$log_txt configure -cssClasses "log-view"
$log_scr configure -child $log_txt
$logBox add $log_scr -expand 1 -fill 1

$rightPanel add $logBox -expand 0 -fill 1

# ================= Procedures & Event Handlers =================

proc log_message {msg} {
    set timeStr [clock format [clock seconds] -format "%H:%M:%S"]
    $::log_txt insert "end" "\[$timeStr\] $msg\n"
}

proc demo_callback {action value} {
    log_message "Event: $action -> $value"
    if {$action eq "snapshot"} {
        if {$value ne "base64"} {
            # Update the snapshot preview frame
            $::snapPic configure -file $value
            log_message "Loaded thumbnail preview: [file tail $value]"
        }
    } elseif {$action eq "record_start"} {
        log_message "Recording started -> Output: [file tail $value]"
    } elseif {$action eq "record_stop"} {
        log_message "Recording completed -> Saved: [file tail $value]"
    } elseif {$action eq "stop"} {
        $::btnPower configure -label "Turn On"
    } elseif {$action eq "play"} {
        $::btnPower configure -label "Turn Off"
    }
}

proc toggle_power {} {
    set label [$::btnPower cget -label]
    if {$label eq "Turn Off"} {
        $::webCam stop
        $::btnPower configure -label "Turn On"
    } else {
        $::webCam play
        $::btnPower configure -label "Turn Off"
    }
}

proc apply_resolution {res} {
    if {$res eq "Default"} {
        $::webCam configure -resolution ""
        log_message "Set resolution to: Default"
    } else {
        $::webCam configure -resolution $res
        log_message "Set resolution to: $res"
    }
}

proc apply_fps {fps} {
    if {$fps eq "Default"} {
        $::webCam configure -fps ""
        log_message "Set framerate to: Default"
    } else {
        $::webCam configure -fps $fps
        log_message "Set framerate to: $fps fps"
    }
}

proc apply_overlay {active} {
    $::webCam configure -controls $active
    log_message "Set overlay visibility to: $active"
}

# Start streaming automatically
after 500 {
    catch {
        $webCam start
        log_message "Initialized webcam stream on device: [$webCam cget -device]"
    } err
    if {$err ne ""} {
        log_message "Error: $err"
    }
}

# Run the application
log_message "Webcam demo started. Press 'Play' to initiate stream."
$win show

gcl::mainLoop
