# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_Equalizer.tcl
# A custom graphic equalizer widget using a Cairo canvas for modern LED/neon glow faders.

namespace eval gcl {

    # Default CSS applied once per session to style the control chrome.
    variable _eq_css_loaded 0
    variable _eq_css {
        .gcl-eq-container {
            background-color: #121214;
            padding: 12px;
            border-radius: 8px;
        }
        .gcl-eq-ctrlbar {
            background-color: #1c1c1f;
            padding: 8px 12px;
            border-radius: 6px;
        }
        .gcl-eq-preamp-box {
            background-color: #1c1c1f;
            padding: 10px;
            border-radius: 6px;
        }
        .gcl-eq-preamp-label {
            font-weight: bold;
            color: #00f6ff;
            font-size: 8pt;
        }
        .gcl-eq-label {
            color: #a0a0b0;
            font-weight: bold;
        }
    }

    # Standard presets mapping frequency bands to dB values.
    # Scaled to any custom band length using linear interpolation.
    variable _eq_presets [dict create \
        "Flat"          {0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0} \
        "Acoustic"      {3.5 2.5 1.0 1.5 2.0 2.0 2.5 2.0 1.5 1.0} \
        "Bass Booster"  {5.0 4.0 3.5 2.5 1.0 0.0 0.0 0.0 0.0 0.0} \
        "Classical"     {4.0 3.0 2.5 2.0 0.0 0.0 0.0 1.5 2.5 3.5} \
        "Pop"           {-2.0 -1.0 0.0 2.0 4.0 4.0 2.0 0.0 -1.0 -2.0} \
        "Rock"          {4.0 3.0 -1.5 -2.5 -0.5 2.5 4.0 5.0 5.0 4.5} \
        "Vocal"         {-2.0 -4.5 -4.5 1.0 3.5 4.0 4.0 2.5 1.0 -1.5} \
    ]

