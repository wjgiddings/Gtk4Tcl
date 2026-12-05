#!/usr/bin/tclsh
# Gtk4Tcl Demo: text (Standard vs CSS Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Text Widget Styling Comparison" -width 850 -height 550]
set box [gcl::box -orientation horizontal -spacing 10 -homogeneous 1]
$win add $box

# 1. Standard Option Styling (using Pango Markup & Tabs)
# Demonstrates rich formatting and custom tab stops within the text buffer
set scr1 [gcl::scrolledWindow]
set txt1 [gcl::text -useMarkup 1 -wrapMode word -tabs {120 240}]


$txt1 insertMarkup "<h1>Pango Markup & Custom Tabs</h1>\n"
$txt1 insertMarkup "<b>Name\tDepartment\tSalary</b>\n"
$txt1 insertMarkup "John Doe\tEngineering\t\$100,000\n"
$txt1 insertMarkup "Jane Smith\tMarketing\t\$95,000\n\n"
$txt1 lorem
$scr1 add $txt1

# 2. CSS Styling (Modern Dark Editor Theme)
# Demonstrates widget-wide appearance control using the universal -style option
set scr2 [gcl::scrolledWindow]
set txt2 [gcl::text -useMarkup 1 \
    -leftMargin 15 -rightMargin 15 -topMargin 15 -bottomMargin 15 \
    -style "
    textview { 
        background-color: #282c34; 
        color: #abb2bf; 
        font-family: 'Fira Code', 'Courier New', monospace; 
        font-size: 14px;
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
$txt2 insertMarkup "<span color='#61afef'>\nThis editor supports real-time CSS styling and Pango markup tags.</span>\n\n"
$txt2 verse 1

# --- Live Save-Status Demo ---
# The overlay badge reflects the current save state of the document.
# Typing marks it as "MODIFIED"; the inline Save button commits and resets it.

# Floating status badge (addOverlay, -passThrough 1 so it never blocks clicks)
set status_badge [gcl::label -label "● SAVED" \
    -style "label { background-color: #98c379; color: #1e2127; padding: 3px 10px; \
                    font-size: 10px; font-weight: bold; border-radius: 10px; }"]
$txt2 addOverlay $status_badge 10 10 -passThrough 1

# Track whether the document has unsaved changes
set is_modified 0

# When the user types, flip the badge to MODIFIED (amber)
$txt2 configure -onChanged {
    global is_modified
    if {!$is_modified} {
        set is_modified 1
        $status_badge configure \
            -label "● MODIFIED" \
            -style "label { background-color: #e5c07b; color: #1e2127; padding: 3px 10px; \
                            font-size: 10px; font-weight: bold; border-radius: 10px; }"
    }
}

# Inline Save button — embedded directly in the text stream
set save_btn [gcl::button -label "💾  Save" \
    -style "button { background-color: #98c379; border: none; border-radius: 4px; \
                     padding: 3px 10px; margin: 2px; } \
            button label { color: #1e2127; font-weight: bold; font-size: 12px; }" \
    -onClicked {
        global is_modified
        set is_modified 0
        # Record a timestamped save entry at end of buffer
        set ts [clock format [clock seconds] -format "%H:%M:%S"]
        $txt2 insert "end" "\n\[Saved at $ts\]"
        # Reset badge to SAVED (green)
        $status_badge configure \
            -label "● SAVED" \
            -style "label { background-color: #98c379; color: #1e2127; padding: 3px 10px; \
                            font-size: 10px; font-weight: bold; border-radius: 10px; }"
    }]

$txt2 insert "end" "\n\n"
$txt2 addChild $save_btn "end"
$txt2 insert "end" "  ← click to save; then edit to see the badge change.\n"

$scr2 add $txt2

$box add $scr1 -expand 1 -fill 1
$box add $scr2 -expand 1 -fill 1

$win show
gcl::mainLoop
