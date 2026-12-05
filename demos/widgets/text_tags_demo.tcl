#!/usr/bin/tclsh
# Gtk4Tcl Demo: text tag (Tabs & Styling)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Text Tag Custom Tabs Demo" -width 600 -height 400]
set box [gcl::box -orientation vertical -spacing 10]
$win add $box

# Create scrolled window and text widget with styling for high visibility
set scr [gcl::scrolledWindow]
set txt [gcl::text -wrapMode word -style "
    textview { 
        font-size: 16px; 
        font-family: 'Fira Code', 'Courier New', monospace; 
        padding: 20px; 
    }
"]
$scr add $txt
$box add $scr -expand 1 -fill 1

# Create tags with custom tab configurations and vibrant styling
$txt tag create tag_narrow -tabs {120 240} -foreground "#e0f2f1" -paragraphBackground "#004d40" -pixelsAboveLines 10 -pixelsBelowLines 10 -leftMargin 10 -rightMargin 10
$txt tag create tag_wide -tabs {240 480} -foreground "#e3f2fd" -paragraphBackground "#0d47a1" -pixelsAboveLines 10 -pixelsBelowLines 10 -leftMargin 10 -rightMargin 10

# Insert content showing narrow tabs
$txt insert end "========================================================\n"
$txt insert end "This line uses standard text widget tab stops:\n"
$txt insert end "Standard:\tCol1\tCol2\n"
$txt insert end "========================================================\n\n"

# Insert and tag narrow tab stops section
set start1 [$txt index insert]
$txt insert end " NARROW TAGGED REGION (tab stops at 120px, 240px):\n"
$txt insert end " Narrow:\tCol1\tCol2\n"
$txt insert end " ValA\tValB\tValC\n"
set end1 [$txt index insert]
$txt tag add tag_narrow $start1 $end1

$txt insert end "\n"

# Insert and tag wide tab stops section
set start2 [$txt index insert]
$txt insert end " WIDE TAGGED REGION (tab stops at 240px, 480px):\n"
$txt insert end " Wide:\tCol1\tCol2\n"
$txt insert end " ValueA\tValueB\tValueC\n"
set end2 [$txt index insert]
$txt tag add tag_wide $start2 $end2

$txt insert end "\n========================================================\n"
$txt insert end "Back to standard text widget tab stops again:\n"
$txt insert end "Standard:\tCol1\tCol2\n"
$txt insert end "========================================================\n"

$win show
gcl::mainLoop
