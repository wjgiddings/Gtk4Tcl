#!/usr/bin/env tclsh9.0
# demo_multiPaned.tcl
# Interactive demo of gcl::multiPaned composite widget

set script_dir [file dirname [file normalize [info script]]]
set root_dir   [file dirname [file dirname $script_dir]]
source [file join $root_dir src Gtk4Tcl.tcl]

set pane_counter 0
set resize_modes {last even middle}
set resize_idx   0

proc make_pane {idx} {
    set colors {#e3f2fd #e8f5e9 #fff3e0 #f3e5f5 #fce4ec #e0f7fa #f9fbe7}
    set borders {#1976d2 #388e3c #f57c00 #7b1fa2 #c2185b #0097a7 #afb42b}
    set c [lindex $colors  [expr {$idx % [llength $colors]}]]
    set b [lindex $borders [expr {$idx % [llength $borders]}]]

    set box [gcl::box -orientation vertical -spacing 4 -hexpand 1 -vexpand 1 \
        -style "box { background: $c; border: 1px solid $b; border-radius: 6px; padding: 12px; }"]
    set title [gcl::label -text "<b>Pane [expr {$idx + 1}]</b>" -useMarkup 1 -halign center -valign center \
        -style "label { color: #1a1a1a; font-size: 1.15em; }"]
    set desc [gcl::label -text "Drag divider handles to resize.\nUse the toolbar to add, remove, or reorient." -justify center -halign center -valign center -wrap 1 \
        -style "label { color: #444444; font-size: 0.9em; }"]
    $box add $title
    $box add $desc
    return $box
}

set win [gcl::window -title "gcl::multiPaned Demo" -width 900 -height 480]
set root [gcl::box -orientation vertical -spacing 6 -hexpand 1 -vexpand 1 \
    -style "box { padding: 8px; }"]

# Toolbar
set toolbar [gcl::box -orientation horizontal -spacing 6]
set btn_add    [gcl::button -label "+ Add Pane"]
set btn_rem    [gcl::button -label "- Remove Last"]
set btn_orient [gcl::button -label "Orientation: horizontal"]
set btn_wide   [gcl::button -label "Wide Handle: off"]
set btn_shrink [gcl::button -label "Shrink: off"]
set btn_resize [gcl::button -label "Resize: last"]
set btn_equal  [gcl::button -label "Equalize"]

foreach btn [list $btn_add $btn_rem $btn_orient $btn_wide $btn_shrink $btn_resize $btn_equal] {
    $toolbar add $btn
}

# Visibility bar (show/hide individual panes)
set vis_bar [gcl::box -orientation horizontal -spacing 6]
set vis_lbl [gcl::label -text "Show/Hide:" -valign center]
$vis_bar add $vis_lbl

proc rebuild_vis_bar {mp vis_bar vis_lbl status} {
    # Remove existing buttons (keep the label)
    set kids [$mp children]
    set first [gtk_ffi::call gtk_widget_get_first_child pointer pointer [gcl::get_ptr $vis_bar]]
    while {$first != 0 && $first ne "0x0" && $first ne "0x0000000000000000"} {
        set next [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $first]
        if {$first ne [gcl::get_ptr $vis_lbl]} {
            gtk_ffi::call gtk_box_remove void pointer [gcl::get_ptr $vis_bar] pointer $first
        }
        set first $next
    }
    set i 0
    foreach child $kids {
        set idx [expr {$i + 1}]
        set vis [gtk_ffi::call gtk_widget_get_visible bool pointer [gcl::get_ptr $child]]
        set btn [gcl::button -label "[expr {$vis ? "Hide" : "Show"}] $idx"]
        $btn configure -onClicked [list apply {{child btn idx mp status} {
            set ptr [gcl::get_ptr $child]
            set vis [gtk_ffi::call gtk_widget_get_visible bool pointer $ptr]
            set nxt [expr {!$vis}]
            gtk_ffi::call gtk_widget_set_visible void pointer $ptr bool $nxt
            $btn configure -label "[expr {$nxt ? "Hide" : "Show"}] $idx"
            update_status $mp $status "Pane $idx [expr {$nxt ? "shown" : "hidden"}]"
        }} $child $btn $idx $mp $status]
        $vis_bar add $btn
        incr i
    }
}

# Status label
set status [gcl::label -text "Ready" -halign start -hexpand 1 \
    -style "label { padding: 4px 6px; font-size: 0.9em; color: #555; }"]

proc update_status {mp status {extra ""}} {
    set msg "Panes: [$mp count] | Internal GtkPaneds: [llength [$mp paneds]] | Orientation: [$mp cget -orientation] | Resize: [$mp cget -resizeMode] | Shrink: [$mp cget -shrinkChildren]"
    if {$extra ne ""} {
        append msg " | $extra"
    }
    $status configure -text $msg
}

# MultiPaned widget (5 initial panes)
set initial_panes {}
for {set i 0} {$i < 5} {incr i} {
    lappend initial_panes [make_pane $pane_counter]
    incr pane_counter
}

set mp [gcl::multiPaned \
    -orientation horizontal \
    -children $initial_panes \
    -positions {170 340 510 680} \
    -shrinkChildren 0 \
    -wideHandle 0 \
    -resizeMode last \
    -hexpand 1 \
    -vexpand 1]

$mp configure -onPositionChanged [list apply {{mp status div_idx pos} {
    update_status $mp $status "Divider $div_idx -> ${pos}px"
}} $mp $status]

# Button handlers
$btn_add configure -onClicked [list apply {{mp status} {
    global pane_counter
    $mp add [make_pane $pane_counter]
    incr pane_counter
    rebuild_vis_bar $mp $vis_bar $vis_lbl $status
    update_status $mp $status "Added pane"
}} $mp $vis_bar $vis_lbl $status]

$btn_rem configure -onClicked [list apply {{mp status} {
    set n [$mp count]
    if {$n > 0} {
        $mp remove [expr {$n - 1}]
        rebuild_vis_bar $mp $vis_bar $vis_lbl $status
        update_status $mp $status "Removed last pane"
    }
}} $mp $vis_bar $vis_lbl $status]

$btn_orient configure -onClicked [list apply {{mp btn status} {
    set cur [$mp cget -orientation]
    set nxt [expr {$cur eq "horizontal" ? "vertical" : "horizontal"}]
    $mp configure -orientation $nxt
    $btn configure -label "Orientation: $nxt"
    update_status $mp $status "Switched orientation"
}} $mp $btn_orient $status]

$btn_wide configure -onClicked [list apply {{mp btn status} {
    set nxt [expr {![$mp cget -wideHandle]}]
    $mp configure -wideHandle $nxt
    $btn configure -label "Wide Handle: [expr {$nxt ? "on" : "off"}]"
    update_status $mp $status
}} $mp $btn_wide $status]

$btn_shrink configure -onClicked [list apply {{mp btn status} {
    set nxt [expr {![$mp cget -shrinkChildren]}]
    $mp configure -shrinkChildren $nxt
    $btn configure -label "Shrink: [expr {$nxt ? "on" : "off"}]"
    update_status $mp $status
}} $mp $btn_shrink $status]

$btn_resize configure -onClicked [list apply {{mp btn status} {
    global resize_modes resize_idx
    set resize_idx [expr {($resize_idx + 1) % [llength $resize_modes]}]
    set mode [lindex $resize_modes $resize_idx]
    $mp configure -resizeMode $mode
    $btn configure -label "Resize: $mode"
    update_status $mp $status
}} $mp $btn_resize $status]

$btn_equal configure -onClicked [list apply {{mp status} {
    set n [$mp count]
    if {$n < 2} { return }
    set ptr [gcl::get_ptr $mp]
    set total [expr {[$mp cget -orientation] eq "vertical"
        ? [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
        : [gtk_ffi::call gtk_widget_get_width  int pointer $ptr]}]
    if {$total <= 0} { return }
    set step [expr {$total / double($n)}]
    set pos {}
    for {set i 1} {$i < $n} {incr i} {
        lappend pos [expr {int(round($i * $step))}]
    }
    $mp setPositions $pos
    update_status $mp $status "Equalized ($pos)"
}} $mp $status]

# Assemble UI
$root add $toolbar
$root add $vis_bar
$root add $mp
$root add $status
$win add $root

rebuild_vis_bar $mp $vis_bar $vis_lbl $status
update_status $mp $status
$win show

