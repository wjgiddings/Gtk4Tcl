#!/usr/bin/tclsh
# Gtk4Tcl Demo: window (Sizing, Positioning, and Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# 1. Window Sizing & Styling
# -width and -height set the initial window size
# -style applies universal CSS to the window background
set win [gcl::window  \
    -width 500 -height 500 \
    -style "window { background-color: #212529; color: #f8f9fa; }"]

set box [gcl::box -orientation vertical -spacing 12 -style "box { padding: 28px; }"]
$win add $box

$box add [gcl::label \
    -text "<span size='large'><b>Window Control Dashboard</b></span>" \
    -useMarkup 1]

# ── Positioning ────────────────────────────────────────────────────────────
$box add [gcl::label -text "<span size='small' color='#6c757d'>POSITIONING</span>" -useMarkup 1]

$box add [gcl::button -text "Center on Screen" \
    -onClicked { $win center }]

$box add [gcl::button -text "Move to Top-Left (50, 50)" \
    -onClicked { $win configure -x 50 -y 50 }]

# ── Sizing ─────────────────────────────────────────────────────────────────
$box add [gcl::label -text "<span size='small' color='#6c757d'>SIZING</span>" -useMarkup 1]

$box add [gcl::button -text "Size: 50% of Monitor" \
    -onClicked { $win configure -setSize 0.5 }]

$box add [gcl::button -text "Size: 25% of Monitor" \
    -onClicked { $win configure -setSize 0.25 }]

$box add [gcl::button -text "Restore Default Size (500 × 500)" \
    -style "button { background: #198754; color: white; font-weight: bold; }" \
    -onClicked {
        $win configure -maximized 0
        # The WM handles unmaximize asynchronously; delay the size reset so the
        # restore completes before gtk_window_set_default_size is applied.
        after 200 [list $win defaultSize 500 500]
    }]

# ── State ──────────────────────────────────────────────────────────────────
$box add [gcl::label -text "<span size='small' color='#6c757d'>STATE</span>" -useMarkup 1]

$box add [gcl::button -text "Maximize" \
    -onClicked { $win maximize }]

$box add [gcl::button -text "Minimize / Iconify" \
    -style "button { background: #ffc107; color: #212529; font-weight: bold; }" \
    -onClicked { $win minimize }]

# ── Monitor ────────────────────────────────────────────────────────────────
set num_monitors [gcl::monitors]
set current_monitor 0

$box add [gcl::label -text "<span size='small' color='#6c757d'>MONITOR</span>" -useMarkup 1]

set mon_label [gcl::label \
    -text "<span size='small' color='#adb5bd'>Monitors detected: <b>$num_monitors</b>  |  Active: <b>0</b></span>" \
    -useMarkup 1]
$box add $mon_label

if {$num_monitors > 1} {
    $box add [gcl::button -text "Move to Next Monitor (fullscreen)" \
        -style "button { background: #0d6efd; color: white; font-weight: bold; }" \
        -onClicked {
            set current_monitor [expr {($current_monitor + 1) % $num_monitors}]
            $mon_label configure \
                -text "<span size='small' color='#adb5bd'>Monitors detected: <b>$num_monitors</b>  |  Active: <b>$current_monitor</b></span>"
            $win moveToMonitor $current_monitor
        }]
} else {
    $box add [gcl::label \
        -text "<span size='small' color='#6c757d'><i>Single monitor — moveToMonitor requires multiple screens</i></span>" \
        -useMarkup 1 -wrap 1]
}

# ── Close ──────────────────────────────────────────────────────────────────
# Use 'destroy' (gtk_window_destroy) rather than 'close' (gtk_window_close):
# gtk_window_close only emits close-request; destroy always terminates the window.
$box add [gcl::button -text "Close Application" \
    -style "button { background: #dc3545; color: white; font-weight: bold; }" \
    -onClicked { $win destroy }]

# Initial placement
$win show
$win center

gcl::mainLoop
