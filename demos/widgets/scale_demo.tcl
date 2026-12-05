#!/usr/bin/tclsh
# Gtk4Tcl Demo: gcl::scale — Comprehensive Feature Showcase

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set css {
    window { background: #0f172a; color: #cbd5e1; }
    notebook {
        background-color: #1e293b;
        border-radius: 12px;
        border: 1px solid #334155;
    }
    notebook > header {
        background-color: #0f172a;
        padding: 4px;
        border-bottom: 1px solid #334155;
    }
    notebook > header tabs tab {
        color: #94a3b8;
        padding: 8px 16px;
        font-weight: bold;
        border-radius: 6px 6px 0 0;
    }
    notebook > header tabs tab:checked {
        background-color: #1e293b;
        color: #3b82f6;
        border-bottom: 2px solid #3b82f6;
    }
    notebook > stack {
        background-color: #1e293b;
        padding: 24px;
    }
    button {
        background: #3b82f6;
        color: white;
        border-radius: 6px;
        padding: 8px 16px;
        border: none;
        font-weight: bold;
    }
    button:hover {
        background: #2563eb;
    }
    
    /* Premium custom-styled scale page styles */
    scale.custom-scale trough {
        background-color: #1e1e2e;
        min-height: 10px;
        border-radius: 5px;
    }
    scale.custom-scale trough highlight {
        background: linear-gradient(to right, #7c3aed, #db2777);
        border-radius: 5px;
    }
    scale.custom-scale slider {
        background-color: #f8fafc;
        border: 2px solid #7c3aed;
        border-radius: 50%;
        min-width: 22px;
        min-height: 22px;
        box-shadow: 0 2px 8px rgba(124,58,237,0.45);
    }
    scale.custom-scale value {
        color: #7c3aed;
        font-weight: bold;
    }
}

set win [gcl::window -title "Scale Widget Demo" -width 620 -height 480]
gcl::apply_global_css $css

set root [gcl::box -orientation vertical -spacing 0 -margin 20]
$win add $root

# ── Header ────────────────────────────────────────────────────────────────────
set hdr [gcl::label \
    -text "<span size='x-large' weight='bold'>gcl::scale Notebook Showcase</span>" \
    -useMarkup 1 -halign center -marginBottom 20]
$root add $hdr

set nb [gcl::notebook -showTabs 1]
$root add $nb -expand 1 -fill 1

# ─────────────────────────────────────────────────────────────────────────────
# Page 1: Scale with Tick Marks
# ─────────────────────────────────────────────────────────────────────────────
set page1 [gcl::box -orientation vertical -spacing 15 -margin 10]
set sc1 [gcl::scale -orientation horizontal -from 0 -to 100 -value 25 -drawValue 1 -hexpand 1]
$sc1 addMark 0    bottom "0"
$sc1 addMark 25   bottom "¼"
$sc1 addMark 50   bottom "½"
$sc1 addMark 75   bottom "¾"
$sc1 addMark 100  bottom "Max"

$page1 add [gcl::label -text "<b>Scale with Tick Marks</b>" -useMarkup 1 -halign start]
$page1 add [gcl::separator -orientation horizontal]
$page1 add $sc1
$nb add $page1 -label "Ticks"

# ─────────────────────────────────────────────────────────────────────────────
# Page 2: Premium Custom-Styled Scale
# ─────────────────────────────────────────────────────────────────────────────
set page2 [gcl::box -orientation vertical -spacing 15 -margin 10]
set sc2 [gcl::scale -orientation horizontal -from 0 -to 10 -value 7.0 \
    -roundDigits 1 -drawValue 1 -valuePos top -step 0.1 -hexpand 1 -classes custom-scale]

$page2 add [gcl::label -text "<b>CSS-Styled Scale (gradient fill, rounded slider)</b>" -useMarkup 1 -halign start]
$page2 add [gcl::separator -orientation horizontal]
$page2 add $sc2
$nb add $page2 -label "Custom"

# ─────────────────────────────────────────────────────────────────────────────
# Page 3: Vertical Scale + get / set commands
# ─────────────────────────────────────────────────────────────────────────────
set page3 [gcl::box -orientation vertical -spacing 15 -margin 10]
set row3  [gcl::box -orientation horizontal -spacing 20 -halign center]
set sc3   [gcl::scale -orientation vertical -from 0 -to 100 -value 40 \
    -drawValue 1 -heightRequest 160]
set vbtn3 [gcl::box -orientation vertical -spacing 8 -valign center]
set lbl3  [gcl::label -text "Value: 40.0" -halign center]
set btn3a [gcl::button -text "Set 80" -onClicked {
    $sc3 set 80
    $lbl3 configure -text "Value: 80.0"
}]
set btn3b [gcl::button -text "Get" -onClicked {
    set v [$sc3 get]
    $lbl3 configure -text "Value: [format %.1f $v]"
}]
$sc3 configure -onChanged {
    $lbl3 configure -text "Value: [format %.1f %v]"
}
$vbtn3 add $lbl3
$vbtn3 add $btn3a
$vbtn3 add $btn3b
$row3 add $sc3
$row3 add $vbtn3

$page3 add [gcl::label -text "<b>Vertical Scale with get / set</b>" -useMarkup 1 -halign start]
$page3 add [gcl::separator -orientation horizontal]
$page3 add $row3
$nb add $page3 -label "Vertical"

# ─────────────────────────────────────────────────────────────────────────────
# Page 4: Variable Binding — scale and spinbutton synchronized to a Tcl variable
# ─────────────────────────────────────────────────────────────────────────────
set page4 [gcl::box -orientation vertical -spacing 15 -margin 10]
set opacity_val 1.0

# Scale widget bound to opacity_val
set sc4 [gcl::scale -orientation horizontal -from 0.0 -to 1.0 -value 1.0 \
    -roundDigits 2 -drawValue 0 -variable opacity_val -step 0.01 -hexpand 1]

# SpinButton widget bound to the exact same opacity_val
set sb4 [gcl::spinButton -from 0.0 -to 1.0 -value 1.0 -digits 2 \
    -step 0.01 -variable opacity_val -widthRequest 100]

set row_ctrls [gcl::box -orientation horizontal -spacing 12]
$row_ctrls add $sc4 -expand 1 -fill 1
$row_ctrls add $sb4

# Preview card whose opacity changes dynamically
set target_card [gcl::label -text "Opacity Preview Card" -halign center \
    -heightRequest 80 -hexpand 1 -style "label { background-color: #3b82f6; color: white; border-radius: 8px; font-size: 14pt; font-weight: bold; }"]

set row4  [gcl::box -orientation horizontal -spacing 12]
set lbl4a [gcl::label -text "Tcl variable value (monitored via trace):" -halign start]
set lbl4b [gcl::label -text "1.00" -halign start -style "label { font-weight: bold; color: #3b82f6; }"]
trace add variable ::opacity_val write [list apply {{lbl target var args} {
    upvar #0 $var val
    $lbl configure -text [format "%.2f" $val]
    $target configure -opacity $val
}} $lbl4b $target_card ::opacity_val]
$row4 add $lbl4a
$row4 add $lbl4b

$page4 add [gcl::label -text "<b>Bidirectional Variable Binding (-variable)</b>" -useMarkup 1 -halign start]
$page4 add [gcl::separator -orientation horizontal]
$page4 add [gcl::label -text "Both the slider and the spin button below are bound to <tt>::opacity_val</tt>:" -useMarkup 1 -halign start]
$page4 add $row_ctrls
$page4 add $row4
$page4 add $target_card
$nb add $page4 -label "Binding"

# ─────────────────────────────────────────────────────────────────────────────
# Page 5: Dual Linked Scales — RGB Colour Mixer
# ─────────────────────────────────────────────────────────────────────────────
set page5 [gcl::box -orientation vertical -spacing 15 -margin 10]

set r_val 128
set g_val 64
set b_val 200

proc update_swatch {} {
    global r_val g_val b_val swatch_lbl
    set hex [format "#%02x%02x%02x" \
        [expr {int($r_val)}] \
        [expr {int($g_val)}] \
        [expr {int($b_val)}]]
    $swatch_lbl configure -style "label { color: $hex; font-weight: bold; font-size: 1.5rem; }" \
        -text $hex
}

set grid5 [gcl::grid -columnSpacing 12 -rowSpacing 8]

# Row 0 – R
set lR [gcl::label -text "R" -halign end -markup "<b><span foreground='#ef4444'>R</span></b>" \
    -useMarkup 1]
set scR [gcl::scale -orientation horizontal -from 0 -to 255 -value $r_val \
    -roundDigits 0 -drawValue 1 -hexpand 1 -variable r_val \
    -onChanged { set ::r_val [expr {int(%v)}]; update_swatch }]

# Row 1 – G
set lG [gcl::label -text "G" -halign end -markup "<b><span foreground='#22c55e'>G</span></b>" \
    -useMarkup 1]
set scG [gcl::scale -orientation horizontal -from 0 -to 255 -value $g_val \
    -roundDigits 0 -drawValue 1 -hexpand 1 -variable g_val \
    -onChanged { set ::g_val [expr {int(%v)}]; update_swatch }]

# Row 2 – B
set lB [gcl::label -text "B" -halign end -markup "<b><span foreground='#3b82f6'>B</span></b>" \
    -useMarkup 1]
set scB [gcl::scale -orientation horizontal -from 0 -to 255 -value $b_val \
    -roundDigits 0 -drawValue 1 -hexpand 1 -variable b_val \
    -onChanged { set ::b_val [expr {int(%v)}]; update_swatch }]

# Swatch label
set swatch_lbl [gcl::label -text "#8040c8" -halign center \
    -style "label { color: #8040c8; font-weight: bold; font-size: 1.5rem; }"]

$grid5 attach $lR  0 0 1 1
$grid5 attach $scR 1 0 1 1
$grid5 attach $lG  0 1 1 1
$grid5 attach $scG 1 1 1 1
$grid5 attach $lB  0 2 1 1
$grid5 attach $scB 1 2 1 1
$grid5 attach $swatch_lbl 0 3 2 1

$page5 add [gcl::label -text "<b>Dual Linked Scales (RGB Colour Mixer)</b>" -useMarkup 1 -halign start]
$page5 add [gcl::separator -orientation horizontal]
$page5 add $grid5
$nb add $page5 -label "Mixer"

$win show
gcl::mainLoop
