#!/usr/bin/env tclsh
# Gtk4Tcl Demo: Canvas Text Formatting
# Demonstrates Pango markup capabilities within the canvas text item.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Premium Aesthetic CSS ---
set css {
    window { background: #0f172a; }
    .header-box { background: rgba(255,255,255,0.03); border-radius: 12px; padding: 20px; border: 1px solid rgba(255,255,255,0.05); }
    .title { color: #f8fafc; font-size: 20px; font-weight: 900; }
    .subtitle { color: #38bdf8; font-size: 11px; font-weight: bold; opacity: 0.8; letter-spacing: 1px; }
    
    .demo-panel { background: rgba(255,255,255,0.02); border-radius: 12px; padding: 20px; border: 1px solid rgba(255,255,255,0.04); }
}

set win [gcl::window -title "Canvas Text Formatting Demo" -defaultSize {900 780}]
gcl::css set $win -data $css

set root [gcl::box -orientation vertical -spacing 20 -margin 25]
$win add $root

# Header
set header [gcl::box -orientation vertical -spacing 5 -classes "header-box"]
$header add [gcl::label -text "CANVAS TEXT FORMATTING ENGINE" -classes "title"]
$header add [gcl::label -text "DEMONSTRATING NATIVE PANGO MARKUP CAPABILITIES" -classes "subtitle"]
$root add $header

# Main Content Area
set main_box [gcl::box -orientation horizontal -spacing 20 -classes "demo-panel"]
$root add $main_box -expand 1 -fill 1

# Canvas
set can [gcl::canvas -width 800 -height 620 -background "#1e293b" -style "border-radius: 16px; border: 2px solid #334155;"]
$main_box add $can -expand 1 -fill 1

# Examples to draw
set examples {
    "<b>Bold</b>, <i>Italic</i>, and <u>Underline</u>"
    "<span foreground='red'>Colors</span>, <span foreground='blue' background='yellow'>Backgrounds</span>"
    "<span size='20480'>Large Text</span> and <span size='8192'>Small Text</span>"
    "<span font_family='monospace'>Monospace Font Family</span>"
    "H<sub>2</sub>O and E=mc<sup>2</sup> (Subscript/Superscript)"
    "<span strikethrough='true' strikethrough_color='red'>Strikethrough</span>"
    "<span letter_spacing='5000'>Letter Spacing</span>"
}

set y 50
foreach text $examples {
    # Draw the actual rendered markup (white colored formatted text)
    $can create text 40 $y -text $text -font "Sans 14" -fill "#f8fafc" -align "left"
    
    # Draw label for the markup code used (literal string) below it
    $can create text 40 [expr {$y + 25}] -text [string map {< &lt; > &gt; & &amp;} $text] -font "Monospace 10" -fill "#94a3b8" -align "left"
    
    # Divider line
    $can create line 40 [expr {$y + 45}] 760 [expr {$y + 45}] -outline "#475569" -width 1 -dash {4 4}
    
    incr y 70
}

# Footer with info
$can create text 400 [expr {$y + 10}] -text "<span foreground='#38bdf8'><b>Note:</b> Pango markup allows rich text styling directly within the canvas <b>-text</b> property.</span>" -font "Sans 11" -fill "#f8fafc" -align "center"

$win show
gcl::mainLoop
