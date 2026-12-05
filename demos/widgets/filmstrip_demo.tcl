#!/usr/bin/tclsh
# Gtk4Tcl Demo: FilmStrip Widget (gcl::filmStrip)
# High-fidelity demonstration of video frame extraction and interactive seek synchronizations.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
# Force legacy GL renderer to prevent ngl renderer async buffer flipping flicker
set ::env(GSK_RENDERER) "gl"
package require Gtk4Tcl

gcl::init

# Create the main window
set win [gcl::window -title "Gtk4Tcl Video FilmStrip Interactive Station" -width 1000 -height 700]
$win signal_connect "close-request" {} { exit }

# Set a rich theme styling for the components
gcl::apply_global_css {
    window {
        background-color: #0b0b0d;
    }
    .demo-header {
        background: linear-gradient(135deg, #16161a 0%, #1e1e24 100%);
        padding: 6px;
        border-radius: 8px;
        margin-bottom: 12px;
        border-bottom: 2px solid #00f6ff;
    }
    .demo-header-title {
        color: #00f6ff;
        font-size: 15pt;
        font-weight: 900;
        font-family: 'Outfit', 'Inter', sans-serif;
        padding: 8px 16px;
        letter-spacing: 2px;
    }
    .demo-panel {
        background-color: #121216;
        padding: 14px;
        border-radius: 10px;
        border: 1px solid #1f1f28;
    }
    .section-title {
        color: #888899;
        font-size: 9pt;
        font-weight: bold;
        letter-spacing: 1px;
        margin-bottom: 8px;
    }
    .btn-action {
        background: linear-gradient(to bottom, #1d1d26, #15151e);
        color: #ffffff;
        border: 1px solid #2d2d3a;
        border-radius: 6px;
        padding: 6px 12px;
        font-weight: bold;
    }
    .btn-action:hover {
        background: #00f6ff;
        color: #0d0d0f;
        border-color: #00f6ff;
    }
    .log-view {
        background-color: #08080a;
        color: #00ff66;
        font-family: 'Fira Code', monospace;
        font-size: 8.5pt;
        padding: 8px;
        border-radius: 6px;
        border: 1px solid #14141a;
    }
}

# Main Layout
set mainBox [gcl::box -orientation vertical -spacing 10 -margin 12]
$win add $mainBox

# Header title
set hdrContainer [gcl::box -orientation horizontal]
$hdrContainer configure -cssClasses "demo-header" -hexpand 1
set hdrTitle [gcl::label -text "GTK4 VIDEO FILMSTRIP PREVIEWER" -xalign 0.5]
$hdrTitle configure -cssClasses "demo-header-title" -hexpand 1
$hdrContainer add $hdrTitle -expand 1 -fill 1
$mainBox add $hdrContainer -expand 0 -fill {1 0}

# Content area
set contentBox [gcl::box -orientation horizontal -spacing 12]
$mainBox add $contentBox -expand 1 -fill 1

# ================= Left Column: Controls & Settings =================
set sidebar [gcl::box -orientation vertical -spacing 12 -widthRequest 300 -hexpand 0]
$contentBox add $sidebar -expand 0 -fill {0 1}

# 1. File Selector Panel
set filePanel [gcl::box -orientation vertical -spacing 8]
$filePanel configure -cssClasses "demo-panel"
set fileTitle [gcl::label -text "VIDEO SOURCE" -xalign 0.0]
$fileTitle configure -cssClasses "section-title"
$filePanel add $fileTitle

set pathLabel [gcl::label -text "No video file loaded." -xalign 0.0 -wrapMode char]
$pathLabel configure -style "color: #a0a0b0; font-size: 9pt;"
$filePanel add $pathLabel

set browseBtn [gcl::button -text "Browse Video..." -cssClasses "btn-action"]
$filePanel add $browseBtn
$sidebar add $filePanel

# 2. FilmStrip Configuration Panel
set configPanel [gcl::box -orientation vertical -spacing 8]
$configPanel configure -cssClasses "demo-panel"
set configTitle [gcl::label -text "FILMSTRIP SETTINGS" -xalign 0.0]
$configTitle configure -cssClasses "section-title"
$configPanel add $configTitle

# Frame Count Slider
$configPanel add [gcl::label -text "Number of Frames" -xalign 0.0]
set frameScale [gcl::scale -orientation horizontal -from 4 -to 12 -value 6 -digits 0 -drawValue 1]
$configPanel add $frameScale

# Frame Width Slider
$configPanel add [gcl::label -text "Frame Width (px)" -xalign 0.0]
set widthScale [gcl::scale -orientation horizontal -from 80 -to 200 -value 120 -digits 0 -drawValue 1]
$configPanel add $widthScale

# Frame Height Slider
$configPanel add [gcl::label -text "Frame Height (px)" -xalign 0.0]
set heightScale [gcl::scale -orientation horizontal -from 60 -to 150 -value 90 -digits 0 -drawValue 1]
$configPanel add $heightScale

set applyBtn [gcl::button -text "Generate FilmStrip" -cssClasses "btn-action"]
$configPanel add $applyBtn
$sidebar add $configPanel

# 3. Status Logs
set logPanel [gcl::box -orientation vertical -spacing 6 -vexpand 1]
$logPanel configure -cssClasses "demo-panel"
set logTitle [gcl::label -text "STATUS LOG" -xalign 0.0]
$logTitle configure -cssClasses "section-title"
$logPanel add $logTitle

set logText [gcl::text -wrapMode word]
$logText configure -cssClasses "log-view" -hexpand 1 -vexpand 1
$logPanel add $logText -expand 1 -fill 1
$sidebar add $logPanel

# Helper: Log messages
proc log_msg {msg} {
    global logText
    set timestamp [clock format [clock seconds] -format "%H:%M:%S"]
    $logText insert end "\[$timestamp\] $msg\n"
}

# ================= Right Column: Video & FilmStrip =================
set rightPanel [gcl::box -orientation vertical -spacing 12 -hexpand 1 -vexpand 1]
$contentBox add $rightPanel -expand 1 -fill 1

# Video Player Panel
set playerPanel [gcl::box -orientation vertical -spacing 6 -hexpand 1 -vexpand 1]
$playerPanel configure -cssClasses "demo-panel"
set playerTitle [gcl::label -text "INTERACTIVE PLAYBACK" -xalign 0.0]
$playerTitle configure -cssClasses "section-title"
$playerPanel add $playerTitle

set videoPlayer [gcl::video]
$playerPanel add $videoPlayer -expand 1 -fill 1
$rightPanel add $playerPanel -expand 1 -fill 1

# FilmStrip Container Panel
set stripPanel [gcl::box -orientation vertical -spacing 6 -hexpand 1 -vexpand 0]
$stripPanel configure -cssClasses "demo-panel"
set stripTitle [gcl::label -text "FILMSTRIP PREVIEW (CLICK THUMBNAIL TO SEEK)" -xalign 0.0]
$stripTitle configure -cssClasses "section-title"
$stripPanel add $stripTitle

# Placeholder for the filmstrip widget
set filmStripWidget ""
set filmStripContainer [gcl::box -orientation horizontal -spacing 0 -homogeneous 1]
$stripPanel add $filmStripContainer -expand 1 -fill 1
$rightPanel add $stripPanel -expand 0 -fill {1 0}

# ================= Callbacks and Handlers =================

# 1. File Browsing
$browseBtn configure -onClicked {
    set filters {
        {"Video Files" {*.mp4 *.mkv *.avi *.mov *.webm}}
        {"All Files" {*}}
    }

    set fname [gcl::fileDialog -fileFilters $filters -title "Select Video File" -action open -parent $win]
    if {$fname ne ""} {
        set currentFile $fname
        $pathLabel configure -text [file tail $fname]
        log_msg "Loaded new video source: [file tail $fname]"
        generate_strip
    }
}


# 2. Generate Strip
proc generate_strip {} {
    global currentFile filmStripWidget filmStripContainer frameScale widthScale heightScale videoPlayer
    if {![info exists currentFile] || $currentFile eq ""} {
        log_msg "Error: Please select a video file first."
        return
    }

    # Load video into player
    $videoPlayer configure -file $currentFile

    # Destroy previous widget if exists
    if {$filmStripWidget ne ""} {
        $filmStripWidget destroy
        set filmStripWidget ""
    }

    # Get configuration settings
    set num_frames [expr {int([$frameScale cget -value])}]
    set f_w [expr {int([$widthScale cget -value])}]
    set f_h [expr {int([$heightScale cget -value])}]

    log_msg "Generating $num_frames frame thumbnails ($f_w x $f_h)..."

    # Create filmstrip widget
    set filmStripWidget [gcl::filmStrip \
        -frames $num_frames \
        -width $f_w \
        -height $f_h \
        -onSelect { on_frame_selected %i %t %v } \
    ]

    # Add to container
    $filmStripContainer add $filmStripWidget -expand 1 -fill 1

    # Load video file to trigger extraction
    $filmStripWidget configure -file $currentFile
}

# 3. Frame Selected
proc on_frame_selected {idx timestamp fraction} {
    global videoPlayer
    set sec [format "%.2f" $timestamp]
    set pct [format "%.1f" [expr {$fraction * 100}]]
    log_msg "Thumbnail #$idx clicked. Seeking to: $sec s ($pct%)."
    
    # Seek to microseconds (int64)
    set micro [expr {wide($timestamp * 1000000)}]
    $videoPlayer seek $micro
    $videoPlayer play
}

$applyBtn signal_connect "clicked" {} {
    generate_strip
}

# Initialize with the default recording if present
set default_rec "demos/recordings/recording_1781370250.mkv"
if {[file exists $default_rec]} {
    set currentFile [file normalize $default_rec]
    $pathLabel configure -text [file tail $currentFile]
    log_msg "Found default recording: [file tail $currentFile]"
    # Wait a short moment to let UI settle before rendering first strip
    after 500 generate_strip
} else {
    log_msg "Ready. Please select a video file to begin."
}

# Show window and start loop
$win show
gcl::mainLoop
