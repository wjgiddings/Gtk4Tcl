# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_Waveform.tcl
# A custom interactive audio waveform widget using Cairo and GStreamer level parsing.

namespace eval gcl {

    # -----------------------------------------------------------------------
    # PUBLIC: gcl::waveform ?options?
    # Constructor. Returns an instance command handle (e.g. wf1).
    # -----------------------------------------------------------------------
    proc waveform {args} {
        if {[gcl::is_windows]} {
            error "gcl::waveform is not supported on Windows in v1 (GStreamer omitted)."
        }
        # Check if GStreamer is loaded/available
        if {[info commands ::gtk_ffi::call] eq "" || [catch {::gtk_ffi::dlopen libgstreamer-1.0.so.0}]} {
            error "GStreamer library (libgstreamer-1.0) is not loaded or available. Ensure it is installed."
        }

        # --- Default Option Settings ---
        set file ""
        set position 0.0
        set waveColor "#4a4a5a"
        set progressColor "#00d2ff"
        set playheadColor "#ff007f"
        set barWidth 3
        set barSpacing 2
        set onSeek ""
        set zoom 1.0
        set scroll 0.0

        # --- Generate unique instance ID ---
        set id [gcl::new_id wf]

        # --- Initialize instance state ---
        set ::gcl::waveform_data($id) [dict create \
            file            $file \
            position        $position \
            waveColor       $waveColor \
            progressColor   $progressColor \
            playheadColor   $playheadColor \
            barWidth        $barWidth \
            barSpacing      $barSpacing \
            onSeek          $onSeek \
            zoom            $zoom \
            scroll          $scroll \
            peaks           {} \
            raw_peaks       {} \
            loading_pipe    0 \
            widgets         [dict create] \
        ]

        # --- Build Widget Tree ---
        # Outer container box to hold drawingArea and support future additions
        set outer [gcl::box -orientation vertical -spacing 0]
        
        # Drawing area that performs custom Cairo drawing
        set da [gcl::drawingArea -hexpand 1 -vexpand 1]
        $outer add $da -expand 1 -fill 1

        # Save widgets
        dict set ::gcl::waveform_data($id) widgets [dict create \
            outer $outer \
            da    $da \
        ]

        # Connect drawing event
        $da configure -onDraw [list gcl::_waveform_draw_callback $id %0 %1 %2 %3]

        # Connect click gesture for seek interactions
        $da configure -onButtonPress [list gcl::_waveform_on_click $id %x %w]

        # Stop GStreamer process automatically if widget is destroyed
        $outer signal_connect "destroy" {} [list gcl::_waveform_on_widget_destroyed $id]

        # Parse command options
        if {[llength $args] > 0} {
            gcl::_waveform_configure $id {*}$args
        }

        # Build instance command
        proc ::$id {sub args} [subst -nocommands {
            gcl::_waveform_dispatch {$id} \$sub {*}\$args
        }]

        return $id
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Main dispatcher
    # -----------------------------------------------------------------------
    proc _waveform_dispatch {id sub args} {
        ::switch -exact -- $sub {
            configure   { return [gcl::_waveform_configure $id {*}$args] }
            cget        { return [gcl::_waveform_cget $id {*}$args] }
            pointer     {
                set w [dict get $::gcl::waveform_data($id) widgets outer]
                return [$w pointer]
            }
            type        { return "waveform" }
            description { return "A custom interactive audio waveform widget using Cairo and GStreamer." }
            destroy     { return [gcl::_waveform_destroy $id] }
            load        { return [gcl::_waveform_load $id [lindex $args 0]] }
            clear       {
                dict set ::gcl::waveform_data($id) peaks {}
                dict set ::gcl::waveform_data($id) position 0.0
                set da [dict get $::gcl::waveform_data($id) widgets da]
                gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]
                return ""
            }
            default {
                error "Unknown waveform command: $sub"
            }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Configure options
    # -----------------------------------------------------------------------
    proc _waveform_configure {id args} {
        if {[llength $args] == 0} {
            set res {}
            foreach opt {-file -position -waveColor -progressColor -playheadColor -barWidth -barSpacing -onSeek -zoom -scroll} {
                lappend res $opt [gcl::_waveform_cget $id $opt]
            }
            return $res
        }

        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -file {
                    dict set ::gcl::waveform_data($id) file $val
                    gcl::_waveform_load $id $val
                }
                -position {
                    dict set ::gcl::waveform_data($id) position $val
                    set da [dict get $::gcl::waveform_data($id) widgets da]
                    gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]
                }
                -waveColor {
                    dict set ::gcl::waveform_data($id) waveColor $val
                    set da [dict get $::gcl::waveform_data($id) widgets da]
                    gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]
                }
                -progressColor {
                    dict set ::gcl::waveform_data($id) progressColor $val
                    set da [dict get $::gcl::waveform_data($id) widgets da]
                    gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]
                }
                -playheadColor {
                    dict set ::gcl::waveform_data($id) playheadColor $val
                    set da [dict get $::gcl::waveform_data($id) widgets da]
                    gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]
                }
                -barWidth {
                    dict set ::gcl::waveform_data($id) barWidth $val
                    set da [dict get $::gcl::waveform_data($id) widgets da]
                    gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]
                }
                -barSpacing {
                    dict set ::gcl::waveform_data($id) barSpacing $val
                    set da [dict get $::gcl::waveform_data($id) widgets da]
                    gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]
                }
                -onSeek {
                    dict set ::gcl::waveform_data($id) onSeek $val
                }
                -zoom {
                    dict set ::gcl::waveform_data($id) zoom $val
                    set da [dict get $::gcl::waveform_data($id) widgets da]
                    gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]
                }
                -scroll {
                    dict set ::gcl::waveform_data($id) scroll $val
                    set da [dict get $::gcl::waveform_data($id) widgets da]
                    gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]
                }
            }
        }
        return ""
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Cget option value
    # -----------------------------------------------------------------------
    proc _waveform_cget {id opt} {
        if {![info exists ::gcl::waveform_data($id)]} {
            error "Invalid waveform widget ID: $id"
        }
        ::switch -exact -- $opt {
            -file           { return [dict get $::gcl::waveform_data($id) file] }
            -position       { return [dict get $::gcl::waveform_data($id) position] }
            -waveColor      { return [dict get $::gcl::waveform_data($id) waveColor] }
            -progressColor  { return [dict get $::gcl::waveform_data($id) progressColor] }
            -playheadColor  { return [dict get $::gcl::waveform_data($id) playheadColor] }
            -barWidth       { return [dict get $::gcl::waveform_data($id) barWidth] }
            -barSpacing     { return [dict get $::gcl::waveform_data($id) barSpacing] }
            -onSeek         { return [dict get $::gcl::waveform_data($id) onSeek] }
            -zoom           { return [dict get $::gcl::waveform_data($id) zoom] }
            -scroll         { return [dict get $::gcl::waveform_data($id) scroll] }
            default         { error "Unknown option '$opt'" }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Destroy widget and clean resources
    # -----------------------------------------------------------------------
    proc _waveform_destroy {id} {
        if {![info exists ::gcl::waveform_data($id)]} { return }
        set w [dict get $::gcl::waveform_data($id) widgets]
        [dict get $w outer] destroy
        gcl::_waveform_on_widget_destroyed $id
        rename ::$id ""
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Handle widget destroyed signal
    # -----------------------------------------------------------------------
    proc _waveform_on_widget_destroyed {id} {
        if {[info exists ::gcl::waveform_data($id)]} {
            set pipe [dict get $::gcl::waveform_data($id) loading_pipe]
            if {$pipe ne "" && $pipe != 0} {
                catch {close $pipe}
            }
            unset ::gcl::waveform_data($id)
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Asynchronous Audio Peak Loader
    # Parses levels from GStreamer level plugin output in real-time.
    # -----------------------------------------------------------------------
    proc _waveform_load {id file} {
        if {$file eq ""} { return "" }

        # Cancel any active load process
        set pipe [dict get $::gcl::waveform_data($id) loading_pipe]
        if {$pipe ne "" && $pipe != 0} {
            catch {close $pipe}
            dict set ::gcl::waveform_data($id) loading_pipe 0
        }

        dict set ::gcl::waveform_data($id) raw_peaks {}
        dict set ::gcl::waveform_data($id) peaks {}

        # Request immediate redraw to clear the screen
        set da [dict get $::gcl::waveform_data($id) widgets da]
        gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]

        # Set up a gstreamer level message listener pipeline
        set cmd [list | gst-launch-1.0 -m filesrc location=\"[file normalize $file]\" ! decodebin ! audioconvert ! level name=lvl ! fakesink]
        if {[catch {open $cmd r} pipe]} {
            error "Failed to launch GStreamer audio level analyzer: $pipe"
        }

        fconfigure $pipe -blocking 0 -buffering line
        dict set ::gcl::waveform_data($id) loading_pipe $pipe

        fileevent $pipe readable [list gcl::_waveform_read_pipe $id $pipe]
        return ""
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Asynchronous Pipeline Reader Callback
    # -----------------------------------------------------------------------
    proc _waveform_read_pipe {id pipe} {
        if {![info exists ::gcl::waveform_data($id)]} {
            catch {close $pipe}
            return
        }

        # Check if pipeline output exists
        if {[gets $pipe line] >= 0} {
            # Match element level messages: peak=(GValueArray)< -47.790077995795173, ... >
            if {[regexp {peak=\(GValueArray\)<\s*([0-9\.\-\+e]+)} $line -> p1]} {
                set max_db 0.0
                set min_db -60.0
                if {$p1 < $min_db} { set p1 $min_db }
                if {$p1 > $max_db} { set p1 $max_db }
                set val [expr {($p1 - $min_db) / ($max_db - $min_db)}]
                
                set rp [dict get $::gcl::waveform_data($id) raw_peaks]
                lappend rp $val
                dict set ::gcl::waveform_data($id) raw_peaks $rp
            }
        }

        if {[eof $pipe]} {
            catch {close $pipe}
            dict set ::gcl::waveform_data($id) loading_pipe 0

            # Promote loaded peaks to live state
            set raw [dict get $::gcl::waveform_data($id) raw_peaks]
            dict set ::gcl::waveform_data($id) peaks $raw
            dict set ::gcl::waveform_data($id) raw_peaks {}

            # Request redraw on GtkDrawingArea
            set da [dict get $::gcl::waveform_data($id) widgets da]
            gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Max-pooling Peak Downsampler
    # -----------------------------------------------------------------------
    proc _waveform_downsample {peaks target_count} {
        set len [llength $peaks]
        if {$len == 0} {
            return [lrepeat $target_count 0.0]
        }
        if {$len <= $target_count} {
            set result $peaks
            while {[llength $result] < $target_count} {
                lappend result 0.0
            }
            return $result
        }

        set chunk_size [expr {double($len) / $target_count}]
        set result {}
        for {set i 0} {$i < $target_count} {incr i} {
            set start [expr {int($i * $chunk_size)}]
            set end [expr {int(($i + 1) * $chunk_size) - 1}]
            if {$end < $start} { set end $start }
            if {$end >= $len} { set end [expr {$len - 1}] }

            set max_val 0.0
            for {set j $start} {$j <= $end} {incr j} {
                set v [lindex $peaks $j]
                if {$v > $max_val} {
                    set max_val $v
                }
            }
            lappend result $max_val
        }
        return $result
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Hex Color String Parser
    # -----------------------------------------------------------------------
    proc _waveform_parse_color {color} {
        set color [string trim $color]
        if {[string index $color 0] eq "#"} {
            set hex [string range $color 1 end]
            if {[string length $hex] == 6} {
                scan $hex "%2x%2x%2x" r g b
                return [list [expr {$r / 255.0}] [expr {$g / 255.0}] [expr {$b / 255.0}] 1.0]
            } elseif {[string length $hex] == 8} {
                scan $hex "%2x%2x%2x%2x" r g b a
                return [list [expr {$r / 255.0}] [expr {$g / 255.0}] [expr {$b / 255.0}] [expr {$a / 255.0}]]
            }
        }
        # Fallback mappings
        if {$color eq "red"} { return {1.0 0.0 0.0 1.0} }
        if {$color eq "blue"} { return {0.0 0.0 1.0 1.0} }
        if {$color eq "green"} { return {0.0 1.0 0.0 1.0} }
        return {0.5 0.5 0.5 1.0}
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Draw Callback for Canvas
    # Renders symmetrical bars and linear gradient playhead overlay.
    # -----------------------------------------------------------------------
    proc _waveform_draw_callback {id da cr w h} {
        if {![info exists ::gcl::waveform_data($id)]} { return 1 }

        set peaks [dict get $::gcl::waveform_data($id) peaks]
        set num_peaks [llength $peaks]
        
        # If no peaks loaded, draw flat center baseline line
        if {$num_peaks == 0} {
            gtk_ffi::call cairo_set_source_rgba void pointer $cr double 0.3 double 0.3 double 0.3 double 0.4
            gtk_ffi::call cairo_set_line_width void pointer $cr double 2.0
            gtk_ffi::call cairo_move_to void pointer $cr double 0 double [expr {$h / 2.0}]
            gtk_ffi::call cairo_line_to void pointer $cr double $w double [expr {$h / 2.0}]
            gtk_ffi::call cairo_stroke void pointer $cr
            return 1
        }

        set bar_width [dict get $::gcl::waveform_data($id) barWidth]
        set bar_spacing [dict get $::gcl::waveform_data($id) barSpacing]
        set position [dict get $::gcl::waveform_data($id) position]

        set wave_color [dict get $::gcl::waveform_data($id) waveColor]
        set progress_color [dict get $::gcl::waveform_data($id) progressColor]
        set playhead_color [dict get $::gcl::waveform_data($id) playheadColor]

        lassign [gcl::_waveform_parse_color $wave_color] wr wg wb wa
        lassign [gcl::_waveform_parse_color $progress_color] pr pg pb pa
        lassign [gcl::_waveform_parse_color $playhead_color] phr phg phb pha

        set step [expr {$bar_width + $bar_spacing}]
        if {$step <= 0} { set step 1 }
        set max_bars [expr {int($w / $step)}]
        if {$max_bars <= 0} { return 1 }

        # Get zoom and scroll parameters
        set zoom [dict get $::gcl::waveform_data($id) zoom]
        if {$zoom < 1.0} { set zoom 1.0 }
        set scroll [dict get $::gcl::waveform_data($id) scroll]
        if {$scroll < 0.0} { set scroll 0.0 }
        if {$scroll > 1.0} { set scroll 1.0 }

        # Slice peaks based on zoom and scroll
        set win_size [expr {1.0 / $zoom}]
        set s_start [expr {$scroll * (1.0 - $win_size)}]

        set start_idx [expr {int($s_start * $num_peaks)}]
        set end_idx [expr {int(($s_start + $win_size) * $num_peaks)}]
        if {$start_idx < 0} { set start_idx 0 }
        if {$end_idx > $num_peaks} { set end_idx $num_peaks }
        if {$end_idx <= $start_idx} { set end_idx [expr {$start_idx + 1}] }

        set visible_peaks [lrange $peaks $start_idx [expr {$end_idx - 1}]]

        # Downsample peak set to current fit count
        set draw_peaks [gcl::_waveform_downsample $visible_peaks $max_bars]

        set cy [expr {$h / 2.0}]

        for {set i 0} {$i < $max_bars} {incr i} {
            set pk [lindex $draw_peaks $i]
            # Height of the bar (max 85% of total height * peak level)
            set bar_h [expr {($h * 0.85) * $pk}]
            if {$bar_h < 3.0} { set bar_h 3.0 }

            set x [expr {$i * $step + $bar_spacing / 2.0}]
            
            set local_pct [expr {double($i) / $max_bars}]
            set global_pos [expr {$s_start + $local_pct * $win_size}]
            
            # Select color based on progress seek boundary
            if {$global_pos < $position} {
                gtk_ffi::call cairo_set_source_rgba void pointer $cr double $pr double $pg double $pb double $pa
            } else {
                gtk_ffi::call cairo_set_source_rgba void pointer $cr double $wr double $wg double $wb double $wa
            }

            set y1 [expr {$cy - $bar_h / 2.0}]
            set y2 [expr {$cy + $bar_h / 2.0}]

            # Draw rounded capsule bar
            if {$bar_width <= 2} {
                gtk_ffi::call cairo_set_line_width void pointer $cr double $bar_width
                gtk_ffi::call cairo_move_to void pointer $cr double [expr {$x + $bar_width/2.0}] double $y1
                gtk_ffi::call cairo_line_to void pointer $cr double [expr {$x + $bar_width/2.0}] double $y2
                gtk_ffi::call cairo_stroke void pointer $cr
            } else {
                set r [expr {$bar_width / 2.0}]
                set deg [expr {3.141592653589793 / 180.0}]
                gtk_ffi::call cairo_new_sub_path void pointer $cr
                gtk_ffi::call cairo_arc void pointer $cr double [expr {$x + $r}] double [expr {$y1 + $r}] double $r double [expr {180*$deg}] double [expr {270*$deg}]
                gtk_ffi::call cairo_arc void pointer $cr double [expr {$x + $bar_width - $r}] double [expr {$y1 + $r}] double $r double [expr {270*$deg}] double [expr {360*$deg}]
                gtk_ffi::call cairo_arc void pointer $cr double [expr {$x + $bar_width - $r}] double [expr {$y2 - $r}] double $r double [expr {0*$deg}] double [expr {90*$deg}]
                gtk_ffi::call cairo_arc void pointer $cr double [expr {$x + $r}] double [expr {$y2 - $r}] double $r double [expr {90*$deg}] double [expr {180*$deg}]
                gtk_ffi::call cairo_close_path void pointer $cr
                gtk_ffi::call cairo_fill void pointer $cr
            }
        }

        # Draw Playhead Indicator Line
        set rel_ph [expr {($position - $s_start) / $win_size}]
        if {$rel_ph >= 0.0 && $rel_ph <= 1.0} {
            set phx [expr {$w * $rel_ph}]
            gtk_ffi::call cairo_set_source_rgba void pointer $cr double $phr double $phg double $phb double $pha
            gtk_ffi::call cairo_set_line_width void pointer $cr double 2.0
            gtk_ffi::call cairo_move_to void pointer $cr double $phx double 0
            gtk_ffi::call cairo_line_to void pointer $cr double $phx double $h
            gtk_ffi::call cairo_stroke void pointer $cr
        }

        return 1
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Mouse Gesture Click Seeking Handler
    # -----------------------------------------------------------------------
    proc _waveform_on_click {id x w} {
        if {$w <= 0} return
        set pct [expr {double($x) / $w}]
        if {$pct < 0.0} { set pct 0.0 }
        if {$pct > 1.0} { set pct 1.0 }

        set zoom [dict get $::gcl::waveform_data($id) zoom]
        if {$zoom < 1.0} { set zoom 1.0 }
        set scroll [dict get $::gcl::waveform_data($id) scroll]
        if {$scroll < 0.0} { set scroll 0.0 }
        if {$scroll > 1.0} { set scroll 1.0 }

        set win_size [expr {1.0 / $zoom}]
        set s_start [expr {$scroll * (1.0 - $win_size)}]
        set pos [expr {$s_start + $pct * $win_size}]
        if {$pos < 0.0} { set pos 0.0 }
        if {$pos > 1.0} { set pos 1.0 }

        # Update position setting
        dict set ::gcl::waveform_data($id) position $pos

        # Fire onSeek callback if present
        set onSeek [dict get $::gcl::waveform_data($id) onSeek]
        if {$onSeek ne ""} {
            gcl::eval_callback $onSeek [list %W $id %v $pos]
        }

        # Refresh canvas
        set da [dict get $::gcl::waveform_data($id) widgets da]
        gtk_ffi::call gtk_widget_queue_draw void pointer [$da pointer]
    }

    # --- Documentation and Schema Metadata ---
    set options(waveform) {
        -file           {special waveform_file string}
        -position       {special waveform_position double}
        -waveColor      {special waveform_wave_color string}
        -progressColor  {special waveform_progress_color string}
        -playheadColor  {special waveform_playhead_color string}
        -barWidth       {special waveform_bar_width int}
        -barSpacing     {special waveform_bar_spacing int}
        -onSeek         {special waveform_onseek script}
        -zoom           {special waveform_zoom double}
        -scroll         {special waveform_scroll double}
    }
    set commands(waveform) {configure cget load clear destroy pointer type description}
    set descriptions(waveform) "A custom high-performance audio waveform visualization widget backed by GStreamer."
}
