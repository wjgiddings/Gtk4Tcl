#!/usr/bin/tclsh
# Gtk4Tcl Multimedia & Web Showcase

# Disable WebKit sandbox for restricted environments
set ::env(WEBKIT_FORCE_SANDBOX) 0
set ::env(WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS) 1
set ::env(WEBKIT_DISABLE_COMPOSITING_MODE) 1

set scriptDir [file dirname [file normalize [info script]]]
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# CSS for Multimedia Demo
set css {
    progressbar.vis-bar trough {
        background: transparent;
        border: none;
        min-height: 120px;
    }
    progressbar.vis-bar progress {
        background-color: #00ff00;
        background-image: none;
        border: none;
        border-radius: 0;
        box-shadow: 0 0 10px #00ff00;
    }
    .vis-box {
        background: black;
        padding: 5px;
        border: 1px solid #444;
        border-radius: 4px;
        margin-bottom: 20px;
    }
}

set win [gcl::window -title "Multimedia & Web Showcase" -defaultSize {1024 768} -style $css]
set ::running 1
$win configure -onClose { set ::running 0; exit }

set main_box [gcl::box -orientation vertical -spacing 10]
$win add $main_box

# --- Header ---
set header [gcl::box -orientation horizontal -spacing 10 -style "box { background: #333; padding: 10px; }"]
set title_lbl [gcl::label -markup "<span color='white' size='x-large' weight='bold'>Gtk4Tcl Multimedia</span>"]
$header add $title_lbl
$main_box add $header

# --- Notebook for different sections ---
set nb [gcl::notebook]
$main_box add $nb -expand 1 -fill 1

# --- Web Section ---
set web_box [gcl::box -orientation vertical -spacing 5]
set url_box [gcl::box -orientation horizontal -spacing 5]
set url_ent [gcl::entry -text "https://www.google.com" -hexpand 1]
set go_btn [gcl::button -text "Go"]

$url_box add $url_ent -expand 1 -fill 1
$url_box add $go_btn

set web [gcl::webView -hexpand 1 -vexpand 1]
$web_box add $url_box
$web_box add $web -expand 1 -fill 1

$go_btn configure -onClicked {
    set url [$url_ent get]
    $web loadUri $url
}

$web loadUri "https://www.wikipedia.org"

$nb add $web_box -label "Web Browser"

# --- Video Section ---
set vid_box [gcl::box -orientation vertical -spacing 10 -style "box { padding: 20px; }"]
set vid [gcl::video -hexpand 1 -vexpand 1 -autoplay 0 -loop 1]
$vid_box add $vid -expand 1 -fill 1

set controls [gcl::box -orientation horizontal -spacing 10 -halign 1]
set play_btn [gcl::button -text "Play"]
set pause_btn [gcl::button -text "Pause"]
set stop_btn [gcl::button -text "Stop"]

$controls add $play_btn
$controls add $pause_btn
$controls add $stop_btn
$vid_box add $controls

$play_btn configure -onClicked { $vid play }
$pause_btn configure -onClicked { $vid pause }
$stop_btn configure -onClicked { $vid stop }

set status_lbl [gcl::label -text "Note: Load a local video file to test playback."]
$vid_box add $status_lbl

set load_btn [gcl::button -text "Load Video File..."]
$vid_box add $load_btn

$load_btn configure -onClicked {
    set file [gcl::fileDialog -title "Select Video File"]
    if {$file ne ""} {
        $vid configure -file $file
        $status_lbl configure -text "Loaded: [file tail $file]"
    }
}

$nb add $vid_box -label "Video Player"

# --- Audio Section ---
set aud_box [gcl::box -orientation vertical -spacing 15 -style "box { background-color: #242424; padding: 30px; border-radius: 15px; }"]

# Waveform Visualizer simulation (Green Polyline)
set vis_box [gcl::box -orientation vertical -styleClass "vis-box" -hexpand 1 -heightRequest 120]
set ::vis_img [gcl::picture -hexpand 1 -vexpand 1]
$vis_box add $::vis_img
$aud_box add $vis_box

set aud_header [gcl::box -orientation horizontal -spacing 10]
set aud_icon [gcl::image -iconName "audio-x-generic" -pixelSize 64]
set aud_info [gcl::box -orientation vertical]
set aud_title [gcl::label -text "Audio Player" -style "font-weight: bold; font-size: 14pt;"]
set ::aud_status [gcl::label -text "No file loaded" -style "opacity: 0.7;"]
$aud_info add $aud_title
$aud_info add $aud_status
$aud_header add $aud_icon
$aud_header add $aud_info
$aud_box add $aud_header

# In GTK4, GtkVideo is also used for audio playback
set aud [gcl::audio -visible 0 -autoplay 1] 
$aud_box add $aud

set aud_scale [gcl::scale -orientation horizontal -drawValue 0 -hexpand 1 -style "scale { margin-top: 10px; }"]
$aud_box add $aud_scale

set aud_controls [gcl::box -orientation horizontal -spacing 10 -halign 1]
# ... (rest of controls)
set aud_play [gcl::button -iconName "media-playback-start-symbolic" -styleClass "suggested-action"]
set aud_pause [gcl::button -iconName "media-playback-pause-symbolic"]
set aud_stop [gcl::button -iconName "media-playback-stop-symbolic"]

