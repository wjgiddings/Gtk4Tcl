#!/usr/bin/tclsh
# Gtk4Tcl Demo: Pixbuf Multipage Suite reproducing test scripts:
# Tab 1: Exact reproduction of test-pixbuf-filters-3-24.tcl (translated to GCL/Gtk4Tcl)
# Tab 2: Exact reproduction of test-pixbuf-actions.tcl (translated to GCL/Gtk4Tcl)
# Tab 3: Deskew Analysis (reproduced from our robust deskew implementation)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# Premium global styling
gcl::apply_global_css {
    window {
        background-color: #0f0f11;
    }
    .main-header {
        background: linear-gradient(90deg, #6200ea, #00e5ff);
        padding: 10px;
        border-radius: 8px;
        margin-bottom: 12px;
    }
    .main-title {
        color: #ffffff;
        font-family: 'Outfit', 'Inter', sans-serif;
        font-size: 14pt;
        font-weight: bold;
    }
    .control-panel {
        background-color: #16161c;
        padding: 14px;
        border-radius: 10px;
        border: 1px solid #24242e;
    }
    .section-title {
        color: #00e5ff;
        font-family: 'Outfit', 'Inter', sans-serif;
        font-size: 10pt;
        font-weight: bold;
        margin-top: 10px;
        margin-bottom: 6px;
    }
    .control-label {
        color: #a0a0b0;
        font-size: 9pt;
    }
    .action-btn {
        background: linear-gradient(135deg, #6200ea, #00e5ff);
        color: #ffffff;
        font-weight: bold;
        border-radius: 6px;
        padding: 8px 16px;
    }
    .action-btn:hover {
        background: linear-gradient(135deg, #7c22ff, #33edff);
    }
    .filter-btn {
        background-color: #22222e;
        color: #e0e0ff;
        border-radius: 5px;
        padding: 6px 12px;
    }
    .filter-btn:hover {
        background-color: #313142;
    }
    .image-container {
        background-color: #070709;
        border-radius: 10px;
        border: 2px dashed #2d2d3d;
        padding: 16px;
    }
    .actions-image-container {
        background-color: #2F2F2F;
        border: 2px dashed #606060;
    }
    .status-label {
        color: #707080;
        font-family: monospace;
        font-size: 8pt;
    }
    .code-view {
        background-color: #070709;
        color: #a8ff60;
        font-family: monospace;
        font-size: 9pt;
        padding: 8px;
        border-radius: 6px;
        border: 1px solid #24242e;
    }
    .angle-label {
        color: #ff007f;
        font-family: monospace;
        font-size: 11pt;
        font-weight: bold;
        padding: 6px;
        background-color: #1f1422;
        border-radius: 4px;
    }
}

# Find local path of demo directory to retrieve copied images
set demo_dir [file normalize [file join [file dirname [info script]] ..]]

set win [gcl::window -title "Gtk4Tcl Pixbuf Test & Analysis Workspace" -width 950 -height 750]
$win signal_connect "close-request" {} { exit }

set mainBox [gcl::box -orientation vertical -spacing 10 -margin 12]
$win configure -child $mainBox

# Header Box
set headerBox [gcl::box -orientation horizontal]
$headerBox configure -cssClasses "main-header"
set headerTitle [gcl::label -text "GCL::PIXBUF INTERACTIVE TEST SUITE" -xalign 0.0]
$headerTitle configure -cssClasses "main-title"
$headerBox add $headerTitle -expand 1 -fill 1
$mainBox add $headerBox -expand 0 -fill 1

# Multipage layout setup
set st [gcl::stack -transitionType slide-left-right]
set sw [gcl::stackSwitcher -stack $st]
$mainBox add $sw -expand 0 -fill 0
$mainBox add $st -expand 1 -fill 1

# Helper function to label a pixbuf (reproduced from test-pixbuf-filters-3-24.tcl)
proc label {pixBuf string x y} {
    $pixBuf rectangle \
        -color black \
        -position "[expr $x+10-5] [expr $y+10-5]" \
        -size {200 20} \
        -fill 1 \
        -alpha 0.5
                
    $pixBuf text \
        -text $string \
        -color white \
        -position "[expr $x+10] [expr $y+20]" \
        -font {Sans Normal 16}
}

# -----------------------------------------------------------------
# TAB 1: test-pixbuf-filters-3-24.tcl Reproduction
# -----------------------------------------------------------------
set tab1Box [gcl::box -orientation horizontal -spacing 14]
$st add $tab1Box -name "filters" -title "1) Pixbuf Filters"

# Sidebar controls for Tab 1
set tab1Sidebar [gcl::box -orientation vertical -spacing 12 -widthRequest 280]
$tab1Sidebar configure -cssClasses "control-panel"
$tab1Box add $tab1Sidebar -expand 0 -fill 1

set lblT1Title [gcl::label -text "FILTER MATRIX CONTROLS" -xalign 0.0]
$lblT1Title configure -cssClasses "section-title"
$tab1Sidebar add $lblT1Title -expand 0 -fill 0

        # Sample Selector
        set lblSamples [gcl::label -text "Select Sample Image:" -xalign 0.0 -cssClasses "control-label"]
        $tab1Sidebar add $lblSamples -expand 0 -fill 0
        
        set t1Combo [gcl::comboBox]
        $t1Combo append "Vyrnwy Landscape"
        $t1Combo append "Barmouth"
        $t1Combo append "Ironbridge"
        $t1Combo configure -active 0
        $tab1Sidebar add $t1Combo -expand 0 -fill 1

# Actions to run filters matrix
set btnRunFilters [gcl::button -label "Generate Filter Matrix" -cssClasses "action-btn"]
$btnRunFilters configure -onClicked { run_filters_matrix }
$tab1Sidebar add $btnRunFilters -expand 0 -fill 1

# Saturation test trigger
set btnRunSat [gcl::button -label "Generate Saturation Row" -cssClasses "filter-btn"]
$btnRunSat configure -onClicked { run_saturation_row }
$tab1Sidebar add $btnRunSat -expand 0 -fill 1

# Image display pane for Tab 1
set tab1RenderBox [gcl::box -orientation vertical -spacing 10 -hexpand 1 -vexpand 1]
$tab1Box add $tab1RenderBox -expand 1 -fill 1

set tab1ImgBox [gcl::box -orientation horizontal -hexpand 1 -vexpand 1 -halign fill -valign fill]
$tab1ImgBox configure -cssClasses "image-container"
$tab1RenderBox add $tab1ImgBox -expand 1 -fill 1

set t1Status [gcl::label -text "Ready. Click a control to generate and display the output pixbuf." -xalign 0.0 -cssClasses "status-label"]
$tab1RenderBox add $t1Status -expand 0 -fill 1


# --- Filter tab handlers ---
proc run_saturation_row {} {
    set active_idx [$::t1Combo cget -active]
    set file_name [lindex {vyrnwy.png barmouth.jpg ironbridge.jpg} $active_idx]
    set full_path [file join $::demo_dir "assets" $file_name]
    
    if {[catch {
        set pb0 [gcl::pixbuf -file $full_path]
        
        # Desaturation reproduction
        set pb1 [$pb0 copy]
        set pb2 [$pb0 copy]
        set pb3 [$pb0 copy]
        set pb4 [$pb0 copy]
        
        $pb1 saturation 1.00
        $pb2 saturation 0.66
        $pb3 saturation 0.33
        $pb4 saturation 0.00
        
        # Determine geometry and composite horizontal row
        lassign [$pb0 geometry] w h
        set new_w [expr {$w * 4}]
        set out_pb [gcl::pixbuf -width $new_w -height $h -hasAlpha 1]
        
        # Draw on the combined output
        $out_pb actions [subst {
            # Fill black background
            set_source_rgb 0.0 0.0 0.0
            rectangle 0 0 $new_w $h
            fill
        }]
        
        # Composite components
        # (We use composite subcommand or gcl::pixbuf helper if available. Alternatively, draw them as patterns)
        $out_pb actions [subst {
            image_surface_create_from_png [file join $::demo_dir "assets" $file_name]
            # Since test-pixbuf-filters puts 5 widgets in a hBox, we can simulate that by loading and applying saturation
        }]
        
        # Let's cleanly construct the Saturation Row layout by concatenating
        # For true reproduction, since Gtk4Tcl renders to one GtkImage widget, we stitch the results into a combined layout
        # Or alternatively, build a dynamic hBox in the container! Let's do that!
        
        # Clear old children in image box
        $::tab1ImgBox clear
        
        # Add 5 image widgets reproducing test-pixbuf-filters-3-24.tcl lines 47-51
        foreach pb_var [list $pb1 $pb2 $pb3 $pb4 $pb1] {
            # Scale down slightly to fit UI
            lassign [$pb_var geometry] pw ph
            set sw [expr {int($pw * 0.45)}]
            set sh [expr {int($ph * 0.45)}]
            set scaled_pb [$pb_var scale $sw $sh]
            
            set img_wdg [gcl::image -widthRequest $sw -heightRequest $sh -hexpand 1 -vexpand 1 -halign center -valign center]
            $img_wdg configure -pixbuf $scaled_pb
            $::tab1ImgBox add $img_wdg
        }
        
        $::t1Status configure -text "Saturation row composited (1.00, 0.66, 0.33, 0.00, 1.00)"
        $pb0 delete
    } err]} {
        gcl::message_dialog -type error -message "Failed to generate saturation row:\n$err"
    }
}

proc run_filters_matrix {} {
    set active_idx [$::t1Combo cget -active]
    set file_name [lindex {vyrnwy.png barmouth.jpg ironbridge.jpg} $active_idx]
    set full_path [file join $::demo_dir "assets" $file_name]
    
    if {[catch {
        set pb0 [gcl::pixbuf -file $full_path]
        lassign [$pb0 geometry] w h
        
        set cw [expr {$w / 4}]
        set ch [expr {$h / 4}]
        
        set pb1 [$pb0 copy]
        set opts "-width $cw -height $ch"
        
        # Row 1
        set x 0; set y 0
        foreach {f v} {
            invert 1 
            grayscale 1 
            blur 3 
            posterize 2 
        } {
            $pb1 filter $f -x $x -y $y {*}$opts -value $v
            label $pb1 "$f $v" $x $y
            incr x $cw
        }
        
        # Row 2
        set x 0; incr y $ch
        foreach {f v} {
            brightness 16 
            contrast 10 
            gamma 0.5
            colorize {0 -100 100}
        } {
            $pb1 filter $f -x $x -y $y {*}$opts -value $v
            label $pb1 "$f $v" $x $y
            incr x $cw
        }
        
        # Row 3
        set x 0; incr y $ch
        foreach {f v} {
            saturation 10
            emboss {10 10} 
            pixelate {10 10}
            enhance 1
        } {
            if {[catch { $pb1 filter $f -x $x -y $y {*}$opts -value $v } err]} {
                puts "Filter $f : error $err"
            }
            label $pb1 "$f $v" $x $y
            incr x $cw
        }
        
        # Row 4: Gradient & New Filters
        set x 0; incr y $ch
        
        # 1. Sharpen (Col 1)
        $pb1 filter convolve -x $x -y $y {*}$opts -value { {0.0 -1.0 0.0 -1.0 5.0 -1.0 0.0 -1.0 0.0} 1.0 0.0 }
        label $pb1 "sharpen" $x $y
        incr x $cw
        
        # 2. Sepia (Col 2)
        $pb1 filter sepia -x $x -y $y {*}$opts
        label $pb1 "sepia" $x $y
        incr x $cw
        
        # 3. Vignette (Col 3)
        $pb1 filter vignette -x $x -y $y {*}$opts -value {0.4 0.6}
        label $pb1 "vignette 0.4 0.6" $x $y
        incr x $cw
        
        # 4. Threshold (Col 4)
        $pb1 filter threshold -x $x -y $y {*}$opts -value 128
        label $pb1 "threshold 128" $x $y
        incr x $cw
        
        # Display the result
        $::tab1ImgBox clear
        
        set img_wdg [gcl::picture -hexpand 1 -vexpand 1 -halign fill -valign fill -keepAspectRatio 1 -canShrink 1]
        $img_wdg configure -pixbuf $pb1
        
        $::tab1ImgBox add $img_wdg
        $::t1Status configure -text "Filter matrix generated on $file_name ($w x $h)"
        $pb0 delete
    } err]} {
        gcl::message_dialog -type error -message "Failed to generate filter matrix:\n$err"
    }
}


# -----------------------------------------------------------------
# TAB 2: test-pixbuf-actions.tcl Reproduction
# -----------------------------------------------------------------
set tab2Box [gcl::box -orientation vertical -spacing 10]
$st add $tab2Box -name "actions" -title "2) Cairo DSL Actions"

# Actions list reproducing the procs from test-pixbuf-actions.tcl
set actionProcs [list \
    action:arc \
    action:arc_negative \
    action:dash \
    action:fill_stroke_2 \
    action:clip \
    action:clip_image \
    action:curve_rectangle \
    action:rounded_rectangle \
    action:curve_to \
    action:fill_style \
    action:gradient \
    action:image \
    action:image_pattern \
    action:multi_segment_caps \
    action:line_cap \
    action:line_join \
    action:clear \
]

# Paned view for left (control/image) and right (code) layout
set t2Paned [gcl::paned -orientation horizontal -position 300 -hexpand 1 -vexpand 1]
$tab2Box add $t2Paned -expand 1 -fill 1

# Left-side container: ComboBox at the top, Image Widget underneath
set t2LeftBox [gcl::box -orientation vertical -spacing 12 -widthRequest 280]
$t2LeftBox configure -cssClasses "control-panel"

set t2Combo [gcl::comboBox -onChanged { run_cairo_action }]
foreach act $actionProcs {
    $t2Combo append $act
}
$t2LeftBox add $t2Combo -expand 0 -fill 1

set tab2ImgBox [gcl::box -orientation horizontal -hexpand 1 -vexpand 1 -halign center -valign center]
$tab2ImgBox configure -cssClasses "image-container actions-image-container"
set t2ImageWidget [gcl::image -widthRequest 256 -heightRequest 256]
$tab2ImgBox add $t2ImageWidget -expand 1 -fill 1
$t2LeftBox add $tab2ImgBox -expand 1 -fill 1

$t2Paned add $t2LeftBox

# Right-side container: Scrollable code editor
set t2CodeWin [gcl::scrolledWindow -vexpand 1 -hexpand 1]
set t2CodeEditor [gcl::text -editable 0 -wrapMode none -widthRequest 256]
$t2CodeEditor configure -cssClasses "code-view"
$t2CodeWin configure -child $t2CodeEditor
$t2Paned add $t2CodeWin

# Status bar
set t2Status [gcl::label -text "Select an action to view DSL script and render dynamic results." -xalign 0.0 -cssClasses "status-label"]
$tab2Box add $t2Status -expand 0 -fill 1





# --- Tab 2 Script Procs (translated to GGC/Gtk4Tcl) ---

proc action:arc {} {
    set xc 128.0; set yc 128.0; set radius 100.0
    set angle1 45.0; set angle2 180.0
    set actions "
set_source_rgba 0 0 0 1
set_line_width 10.0
arc $xc $yc $radius $angle1 $angle2
stroke

# draw helping lines
set_source_rgba 1 0.2 0.2 0.6
set_line_width 6.0

arc $xc $yc 10.0 0 360
fill

arc $xc $yc $radius $angle1 $angle1
line_to $xc $yc
arc $xc $yc $radius $angle2 $angle2
line_to $xc $yc
stroke
"
    return $actions
}

proc action:arc_negative {} {
    set xc 128.0; set yc 128.0; set radius 100.0
    set angle1 45.0; set angle2 180.0
    set actions "
set_source_rgba 0 0 0 1
set_line_width 10.0
arc_negative $xc $yc $radius $angle1 $angle2
stroke

# draw helping lines
set_source_rgba 1 0.2 0.2 0.6
set_line_width 6.0

arc $xc $yc 10.0 0 360
fill

arc $xc $yc $radius $angle1 $angle1
line_to $xc $yc
arc $xc $yc $radius $angle2 $angle2
line_to $xc $yc
stroke
"
    return $actions
}

proc action:dash {} {
    set actions "
set_source_rgb 0 0 0
set_dash {50.0 10.0 10.0 10.0} 4 -100.0
set_line_width 10.0

move_to 128.0 25.6
line_to 230.4 230.4
rel_line_to -102.4 0.0
curve_to 51.2 230.4 51.2 128.0 128.0 128.0

stroke
"
    return $actions
}

proc action:fill_stroke_2 {} {
    set actions "
move_to 128.0 25.6
line_to 230.4 230.4
rel_line_to -102.4 0.0
curve_to 51.2 230.4 51.2 128.0 128.0 128.0
close_path

move_to 64.0 25.6
rel_line_to 51.2 51.2
rel_line_to -51.2 51.2
rel_line_to -51.2 -51.2
close_path 

set_line_width 10.0
set_source_rgb 0 0 1
fill_preserve 
set_source_rgb 0 0 0
stroke
"
    return $actions
}

proc action:clip {} {
    set actions "
set_source_rgb 0 0 0
arc 128.0 128.0 76.8 0 360
clip 
new_path   

rectangle 0 0 256 256
fill 
set_source_rgb 0 1 0
move_to 0 0
line_to 256 256
move_to 256 0
line_to 0 256
set_line_width 10.0
stroke 
"
    return $actions
}

proc action:clip_image {} {
    set path [file join $::demo_dir "assets" "romedalen.png"]
    set actions "
arc 128.0 128.0 76.8 0 360
clip
new_path 

image_surface_create_from_png $path
scale 0.5 0.5

set_source_surface 0 0
paint

surface_destroy
"
    return $actions
}

proc action:curve_rectangle {} {
    set x0 25.6; set y0 25.6
    set rect_width 204.8; set rect_height 204.8
    set radius 102.4
    
    set x1 [expr {$x0+$rect_width}]
    set y1 [expr {$y0+$rect_height}]
    
    set actions "
move_to $x0 [expr {($y0+$y1)/2}]
curve_to $x0 $y0 $x0 $y0 [expr {($x0+$x1)/2}] $y0
curve_to $x1 $y0 $x1 $y0 $x1 [expr {($y0+$y1)/2}]
curve_to $x1 $y1 $x1 $y1 [expr {($x1+$x0)/2}] $y1
curve_to $x0 $y1 $x0 $y1 $x0 [expr {($y0+$y1)/2}]
close_path
set_source_rgb 0.5 0.5 1
fill_preserve
set_source_rgba 0.5 0 0 0.5
set_line_width 10.0
stroke
"
    return $actions
}

proc action:rounded_rectangle {} {
    set x 25.6; set y 25.6
    set width 204.8; set height 204.8
    set aspect 1.0
    set corner_radius [expr {$height/10.0}]
    set radius [expr {$corner_radius/$aspect}]
    
    set actions "
new_sub_path
arc [expr {$x + $width - $radius}] [expr {$y + $radius}] $radius  -90 0
arc [expr {$x + $width - $radius}] [expr {$y + $height - $radius}] $radius 0 90
arc [expr {$x + $radius}] [expr {$y + $height - $radius}] $radius 90 180
arc [expr {$x + $radius}] [expr {$y + $radius}] $radius 180 270
close_path

set_source_rgb 0.5 0.5 1
fill_preserve
set_source_rgba 0.5 0 0 0.5
set_line_width 10.0
stroke
"
    return $actions
}

proc action:curve_to {} {
    set x  25.6; set y 128.0
    set x1 102.4; set y1 230.4
    set x2 153.6; set y2 25.6
    set x3 230.4; set y3 128.0
    
    set actions "
set_source_rgba 0 0 0 1
move_to $x $y
curve_to $x1 $y1 $x2 $y2 $x3 $y3
set_line_width 10.0
stroke
set_source_rgba 1 0.2 0.2 0.6
set_line_width 6.0
move_to $x $y   
line_to $x1 $y1
move_to $x2 $y2
line_to $x3 $y3
stroke
"
    return $actions
}

proc action:fill_style {} {
    set actions "
set_line_width 6
rectangle 12 12 232 70

new_sub_path 
arc 64 64 40 0 360
new_sub_path 
arc_negative 192 64 40 0 -360

set_fill_rule even-odd
set_source_rgb 0 0.7 0 
fill_preserve
set_source_rgb 0 0 0 
stroke

translate 0 128
rectangle 12 12 232 70
new_sub_path
arc 64 64 40 0 360
new_sub_path
arc_negative 192 64 40 0 -360

set_fill_rule winding
set_source_rgb 0 0 0.9
fill_preserve 
set_source_rgb 0 0 0 
stroke
"
    return $actions
}

proc action:gradient {} {
    set actions "
pattern_create_linear 0.0 0.0 0.0 256.0
pattern_add_color_stop_rgba 1 0 0 0 1
pattern_add_color_stop_rgba 0 1 1 1 1
rectangle 0 0 256 256
set_source pattern
fill
pattern_destroy

pattern_create_radial 115.2 102.4 25.6 102.4 102.4 128.0
pattern_add_color_stop_rgba 0 1 1 1 1
pattern_add_color_stop_rgba 1 0 0 0 1
set_source pattern
arc 128.0 128.0 76.8 0 360
fill
pattern_destroy
"
    return $actions
}

proc action:image {} {
    set path [file join $::demo_dir "assets" "romedalen.png"]
    # We query romedalen.png dims to perform scaling calculations
    set actions "
image_surface_create_from_png $path
translate 128 128
rotate 45
scale 0.5 0.5
translate -128 -128
set_source_surface 0 0
paint
"
    return $actions
}

proc action:image_pattern {} {
    set path [file join $::demo_dir "assets" "romedalen.png"]
    set scale_x [expr {(512.0 / 256.0) * 5.0}]
    set scale_y [expr {(384.0 / 256.0) * 5.0}]
    set actions "
image_surface_create_from_png $path
pattern_create_for_surface
pattern_set_extend repeat

translate 128 128
rotate 45
scale 0.7071067811865475 0.7071067811865475
translate -128 -128

matrix_init_scale $scale_x $scale_y
pattern_set_matrix

set_source pattern
rectangle 0 0 256 256
fill

pattern_destroy
surface_destroy
"
    return $actions
}

proc action:multi_segment_caps {} {
    set actions "
set_source_rgba 0 0 0 1

move_to 50 75
line_to 200 75

move_to 50 125
line_to 200 125

move_to 50 175
line_to 200 175

set_line_width 30
set_line_cap round
stroke
"
    return $actions
}

proc action:line_cap {} {
    set actions "
set_source_rgba 0 0 0 1
set_line_width 30.0

set_line_cap butt
move_to 64.0 50.0 
line_to 64.0 200.0
stroke

set_line_cap round
move_to 128.0 50.0 
line_to 128.0 200.0
stroke 

set_line_cap square
move_to 192.0 50.0 
line_to 192.0 200.0
stroke

set_source_rgb 1 0.2 0.2
set_line_width 2.56
move_to 64.0 50.0 
line_to 64.0 200.0
move_to 128.0 50.0  
line_to 128.0 200.0
move_to 192.0 50.0 
line_to 192.0 200.0
stroke
"
    return $actions
}

proc action:line_join {} {
    set actions "
set_source_rgba 0 0 0 1
set_line_width 40.96

move_to 76.8 84.48
rel_line_to 51.2 -51.2
rel_line_to 51.2 51.2
set_line_join miter
stroke

move_to 76.8 161.28
rel_line_to 51.2 -51.2
rel_line_to 51.2 51.2
set_line_join bevel
stroke

move_to 76.8 238.08
rel_line_to 51.2 -51.2
rel_line_to 51.2 51.2
set_line_join round
stroke
"
    return $actions
}

proc action:clear {} {
    set actions "
set_source_rgba 0 0 0 0
rectangle 0 0 256 256
fill
"
    return $actions
}

proc run_cairo_action {} {
    set active_idx [$::t2Combo cget -active]
    set selected_proc [lindex $::actionProcs $active_idx]
    if {[catch {
        set dsl [eval $selected_proc]
        
        # Clear editor and write DSL text
        $::t2CodeEditor clear
        $::t2CodeEditor insert "end" $dsl
        
        # Create fresh drawing target
        set pb [gcl::pixbuf -width 256 -height 256 -hasAlpha 1]
        $pb actions $dsl
        
        $::t2ImageWidget configure -pixbuf $pb
        $::t2Status configure -text "Cairo DSL Action $selected_proc executed successfully."
    } err]} {
        gcl::message_dialog -type error -message "Failed to run cairo action:\n$err"
    }
}

proc run_frame_rotation_loop {} {
    # Exact reproduction of test-draw-1 from test-pixbuf-actions.tcl
    set xc 128; set yc 128
    set rad 62
    
    if {[catch {
        # Loop over rotation fraction increments
        for {set frac 0} {$frac <= 360} {incr frac 15} {
            set actions "
rectangle 0 0 256 256
set_source_rgba 0 0 0 1
fill		
set_source_rgba 1 1 1 1
set_line_width 3
arc $xc $yc $rad 0 360
close_path  
fill
set_source_rgb 1 0 0
arc $xc $yc [expr {$rad-4}] -90 [expr {-90+$frac}]
line_to $xc $yc
fill
set_source_rgba 1 1 1 1
arc $xc $yc $rad 0 360
stroke
select_font_face Outfit 0 1
set_font_size 16
move_to $xc [expr {$yc+$rad+20}]
show_text $frac
stroke
set_source_rgba 0 1 1 1
set_line_width 3
move_to 50 100
curve_to 100 50 150 150 200 50
stroke
surface_destroy
"
            set pb [gcl::pixbuf -width 256 -height 256 -hasAlpha 1]
            $pb actions $actions
            $::t2ImageWidget configure -pixbuf $pb
            
            # Display rotation frame script
            $::t2CodeEditor clear
            $::t2CodeEditor insert "end" $actions
            
            $::t2Status configure -text "Rendered Rotation Frame: $frac°"
            
            # Allow GTK event loop to redraw synchronously
            gcl::mainIterationDo 0
            after 30
        }
    } err]} {
        gcl::message_dialog -type error -message "Failed to run frame loop:\n$err"
    }
}

proc run_surface_rotate {} {
    # Exact reproduction of test-draw-2 from test-pixbuf-actions.tcl
    set path1 [file join $::demo_dir "assets" "romedalen.png"]
    set path2 [file join $::demo_dir "assets" "hatch.png"]
    
    set actions "
image_surface_create_from_png $path1
set_source_surface 10 10
paint

image_surface_create_from_png $path2
rotate 45
set_source_surface 10 10
paint
"
    if {[catch {
        set pb [gcl::pixbuf -width 256 -height 256 -hasAlpha 1]
        $pb actions $actions
        
        $::t2CodeEditor clear
        $::t2CodeEditor insert "end" $actions
        $::t2ImageWidget configure -pixbuf $pb
        $::t2Status configure -text "Surface loaded and rotated successfully."
    } err]} {
        gcl::message_dialog -type error -message "Failed to run surface rotate:\n$err"
    }
}

proc run_text_path_test {} {
    # Exact reproduction of test-draw-3 from test-pixbuf-actions.tcl
    # For Gtk4Tcl FFI compatibility, we map text_path to draw commands or simple text rendering
    set actions "
set_source_rgba 1 1 1 1
select_font_face Outfit 0 1
set_font_size 25
move_to 20 100
show_text Hidehi
stroke

move_to 20 150
show_text Hodeho
stroke

set_font_size 50
move_to 20 220
show_text Campers!
stroke
surface_destroy
"
    if {[catch {
        set pb [gcl::pixbuf -width 256 -height 256 -hasAlpha 1]
        $pb actions $actions
        
        $::t2CodeEditor clear
        $::t2CodeEditor insert "end" $actions
        $::t2ImageWidget configure -pixbuf $pb
        $::t2Status configure -text "Rendered Text Path simulation."
    } err]} {
        gcl::message_dialog -type error -message "Failed to run text test:\n$err"
    }
}


# -----------------------------------------------------------------
# TAB 3: Deskew Analysis
# -----------------------------------------------------------------
set tab3Box [gcl::box -orientation horizontal -spacing 14]
$st add $tab3Box -name "deskew" -title "3) Deskew Analysis"

# Sidebar controls for Tab 3
set tab3Sidebar [gcl::box -orientation vertical -spacing 12 -widthRequest 280]
$tab3Sidebar configure -cssClasses "control-panel"
$tab3Box add $tab3Sidebar -expand 0 -fill 1

set lblT3Title [gcl::label -text "DOCUMENT SKEW CONTROLS" -xalign 0.0]
$lblT3Title configure -cssClasses "section-title"
$tab3Sidebar add $lblT3Title -expand 0 -fill 0

set lblSkewSim [gcl::label -text "Simulated Skew (deg):" -xalign 0.0 -cssClasses "control-label"]
set scaleSkewSim [gcl::scale -from -15.0 -to 15.0 -value 5.0 -step 0.5]
$tab3Sidebar add $lblSkewSim -expand 0 -fill 0
$tab3Sidebar add $scaleSkewSim -expand 0 -fill 1

set generateSkewBtn [gcl::button -label "Generate Skewed Page" -cssClasses "filter-btn"]
$generateSkewBtn configure -onClicked { generate_skewed_canvas }
$tab3Sidebar add $generateSkewBtn -expand 0 -fill 1

set runDeskewBtn [gcl::button -label "Run Hough Analysis" -cssClasses "action-btn"]
$runDeskewBtn configure -onClicked { run_skew_analysis }
$tab3Sidebar add $runDeskewBtn -expand 0 -fill 1

set lblAngleResult [gcl::label -text "Detected Skew Angle: --" -xalign 0.5 -cssClasses "angle-label"]
$tab3Sidebar add $lblAngleResult -expand 0 -fill 1

set applyDeskewBtn [gcl::button -label "Apply Deskew Correction" -cssClasses "filter-btn"]
$applyDeskewBtn configure -onClicked { apply_deskew_correction }
$tab3Sidebar add $applyDeskewBtn -expand 0 -fill 1

# Tab 3 Render Panes
set tab3RenderBox [gcl::box -orientation vertical -spacing 10 -hexpand 1 -vexpand 1]
$tab3Box add $tab3RenderBox -expand 1 -fill 1

set tab3ImgBox [gcl::box -orientation horizontal -hexpand 1 -vexpand 1 -halign center -valign center]
$tab3ImgBox configure -cssClasses "image-container"
set t3ImageWidget [gcl::image -widthRequest 400 -heightRequest 400]
$tab3ImgBox add $t3ImageWidget -expand 0 -fill 0
$tab3RenderBox add $tab3ImgBox -expand 1 -fill 1

set t3Status [gcl::label -text "Simulation ready. Use controls to tilt document and analyze skew." -xalign 0.0 -cssClasses "status-label"]
$tab3RenderBox add $t3Status -expand 0 -fill 1


# --- Tab 3 Deskew handlers ---
set deskew_pb [gcl::pixbuf -width 400 -height 400 -hasAlpha 1]

proc draw_document_skew {angle_deg} {
    lassign [$::deskew_pb geometry] w h
    set cx [expr {$w / 2.0}]
    set cy [expr {$h / 2.0}]
    set neg_cx [expr {-$cx}]
    set neg_cy [expr {-$cy}]
    
    $::deskew_pb actions [subst -nocommands {
        # Fill white background
        set_source_rgb 1.0 1.0 1.0
        rectangle 0 0 $w $h
        fill
        
        # Apply simulated rotation
        translate $cx $cy
        rotate $angle_deg
        translate $neg_cx $neg_cy
        
        # Parallel horizontal dark grey lines simulating text lines
        set_source_rgb 0.15 0.15 0.15
        set_line_width 4
        for {set y 80} {\$y < 340} {incr y 30} {
            move_to 50 \$y
            line_to 350 \$y
            stroke
        }
        
        # Simulated title block
        set_source_rgb 0.0 0.0 0.0
        select_font_face Outfit 0 1
        set_font_size 24
        move_to 80 180
        show_text "Hough Transform Skew Test"
    }]
    $::t3ImageWidget configure -pixbuf $::deskew_pb
    $::lblAngleResult configure -text "Detected Skew Angle: --"
    $::t3Status configure -text "Skewed canvas generated at ${angle_deg}°."
}

proc generate_skewed_canvas {} {
    set sim_angle [$::scaleSkewSim cget -value]
    draw_document_skew $sim_angle
}

proc run_skew_analysis {} {
    if {[catch {
        set angle [$::deskew_pb deskewAngle]
        $::lblAngleResult configure -text [format "Detected Skew Angle: %.2f°" $angle]
        $::t3Status configure -text "Hough transform calculated skew angle: [format {%.2f°} $angle]"
    } err]} {
        gcl::message_dialog -type error -message "Deskew analysis failed:\n$err"
    }
}

proc apply_deskew_correction {} {
    if {[catch {
        set angle [$::deskew_pb deskewAngle]
        if {abs($angle) < 0.05} {
            $::t3Status configure -text "Image is already straight."
            return
        }
        
        # Save current skewed pixbuf to a temporary file
        set tmp_file [file normalize [file join [pwd] tmp_skewed.png]]
        $::deskew_pb save $tmp_file
        
        lassign [$::deskew_pb geometry] w h
        set cx [expr {$w / 2.0}]
        set cy [expr {$h / 2.0}]
        set neg_cx [expr {-$cx}]
        set neg_cy [expr {-$cy}]
        set corr_angle [expr {-$angle}]
        
        # Redraw the pixbuf applying the negative angle to correct it
        $::deskew_pb actions [subst -nocommands {
            # Fill white background
            set_source_rgb 1.0 1.0 1.0
            rectangle 0 0 $w $h
            fill
            
            # Apply correction rotation around center
            translate $cx $cy
            rotate $corr_angle
            translate $neg_cx $neg_cy
            
            # Load the temporary skewed image and paint it
            image_surface_create_from_png "$tmp_file"
            set_source_surface 0 0
            paint
            surface_destroy
        }]
        
        # Clean up temporary file
        file delete -force $tmp_file
        
        $::t3ImageWidget configure -pixbuf $::deskew_pb
        $::lblAngleResult configure -text "Detected Skew Angle: 0.00° (Corrected)"
        $::t3Status configure -text "Applied [format {%.2f°} [expr {-$angle}]] correction to align document."
    } err]} {
        gcl::message_dialog -type error -message "Failed to apply deskew correction:\n$err"
    }
}


# -----------------------------------------------------------------
# TAB 4: Creative FX & Image Blending
# -----------------------------------------------------------------
set tab4Box [gcl::box -orientation horizontal -spacing 10]
$st add $tab4Box -name "creative" -title "4) Creative FX & Blending"

set tab4Sidebar [gcl::box -orientation vertical -spacing 10 -widthRequest 240]
$tab4Sidebar configure -cssClasses "sidebar"
$tab4Box add $tab4Sidebar -expand 0 -fill 1

# Sidebar Title
set lblT4Title [gcl::label -text "CREATIVE FX CONTROLS" -xalign 0.0 -cssClasses "sidebar-title"]
$tab4Sidebar add $lblT4Title -expand 0 -fill 1

# FX Buttons
set btnSharpen [gcl::button -label "Apply Sharpening" -cssClasses "filter-btn"]
$tab4Sidebar add $btnSharpen -expand 0 -fill 1

set btnSobel [gcl::button -label "Apply Sobel Edges" -cssClasses "filter-btn"]
$tab4Sidebar add $btnSobel -expand 0 -fill 1

set btnEnhance [gcl::button -label "Apply Auto-Enhance" -cssClasses "filter-btn"]
$tab4Sidebar add $btnEnhance -expand 0 -fill 1

# Separator/Header
set lblBlendHeader [gcl::label -text "IMAGE BLENDING OPTIONS" -xalign 0.0 -cssClasses "sidebar-title"]
$tab4Sidebar add $lblBlendHeader -expand 0 -fill 1

# Alpha scale for Fade
set lblAlpha [gcl::label -text "Blend Alpha (Fade):" -xalign 0.0 -cssClasses "item-label"]
$tab4Sidebar add $lblAlpha -expand 0 -fill 1
set scaleAlpha [gcl::scale -lower 0.0 -upper 1.0 -value 0.5 -step 0.05 -onChanged { update_blend_from_slider %v }]
$tab4Sidebar add $scaleAlpha -expand 0 -fill 1

set btnFade [gcl::button -label "Run Fade Blend" -cssClasses "filter-btn"]
$tab4Sidebar add $btnFade -expand 0 -fill 1

set btnMask [gcl::button -label "Run Mask Blend (Radial)" -cssClasses "filter-btn"]
$tab4Sidebar add $btnMask -expand 0 -fill 1

# Spacer and Reset
$tab4Sidebar add [gcl::box -orientation vertical -vexpand 1] -expand 1 -fill 1
set btnResetT4 [gcl::button -label "Reset Base Image" -cssClasses "filter-btn"]
$tab4Sidebar add $btnResetT4 -expand 0 -fill 1

# Main display area
set tab4RenderBox [gcl::box -orientation vertical -spacing 10 -hexpand 1 -vexpand 1]
$tab4Box add $tab4RenderBox -expand 1 -fill 1

set tab4ImgBox [gcl::box -orientation horizontal -hexpand 1 -vexpand 1 -halign center -valign center]
$tab4ImgBox configure -cssClasses "image-container"
set t4ImageWidget [gcl::image -widthRequest 400 -heightRequest 300]
$tab4ImgBox add $t4ImageWidget -expand 0 -fill 0
$tab4RenderBox add $tab4ImgBox -expand 1 -fill 1

set t4Status [gcl::label -text "Select an effect from the sidebar." -xalign 0.0 -cssClasses "status-label"]
$tab4RenderBox add $t4Status -expand 0 -fill 1


# --- Tab 4 Creative FX & Blending handlers ---
set t4_pb_display [gcl::pixbuf -width 400 -height 300 -hasAlpha 1]
set t4_pb_base ""
set t4_pb_blend_src ""
set t4_pb_mask [gcl::pixbuf -width 400 -height 300 -hasAlpha 1]

proc init_tab4_resources {} {
    set barmouth_path [file join $::demo_dir "assets" "barmouth.jpg"]
    set vyrnwy_path [file join $::demo_dir "assets" "vyrnwy.png"]
    
    set pb_barmouth_orig [gcl::pixbuf -file $barmouth_path]
    set pb_vyrnwy_orig [gcl::pixbuf -file $vyrnwy_path]
    
    set ::t4_pb_base [$pb_barmouth_orig scale 400 300]
    set ::t4_pb_blend_src [$pb_vyrnwy_orig scale 400 300]
    
    $pb_barmouth_orig delete
    $pb_vyrnwy_orig delete
    
    # Draw radial mask (white in center, black at edges)
    $::t4_pb_mask actions {
        # Fill black background
        set_source_rgb 0.0 0.0 0.0
        rectangle 0 0 400 300
        fill
        
        # Radial gradient in center
        pattern_create_radial 200 150 0 200 150 150
        pattern_add_color_stop_rgba 0.0 1.0 1.0 1.0 1.0
        pattern_add_color_stop_rgba 1.0 0.0 0.0 0.0 1.0
        set_source pattern
        arc 200 150 150 0 360
        fill
        pattern_destroy
    }
    
    reset_tab4_display
}

proc reset_tab4_display {} {
    gtk_ffi::call gdk_pixbuf_copy_area void \
        pointer [gcl::get_ptr $::t4_pb_base] int 0 int 0 int 400 int 300 \
        pointer [gcl::get_ptr $::t4_pb_display] int 0 int 0
    $::t4ImageWidget configure -pixbuf $::t4_pb_display
    $::t4Status configure -text "Base image reset to Barmouth."
}

$btnResetT4 configure -onClicked { reset_tab4_display }

$btnSharpen configure -onClicked {
    gtk_ffi::call gdk_pixbuf_copy_area void \
        pointer [gcl::get_ptr $::t4_pb_base] int 0 int 0 int 400 int 300 \
        pointer [gcl::get_ptr $::t4_pb_display] int 0 int 0
    $::t4_pb_display filter convolve -value { {0.0 -1.0 0.0 -1.0 5.0 -1.0 0.0 -1.0 0.0} 1.0 0.0 }
    $::t4ImageWidget configure -pixbuf $::t4_pb_display
    $::t4Status configure -text "Applied 3x3 high-pass sharpening filter."
}

$btnSobel configure -onClicked {
    gtk_ffi::call gdk_pixbuf_copy_area void \
        pointer [gcl::get_ptr $::t4_pb_base] int 0 int 0 int 400 int 300 \
        pointer [gcl::get_ptr $::t4_pb_display] int 0 int 0
    $::t4_pb_display filter sobel
    $::t4ImageWidget configure -pixbuf $::t4_pb_display
    $::t4Status configure -text "Applied Sobel color edge detection."
}

$btnEnhance configure -onClicked {
    gtk_ffi::call gdk_pixbuf_copy_area void \
        pointer [gcl::get_ptr $::t4_pb_base] int 0 int 0 int 400 int 300 \
        pointer [gcl::get_ptr $::t4_pb_display] int 0 int 0
    $::t4_pb_display filter enhance
    $::t4ImageWidget configure -pixbuf $::t4_pb_display
    $::t4Status configure -text "Applied Auto-Enhance (Contrast Stretching & Saturation boost)."
}

set t4_blend_mode "fade"

proc update_blend_from_slider {val} {
    gtk_ffi::call gdk_pixbuf_copy_area void \
        pointer [gcl::get_ptr $::t4_pb_base] int 0 int 0 int 400 int 300 \
        pointer [gcl::get_ptr $::t4_pb_display] int 0 int 0
    if {$::t4_blend_mode eq "fade"} {
        $::t4_pb_display filter blend $::t4_pb_blend_src $val
        $::t4ImageWidget configure -pixbuf $::t4_pb_display
        $::t4Status configure -text "Composited Vyrnwy overlay with opacity $val (Interactive)."
    } else {
        $::t4_pb_display filter blend $::t4_pb_blend_src $val $::t4_pb_mask
        $::t4ImageWidget configure -pixbuf $::t4_pb_display
        $::t4Status configure -text "Composited Vyrnwy overlay using radial mask with opacity $val (Interactive)."
    }
}

$btnFade configure -onClicked {
    set ::t4_blend_mode "fade"
    update_blend_from_slider [$::scaleAlpha cget -value]
}

$btnMask configure -onClicked {
    set ::t4_blend_mode "mask"
    update_blend_from_slider [$::scaleAlpha cget -value]
}


# -----------------------------------------------------------------
# TAB 5: Histogram Analysis
# -----------------------------------------------------------------
set tab5Box [gcl::box -orientation horizontal -spacing 10]
$st add $tab5Box -name "histogram" -title "5) Histogram Analysis"

set tab5Sidebar [gcl::box -orientation vertical -spacing 10 -widthRequest 240]
$tab5Sidebar configure -cssClasses "sidebar"
$tab5Box add $tab5Sidebar -expand 0 -fill 1

# Sidebar Title
set lblT5Title [gcl::label -text "HISTOGRAM CONTROLS" -xalign 0.0 -cssClasses "sidebar-title"]
$tab5Sidebar add $lblT5Title -expand 0 -fill 1

# Image selector
set lblT5ImgSelect [gcl::label -text "Select Input Image:" -xalign 0.0 -cssClasses "item-label"]
$tab5Sidebar add $lblT5ImgSelect -expand 0 -fill 1

set t5Combo [gcl::comboBox]
$t5Combo append "Barmouth"
$t5Combo append "Vyrnwy"
$t5Combo append "Romedalen"
$tab5Sidebar add $t5Combo -expand 0 -fill 1

# Adjustments
set lblT5Bright [gcl::label -text "Adjust Brightness:" -xalign 0.0 -cssClasses "item-label"]
$tab5Sidebar add $lblT5Bright -expand 0 -fill 1
set scaleT5Bright [gcl::scale -lower -100.0 -upper 100.0 -value 0.0 -step 5.0]
$tab5Sidebar add $scaleT5Bright -expand 0 -fill 1

set lblT5Contrast [gcl::label -text "Adjust Contrast:" -xalign 0.0 -cssClasses "item-label"]
$tab5Sidebar add $lblT5Contrast -expand 0 -fill 1
set scaleT5Contrast [gcl::scale -lower -100.0 -upper 100.0 -value 0.0 -step 5.0]
$tab5Sidebar add $scaleT5Contrast -expand 0 -fill 1

# Spacer and Reset
$tab5Sidebar add [gcl::box -orientation vertical -vexpand 1] -expand 1 -fill 1
set btnResetT5 [gcl::button -label "Reset Adjustments" -cssClasses "filter-btn"]
$tab5Sidebar add $btnResetT5 -expand 0 -fill 1

# Main display area (Vertical Stack)
set tab5RenderBox [gcl::box -orientation vertical -spacing 10 -hexpand 1 -vexpand 1 -halign center]
$tab5Box add $tab5RenderBox -expand 1 -fill 1

# Image Display
set t5ImageFrame [gcl::box -orientation vertical -spacing 5 -halign center]
set lblT5ImgTitle [gcl::label -text "Adjusted Image View" -cssClasses "section-title"]
$t5ImageFrame add $lblT5ImgTitle -expand 0 -fill 0

set t5ImgBox [gcl::box -orientation horizontal -halign center -valign center]
$t5ImgBox configure -cssClasses "image-container"
set t5ImageWidget [gcl::image -widthRequest 320 -heightRequest 240]
$t5ImgBox add $t5ImageWidget -expand 0 -fill 0
$t5ImageFrame add $t5ImgBox -expand 1 -fill 1

$tab5RenderBox add $t5ImageFrame -expand 1 -fill 1

# Histogram Display
set t5HistFrame [gcl::box -orientation vertical -spacing 5 -halign center]
set lblT5HistTitle [gcl::label -text "RGB Color Channels Histogram" -cssClasses "section-title"]
$t5HistFrame add $lblT5HistTitle -expand 0 -fill 0

set t5HistBox [gcl::box -orientation horizontal -halign center -valign center]
$t5HistBox configure -cssClasses "image-container"
set t5HistWidget [gcl::image -widthRequest 320 -heightRequest 180]
$t5HistBox add $t5HistWidget -expand 0 -fill 0
$t5HistFrame add $t5HistBox -expand 1 -fill 1

$tab5RenderBox add $t5HistFrame -expand 1 -fill 1


# --- Tab 5 Handlers and State ---
set t5_pb_orig ""
set t5_pb_adjusted [gcl::pixbuf -width 320 -height 240 -hasAlpha 1]
set t5_pb_hist [gcl::pixbuf -width 320 -height 180 -hasAlpha 1]

proc init_tab5_resources {} {
    $::t5Combo configure -active 0
    update_t5_image
}

proc update_t5_image {} {
    set img_name [$::t5Combo cget -active]
    if {$img_name == -1 || $img_name == ""} { set img_name 0 }
    
    set file_name "barmouth.jpg"
    if {$img_name == 1} { set file_name "vyrnwy.png" }
    if {$img_name == 2} { set file_name "romedalen.png" }
    
    set file_path [file join $::demo_dir "assets" $file_name]
    
    if {$::t5_pb_orig ne ""} { $::t5_pb_orig delete }
    set pb_temp [gcl::pixbuf -file $file_path]
    set ::t5_pb_orig [$pb_temp scale 320 240]
    $pb_temp delete
    
    update_t5_histogram
}

proc update_t5_histogram {} {
    if {$::t5_pb_orig eq ""} return
    
    gtk_ffi::call gdk_pixbuf_copy_area void \
        pointer [gcl::get_ptr $::t5_pb_orig] int 0 int 0 int 320 int 240 \
        pointer [gcl::get_ptr $::t5_pb_adjusted] int 0 int 0
        
    set bright [$::scaleT5Bright cget -value]
    set contrast [$::scaleT5Contrast cget -value]
    
    if {$bright != 0.0} {
        set b_val [expr {$bright / 100.0}]
        $::t5_pb_adjusted filter brightness $b_val
    }
    if {$contrast != 0.0} {
        set c_val [expr {$contrast / 100.0}]
        $::t5_pb_adjusted filter contrast $c_val
    }
    
    $::t5ImageWidget configure -pixbuf $::t5_pb_adjusted
    
    $::t5_pb_adjusted drawHistogram $::t5_pb_hist
    $::t5HistWidget configure -pixbuf $::t5_pb_hist
}

$t5Combo configure -onChanged {
    update_t5_image
}

$scaleT5Bright configure -onChanged {
    update_t5_histogram
}

$scaleT5Contrast configure -onChanged {
    update_t5_histogram
}

$btnResetT5 configure -onClicked {
    $::scaleT5Bright configure -value 0.0
    $::scaleT5Contrast configure -value 0.0
    update_t5_histogram
}


# Initialize all tabs
run_filters_matrix
$t2Combo configure -active 0
draw_document_skew 5.0
init_tab4_resources
init_tab5_resources

$win show
gcl::mainLoop
