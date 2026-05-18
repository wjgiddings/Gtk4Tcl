#!/usr/bin/tclsh
# css_styling_demo.tcl - Comprehensive Theme Gallery Showcase

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- Theme Definitions ---

set blueTheme {
    window { background-color: #000b1a; }
    aspectframe {
        background-color: #001f3f;
        border: 2px solid #0074d9;
        border-radius: 12px;
        color: #7fdbff;
        padding: 10px;
    }
    button {
        background-image: linear-gradient(to bottom, #0074d9, #001f3f);
        color: #7fdbff;
        border-radius: 6px;
        padding: 4px 8px;
        border: 1px solid #7fdbff;
    }
    scale contents trough { background-color: #001f3f; border: 1px solid #0074d9; border-radius: 5px; }
    scale contents slider { background-color: #0074d9; border-radius: 10px; }
    checkbutton check { background-color: #001f3f; border: 1px solid #0074d9; color: #7fdbff; }
    textview {
        background-color: #000d1a;
        color: #00ffcc;
        font-family: monospace;
        font-size: 9pt;
    }
}

set pinkTheme {
    window { background-color: #1a000d; }
    aspectframe {
        background-color: #33001a;
        border: 2px solid #ff007f;
        border-radius: 20px;
        color: #ff66b2;
        padding: 10px;
    }
    button {
        background-image: linear-gradient(to bottom, #ff007f, #800040);
        color: white;
        border-radius: 15px;
        padding: 4px 8px;
        border: 1px solid #ff66b2;
    }
    scale contents trough { background-color: #4d0026; border: 1px solid #ff007f; border-radius: 10px; }
    scale contents slider { background-color: #ff007f; border-radius: 50%; }
    checkbutton check { background-color: #33001a; border: 2px solid #ff007f; color: white; border-radius: 50%; }
    textview {
        background-color: #1a000d;
        color: #ff007f;
        font-family: monospace;
        font-size: 9pt;
    }
}

set greenTheme {
    window { background-color: #000000; }
    aspectframe {
        background-color: #000000;
        border: 1px solid #00ff00;
        border-radius: 0px;
        color: #00ff00;
        padding: 10px;
    }
    button {
        background-color: #000000;
        color: #00ff00;
        border-radius: 0px;
        padding: 4px 8px;
        border: 1px solid #00ff00;
    }
    scale contents trough { background-color: #000000; border: 1px solid #00ff00; }
    scale contents slider { background-color: #00ff00; }
    checkbutton check { background-color: #000000; border: 1px solid #00ff00; color: #00ff00; }
    textview {
        background-color: #000000;
        color: #00ff00;
        font-family: 'Courier New', monospace;
        font-size: 9pt;
    }
}

set amberTheme {
    window { background-color: #2b1d0e; }
    aspectframe {
        background-color: #3d2b19;
        border: 2px solid #ffbf00;
        border-radius: 10px;
        color: #ffcc33;
        padding: 10px;
    }
    button {
        background-image: linear-gradient(to bottom, #ffbf00, #b38600);
        color: #2b1d0e;
        border-radius: 4px;
        padding: 4px 8px;
        border: 1px solid #ffcc33;
    }
    scale contents trough { background-color: #3d2b19; border: 1px solid #ffbf00; border-radius: 5px; }
    scale contents slider { background-color: #ffcc33; border-radius: 2px; }
    checkbutton check { background-color: #3d2b19; border: 1px solid #ffbf00; color: #2b1d0e; }
    textview {
        background-color: #2b1d0e;
        color: #ffcc33;
        font-family: serif;
        font-size: 9pt;
    }
}

# --- GUI Setup ---

set win [gcl::window -title "Theme Gallery" -width 800 -height 400]
set hBox [gcl::box -orientation horizontal -spacing 10]
$win add $hBox

# --- Left Side: Controls ---
set leftBox [gcl::box -orientation vertical -spacing 10 -style "box { padding: 10px; }"]
$hBox add $leftBox -expand 0 -fill 1

set frame [gcl::aspectFrame -ratio 1.0 -label "Visualizer"]
set statusLabel [gcl::label -text "<span size='large'><b>INITIAL</b></span>" -useMarkup 1]
set innerBox [gcl::box -orientation vertical -spacing 10]
$frame add $innerBox

$innerBox add $statusLabel
$innerBox add [gcl::scale -value 50]
$innerBox add [gcl::checkButton -text "Enable Feature" -active 1]

set combo [gcl::comboBox -active 0 -onChanged { handleThemeChange %v }]
$combo append "Midnight Blue"
$combo append "Cyberpunk Pink"
$combo append "Matrix Green"
$combo append "Golden Amber"

$leftBox add $frame -expand 1
$leftBox add [gcl::label -text "Select Theme:"]
$leftBox add $combo

# --- Right Side: Code Monitor ---
set rightBox [gcl::box -orientation vertical -spacing 5 -style "box { padding: 10px; }"]
$hBox add $rightBox -expand 1 -fill 1

set codeTitle [gcl::label -text "<b><span foreground='#aaaaaa' size='small'>CSS MONITOR</span></b>" -useMarkup 1]
set codeMonitor [gcl::text -expand 1 -wrapMode word]

$rightBox add $codeTitle
$rightBox add $codeMonitor -expand 1

# --- Logic ---

proc handleThemeChange {index} {
    set themes {blue pink green amber}
    set name [lindex $themes $index]
    if {$name ne ""} { applyTheme $name }
}

proc applyTheme {themeName} {
    global win frame blueTheme pinkTheme greenTheme amberTheme statusLabel codeMonitor combo
    
    set css [set ${themeName}Theme]
    set colorMap {blue #0074d9 pink #ff007f green #00ff00 amber #ffbf00}
    set color [dict get $colorMap $themeName]
    
    # Apply to all widgets
    gcl::css set $win -data $css
    gcl::css set $frame -data $css
    gcl::css set $combo -data $css
    gcl::css set $codeMonitor -data $css
    
    $codeMonitor set "/* [string toupper $themeName] THEME */\n\n$css"
    $statusLabel configure -text "<span foreground='$color' size='large'><b>[string toupper $themeName]</b></span>"
}

applyTheme blue
$win show
gcl::mainLoop
