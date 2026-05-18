#!/usr/bin/tclsh
# Gtk4Tcl Demo: Universal CSS Styling

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Universal CSS Demo" -setSize 0.5]
set box [gcl::box -orientation vertical -spacing 20 -homogeneous 0]
$win add $box

# 1. Styled Label
set lab [gcl::label -text "Styled Label" -style {
    label {
        color: orange;
        background-color: #222;
        font: bold 24px "Outfit";
        padding: 10px;
        border-radius: 10px;
        margin: 5px;
    }
}]
$box add $lab

# 2. Glossy Button with Hover/Active states
set btn [gcl::button -text "Glossy Button" -style {
    button {
        background-image: linear-gradient(to bottom, #4facfe 0%, #00f2fe 100%);
        color: white;
        font: bold 16px sans-serif;
        border-radius: 50px;
        padding: 15px;
        border: 2px solid white;
        transition: all 0.3s ease;
    }
    button:hover {
        background-image: linear-gradient(to bottom, #00f2fe 0%, #4facfe 100%);
        box-shadow: 0 5px 15px rgba(0,0,0,0.3);
    }
    button:active {
        background: #0088cc;
        transform: scale(0.95);
    }
}]
$box add $btn

# 3. Styled Entry
set ent [gcl::entry -text "Custom Entry" -style {
    entry {
        border: 2px solid #ccc;
        border-radius: 5px;
        padding: 8px;
        color: #333;
        background: #f9f9f9;
    }
    entry:focus {
        border-color: #4facfe;
        background: white;
    }
}]
$box add $ent

# 4. Styled Text View
set txt [gcl::text -text "This is a styled text view with custom selection colors." -style {
    textview text {
        color: #04FF00;
        background-color: #1a1a1a;
        font-family: monospace;
        font-size: 16px;
        padding: 10px;
    }
    selection {
        background-color: #4facfe;
        color: white;
    }
}]
set scr [gcl::scrolledWindow -child $txt -heightRequest 120]
$box add $scr -expand 1 -fill 1

# 5. Additional Text Widget (Gcl Verse style with Image Background)
set txt2 [gcl::text -useMarkup 1 -style [subst {
    textview text {
        color: white;
        background-image: url('[gcl::assets pictures sample_logo.png]');
        background-size: cover;
        font: bold 20px serif;
    }
    selection {
        color: white;
        background-color: rgba(128, 0, 128, 0.5);
    }
}]]
$txt2 verse 3
set scr2 [gcl::scrolledWindow -child $txt2 -heightRequest 120]
$box add $scr2 -expand 1 -fill 1

$win show
gcl::mainLoop
