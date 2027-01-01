#!/usr/bin/env tclsh
# Gtk4Tcl Demo & Stress Test: gcl::preferencesDialog
# Usage:
#   tclsh demos/widgets/preferences_dialog_demo.tcl          ;# Interactive demo
#   tclsh demos/widgets/preferences_dialog_demo.tcl --test   ;# Automated 20-cycle lifecycle & crash test

set script_dir [file dirname [file normalize [info script]]]
set root_dir   [file normalize [file join $script_dir ".." ".."]]
set auto_path [linsert $auto_path 0 $root_dir [file join $root_dir src]]

package require Gtk4Tcl

set ::appPrefs [dict create \
    autosave     1 \
    interval     60 \
    theme        "system" \
    sl_font      "Gentium Plus 12" \
    accent       "#d35400" \
    ai.provider  "gemini" \
    ai.timeout   30 \
    ai.api_key   "" \
    ai.endpoint  "https://api.example.com/v1" \
    work_dir     "/tmp" \
]

proc validateUrl {val prefs} {
    if {$val eq ""} { return "" }
    if {![regexp {^https?://} $val]} {
        return "Endpoint URL must start with http:// or https://"
    }
    return ""
}

proc onSaveApiKey {dlg key val} {
    puts "Saved API key (length [string length $val])"
}

proc buildStatusRow {dlg key initialVal} {
    set box [gcl::box -orientation horizontal -spacing 8]
    set badge [gcl::label -text "<span foreground='#2ec27e'><b>● Ready</b></span>" -useMarkup 1 -halign start]
    $box add $badge
    return $box
}

proc openPrefsDialog {parent {onApplyCb ""}} {
    if {$onApplyCb eq ""} {
        set onApplyCb [list apply {{newPrefs} {
            set ::appPrefs $newPrefs
            puts "Applied prefs: $newPrefs"
        }}]
    }

    set dlg [gcl::preferencesDialog \
        -title "Conze Suite Preferences" \
        -parent $parent \
        -prefs $::appPrefs \
        -onApply $onApplyCb \
        -onHelp  [list apply {{d} { puts "Help requested (F1 / Help button)" }}]]

    $dlg addPage general "General" \
        -subtitle "Core workspace, typography, and appearance settings." \
        -rows {
            {key autosave type switch label "Auto-save:"      default 1 tooltip "Automatically save active documents"}
            {key interval type spin   label "Interval (sec):" default 60 min 10 max 600 step 10}
            {key theme    type choice label "Theme:"          default "system" values {"System Default" system "Light" light "Dark" dark}}
            {type separator}
            {type heading text "Typography & Accent"}
            {key sl_font  type font   label "Source Font:"    default "Gentium Plus 12"}
            {key accent   type color  label "Accent Color:"   default "#d35400"}
            {key work_dir type dir    label "Workspace Dir:"  default "/tmp" title "Select Workspace Directory"}
        }

    $dlg addPage ai "AI Services" \
        -subtitle "Configure language model providers, credentials, and timeouts." \
        -rows {
            {key ai.provider type choice   label "Provider:"       default "gemini" values {"Google Gemini" gemini "Local Ollama" local}}
            {key ai.timeout  type spin     label "Timeout (sec):"  default 30 min 5 max 300 step 5}
            {key ai.api_key  type password label "API Key:"        default "" action {"Save Key" onSaveApiKey}}
            {key ai.endpoint type entry    label "Endpoint URL:"   default "https://api.example.com/v1" placeholder "https://..." validate validateUrl}
            {key ai.status   type custom   label "Service Status:" default "ready" builder buildStatusRow}
        }

    return $dlg
}

# ----------------------------------------------------------------------
# Automated Stress Test Mode (--test)
# ----------------------------------------------------------------------
if {"--test" in $argv} {
    # Fail fast on any Gtk4Tcl option warning instead of blocking on a GUI popup
    proc ::gcl::show_warning {msg} {
        if {[info exists ::gcl::suppress_warnings] && $::gcl::suppress_warnings} { return }
        puts stderr "GCL_WARNING: $msg"
        for {set f [expr {[info frame] - 1}]} {$f >= 1} {incr f -1} {
            set info [info frame $f]
            if {[dict exists $info cmd]} {
                puts stderr "  frame $f: [string range [dict get $info cmd] 0 120]"
            }
        }
        exit 1
    }
    puts "Running gcl::preferencesDialog automated lifecycle & crash stress test..."
    set mainWin [gcl::window -title "Test Host" -defaultWidth 300 -defaultHeight 200]

    # 1. Edge-case malformed prefs test
    set ::appPrefs [dict create \
        autosave     1 \
        interval     99999 \
        theme        "nonexistent_theme" \
        sl_font      "" \
        accent       "not-a-color" \
        ai.provider  "unknown" \
        ai.timeout   -5 \
        ai.endpoint  "ftp://bad-url" \
    ]

    set appliedCount 0
    for {set i 1} {$i <= 20} {incr i} {
        dict set ::appPrefs ai.endpoint "ftp://bad-url"
        set dlg [openPrefsDialog $mainWin [list apply {{p} { incr ::appliedCount; set ::appPrefs $p }}]]

        # Invalid URL should block Apply
        if {[$dlg onApply] != 0} {
            puts stderr "FAIL (iter $i): expected validation failure on invalid URL"
            exit 1
        }

        # Fix URL and apply
        $dlg setPref ai.endpoint "https://valid.example.com/$i"
        if {[$dlg onApply] != 1} {
            puts stderr "FAIL (iter $i): expected Apply to succeed after fixing URL"
            exit 1
        }

        # Restore Defaults should reset workingPrefs without persisting
        $dlg onRestoreDefaults
        if {[$dlg getPref interval] != 60} {
            puts stderr "FAIL (iter $i): Restore Defaults did not reset interval to 60"
            exit 1
        }

        # Cancel after Apply should discard Restore Defaults and keep applied prefs
        $dlg onCancel
        update idletasks
        update
    }

    # Flush deferred after-idle destructions
    update idletasks
    update

    set remaining [llength [info class instances ::gcl::PreferencesDialog]]
    if {$remaining != 0} {
        puts stderr "FAIL: $remaining leaked ::gcl::PreferencesDialog instances!"
        exit 1
    }
    if {$appliedCount != 20} {
        puts stderr "FAIL: expected 20 applies, got $appliedCount"
        exit 1
    }

    catch { $mainWin destroy }
    puts "PASS: 20/20 lifecycle cycles completed with 0 crashes and 0 leaked instances."
    exit 0
}

# ----------------------------------------------------------------------
# Interactive Demo Mode
# ----------------------------------------------------------------------
set mainWin [gcl::window -title "Gtk4Tcl PreferencesDialog Demo" -defaultWidth 420 -defaultHeight 220]
set box [gcl::box -orientation vertical -spacing 12 -margin 20]
$box add [gcl::label -text "<b>gcl::preferencesDialog Demo</b>" -useMarkup 1 -halign start]
$box add [gcl::label -text "Click below to open the standardized Section 10 preferences dialog." -halign start -wrap 1]
$box add [gcl::button -label "Open Preferences…" -classes "suggested-action" -onClicked [list apply {{parent} {
    set d [openPrefsDialog $parent]
    $d show
}} $mainWin]]
$mainWin configure -child $box
$mainWin show
gcl::mainLoop
