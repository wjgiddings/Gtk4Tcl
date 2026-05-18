#!/usr/bin/tclsh

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set style(button) \
    "button { 
        background: linear-gradient(to bottom, #6366f1, #4f46e5); 
        color: white; 
        border-radius: 6px; 
        padding: 5px 10px; 
        font-family: 'Outfit', sans-serif;
        font-weight: 600;
        margin: 2px;
    } 
    button:hover { background: #4338ca; }
    button:active { background: #3730a3; }"

set win [gcl::window -title "Rich Text Editor Debug" -width 600 -height 500]
set vbox [gcl::box -orientation vertical -spacing 5]
$win add $vbox

# 1. Toolbar Row
set tb [gcl::box -orientation horizontal -spacing 2]
$vbox add $tb -expand 0 -fill 1

$tb add [gcl::button -text "Clear All" -iconName "edit-clear" -style $style(button) -onClicked { 
    $txt clear
    $txt lorem
}]

# 2. Rich Text Formatting Row
set hbox_tags [gcl::box -orientation horizontal -spacing 2]
$vbox add $hbox_tags -expand 0 -fill 1

foreach {item tag} {bold <b> italic <i> underline <u> strikethrough <s>} {
    $hbox_tags add [gcl::button -style $style(button) -data $tag -iconName "format-text-$item-symbolic" -onClicked { 
        # Apply the tag to the current selection
        $txt tag apply selectionStart selectionEnd %d 
    }]
}

# 3. Text Widget with Markup Enabled
set sw [gcl::scrolledWindow]
# CRITICAL: -useMarkup 1 creates the default tag table (<b>, <i>, etc.)
set txt [gcl::text -useMarkup 1 -wrapMode word -style "textview { font-size: 14px; padding: 10px; }"]
$sw add $txt
$vbox add $sw -expand 1 -fill 1

# Initial Content
$txt insert "Select some text and use the buttons above to apply rich formatting tags.\n\n"
$txt insert "The <b>Bold</b> and <i>Italic</i> buttons now work because -useMarkup is enabled."

$txt lorem

$win show
gcl::mainLoop
