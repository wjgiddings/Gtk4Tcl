# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_Webcam.tcl
# A custom compound webcam streaming and capture widget integrating GStreamer gtksink in GTK4.

namespace eval gcl {

    if {$::tcl_platform(platform) ne "windows"} {
        # Force GStreamer v4l2src to use libv4l2 for transparent format conversion and MJPEG decoding
        set ::env(GST_V4L2_USE_LIBV4L2) 1
        # Force legacy GL renderer to prevent ngl renderer async buffer flipping flicker
        set ::env(GSK_RENDERER) "gl"
    }

    # Default CSS applied once per session to style the webcam controls overlay chrome.
    variable _webcam_css_loaded 0
    variable _webcam_css {
        @keyframes gcl-webcam-blink {
            from { opacity: 1.0; }
            to { opacity: 0.2; }
        }
        .gcl-webcam-overlay {
            background-color: #0d0d0f;
        }
        .gcl-webcam-ctrlbar {
            background-color: rgba(20, 20, 25, 0.85);
            border-radius: 8px;
            padding: 8px 12px;
            margin: 12px;
        }
        .gcl-webcam-dot-active {
            background-color: #ff0055;
            border-radius: 50%;
        }
        .gcl-webcam-dot-inactive {
            background-color: #55555c;
            border-radius: 50%;
        }
        .gcl-webcam-dot-recording {
            background-color: #ff0000;
            border-radius: 50%;
            animation: gcl-webcam-blink 1s infinite;
        }
        .gcl-webcam-status-box {
            background-color: rgba(20, 20, 25, 0.85);
            border-radius: 6px;
            padding: 6px 10px;
            margin: 12px;
        }
        .gcl-webcam-status-label {
            color: #ffffff;
            font-weight: bold;
            font-size: 9pt;
            margin-left: 6px;
        }
        .gcl-webcam-btn {
            background: none;
            border: none;
            box-shadow: none;
            color: #ffffff;
            font-weight: bold;
        }
    }

