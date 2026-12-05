#!/usr/bin/env tclsh
# ==============================================================================
# Gtk4Tcl Demo: gcl::expander
#
# Demonstrates:
#   - Basic and advanced GtkExpander features (disclosure arrow / folding)
#   - Pango markup labels (-useMarkup 1) and keyboard mnemonics (-useUnderline 1)
#   - Programmatic control (cget/configure -expanded)
#   - Nested expanders (hierarchical disclosure / accordion)
#   - Event handling via -onActivate and dynamic status updates
#   - Rich form controls, live metrics, and real-time smart typography
#   - Modern CSS card styling with smooth visual transitions
# ==============================================================================

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Modern Theme Stylesheet ---
set css {
    window {
        background-color: #0f172a;
    }
    
    .main-scroll {
        background-color: transparent;
    }
    
    .header-card {
        background: linear-gradient(135deg, #1e293b, #0f172a);
        border: 1px solid #334155;
        border-radius: 12px;
        padding: 18px 24px;
        margin-bottom: 8px;
    }
    
    .title-label {
        font-size: 20px;
        font-weight: 800;
        color: #f8fafc;
        letter-spacing: -0.5px;
    }
    
    .subtitle-label {
        font-size: 13px;
        color: #94a3b8;
    }
    
    .status-badge {
        background-color: #1e1b4b;
        color: #818cf8;
        border: 1px solid #3730a3;
        border-radius: 9999px;
        padding: 4px 14px;
        font-weight: 600;
        font-size: 12px;
    }
    
    /* Toolbar Action Buttons */
    button.tool-btn {
        background-color: #1e293b;
        color: #e2e8f0;
        border: 1px solid #334155;
        border-radius: 8px;
        padding: 6px 14px;
        font-size: 13px;
        font-weight: 600;
    }
    button.tool-btn:hover {
        background-color: #334155;
        color: #ffffff;
        border-color: #475569;
    }
    
    /* Expander Container Styling */
    .expander-card {
        background-color: #1e293b;
        border: 1px solid #334155;
        border-radius: 12px;
        padding: 12px 18px;
        margin-bottom: 12px;
    }
    
    /* GTK4 Expander title styling */
    expander > title {
        color: #f1f5f9;
        font-size: 14px;
        font-weight: 600;
        padding: 4px 0;
    }
    expander > title:hover {
        color: #38bdf8;
    }
    
    .exp-content {
        background-color: #0f172a;
        border: 1px solid #334155;
        border-radius: 8px;
        padding: 16px;
        margin-top: 10px;
    }
    
    .nested-expander {
        background-color: #1e293b;
        border: 1px solid #475569;
        border-radius: 8px;
        padding: 8px 12px;
        margin-top: 8px;
    }
    
    .form-label {
        font-size: 13px;
        color: #cbd5e1;
        font-weight: 500;
    }
    
    .hint-label {
        font-size: 11px;
        color: #64748b;
    }
    
    entry {
        background-color: #1e293b;
        color: #f8fafc;
        border: 1px solid #334155;
        border-radius: 6px;
        padding: 6px 10px;
    }
    entry:focus {
        border-color: #38bdf8;
    }
}

gcl::apply_global_css $css

# --- Main Application Window ---
set win [gcl::window -title "Gtk4Tcl: gcl::expander Interactive Showcase" -defaultWidth 640 -defaultHeight 680]

set scroll [gcl::scrolledWindow -classes "main-scroll" -hPolicy never -vPolicy automatic]
$win add $scroll

set main_box [gcl::box -orientation vertical -spacing 14 -margin 20]
$scroll add $main_box

# ── 1. Header & Global Toolbar ──────────────────────────────────────────────
set header_box [gcl::box -orientation vertical -spacing 10 -classes "header-card"]
$main_box add $header_box

set top_row [gcl::box -orientation horizontal -spacing 12]
$header_box add $top_row

set title_vbox [gcl::box -orientation vertical -spacing 2 -hexpand 1]
$top_row add $title_vbox
$title_vbox add [gcl::label -text "Expander Widget Showcase" -classes "title-label" -halign start]
$title_vbox add [gcl::label -text "Interactive collapsible disclosure panels & accordion layouts" -classes "subtitle-label" -halign start]

set status_badge [gcl::label -text "Active: 2 / 4" -classes "status-badge" -halign end -valign center]
$top_row add $status_badge

# Global Action Toolbar
set toolbar [gcl::box -orientation horizontal -spacing 10 -marginTop 4]
$header_box add $toolbar

set btn_expand_all   [gcl::button -text "⊞ Expand All" -classes "tool-btn"]
set btn_collapse_all [gcl::button -text "⊟ Collapse All" -classes "tool-btn"]
set btn_toggle_all   [gcl::button -text "⇆ Invert All" -classes "tool-btn"]

$toolbar add $btn_expand_all
$toolbar add $btn_collapse_all
$toolbar add $btn_toggle_all

# List to track all top-level expanders
set expanders {}

# Helper to update status badge
proc update_status_badge {} {
    variable expanders
    variable status_badge
    set open_count 0
    set total_count [llength $expanders]
    foreach exp $expanders {
        if {[$exp cget -expanded]} {
            incr open_count
        }
    }
    $status_badge configure -text "Active: $open_count / $total_count"
}

# ── 2. Expander 1: General Preferences (Pango Markup & Underline) ───────────
set exp1 [gcl::expander \
    -label {<b>_General Preferences</b>  <span foreground='#38bdf8' size='small'>[Core Setup]</span>} \
    -useMarkup 1 \
    -useUnderline 1 \
    -expanded 1 \
    -classes "expander-card" \
    -onActivate { after 50 update_status_badge }]
lappend expanders $exp1
$main_box add $exp1

set content1 [gcl::box -orientation vertical -spacing 12 -classes "exp-content"]
$exp1 configure -child $content1

# Autosave interval
set row_as [gcl::box -orientation horizontal -spacing 12]
$content1 add $row_as
$row_as add [gcl::label -text "Autosave Interval (minutes):" -classes "form-label" -hexpand 1 -halign start]
set spin_as [gcl::spinButton -lower 1 -upper 60 -step 1 -value 5]
$row_as add $spin_as

# Theme mode
set row_theme [gcl::box -orientation horizontal -spacing 12]
$content1 add $row_theme
$row_theme add [gcl::label -text "Color Appearance:" -classes "form-label" -hexpand 1 -halign start]
set chk_dark [gcl::checkButton -label "Force Dark Theme" -active 1]
$row_theme add $chk_dark

# Real-time search indexing
set row_index [gcl::box -orientation horizontal -spacing 12]
$content1 add $row_index
$row_index add [gcl::label -text "Background Indexing:" -classes "form-label" -hexpand 1 -halign start]
set sw_index [gcl::switch -active 1]
$row_index add $sw_index

# ── 3. Expander 2: Security & Privacy (Nested Accordion) ──────────────────────
set exp2 [gcl::expander \
    -label {<b>_Security &amp; Privacy</b>  <span foreground='#c084fc' size='small'>[Protected]</span>} \
    -useMarkup 1 \
    -useUnderline 1 \
    -expanded 0 \
    -classes "expander-card" \
    -onActivate { after 50 update_status_badge }]
lappend expanders $exp2
$main_box add $exp2

set content2 [gcl::box -orientation vertical -spacing 12 -classes "exp-content"]
$exp2 configure -child $content2

$content2 add [gcl::checkButton -label "Enforce TLS 1.3 encryption on outbound connections" -active 1]
$content2 add [gcl::checkButton -label "Enable strict Content-Security-Policy (CSP) headers" -active 1]
$content2 add [gcl::checkButton -label "Block third-party telemetry and diagnostic beacons"]

# Nested Expander inside Expander 2
set exp_nested [gcl::expander \
    -label {<b>Proxy &amp; Gateway Settings</b>  <span foreground='#94a3b8' size='small'>(Nested)</span>} \
    -useMarkup 1 \
    -expanded 0 \
    -classes "nested-expander"]
$content2 add $exp_nested

set nested_content [gcl::box -orientation vertical -spacing 10 -classes "exp-content"]
$exp_nested configure -child $nested_content

set row_proxy [gcl::box -orientation horizontal -spacing 10]
$nested_content add $row_proxy
$row_proxy add [gcl::label -text "SOCKS5 Proxy Host:" -classes "form-label" -halign start]
set entry_proxy [gcl::entry -placeholder "127.0.0.1:9050" -hexpand 1]
$row_proxy add $entry_proxy

set row_bypass [gcl::box -orientation horizontal -spacing 10]
$nested_content add $row_bypass
$row_bypass add [gcl::label -text "Bypass Local Addresses:" -classes "form-label" -hexpand 1 -halign start]
$nested_content add [gcl::checkButton -label "Ignore proxy for intranet and localhost" -active 1]

# ── 4. Expander 3: Typography & Smart Quotes ─────────────────────────────────
set exp3 [gcl::expander \
    -label {<b>_Typography &amp; Smart Quotes</b>  <span foreground='#f59e0b' size='small'>[Gtk4Tcl Engine]</span>} \
    -useMarkup 1 \
    -useUnderline 1 \
    -expanded 1 \
    -classes "expander-card" \
    -onActivate { after 50 update_status_badge }]
lappend expanders $exp3
$main_box add $exp3

set content3 [gcl::box -orientation vertical -spacing 12 -classes "exp-content"]
$exp3 configure -child $content3

$content3 add [gcl::label \
    -text "Demonstrates native typographic smart quotes and selection wrapping inside an expander." \
    -classes "hint-label" -halign start]

set test_txt [gcl::text \
    -height 90 \
    -smartQuotes 1 \
    -smartQuoteStyle english \
    -smartQuotesWrapSelection 1 \
    -wrapMode word]
$content3 add $test_txt

$test_txt set "Type straight quotes (\") or apostrophes (') below:\nHe said, \"It's a wonderful day!\"\nHighlight words and type ' or \" to wrap them!"

# Controls for smart quotes inside the expander
set row_sq [gcl::box -orientation horizontal -spacing 12]
$content3 add $row_sq

set chk_sq [gcl::checkButton -label "Enable -smartQuotes" -active 1]
$row_sq add $chk_sq
$chk_sq configure -onToggled {
    set is_on [$chk_sq cget -active]
    $test_txt configure -smartQuotes $is_on
}

set chk_wrap [gcl::checkButton -label "Wrap Selection (-smartQuotesWrapSelection)" -active 1]
$row_sq add $chk_wrap
$chk_wrap configure -onToggled {
    set is_on [$chk_wrap cget -active]
    $test_txt configure -smartQuotesWrapSelection $is_on
}

# ── 5. Expander 4: System Performance & Diagnostics ──────────────────────────
set exp4 [gcl::expander \
    -label {<b>_System Diagnostics &amp; Telemetry</b>  <span foreground='#10b981' size='small'>[Hardware]</span>} \
    -useMarkup 1 \
    -useUnderline 1 \
    -expanded 0 \
    -classes "expander-card" \
    -onActivate { after 50 update_status_badge }]
lappend expanders $exp4
$main_box add $exp4

set content4 [gcl::box -orientation vertical -spacing 12 -classes "exp-content"]
$exp4 configure -child $content4

# Metrics Display
set row_cpu [gcl::box -orientation vertical -spacing 4]
$content4 add $row_cpu
$row_cpu add [gcl::label -text "CPU Core Load (Alder Lake-N): 42%" -classes "form-label" -halign start]
set bar_cpu [gcl::progressBar -fraction 0.42]
$row_cpu add $bar_cpu

set row_mem [gcl::box -orientation vertical -spacing 4]
$content4 add $row_mem
$row_mem add [gcl::label -text "Memory Allocation: 2.1 GB / 16.0 GB (13%)" -classes "form-label" -halign start]
set bar_mem [gcl::progressBar -fraction 0.13]
$row_mem add $bar_mem

set row_refresh [gcl::box -orientation horizontal -spacing 10 -marginTop 4]
$content4 add $row_refresh
set btn_refresh [gcl::button -text "⚡ Sample New Telemetry" -classes "tool-btn"]
$row_refresh add $btn_refresh
$btn_refresh configure -onClicked {
    set new_cpu [expr {0.15 + (rand() * 0.75)}]
    set new_mem [expr {0.10 + (rand() * 0.40)}]
    $bar_cpu configure -fraction $new_cpu
    $bar_mem configure -fraction $new_mem
}

# ── 6. Global Button Handlers ────────────────────────────────────────────────
$btn_expand_all configure -onClicked {
    foreach exp $expanders {
        $exp configure -expanded 1
    }
    update_status_badge
}

$btn_collapse_all configure -onClicked {
    foreach exp $expanders {
        $exp configure -expanded 0
    }
    update_status_badge
}

$btn_toggle_all configure -onClicked {
    foreach exp $expanders {
        set curr [$exp cget -expanded]
        $exp configure -expanded [expr {!$curr}]
    }
    update_status_badge
}

# Initialize status badge count
update_status_badge

# Show Window & Enter Main Loop
$win show
gcl::mainLoop
