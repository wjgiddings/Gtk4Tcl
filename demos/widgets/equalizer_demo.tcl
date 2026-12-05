#!/usr/bin/tclsh
# Gtk4Tcl Demo: Equalizer Widget (gcl::equalizer)
# High-fidelity demonstration featuring the custom equalizer, bypass control,
# presets linear interpolation, and an animated mock neon spectrum analyzer.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# Create the main window
set win [gcl::window -title "Gtk4Tcl Graphic Equalizer & Analyzer" -width 620 -height 650]
$win signal_connect "close-request" {} { exit }

# Set dark theme styling for the demo components
gcl::apply_global_css {
    .demo-window {
        background-color: #0d0d0f;
    }
    .demo-header {
        background: linear-gradient(90deg, #00f6ff, #ff007f);
        padding: 4px;
        border-radius: 6px;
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
        margin-top: 8px;
    }
    .demo-panel {
        background-color: #16161a;
        padding: 10px;
        border-radius: 8px;
        border: 1px solid #22222a;
    }
    .log-view {
        background-color: #0d0d0f;
        color: #39ff14; /* Matrix Green */
        font-family: monospace;
        font-size: 9pt;
        padding: 8px;
    }
}
$win configure -cssClasses "demo-window"

# Main layout
set mainBox [gcl::box -orientation vertical -spacing 12]
$win add $mainBox

# Header title with gradient border effect
set hdrContainer [gcl::box -orientation horizontal]
$hdrContainer configure -cssClasses "demo-header" -hexpand 1
set hdrTitle [gcl::label -text "⚡ NEON SOUNDWAVE EQUALIZER ⚡" -xalign 0.5]
$hdrTitle configure -cssClasses "demo-header-title" -hexpand 1
$hdrContainer add $hdrTitle -expand 1 -fill 1
$mainBox add $hdrContainer -expand 0 -fill {1 0}

# 1. Equalizer Section
set eqPanel [gcl::box -orientation vertical -spacing 6]
$eqPanel configure -cssClasses "demo-panel"
set eqTitle [gcl::label -text "GRAPHIC EQUALIZER CONTROLS" -xalign 0.0]
$eqTitle configure -cssClasses "demo-section-title"
$eqPanel add $eqTitle -expand 0 -fill 0

# Instantiate our custom graphic equalizer widget
set eq [gcl::equalizer -bands {31 62 125 250 500 1k 2k 4k 8k 16k} -preamp 0.0 -bypass 0]
$eqPanel add $eq -expand 1 -fill 1
$mainBox add $eqPanel -expand 1 -fill 1

# 2. Simulated Spectrum Visualizer Section
set visPanel [gcl::box -orientation vertical -spacing 6]
$visPanel configure -cssClasses "demo-panel"
set visTitle [gcl::label -text "REALTIME ANALYZER SIMULATION" -xalign 0.0]
$visTitle configure -cssClasses "demo-section-title"
$visPanel add $visTitle -expand 0 -fill 0

# Create canvas for visualizer bars
set vis_cv [gcl::canvas -heightRequest 120 -vexpand 0 -hexpand 1]
$vis_cv configure -background "#0d0d0f"
$visPanel add $vis_cv -expand 1 -fill 1
$mainBox add $visPanel -expand 0 -fill {1 0}

# 3. Log Console Section
set logPanel [gcl::box -orientation vertical -spacing 6]
$logPanel configure -cssClasses "demo-panel"
set logTitle [gcl::label -text "EVENT LOGGER" -xalign 0.0]
$logTitle configure -cssClasses "demo-section-title"
$logPanel add $logTitle -expand 0 -fill 0

set log_scr [gcl::scrolledWindow -heightRequest 110 -vexpand 0]
set log_txt [gcl::text -editable 0 -wrapMode word]
$log_txt configure -cssClasses "log-view"
$log_scr add $log_txt
$logPanel add $log_scr -expand 1 -fill 1
$mainBox add $logPanel -expand 0 -fill {1 0}

# Logger helper
proc log_message {msg} {
    set time [clock format [clock seconds] -format "%H:%M:%S"]
    $::log_txt insert "end" "\[$time\] $msg\n"
    $::log_txt setCursor "end"
    $::log_txt scrollToMark "insert"
}

# Callback when equalizer settings are changed
proc on_eq_changed {args} {
    set band [dict get $args %b]
    set val [dict get $args %v]
    
    if {$band eq "all"} {
        log_message "Curve preset applied. All bands reset."
    } elseif {$band eq "preamp"} {
        log_message "Preamp gain adjusted to: [format "%+.1f" $val] dB"
    } elseif {$band eq "bypass"} {
        set state [expr {$val > 0 ? "ENABLED" : "DISABLED"}]
        log_message "Equalizer Bypass: $state"
    } else {
        log_message "Band '$band' gain set to: [format "%+.1f" $val] dB"
    }
}

# Bind callback
$eq configure -onChanged "on_eq_changed %w %b %v"

# Log initialization
log_message "Neon Soundwave Equalizer initialized."
log_message "Bands: [$eq cget -bands]"

# ---------------------------------------------------------------------------
# Spectrum Analyzer Simulation Setup
# ---------------------------------------------------------------------------
set bands_list [$eq cget -bands]
set N [llength $bands_list]

# Initial visualizer heights and bar items list
set vis_bars {}
for {set i 0} {$i < $N} {incr i} {
    # We will create visualizer rectangle bars. Let's set initial coordinates to 0.
    # We redraw/coords them in the update loop.
    set bid [$vis_cv create rect {0 0 0 0} -fill "#00ff88" -width 0 -outline ""]
    lappend vis_bars $bid
}

# Animation update loop
proc update_spectrum {} {
    if {![info exists ::win] || [info commands $::win] eq ""} { return }
    
    set w [winfo_width]
    set h [winfo_height]
    
    set marginX 50
    set padBottom 15
    set max_bar_h [expr {$h - $padBottom - 10}]
    
    set stepX [expr {double($w - 2.0 * $marginX) / ($::N - 1)}]
    set bar_w [expr {double($stepX) * 0.6}]
    
    set gains [$::eq get]
    set is_bypass [$::eq cget -bypass]
    
    for {set i 0} {$i < $::N} {incr i} {
        set band [lindex $::bands_list $i]
        set gain [dict get $gains $band]
        
        # Calculate target amplitude based on fader gain (-12dB to +12dB)
        # Bypassed shows minimal flat activity
        if {$is_bypass} {
            set amp 0.1
        } else {
            set amp [expr {($gain + 12.0) / 24.0}]
        }
        
        # Add animated wave noise
        set noise [expr {rand() * 0.15}]
        set factor [expr {($amp * 0.7) + $noise + 0.1}]
        if {$factor > 1.0} { set factor 1.0 }
        
        set bar_height [expr {$max_bar_h * $factor}]
        
        # Coordinates
        set x1 [expr {$marginX + $i * $stepX - $bar_w / 2.0}]
        set x2 [expr {$x1 + $bar_w}]
        set y1 [expr {$h - $padBottom - $bar_height}]
        set y2 [expr {$h - $padBottom}]
        
        set bid [lindex $::vis_bars $i]
        $::vis_cv coords $bid [list $x1 $y1 $x2 $y2]
        
        # Premium Glow Aesthetic Color Shifts:
        # High bands / peaks turn magenta, middle cyan, lower green.
        if {$is_bypass} {
            $::vis_cv itemconfigure $bid -fill "#44444b"
        } elseif {$factor > 0.75} {
            $::vis_cv itemconfigure $bid -fill "#ff007f" ;# Neon pink/magenta
        } elseif {$factor > 0.45} {
            $::vis_cv itemconfigure $bid -fill "#00f6ff" ;# Neon cyan
        } else {
            $::vis_cv itemconfigure $bid -fill "#39ff14" ;# Neon green
        }
    }
    
    # Re-trigger after 50ms (20 FPS animation)
    after 50 update_spectrum
}

# Helpers to get visualizer dimensions safely
proc winfo_width {} {
    set ptr [$::vis_cv pointer]
    if {$ptr == 0} { return 400 }
    return [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
}

proc winfo_height {} {
    set ptr [$::vis_cv pointer]
    if {$ptr == 0} { return 120 }
    return [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
}

# Start visualizer once window is shown/realized
after 200 update_spectrum

# Show main window
$win show

gcl::mainLoop