    # -----------------------------------------------------------------------
    # PUBLIC: gcl::webcam ?options?
    # Constructor. Returns an instance command handle (e.g. wbc1).
    # -----------------------------------------------------------------------
    proc webcam {args} {
        if {[gcl::is_windows]} {
            error "gcl::webcam is not supported on Windows in v1 (GStreamer/v4l2src omitted)."
        }
        variable _webcam_css_loaded
        variable _webcam_css

        # Load shared CSS once per session
        if {!$_webcam_css_loaded} {
            catch { gcl::apply_global_css $_webcam_css }
            set _webcam_css_loaded 1
        }

        # Check if GStreamer is loaded/available
        if {[info commands ::gtk_ffi::call] eq "" || [catch {::gtk_ffi::dlopen libgstreamer-1.0.so.0}]} {
            error "GStreamer library (libgstreamer-1.0) is not loaded or available. Ensure it is installed."
        }

        # --- Default Option Settings ---
        set devList [glob -nocomplain /dev/video*]
        if {[llength $devList] > 0} {
            set device [lindex $devList 0]
        } else {
            set device "/dev/video0"
        }
        set resolution ""
        set fps ""
        set controls 1
        set onChanged ""

        # --- Instantiate GtkOverlay Chrome ---
        set outer [gcl::overlay]
        $outer configure -cssClasses "gcl-webcam-overlay"

        set id [gcl::new_id wbc]
        
        # Instantiate GtkPicture and set as overlay child
        set video_widget [gtk_ffi::call gtk_picture_new pointer]
        gtk_ffi::call gtk_picture_set_keep_aspect_ratio void pointer $video_widget bool 1
        gtk_ffi::call gtk_overlay_set_child void pointer [$outer pointer] pointer $video_widget
        gtk_ffi::call gtk_widget_set_visible void pointer $video_widget bool 1

        # Save state details in the global array
        dict set ::gcl::webcam_data($id) device $device
        dict set ::gcl::webcam_data($id) resolution $resolution
        dict set ::gcl::webcam_data($id) fps $fps
        dict set ::gcl::webcam_data($id) controls $controls
        dict set ::gcl::webcam_data($id) onChanged $onChanged
        
        dict set ::gcl::webcam_data($id) pipeline 0
        dict set ::gcl::webcam_data($id) sink 0
        dict set ::gcl::webcam_data($id) last_pixbuf 0
        dict set ::gcl::webcam_data($id) tick_id 0
        dict set ::gcl::webcam_data($id) video_widget $video_widget
        dict set ::gcl::webcam_data($id) active 0
        dict set ::gcl::webcam_data($id) recording 0
        dict set ::gcl::webcam_data($id) record_file ""

        # Create control overlay bar (bottom)
        set ctrlBar [gcl::box -orientation horizontal -spacing 10 -valign end -halign fill]
        $ctrlBar configure -cssClasses "gcl-webcam-ctrlbar"

        set playBtn [gcl::button -label "Play" -cssClasses "gcl-webcam-btn"]
        $playBtn configure -onClicked [list gcl::_webcam_toggle_play $id]

        set stopBtn [gcl::button -label "Stop" -cssClasses "gcl-webcam-btn"]
        $stopBtn configure -onClicked [list gcl::_webcam_stop $id]

        set snapBtn [gcl::button -label "Snapshot" -cssClasses "gcl-webcam-btn"]
        $snapBtn configure -onClicked [list gcl::_webcam_on_snapshot_clicked $id]

        set recBtn [gcl::button -label "Record" -cssClasses "gcl-webcam-btn"]
        $recBtn configure -onClicked [list gcl::_webcam_on_record_clicked $id]

        # Device selector
        set devList [glob -nocomplain /dev/video*]
        if {[llength $devList] == 0} { set devList [list "/dev/video0"] }
        set devSelector [gcl::dropDown -model $devList -valign center]
        $devSelector configure -onChanged [list gcl::_webcam_on_device_changed $id %s]

        # Set selector index to current device
        set idx [lsearch -exact $devList $device]
        if {$idx != -1} { $devSelector configure -selected $idx }

        set spacer [gcl::box -orientation horizontal -hexpand 1]

        $ctrlBar add $playBtn -expand 0 -fill 0
        $ctrlBar add $stopBtn -expand 0 -fill 0
        $ctrlBar add $snapBtn -expand 0 -fill 0
        $ctrlBar add $recBtn -expand 0 -fill 0
        $ctrlBar add $spacer -expand 1 -fill 1
        $ctrlBar add $devSelector -expand 0 -fill 0

        # Create status indicator (top left)
        set statusBox [gcl::box -orientation horizontal -spacing 6 -valign start -halign start]
        $statusBox configure -cssClasses "gcl-webcam-status-box"
        
        set statusDot [gcl::box -orientation horizontal]
        $statusDot configure -cssClasses "gcl-webcam-dot-inactive" -valign center -heightRequest 10 -widthRequest 10
        
        set statusLbl [gcl::label -text "LIVE" -valign center]
        $statusLbl configure -cssClasses "gcl-webcam-status-label"

        $statusBox add $statusDot -expand 0 -fill 0
        $statusBox add $statusLbl -expand 0 -fill 0

        # Add overlays to GtkOverlay
        $outer addOverlay $statusBox
        $outer addOverlay $ctrlBar

        # Store component widget handles
        dict set ::gcl::webcam_data($id) widgets [dict create \
            outer $outer \
            ctrlBar $ctrlBar \
            playBtn $playBtn \
            stopBtn $stopBtn \
            snapBtn $snapBtn \
            recBtn $recBtn \
            devSelector $devSelector \
            statusBox $statusBox \
            statusDot $statusDot \
            statusLbl $statusLbl \
        ]

        # Stop GStreamer pipeline automatically if the GTK widget is destroyed
        $outer signal_connect "destroy" {} [list gcl::_webcam_on_widget_destroyed $id]

        # Parse command options
        if {[llength $args] > 0} {
            gcl::_webcam_configure $id {*}$args
        }

        # Build instance command
        proc ::$id {sub args} [subst -nocommands {
            gcl::_webcam_dispatch {$id} \$sub {*}\$args
        }]

        return $id
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Main dispatcher
    # -----------------------------------------------------------------------
    proc _webcam_dispatch {id sub args} {
        ::switch -exact -- $sub {
            configure   { return [gcl::_webcam_configure $id {*}$args] }
            cget        { return [gcl::_webcam_cget $id {*}$args] }
            play        -
            start       { return [gcl::_webcam_play $id] }
            pause       { return [gcl::_webcam_pause $id] }
            stop        { return [gcl::_webcam_stop $id] }
            snapshot    { return [gcl::_webcam_snapshot $id {*}$args] }
            record      {
                set cmd [lindex $args 0]
                if {$cmd eq "start"} {
                    set file [lindex $args 1]
                    if {$file eq ""} {
                        error "Record file location required."
                    }
                    return [gcl::_webcam_record_start $id $file]
                } elseif {$cmd eq "stop"} {
                    return [gcl::_webcam_record_stop $id]
                } else {
                    error "Unknown record subcommand '$cmd'. Expected 'start' or 'stop'."
                }
            }
            deviceList  { return [glob -nocomplain /dev/video*] }
            destroy     { return [gcl::_webcam_destroy $id] }
            pointer     {
                set w [dict get $::gcl::webcam_data($id) widgets outer]
                return [$w pointer]
            }
            type        { return "webcam" }
            class       { return "GtkOverlay" }
            parent      {
                set w [dict get $::gcl::webcam_data($id) widgets outer]
                return [$w parent]
            }
            commands    {
                return [list configure cget play pause stop snapshot deviceList destroy pointer type class parent commands options description]
            }
            options     {
                return [list -device -resolution -fps -controls -onChanged]
            }
            description {
                return "A custom compound GStreamer webcam streaming and capture widget."
            }
            default     {
                set w [dict get $::gcl::webcam_data($id) widgets outer]
                return [$w $sub {*}$args]
            }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Configure option values
    # -----------------------------------------------------------------------
    proc _webcam_configure {id args} {
        if {[llength $args] == 0} {
            set res {}
            foreach opt {-device -resolution -fps -controls -onChanged} {
                lappend res $opt [gcl::_webcam_cget $id $opt]
            }
            return $res
        }

        if {[llength $args] == 1} {
            return [gcl::_webcam_cget $id [lindex $args 0]]
        }

        set rebuild 0

        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -device {
                    if {[dict get $::gcl::webcam_data($id) device] ne $val} {
                        dict set ::gcl::webcam_data($id) device $val
                        set rebuild 1
                    }
                }
                -resolution {
                    if {[dict get $::gcl::webcam_data($id) resolution] ne $val} {
                        dict set ::gcl::webcam_data($id) resolution $val
                        set rebuild 1
                    }
                }
                -fps {
                    if {[dict get $::gcl::webcam_data($id) fps] ne $val} {
                        dict set ::gcl::webcam_data($id) fps $val
                        set rebuild 1
                    }
                }
                -controls {
                    dict set ::gcl::webcam_data($id) controls $val
                    set w [dict get $::gcl::webcam_data($id) widgets]
                    set outerPtr [[dict get $w outer] pointer]
                    set ctrlPtr [[dict get $w ctrlBar] pointer]
                    set statusPtr [[dict get $w statusBox] pointer]
                    
                    if {$val} {
                        gtk_ffi::call gtk_widget_set_visible void pointer $ctrlPtr bool 1
                        gtk_ffi::call gtk_widget_set_visible void pointer $statusPtr bool 1
                    } else {
                        gtk_ffi::call gtk_widget_set_visible void pointer $ctrlPtr bool 0
                        gtk_ffi::call gtk_widget_set_visible void pointer $statusPtr bool 0
                    }
                }
                -onChanged {
                    dict set ::gcl::webcam_data($id) onChanged $val
                }
            }
        }

        # Rebuild pipeline on the fly if active
        if {$rebuild && [dict get $::gcl::webcam_data($id) active]} {
            gcl::_webcam_stop_pipeline $id
            gcl::_webcam_play $id
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Retrieve option values
    # -----------------------------------------------------------------------
    proc _webcam_cget {id opt} {
        ::switch -exact -- $opt {
            -device     { return [dict get $::gcl::webcam_data($id) device] }
            -resolution { return [dict get $::gcl::webcam_data($id) resolution] }
            -fps        { return [dict get $::gcl::webcam_data($id) fps] }
            -controls   { return [dict get $::gcl::webcam_data($id) controls] }
            -onChanged  { return [dict get $::gcl::webcam_data($id) onChanged] }
            default     { error "Unknown option '$opt'" }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Tick callback synchronized with the GTK drawing cycle
    # -----------------------------------------------------------------------
    proc _webcam_tick_callback {id widget frame_clock} {
        if {![info exists ::gcl::webcam_data($id)] || ![dict get $::gcl::webcam_data($id) active]} {
            return 0
        }
        set sink [dict get $::gcl::webcam_data($id) sink]
        if {$sink != 0} {
            set pixbuf [gtk_ffi::get_property $sink "last-pixbuf" object]
            if {$pixbuf != 0} {
                set last_pixbuf [dict get $::gcl::webcam_data($id) last_pixbuf]
                if {$pixbuf != $last_pixbuf} {
                    set texture [gtk_ffi::call gdk_texture_new_for_pixbuf pointer pointer $pixbuf]
                    if {$texture != 0} {
                        set video_widget [dict get $::gcl::webcam_data($id) video_widget]
                        gtk_ffi::call gtk_picture_set_paintable void pointer $video_widget pointer $texture
                        gtk_ffi::call g_object_unref void pointer $texture
                    }
                    dict set ::gcl::webcam_data($id) last_pixbuf $pixbuf
                }
            }
        }
        return 1
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Rebuild and start the video stream
    # -----------------------------------------------------------------------
    proc _webcam_play {id} {
        if {[dict get $::gcl::webcam_data($id) active]} { return }

        set device [dict get $::gcl::webcam_data($id) device]
        set res [dict get $::gcl::webcam_data($id) resolution]
        set fps [dict get $::gcl::webcam_data($id) fps]
        set video_widget [dict get $::gcl::webcam_data($id) video_widget]
        set recording [dict get $::gcl::webcam_data($id) recording]
        set record_file [dict get $::gcl::webcam_data($id) record_file]

        # Make sure GStreamer is initialized
        gtk_ffi::dlopen libgstreamer-1.0.so.0
        catch { gtk_ffi::call gst_init void pointer 0 pointer 0 }

        # Construct GStreamer launch string with resolution and fps caps
        if {$res ne ""} {
            set w [lindex [split $res x] 0]
            set h [lindex [split $res x] 1]
            set caps "video/x-raw,format=YUY2,width=$w,height=$h"
            if {$fps ne ""} {
                append caps ",framerate=$fps/1"
            }
        } else {
            # Safest default cap (640x480 YUY2 @ 30fps) to prevent USB bus saturation and frame drop flickering
            set caps "video/x-raw,format=YUY2,width=640,height=480,framerate=30/1"
        }

        if {$recording && $record_file ne ""} {
            # Video + Audio recording pipeline template (H.264 + AAC inside robust Matroska MKV container)
            set pipeline_str "v4l2src device=$device ! $caps ! videoconvert ! tee name=vtee \
                vtee. ! queue ! videoconvert ! gdkpixbufsink name=sink \
                vtee. ! queue ! x264enc speed-preset=ultrafast tune=zerolatency ! matroskamux name=mux ! filesink location=$record_file \
                autoaudiosrc ! queue ! audioconvert ! audioresample ! avenc_aac ! mux."
        } else {
            set pipeline_str "v4l2src device=$device ! $caps ! videoconvert ! gdkpixbufsink name=sink"
        }

        # Parse & launch GStreamer pipeline
        set pipeline [gtk_ffi::call gst_parse_launch pointer string $pipeline_str pointer 0]
        if {$pipeline == 0} {
            gcl::_webcam_trigger_callback $id "error" "Failed to parse GStreamer pipeline: $pipeline_str"
            error "GStreamer pipeline launch failed: $pipeline_str"
        }

        # Get video sink element by name
        set sink [gtk_ffi::call gst_bin_get_by_name pointer pointer $pipeline string "sink"]
        if {$sink == 0} {
            gtk_ffi::call gst_object_unref void pointer $pipeline
            error "Failed to find 'sink' element in GStreamer pipeline."
        }

        # Set pipeline state to PLAYING (4)
        gtk_ffi::call gst_element_set_state int pointer $pipeline int 4
        dict set ::gcl::webcam_data($id) pipeline $pipeline
        dict set ::gcl::webcam_data($id) sink $sink
        dict set ::gcl::webcam_data($id) active 1
        dict set ::gcl::webcam_data($id) last_pixbuf 0

        # Start the tick callback to pull frames synchronized with GTK's redraw cycle
        set tick_id [gtk_ffi::add_tick_callback $video_widget [list gcl::_webcam_tick_callback $id]]
        dict set ::gcl::webcam_data($id) tick_id $tick_id

        # Update controls look
        set w [dict get $::gcl::webcam_data($id) widgets]
        [dict get $w playBtn] configure -label "Pause"
        if {!$recording} {
            [dict get $w statusDot] configure -cssClasses "gcl-webcam-dot-active"
            [dict get $w statusLbl] configure -text "LIVE"
        } else {
            [dict get $w statusDot] configure -cssClasses "gcl-webcam-dot-recording"
            [dict get $w statusLbl] configure -text "REC"
        }

        gcl::_webcam_trigger_callback $id "play" "webcam started"
        return 1
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Pause the video stream
    # -----------------------------------------------------------------------
    proc _webcam_pause {id} {
        if {![dict get $::gcl::webcam_data($id) active]} { return }
        set pipeline [dict get $::gcl::webcam_data($id) pipeline]
        if {$pipeline != 0} {
            # Set pipeline state to PAUSED (3)
            gtk_ffi::call gst_element_set_state int pointer $pipeline int 3
            dict set ::gcl::webcam_data($id) active 0
            
            # Clean up tick callback
            set tick_id [dict get $::gcl::webcam_data($id) tick_id]
            if {$tick_id != 0} {
                set video_widget [dict get $::gcl::webcam_data($id) video_widget]
                gtk_ffi::call gtk_widget_remove_tick_callback void pointer $video_widget uint $tick_id
                dict set ::gcl::webcam_data($id) tick_id 0
            }

            set w [dict get $::gcl::webcam_data($id) widgets]
            [dict get $w playBtn] configure -label "Play"
            [dict get $w statusDot] configure -cssClasses "gcl-webcam-dot-inactive"

            gcl::_webcam_trigger_callback $id "pause" "webcam paused"
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Stop and clean the video stream
    # -----------------------------------------------------------------------
    proc _webcam_stop {id} {
        if {[dict get $::gcl::webcam_data($id) recording]} {
            gcl::_webcam_record_stop $id
        }
        gcl::_webcam_stop_pipeline $id
        set w [dict get $::gcl::webcam_data($id) widgets]
        [dict get $w playBtn] configure -label "Play"
        [dict get $w statusDot] configure -cssClasses "gcl-webcam-dot-inactive"
        [dict get $w statusLbl] configure -text "LIVE"
        gcl::_webcam_trigger_callback $id "stop" "webcam stopped"
        return 1
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Start video/audio recording
    # -----------------------------------------------------------------------
    proc _webcam_record_start {id filename} {
        if {[dict get $::gcl::webcam_data($id) recording]} { return }
        
        # Stop current preview stream
        set was_active [dict get $::gcl::webcam_data($id) active]
        if {$was_active} {
            gcl::_webcam_stop_pipeline $id
        }

        dict set ::gcl::webcam_data($id) recording 1
        dict set ::gcl::webcam_data($id) record_file $filename

        # Start the pipeline (which now includes recording elements)
        gcl::_webcam_play $id

        # Update UI Controls to show active recording state
        set w [dict get $::gcl::webcam_data($id) widgets]
        [dict get $w recBtn] configure -label "Stop Rec"
        [dict get $w statusDot] configure -cssClasses "gcl-webcam-dot-recording"
        [dict get $w statusLbl] configure -text "REC"

        gcl::_webcam_trigger_callback $id "record_start" $filename
        return 1
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Stop video/audio recording
    # -----------------------------------------------------------------------
    proc _webcam_record_stop {id} {
        if {![dict get $::gcl::webcam_data($id) recording]} { return }

        gcl::_webcam_stop_pipeline $id

        set record_file [dict get $::gcl::webcam_data($id) record_file]

        dict set ::gcl::webcam_data($id) recording 0
        dict set ::gcl::webcam_data($id) record_file ""

        # Restart normal live preview stream
        gcl::_webcam_play $id

        # Restore UI controls to default playing state
        set w [dict get $::gcl::webcam_data($id) widgets]
        [dict get $w recBtn] configure -label "Record"
        [dict get $w statusDot] configure -cssClasses "gcl-webcam-dot-active"
        [dict get $w statusLbl] configure -text "LIVE"

        gcl::_webcam_trigger_callback $id "record_stop" $record_file
        return 1
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Record button click callback
    # -----------------------------------------------------------------------
    proc _webcam_on_record_clicked {id} {
        set recording [dict get $::gcl::webcam_data($id) recording]
        if {$recording} {
            gcl::_webcam_record_stop $id
        } else {
            # Defaults to saving in ~/Videos/Recordings
            set dir [file normalize [file join ~ Videos Recordings]]
            catch { file mkdir $dir }
            set file [file join $dir "recording_[clock seconds].mkv"]
            gcl::_webcam_record_start $id $file
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Helper to stop/destroy the media stream
    # -----------------------------------------------------------------------
    proc _webcam_stop_pipeline {id} {
        if {![info exists ::gcl::webcam_data($id)]} { return }
        
        # Clean up tick callback
        set tick_id [dict get $::gcl::webcam_data($id) tick_id]
        if {$tick_id != 0} {
            set video_widget [dict get $::gcl::webcam_data($id) video_widget]
            gtk_ffi::call gtk_widget_remove_tick_callback void pointer $video_widget uint $tick_id
            dict set ::gcl::webcam_data($id) tick_id 0
        }

        # Stop and unref GStreamer pipeline
        set pipeline [dict get $::gcl::webcam_data($id) pipeline]
        if {$pipeline != 0} {
            gtk_ffi::call gst_element_set_state int pointer $pipeline int 1
            set sink [dict get $::gcl::webcam_data($id) sink]
            if {$sink != 0} {
                gtk_ffi::call gst_object_unref void pointer $sink
                dict set ::gcl::webcam_data($id) sink 0
            }
            gtk_ffi::call gst_object_unref void pointer $pipeline
            dict set ::gcl::webcam_data($id) pipeline 0
        }

        # Clear any stored GdkPixbuf and set widget texture to NULL
        dict set ::gcl::webcam_data($id) last_pixbuf 0
        
        set video_widget [dict get $::gcl::webcam_data($id) video_widget]
        if {$video_widget != 0} {
            gtk_ffi::call gtk_picture_set_paintable void pointer $video_widget pointer 0
        }

        dict set ::gcl::webcam_data($id) active 0
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Play/Pause toggle clicked callback
    # -----------------------------------------------------------------------
    proc _webcam_toggle_play {id} {
        set w [dict get $::gcl::webcam_data($id) widgets]
        set label [[dict get $w playBtn] cget -label]
        
        if {[string match "*Pause*" $label]} {
            gcl::_webcam_pause $id
        } else {
            gcl::_webcam_play $id
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Capture a snapshot frame
    # -----------------------------------------------------------------------
    proc _webcam_snapshot {id {filename ""}} {
        set video_widget [dict get $::gcl::webcam_data($id) video_widget]
        set paintable [gtk_ffi::call gtk_picture_get_paintable pointer pointer $video_widget]
        if {$paintable == 0} {
            error "Webcam is not actively streaming."
        }
        if {$filename ne ""} {
            set success [gtk_ffi::call gdk_texture_save_to_png bool pointer $paintable string $filename]
            if {!$success} {
                error "Failed to save snapshot to: $filename"
            }
            gcl::_webcam_trigger_callback $id "snapshot" $filename
            return $filename
        } else {
            set result [gcl::screenshot -widget $video_widget -return base64]
            gcl::_webcam_trigger_callback $id "snapshot" "base64"
            return $result
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Snapshot button click callback
    # -----------------------------------------------------------------------
    proc _webcam_on_snapshot_clicked {id} {
        # Defaults to saving in repo-local or APP directory under snapshots directory
        set dir [file normalize [file join [file dirname [info script]] .. snapshots]]
        catch { file mkdir $dir }
        set file [file join $dir "snapshot_[clock seconds].png"]
        if {![catch {gcl::_webcam_snapshot $id $file} err]} {
            # Success
        } else {
            # Failed
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Device selector dropDown callback
    # -----------------------------------------------------------------------
    proc _webcam_on_device_changed {id device_name} {
        if {$device_name ne ""} {
            gcl::_webcam_configure $id -device $device_name
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Handle widget destruction signal
    # -----------------------------------------------------------------------
    proc _webcam_on_widget_destroyed {id args} {
        gcl::_webcam_stop_pipeline $id
        catch { unset ::gcl::webcam_data($id) }
        catch { rename ::$id "" }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Destroy command and clean resources
    # -----------------------------------------------------------------------
    proc _webcam_destroy {id} {
        gcl::_webcam_stop_pipeline $id
        
        # Destroy outer overlay container
        set w [dict get $::gcl::webcam_data($id) widgets]
        [dict get $w outer] destroy
        
        catch { unset ::gcl::webcam_data($id) }
        catch { rename ::$id "" }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Trigger onChanged callback
    # -----------------------------------------------------------------------
    proc _webcam_trigger_callback {id action value} {
        set cb [dict get $::gcl::webcam_data($id) onChanged]
        if {$cb eq ""} { return }
        
        set map [list \
            %W ::$id \
            %w [[dict get [dict get $::gcl::webcam_data($id) widgets] outer] parent] \
            %b $action \
            %v $value \
        ]
        if {[catch {gcl::eval_callback $cb $map} err]} {
            # Error executing callback
        }
    }

    # --- Documentation and Schema Metadata ---
    set options(webcam) {
        -device        {special webcam_device string}
        -resolution    {special webcam_resolution string}
        -fps           {special webcam_fps int}
        -controls      {special webcam_controls bool}
        -onChanged     {special webcam_onchanged script}
    }
    set commands(webcam) {configure cget play pause stop snapshot record deviceList destroy pointer type class parent}
    set descriptions(webcam) "A custom compound GStreamer webcam streaming and capture widget."
}