$aud_controls add $aud_play
$aud_controls add $aud_pause
$aud_controls add $aud_stop
$aud_box add $aud_controls

$aud_play configure -onClicked { $aud play }
$aud_pause configure -onClicked { $aud pause }
$aud_stop configure -onClicked { $aud stop }
# Sync scale with media
set ::seeking 0
proc update_media_pos {aud scale} {
    if {!$::running} return
    if {[info commands $aud] eq "" || [info commands $scale] eq ""} return
    
    if {$::seeking > 0} {
        incr ::seeking -1
        after 500 [list update_media_pos $aud $scale]
        return
    }

    set duration [$aud getDuration]
    if {$duration > 0} {
        $scale configure -upper $duration
        set pos [$aud getPosition]
        # Programmatic update - won't trigger -onSeek
        $scale set $pos
        
        set dur_str [format_time $duration]
        set pos_str [format_time $pos]
        set fname [file tail [$aud cget -file]]
        $::aud_status configure -text "$pos_str / $dur_str - $fname"
    }
    after 500 [list update_media_pos $aud $scale]
}

# Waveform Simulation Data
set ::waveform_data {}
proc generate_fake_waveform {} {
    set ::waveform_data {}
    for {set i 0} {$i < 200} {incr i} {
        # Create some clusters of high/low "energy"
        set energy [expr {abs(sin($i * 0.05)) * 0.6 + 0.4}]
        lappend ::waveform_data [expr {$energy * (rand() * 0.5 + 0.8)}]
    }
}
generate_fake_waveform

proc update_visualizer {aud} {
    if {!$::running} return
    if {[info commands $aud] eq ""} return
    
    set playing [$aud getPlaying]
    set duration [$aud getDuration]
    set position [$aud getPosition]
    set data_count [llength $::waveform_data]
    
    set start_idx 0
    if {$duration > 0} {
        set ratio [expr {double($position) / $duration}]
        set start_idx [expr {int($ratio * ($data_count - 100))}]
    }

    set width 1000
    set height 150
    set points {}
    set num_points 250
    for {set i 0} {$i < $num_points} {incr i} {
        set x [expr {$i * ($width / double($num_points))}]
        if {$playing && $duration > 0} {
            set idx [expr {($start_idx + $i) % $data_count}]
            set val [lindex $::waveform_data $idx]
            # Intense jitter for high-energy feel
            set val [expr {$val * (rand() * 0.4 + 0.8)}]
        } else {
            set val 0
        }
        # Centered oscillation scaled to fit within height (150px)
        set y [expr {$height/2.0 + ($val * $height * 0.4 * (rand() > 0.5 ? 1 : -1))}]
        lappend points "[format %.1f $x],[format %.1f $y]"
    }
    
    set polyline [join $points " "]
    set svg "<?xml version='1.0' encoding='UTF-8'?>
<svg width='$width' height='$height' viewBox='0 0 $width $height' xmlns='http://www.w3.org/2000/svg'>
    <defs>
        <filter id='glow'>
            <feGaussianBlur stdDeviation='2' result='coloredBlur'/>
            <feMerge>
                <feMergeNode in='coloredBlur'/>
                <feMergeNode in='SourceGraphic'/>
            </feMerge>
        </filter>
    </defs>
    <rect width='100%' height='100%' fill='#0a0a0a'/>
    <g stroke='#1a1a1a' stroke-width='1'>
        <line x1='0' y1='50%' x2='100%' y2='50%'/>
        <line x1='25%' y1='0' x2='25%' y2='100%'/>
        <line x1='50%' y1='0' x2='50%' y2='100%'/>
        <line x1='75%' y1='0' x2='75%' y2='100%'/>
    </g>
    <polyline points='$polyline' fill='none' stroke='#00ff44' stroke-width='2' stroke-linejoin='round' filter='url(#glow)'/>
</svg>"
    
    set ::vis_toggle [expr {![info exists ::vis_toggle] ? 0 : !$::vis_toggle}]
    set fname "/dev/shm/waveform_temp_${::vis_toggle}.svg"
    
    set f [open $fname w]
    puts $f $svg
    close $f
    
    $::vis_img configure -file $fname -keepAspectRatio 0
    after 40 [list update_visualizer $aud]
}

proc format_time {ms} {
    set seconds [expr {$ms / 1000000}]
    set mins [expr {$seconds / 60}]
    set secs [expr {$seconds % 60}]
    return [format "%02d:%02d" $mins $secs]
}

proc on_seek {aud scale val} {
    set ::seeking 3 ;# Skip updates to let backend stabilize
    $aud seek [expr {wide($val)}]
    return 0 ;# Allow GTK to finish visual update
}

$aud_scale configure -onSeek { on_seek $aud $aud_scale %2 }
update_media_pos $aud $aud_scale
update_visualizer $aud

set aud_load_btn [gcl::button -text "Load Audio File..."]
$aud_box add $aud_load_btn

$aud_load_btn configure -onClicked {
    set file [gcl::fileDialog -title "Select Audio File"]
    if {$file ne ""} {
        set full_path [file normalize $file]
        $aud configure -file $full_path
        $aud_status configure -text "Loaded: [file tail $file]"
        # Re-generate waveform for the new file
        generate_fake_waveform
    }
}

$nb add $aud_box -label "Audio Player"

$win show
gcl::mainLoop
