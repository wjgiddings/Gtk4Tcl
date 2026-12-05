# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_FilmStrip.tcl
# A custom interactive video filmstrip thumbnail preview widget.

namespace eval gcl {

    # -----------------------------------------------------------------------
    # PUBLIC: gcl::filmStrip ?options?
    # Constructor. Returns an instance command handle (e.g. fs1).
    # -----------------------------------------------------------------------
    proc filmStrip {args} {
        if {[gcl::is_windows]} {
            error "gcl::filmStrip is not supported on Windows in v1 (GStreamer omitted)."
        }
        # Check if GStreamer is loaded/available
        if {[info commands ::gtk_ffi::call] eq "" || [catch {::gtk_ffi::dlopen libgstreamer-1.0.so.0}]} {
            error "GStreamer library (libgstreamer-1.0) is not loaded or available. Ensure it is installed."
        }

        # --- Default Option Settings ---
        set file ""
        set frames 6
        set width 120
        set height 90
        set onSelect ""

        # --- Generate unique instance ID ---
        set id [gcl::new_id fs]

        # --- Initialize instance state ---
        set ::gcl::filmstrip_data($id) [dict create \
            file            $file \
            frames          $frames \
            width           $width \
            height          $height \
            onSelect        $onSelect \
            duration        0.0 \
            loading_pipe    0 \
            widgets         [dict create] \
        ]

        # --- Build Widget Tree ---
        # Outer container box (horizontal to display a strip)
        set outer [gcl::box -orientation horizontal -spacing 6 -homogeneous 1]

        # Save widgets
        dict set ::gcl::filmstrip_data($id) widgets [dict create \
            outer $outer \
        ]

        # Parse command options
        if {[llength $args] > 0} {
            gcl::_filmstrip_configure $id {*}$args
        }

        # Build instance command
        proc ::$id {sub args} [subst -nocommands {
            gcl::_filmstrip_dispatch {$id} \$sub {*}\$args
        }]

        return $id
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Main dispatcher
    # -----------------------------------------------------------------------
    proc _filmstrip_dispatch {id sub args} {
        ::switch -exact -- $sub {
            configure   { return [gcl::_filmstrip_configure $id {*}$args] }
            cget        { return [gcl::_filmstrip_cget $id {*}$args] }
            pointer     {
                set w [dict get $::gcl::filmstrip_data($id) widgets outer]
                return [$w pointer]
            }
            type        { return "filmstrip" }
            class       { return "filmstrip" }
            parent      {
                set w [dict get $::gcl::filmstrip_data($id) widgets outer]
                return [$w parent]
            }
            commands    {
                return [list configure cget load clear destroy pointer type class parent commands options description]
            }
            options     {
                return [gcl::_filmstrip_configure $id]
            }
            description { return "A custom interactive filmstrip widget showing video frames." }
            destroy     { return [gcl::_filmstrip_destroy $id] }
            load        { return [gcl::_filmstrip_load $id [lindex $args 0]] }
            clear       {
                # Remove all child widgets
                set outer [dict get $::gcl::filmstrip_data($id) widgets outer]
                $outer clear
                return ""
            }
            default {
                error "Unknown filmstrip command: $sub"
            }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Configure options
    # -----------------------------------------------------------------------
    proc _filmstrip_configure {id args} {
        if {[llength $args] == 0} {
            set res {}
            foreach opt {-file -frames -width -height -onSelect} {
                lappend res $opt [gcl::_filmstrip_cget $id $opt]
            }
            return $res
        }

        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -file {
                    dict set ::gcl::filmstrip_data($id) file $val
                    gcl::_filmstrip_load $id $val
                }
                -frames {
                    dict set ::gcl::filmstrip_data($id) frames $val
                }
                -width {
                    dict set ::gcl::filmstrip_data($id) width $val
                }
                -height {
                    dict set ::gcl::filmstrip_data($id) height $val
                }
                -onSelect {
                    dict set ::gcl::filmstrip_data($id) onSelect $val
                }
            }
        }
        return ""
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Cget option value
    # -----------------------------------------------------------------------
    proc _filmstrip_cget {id opt} {
        if {![info exists ::gcl::filmstrip_data($id)]} {
            error "Invalid filmstrip widget ID: $id"
        }
        ::switch -exact -- $opt {
            -file     { return [dict get $::gcl::filmstrip_data($id) file] }
            -frames   { return [dict get $::gcl::filmstrip_data($id) frames] }
            -width    { return [dict get $::gcl::filmstrip_data($id) width] }
            -height   { return [dict get $::gcl::filmstrip_data($id) height] }
            -onSelect { return [dict get $::gcl::filmstrip_data($id) onSelect] }
            default   { error "Unknown option '$opt'" }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Destroy widget and clean resources
    # -----------------------------------------------------------------------
    proc _filmstrip_destroy {id} {
        if {![info exists ::gcl::filmstrip_data($id)]} { return }
        set outer [dict get $::gcl::filmstrip_data($id) widgets outer]
        $outer destroy
        
        # Kill the pipeline if still running
        set pipe [dict get $::gcl::filmstrip_data($id) loading_pipe]
        if {$pipe ne "" && $pipe != 0} {
            catch { close $pipe }
        }
        
        # Clean up temporary directory
        set temp_dir [file normalize [file join . tmp_filmstrips $id]]
        if {[file exists $temp_dir]} {
            catch { file delete -force $temp_dir }
        }
        
        unset ::gcl::filmstrip_data($id)
        rename ::$id ""
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Load and decode video frames
    # -----------------------------------------------------------------------
    proc _filmstrip_load {id file} {
        if {$file eq ""} { return }
        
        # Check file existence
        if {![file exists $file]} {
            error "File not found: $file"
        }

        # Clear existing children
        set outer [dict get $::gcl::filmstrip_data($id) widgets outer]
        $outer clear

        # Query video duration using gst-discoverer-1.0
        if {[catch {exec gst-discoverer-1.0 [file normalize $file]} out]} {
            # fallback duration
            set duration 1.0
        } else {
            if {[regexp -nocase {Duration:\s*(\d+):(\d+):(\d+)(?:\.(\d+))?} $out -> h m s ns]} {
                set duration [expr {$h * 3600 + $m * 60 + $s}]
                if {$ns ne ""} {
                    set duration [expr {$duration + double("0.$ns")}]
                }
            } else {
                set duration 1.0
            }
        }
        dict set ::gcl::filmstrip_data($id) duration $duration

        # Clean / prepare temporary directory
        set temp_dir [file normalize [file join . tmp_filmstrips $id]]
        catch { file delete -force $temp_dir }
        file mkdir $temp_dir

        # Kill any active pipe
        set old_pipe [dict get $::gcl::filmstrip_data($id) loading_pipe]
        if {$old_pipe ne "" && $old_pipe != 0} {
            catch { close $old_pipe }
        }

        # Start GStreamer decoding pipeline.
        # We target generating a dense set of frames and will downsample to exact count.
        set frames [dict get $::gcl::filmstrip_data($id) frames]
        set w [dict get $::gcl::filmstrip_data($id) width]
        set h [dict get $::gcl::filmstrip_data($id) height]

        # Calculate a suitable framerate: at least 5fps to get good keyframe samples.
        set target_fps [expr {double($frames) / $duration}]
        if {$target_fps < 2.0} { set target_fps 2.0 }
        set target_fps_frac "[expr {int(round($target_fps * 100))}]/100"

        # Command to run gst-launch-1.0
        set cmd [list | gst-launch-1.0 filesrc location=[file normalize $file] \
            ! decodebin \
            ! videoconvert \
            ! videorate \
            ! "video/x-raw,framerate=$target_fps_frac" \
            ! videoscale \
            ! "video/x-raw,width=$w,height=$h" \
            ! pngenc \
            ! multifilesink location=[file join $temp_dir {frame_%03d.png}] \
        ]

        if {[catch {open $cmd r} pipe]} {
            error "Failed to start GStreamer filmstrip pipeline: $pipe"
        }

        dict set ::gcl::filmstrip_data($id) loading_pipe $pipe
        fconfigure $pipe -blocking 0
        fileevent $pipe readable [list gcl::_filmstrip_read_pipe $id $pipe]
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Asynchronous Pipe Reader
    # -----------------------------------------------------------------------
    proc _filmstrip_read_pipe {id pipe} {
        if {[eof $pipe]} {
            catch { close $pipe }
            if {![info exists ::gcl::filmstrip_data($id)]} { return }
            dict set ::gcl::filmstrip_data($id) loading_pipe 0
            gcl::_filmstrip_on_load_complete $id
            return
        }
        # Consume output to keep pipe clear
        gets $pipe
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Handle decoding complete
    # -----------------------------------------------------------------------
    proc _filmstrip_on_load_complete {id} {
        set temp_dir [file normalize [file join . tmp_filmstrips $id]]
        set files [glob -nocomplain -directory $temp_dir *.png]
        set sorted_files [lsort $files]
        set num_found [llength $sorted_files]
        if {$num_found == 0} {
            # Log warning or error
            puts "Warning: No frames extracted for filmstrip $id."
            return
        }

        set frames [dict get $::gcl::filmstrip_data($id) frames]
        set outer [dict get $::gcl::filmstrip_data($id) widgets outer]
        set duration [dict get $::gcl::filmstrip_data($id) duration]

        # Downsample file list to the exact requested frame count
        set indices [gcl::_filmstrip_downsample_indices $num_found $frames]

        set idx 0
        foreach i $indices {
            set f [lindex $sorted_files $i]
            
            # Create a picture widget for the thumbnail
            set pic [gcl::picture -file $f]

            # Calculate relative timestamp and fraction
            set frac [expr {double($i) / ($num_found - 1)}]
            set timestamp [expr {$frac * $duration}]

            # Add border to show it is interactive
            $pic configure -style "border: 1px solid #3a3a4a; border-radius: 4px;"

            # Connect button click gesture on this thumbnail
            $pic configure -onButtonPress [list gcl::_filmstrip_on_click $id $idx $timestamp $frac]

            $outer add $pic -expand 1 -fill 1
            incr idx
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Click gesture handler for thumbnails
    # -----------------------------------------------------------------------
    proc _filmstrip_on_click {id idx timestamp frac} {
        set onSelect [dict get $::gcl::filmstrip_data($id) onSelect]
        if {$onSelect ne ""} {
            gcl::eval_callback $onSelect [list %W $id %i $idx %t $timestamp %v $frac]
        }
    }

    # -----------------------------------------------------------------------
    # Helper to calculate evenly spaced indices
    # -----------------------------------------------------------------------
    proc _filmstrip_downsample_indices {total count} {
        if {$count <= 0} { return {} }
        if {$total <= $count} {
            set res {}
            for {set i 0} {$i < $total} {incr i} {
                lappend res $i
            }
            return $res
        }
        set res {}
        set step [expr {double($total - 1) / ($count - 1)}]
        for {set i 0} {$i < $count} {incr i} {
            lappend res [expr {int(round($i * $step))}]
        }
        return $res
    }

    # --- Documentation and Schema Metadata ---
    set options(filmStrip) {
        -file           {special filmstrip_file string}
        -frames         {special filmstrip_frames int}
        -width          {special filmstrip_width int}
        -height         {special filmstrip_height int}
        -onSelect       {special filmstrip_onselect script}
    }
    set commands(filmStrip) {configure cget load clear destroy pointer type description}
    set descriptions(filmStrip) "A custom interactive filmstrip thumbnail preview widget for video files."
}