    # -----------------------------------------------------------------------
    # PUBLIC: gcl::equalizer ?options?
    # Constructor. Returns an instance command handle (e.g. eq1).
    # -----------------------------------------------------------------------
    proc equalizer {args} {
        variable _eq_css_loaded
        variable _eq_css

        # Load shared CSS once per session
        if {!$_eq_css_loaded} {
            catch { gcl::apply_global_css $_eq_css }
            set _eq_css_loaded 1
        }

        # --- Default Option Settings ---
        set bands {31 62 125 250 500 1k 2k 4k 8k 16k}
        set onChanged ""
        set preamp 0.0
        set bypass 0

        # --- Parse Options ---
        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -bands     { set bands $val }
                -onChanged { set onChanged $val }
                -preamp    { set preamp $val }
                -bypass    { set bypass $val }
            }
        }

        # --- Generate unique instance ID ---
        set id [gcl::new_id eq]

        # --- Initialize instance state ---
        set gains [dict create]
        foreach b $bands {
            dict set gains $b 0.0
        }

        set ::gcl::equalizer_data($id) [dict create \
            bands               $bands \
            onChanged           $onChanged \
            preamp              $preamp \
            bypass              $bypass \
            gains               $gains \
            widgets             [dict create] \
            drag_band           -1 \
            width               "" \
            height              "" \
            updating_from_code  0 \
            grid_lines          {} \
            grid_labels         {} \
            tracks              {} \
            active_bars         {} \
            knobs               {} \
            gain_labels         {} \
            freq_labels         {} \
            Y_top               0 \
            Y_bottom            0 \
            Y_center            0 \
            scaleY              0 \
            marginX             0 \
            stepX               0 \
        ]

        # --- Build Widget Tree ---
        set outer [gcl::box -orientation vertical -spacing 10]
        $outer configure -cssClasses "gcl-eq-container"

        # 1. Control Chrome Bar
        set ctrlBar [gcl::box -orientation horizontal -spacing 12]
        $ctrlBar configure -cssClasses "gcl-eq-ctrlbar" -halign fill -hexpand 1

        set bypassBtn [gcl::checkButton -label "Bypass"]
        $bypassBtn configure -active $bypass
        $bypassBtn configure -onToggled [list gcl::_eq_on_bypass_toggled $id]

        set lblPreset [gcl::label -text "Preset: " -valign center]
        $lblPreset configure -cssClasses "gcl-eq-label"

        set presetList [list "Flat" "Acoustic" "Bass Booster" "Classical" "Pop" "Rock" "Vocal" "Custom"]
        set presetCombo [gcl::dropDown -model $presetList -selected 0 -valign center]
        $presetCombo configure -onChanged [list gcl::_eq_on_preset_changed $id %v %s]

        set spacer2 [gcl::box -orientation horizontal -hexpand 1]

        set flatBtn [gcl::button -label "Flat/Reset"]
        $flatBtn configure -onClicked [list gcl::_eq_reset_flat $id]

        $ctrlBar add $bypassBtn -expand 0 -fill 0
        $ctrlBar add [gcl::box -orientation horizontal -widthRequest 15] -expand 0 -fill 0
        $ctrlBar add $lblPreset -expand 0 -fill 0
        $ctrlBar add $presetCombo -expand 0 -fill 0
        $ctrlBar add $spacer2 -expand 1 -fill 1
        $ctrlBar add $flatBtn -expand 0 -fill 0 -valign center

        $outer add $ctrlBar -expand 0 -fill {1 0}

        # 2. Main Faders Panel
        set mainPanel [gcl::box -orientation horizontal -spacing 12]
        $mainPanel configure -hexpand 1 -vexpand 1

        # Preamp section
        set preampBox [gcl::box -orientation vertical -spacing 6]
        $preampBox configure -cssClasses "gcl-eq-preamp-box" -widthRequest 70 -vexpand 1

        set preampValLabel [gcl::label -text [format "%+.1f dB" $preamp] -valign center]
        $preampValLabel configure -cssClasses "gcl-eq-preamp-label"

        set preampScale [gcl::scale -orientation vertical -from 12.0 -to -12.0 -value $preamp -drawValue 0 -vexpand 1 -halign center]
        $preampScale configure -sensitive [expr {!$bypass}]
        $preampScale configure -onChanged [list gcl::_eq_on_preamp_changed $id %v]

        set lblPreampText [gcl::label -text "Preamp" -valign center]
        $lblPreampText configure -cssClasses "gcl-eq-label"

        $preampBox add $preampValLabel -expand 0 -fill 0
        $preampBox add $preampScale -expand 1 -fill {0 1}
        $preampBox add $lblPreampText -expand 0 -fill 0

        $mainPanel add $preampBox -expand 0 -fill {0 1}

        # Vertical Separator
        set sep [gcl::separator -orientation vertical]
        $mainPanel add $sep -expand 0 -fill {0 1}

        # EQ Slider Canvas
        set cv [gcl::canvas -vexpand 1 -hexpand 1 -widthRequest 450 -heightRequest 250]
        $cv configure -background "#121214"
        $mainPanel add $cv -expand 1 -fill 1

        $outer add $mainPanel -expand 1 -fill 1

        # Store widget handles in state
        dict set ::gcl::equalizer_data($id) widgets [dict create \
            outer           $outer \
            bypassBtn       $bypassBtn \
            presetCombo     $presetCombo \
            flatBtn         $flatBtn \
            preampBox       $preampBox \
            preampValLabel  $preampValLabel \
            preampScale     $preampScale \
            cv              $cv \
        ]

        # Bind canvas resize signal
        set cv_ptr [$cv pointer]
        gtk_ffi::signal_connect $cv_ptr "resize" {int int} [list gcl::_eq_on_canvas_resize $id]

        # Create instance command
        proc ::$id {sub args} [subst -nocommands {
            gcl::_eq_dispatch {$id} \$sub {*}\$args
        }]

        # Trigger initial drawing configuration if options require
        if {$preamp != 0.0 || $bypass != 0} {
            gcl::_eq_configure $id -preamp $preamp -bypass $bypass
        }

        return $id
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Main dispatcher
    # -----------------------------------------------------------------------
    proc _eq_dispatch {id sub args} {
        ::switch -exact -- $sub {
            configure   { return [gcl::_eq_configure $id {*}$args] }
            cget        { return [gcl::_eq_cget $id {*}$args] }
            get         { return [gcl::_eq_get $id {*}$args] }
            set         { return [gcl::_eq_set $id {*}$args] }
            destroy     { return [gcl::_eq_destroy $id] }
            pointer     {
                set w [dict get $::gcl::equalizer_data($id) widgets outer]
                return [$w pointer]
            }
            type        { return "equalizer" }
            class       { return "GtkBox" }
            parent      {
                set w [dict get $::gcl::equalizer_data($id) widgets outer]
                return [$w parent]
            }
            commands    {
                return [list configure cget get set destroy pointer type class parent commands options description]
            }
            options     {
                return [list -bands -onChanged -preamp -bypass]
            }
            description {
                return "A custom compound multi-band graphic equalizer widget."
            }
            default     {
                set w [dict get $::gcl::equalizer_data($id) widgets outer]
                return [$w $sub {*}$args]
            }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Configure option values
    # -----------------------------------------------------------------------
    proc _eq_configure {id args} {
        if {[llength $args] == 0} {
            set res {}
            foreach opt {-bands -onChanged -preamp -bypass} {
                lappend res $opt [gcl::_eq_cget $id $opt]
            }
            return $res
        }

        if {[llength $args] == 1} {
            return [gcl::_eq_cget $id [lindex $args 0]]
        }

        set rebuild 0
        set redraw 0

        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -bands {
                    dict set ::gcl::equalizer_data($id) bands $val
                    set gains [dict create]
                    foreach b $val {
                        dict set gains $b 0.0
                    }
                    dict set ::gcl::equalizer_data($id) gains $gains

                    # Clear canvas items to allow reconstruction
                    set cv [dict get $::gcl::equalizer_data($id) widgets cv]
                    $cv delete all
                    dict set ::gcl::equalizer_data($id) grid_lines {}
                    dict set ::gcl::equalizer_data($id) grid_labels {}
                    dict set ::gcl::equalizer_data($id) tracks {}
                    dict set ::gcl::equalizer_data($id) active_bars {}
                    dict set ::gcl::equalizer_data($id) knobs {}
                    dict set ::gcl::equalizer_data($id) gain_labels {}
                    dict set ::gcl::equalizer_data($id) freq_labels {}

                    set rebuild 1
                }
                -onChanged {
                    dict set ::gcl::equalizer_data($id) onChanged $val
                }
                -preamp {
                    dict set ::gcl::equalizer_data($id) updating_from_code 1
                    set val [expr {round($val * 10.0) / 10.0}]
                    dict set ::gcl::equalizer_data($id) preamp $val
                    set w [dict get $::gcl::equalizer_data($id) widgets]
                    [dict get $w preampScale] configure -value $val
                    [dict get $w preampValLabel] configure -text [format "%+.1f dB" $val]
                    dict set ::gcl::equalizer_data($id) updating_from_code 0
                }
                -bypass {
                    dict set ::gcl::equalizer_data($id) updating_from_code 1
                    dict set ::gcl::equalizer_data($id) bypass $val
                    set w [dict get $::gcl::equalizer_data($id) widgets]
                    [dict get $w bypassBtn] configure -active $val
                    [dict get $w preampScale] configure -sensitive [expr {!$val}]
                    dict set ::gcl::equalizer_data($id) updating_from_code 0
                    set redraw 1
                }
            }
        }

        if {$rebuild || $redraw} {
            gcl::_eq_update_layout $id
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Retrieve option value
    # -----------------------------------------------------------------------
    proc _eq_cget {id opt} {
        ::switch -exact -- $opt {
            -bands     { return [dict get $::gcl::equalizer_data($id) bands] }
            -onChanged { return [dict get $::gcl::equalizer_data($id) onChanged] }
            -preamp    { return [dict get $::gcl::equalizer_data($id) preamp] }
            -bypass    { return [dict get $::gcl::equalizer_data($id) bypass] }
            default    { error "Unknown option: $opt" }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Get band gains
    # -----------------------------------------------------------------------
    proc _eq_get {id {band ""}} {
        set gains [dict get $::gcl::equalizer_data($id) gains]
        if {$band eq ""} {
            return $gains
        }
        if {[dict exists $gains $band]} {
            return [dict get $gains $band]
        }
        error "Unknown band: $band"
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Set specific band gain
    # -----------------------------------------------------------------------
    proc _eq_set {id band value} {
        set gains [dict get $::gcl::equalizer_data($id) gains]
        if {![dict exists $gains $band]} {
            error "Unknown band: $band"
        }

        set value [expr {double($value)}]
        if {$value > 12.0}  { set value 12.0 }
        if {$value < -12.0} { set value -12.0 }
        set value [expr {round($value * 10.0) / 10.0}]

        dict set ::gcl::equalizer_data($id) gains $band $value

        # Change preset selector to Custom
        set w [dict get $::gcl::equalizer_data($id) widgets]
        dict set ::gcl::equalizer_data($id) updating_from_code 1
        [dict get $w presetCombo] configure -selected 7
        dict set ::gcl::equalizer_data($id) updating_from_code 0

        # Refresh drawing
        gcl::_eq_update_layout $id

        # Invoke callback
        gcl::_eq_invoke_on_changed $id $band $value
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Destroy widget and clean state
    # -----------------------------------------------------------------------
    proc _eq_destroy {id} {
        set w [dict get $::gcl::equalizer_data($id) widgets]
        [dict get $w outer] destroy
        unset ::gcl::equalizer_data($id)
        rename ::$id ""
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Canvas Resize Event Callback
    # -----------------------------------------------------------------------
    proc _eq_on_canvas_resize {id cv_ptr w h} {
        dict set ::gcl::equalizer_data($id) width $w
        dict set ::gcl::equalizer_data($id) height $h
        gcl::_eq_update_layout $id
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Redraw/re-position canvas items
    # -----------------------------------------------------------------------
    proc _eq_update_layout {id} {
        set data $::gcl::equalizer_data($id)
        set cv [dict get $data widgets cv]
        set w [dict get $data width]
        set h [dict get $data height]
        if {$w eq "" || $h eq "" || $w <= 0 || $h <= 0} { return }

        # Coordinates system
        set padY 25
        set Y_top $padY
        set Y_bottom [expr {$h - $padY - 20}]
        set Y_center [expr {($Y_top + $Y_bottom) / 2.0}]
        set scaleY [expr {($Y_bottom - $Y_top) / 24.0}]

        set bands [dict get $data bands]
        set N [llength $bands]
        set marginX 45
        if {$N > 1} {
            set stepX [expr {double($w - 2.0 * $marginX) / ($N - 1)}]
        } else {
            set stepX 0.0
        }

        # Store updated parameters
        dict set ::gcl::equalizer_data($id) Y_top $Y_top
        dict set ::gcl::equalizer_data($id) Y_bottom $Y_bottom
        dict set ::gcl::equalizer_data($id) Y_center $Y_center
        dict set ::gcl::equalizer_data($id) scaleY $scaleY
        dict set ::gcl::equalizer_data($id) marginX $marginX
        dict set ::gcl::equalizer_data($id) stepX $stepX

        set grid_ids [dict get $data grid_lines]
        set label_ids [dict get $data grid_labels]
        set db_values {12 6 0 -6 -12}

        # 1. Background Grid & Labels
        if {[llength $grid_ids] == 0} {
            set grid_ids {}
            set label_ids {}
            foreach db $db_values {
                set gy [expr {$Y_center - ($db * $scaleY)}]
                set width [expr {$db == 0 ? 1.5 : 0.8}]
                set color [expr {$db == 0 ? "#3b3b4f" : "#22222a"}]
                set gid [$cv create line [list 0 $gy $w $gy] -outline $color -width $width]
                lappend grid_ids $gid

                set lbl [expr {$db > 0 ? "+$db" : "$db"}]
                set lid [$cv create text [list 18 $gy] -text "$lbl dB" -font "Sans 8" -fill "#666677"]
                lappend label_ids $lid
            }
            dict set ::gcl::equalizer_data($id) grid_lines $grid_ids
            dict set ::gcl::equalizer_data($id) grid_labels $label_ids
        } else {
            set i 0
            foreach db $db_values {
                set gy [expr {$Y_center - ($db * $scaleY)}]
                set gid [lindex $grid_ids $i]
                $cv coords $gid [list 0 $gy $w $gy]

                set lid [lindex $label_ids $i]
                $cv coords $lid [list 18 $gy]
                incr i
            }
        }

        # 2. Bands Sliders & Handles
        set tracks [dict get $data tracks]
        set active_bars [dict get $data active_bars]
        set knobs [dict get $data knobs]
        set gain_labels [dict get $data gain_labels]
        set freq_labels [dict get $data freq_labels]
        set gains [dict get $data gains]

        set is_bypass [dict get $data bypass]
        set active_color [expr {$is_bypass ? "#555555" : "#00f6ff"}]
        set knob_fill [expr {$is_bypass ? "#777777" : "#ffffff"}]
        set knob_outline [expr {$is_bypass ? "#555555" : "#00f6ff"}]

        if {[llength $tracks] == 0} {
            set tracks {}
            set active_bars {}
            set knobs {}
            set gain_labels {}
            set freq_labels {}

            for {set i 0} {$i < $N} {incr i} {
                set band [lindex $bands $i]
                set gain [dict get $gains $band]
                set bx [expr {$marginX + $i * $stepX}]
                set by [expr {$Y_center - ($gain * $scaleY)}]

                # Track fader slot
                set tid [$cv create line [list $bx $Y_top $bx $Y_bottom] -outline "#22222a" -width 2.0]
                lappend tracks $tid

                # Neon active level glow bar
                if {$gain >= 0} {
                    set bar_coords [list [expr {$bx - 2}] $by [expr {$bx + 2}] $Y_center]
                } else {
                    set bar_coords [list [expr {$bx - 2}] $Y_center [expr {$bx + 2}] $by]
                }
                set abid [$cv create rect $bar_coords -fill $active_color -width 0 -outline ""]
                lappend active_bars $abid

                # Neon knob handle (horizontal capsule)
                set kw 10
                set kh 4
                set kid [$cv create rect [list [expr {$bx - $kw}] [expr {$by - $kh}] [expr {$bx + $kw}] [expr {$by + $kh}]] \
                    -fill $knob_fill -outline $knob_outline -width 2.0 -tags "knob_$i"]
                lappend knobs $kid

                # Gain label (moves with knob)
                set g_txt [format "%+.1f" $gain]
                set glid [$cv create text [list $bx [expr {$by - 12}]] -text $g_txt -font "Sans 7" -fill "#888899"]
                lappend gain_labels $glid

                # Band frequency label
                set flid [$cv create text [list $bx [expr {$Y_bottom + 12}]] -text $band -font "Sans 8 Bold" -fill "#a0a0b0"]
                lappend freq_labels $flid

                # Bind fader click
                $cv bind "knob_$i" pressed [list gcl::_eq_on_knob_press $id $i %x %y]
            }

            dict set ::gcl::equalizer_data($id) tracks $tracks
            dict set ::gcl::equalizer_data($id) active_bars $active_bars
            dict set ::gcl::equalizer_data($id) knobs $knobs
            dict set ::gcl::equalizer_data($id) gain_labels $gain_labels
            dict set ::gcl::equalizer_data($id) freq_labels $freq_labels

            # Drag and drop general callbacks
            $cv bind all motion [list gcl::_eq_on_canvas_motion $id %x %y]
            $cv bind all released [list gcl::_eq_on_canvas_released $id]

        } else {
            # Update coordinate geometries on size/gain change
            for {set i 0} {$i < $N} {incr i} {
                set band [lindex $bands $i]
                set gain [dict get $gains $band]
                set bx [expr {$marginX + $i * $stepX}]
                set by [expr {$Y_center - ($gain * $scaleY)}]

                set tid [lindex $tracks $i]
                $cv coords $tid [list $bx $Y_top $bx $Y_bottom]

                set abid [lindex $active_bars $i]
                if {$gain >= 0} {
                    set bar_coords [list [expr {$bx - 2}] $by [expr {$bx + 2}] $Y_center]
                } else {
                    set bar_coords [list [expr {$bx - 2}] $Y_center [expr {$bx + 2}] $by]
                }
                $cv coords $abid $bar_coords
                $cv itemconfigure $abid -fill $active_color

                set kid [lindex $knobs $i]
                set kw 10
                set kh 4
                $cv coords $kid [list [expr {$bx - $kw}] [expr {$by - $kh}] [expr {$bx + $kw}] [expr {$by + $kh}]]
                $cv itemconfigure $kid -fill $knob_fill -outline $knob_outline

                set glid [lindex $gain_labels $i]
                $cv coords $glid [list $bx [expr {$by - 12}]]
                set g_txt [format "%+.1f" $gain]
                $cv itemconfigure $glid -text $g_txt

                set flid [lindex $freq_labels $i]
                $cv coords $flid [list $bx [expr {$Y_bottom + 12}]]
            }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Knob pressed callback
    # -----------------------------------------------------------------------
    proc _eq_on_knob_press {id index x y} {
        set is_bypass [dict get $::gcl::equalizer_data($id) bypass]
        if {$is_bypass} { return }
        dict set ::gcl::equalizer_data($id) drag_band $index
        gcl::_eq_on_canvas_motion $id $x $y
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Mouse drag motion callback
    # -----------------------------------------------------------------------
    proc _eq_on_canvas_motion {id x y} {
        set drag_band [dict get $::gcl::equalizer_data($id) drag_band]
        if {$drag_band == -1} { return }

        set Y_top [dict get $::gcl::equalizer_data($id) Y_top]
        set Y_bottom [dict get $::gcl::equalizer_data($id) Y_bottom]
        set Y_center [dict get $::gcl::equalizer_data($id) Y_center]
        set scaleY [dict get $::gcl::equalizer_data($id) scaleY]

        if {$y < $Y_top}    { set y $Y_top }
        if {$y > $Y_bottom} { set y $Y_bottom }

        set gain [expr {($Y_center - $y) / $scaleY}]
        if {$gain > 12.0}  { set gain 12.0 }
        if {$gain < -12.0} { set gain -12.0 }
        set gain [expr {round($gain * 10.0) / 10.0}]

        set bands [dict get $::gcl::equalizer_data($id) bands]
        set band [lindex $bands $drag_band]
        dict set ::gcl::equalizer_data($id) gains $band $gain

        # Reset preset dropdown to Custom
        set w [dict get $::gcl::equalizer_data($id) widgets]
        set presetCombo [dict get $w presetCombo]
        dict set ::gcl::equalizer_data($id) updating_from_code 1
        $presetCombo configure -selected 7
        dict set ::gcl::equalizer_data($id) updating_from_code 0

        # Update visuals
        gcl::_eq_update_layout $id

        # Invoke callback
        gcl::_eq_invoke_on_changed $id $band $gain
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Mouse release callback
    # -----------------------------------------------------------------------
    proc _eq_on_canvas_released {id} {
        dict set ::gcl::equalizer_data($id) drag_band -1
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Preset dropdown changed callback
    # -----------------------------------------------------------------------
    proc _eq_on_preset_changed {id index string} {
        if {[dict get $::gcl::equalizer_data($id) updating_from_code]} { return }

        variable _eq_presets
        set name $string
        if {$name eq "Custom"} { return }

        set preset_gains [dict get $_eq_presets $name]
        set bands [dict get $::gcl::equalizer_data($id) bands]
        set N [llength $bands]
        set M [llength $preset_gains]

        set gains [dict get $::gcl::equalizer_data($id) gains]

        for {set i 0} {$i < $N} {incr i} {
            set band [lindex $bands $i]
            if {$M == $N} {
                set val [lindex $preset_gains $i]
            } else {
                # Map curves via linear interpolation for arbitrary band sizes
                set t [expr {double($i) / ($N - 1)}]
                set idx_f [expr {$t * ($M - 1)}]
                set idx_low [expr {int(floor($idx_f))}]
                set idx_high [expr {int(ceil($idx_f))}]
                set ratio [expr {$idx_f - $idx_low}]
                set val_low [lindex $preset_gains $idx_low]
                set val_high [lindex $preset_gains $idx_high]
                set val [expr {$val_low + $ratio * ($val_high - $val_low)}]
            }
            dict set gains $band [expr {round($val * 10.0) / 10.0}]
        }

        dict set ::gcl::equalizer_data($id) gains $gains

        # Update layouts
        gcl::_eq_update_layout $id

        # Invoke callback
        gcl::_eq_invoke_on_changed $id "all" 0.0
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Preamp scale changed callback
    # -----------------------------------------------------------------------
    proc _eq_on_preamp_changed {id value} {
        if {[dict get $::gcl::equalizer_data($id) updating_from_code]} { return }

        set value [expr {round($value * 10.0) / 10.0}]
        dict set ::gcl::equalizer_data($id) preamp $value

        set w [dict get $::gcl::equalizer_data($id) widgets]
        [dict get $w preampValLabel] configure -text [format "%+.1f dB" $value]

        # Invoke callback
        gcl::_eq_invoke_on_changed $id "preamp" $value
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Bypass toggled callback
    # -----------------------------------------------------------------------
    proc _eq_on_bypass_toggled {id} {
        if {[dict get $::gcl::equalizer_data($id) updating_from_code]} { return }

        set w [dict get $::gcl::equalizer_data($id) widgets]
        set is_bypass [[dict get $w bypassBtn] cget -active]

        dict set ::gcl::equalizer_data($id) bypass $is_bypass
        [dict get $w preampScale] configure -sensitive [expr {!$is_bypass}]

        gcl::_eq_update_layout $id

        gcl::_eq_invoke_on_changed $id "bypass" [expr {$is_bypass ? 1.0 : 0.0}]
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Reset faders to Flat curve
    # -----------------------------------------------------------------------
    proc _eq_reset_flat {id} {
        dict set ::gcl::equalizer_data($id) updating_from_code 1

        # Reset preamp
        set w [dict get $::gcl::equalizer_data($id) widgets]
        [dict get $w preampScale] configure -value 0.0
        [dict get $w preampValLabel] configure -text "+0.0 dB"
        dict set ::gcl::equalizer_data($id) preamp 0.0

        # Reset gains
        set bands [dict get $::gcl::equalizer_data($id) bands]
        set gains [dict get $::gcl::equalizer_data($id) gains]
        foreach b $bands {
            dict set gains $b 0.0
        }
        dict set ::gcl::equalizer_data($id) gains $gains

        # Reset presets combo
        [dict get $w presetCombo] configure -selected 0

        dict set ::gcl::equalizer_data($id) updating_from_code 0

        gcl::_eq_update_layout $id

        gcl::_eq_invoke_on_changed $id "all" 0.0
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Invoke callback helper
    # -----------------------------------------------------------------------
    proc _eq_invoke_on_changed {id band value} {
        set script [dict get $::gcl::equalizer_data($id) onChanged]
        if {$script eq ""} { return }
        gcl::eval_callback $script [list %w $id %b $band %v $value]
    }

    # --- Documentation and Schema Metadata ---
    set options(equalizer) {
        -bands         {special equalizer_bands list}
        -onChanged     {special equalizer_onchanged script}
        -preamp        {special equalizer_preamp double}
        -bypass        {special equalizer_bypass bool}
    }
    set commands(equalizer) {configure cget get set destroy pointer type class parent}
    set descriptions(equalizer) "A custom compound multi-band graphic equalizer widget."
}

# --- End of Gtk4Tcl_Equalizer.tcl ---
