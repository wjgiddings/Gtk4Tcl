#!/usr/bin/tclsh
# Gtk4Tcl Demo: text (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Text Widget Styling Comparison" -width 800 -height 500]
set box [gcl::box -orientation horizontal -spacing 10 -homogeneous 1]
$win add $box

# 1. Standard Option Styling (using Pango Markup)
# Demonstrates rich formatting within the text buffer using HTML-like tags
set scr1 [gcl::scrolledWindow]
set txt1 [gcl::text -useMarkup 1 -wrapMode word]
$txt1 insertMarkup "<h1>Pango Markup Example</h1>"
$txt1 insertMarkup "This is <b>Bold</b>, <i>Italic</i>, and <u>Underlined</u> text.\n"
$txt1 insertMarkup "We can also use <span color='red'>Red Text</span> or <note>Highlighted Text</note>.\n\n"
$txt1 lorem
$scr1 add $txt1

# 2. CSS Styling (Modern Dark Editor Theme)
# Demonstrates widget-wide appearance control using the universal -style option
set scr2 [gcl::scrolledWindow]
set txt2 [gcl::text -useMarkup 1 \
    -style "
    textview { 
        background-color: #282c34; 
        color: #abb2bf; 
        font-family: 'Fira Code', 'Courier New', monospace; 
        font-size: 14px;
        padding: 15px;
        border: 1px solid #181a1f;
        border-radius: 8px;
    }
    /* Targeted sub-node for the actual text area */
    textview text {
        background-color: #282c34;
    }
    /* Styling the text selection highlight */
    textview selection {
        background-color: #3e4451;
        color: #61afef;
    }
    /* Styling the cursor */
    textview {
        caret-color: #528bff;
    }
    "]
$txt2 insertMarkup "<h1>Premium Dark Editor</h1>"
$txt2 insertMarkup "<span color='#61afef'>// This editor supports real-time CSS styling and Pango markup tags.</span>\n\n"
$txt2 verse 1
$scr2 add $txt2

$box add $scr1 -expand 1 -fill 1
$box add $scr2 -expand 1 -fill 1

$win show
gcl::mainLoop
