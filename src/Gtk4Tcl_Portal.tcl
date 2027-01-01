# Gtk4Tcl_Portal.tcl - XDG Desktop Portal (Screenshot, PickColor, ScreenCast)
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>

namespace eval gcl {

    variable portal_seq 0
    variable portal_sync_done
    variable portal_sync_result
    variable screencast_state

    # Helper: convert file:// URI to local path (with %XX decoding)
    proc _portal_uri_to_path {uri} {
        if {[string match "file://*" $uri]} {
            set path [string range $uri 7 end]
        } else {
            set path $uri
        }
        set path [regsub -all {%([0-9a-fA-F]{2})} $path {[format %c 0x\1]}]
        return [subst -nocommands -novariables $path]
    }

    # --- Portal Screenshot ---
    # Usage: gcl::portalScreenshot ?-interactive 0|1? ?-modal 0|1? ?-parent ""? ?-file path? ?-return file|base64|texture? ?-callback script?
    proc portalScreenshot {args} {
        variable portal_seq
        variable portal_sync_done
        variable portal_sync_result

        set interactive 1
        set modal 1
        set parent ""
        set file ""
        set return_mode "file"
        set callback ""

        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -interactive { set interactive [expr {$val ? 1 : 0}] }
                -modal       { set modal [expr {$val ? 1 : 0}] }
                -parent      { set parent $val }
                -file        { set file $val }
                -return      {
                    if {$val ni {file base64 texture}} {
                        error "gcl::portalScreenshot: -return must be one of: file, base64, texture"
                    }
                    set return_mode $val
                }
                -callback    { set callback $val }
                default      { error "gcl::portalScreenshot: unknown option '$opt'" }
            }
        }

        set id "ss_[incr portal_seq]"
        set portal_sync_done($id) 0
        set portal_sync_result($id) ""

        set cb [list ::gcl::_portal_ss_cb $id $file $return_mode $callback]
        gtk_ffi::portal_screenshot $interactive $modal $parent $cb

        if {$callback ne ""} {
            return $id
        }

        # Wait non-blockingly while pumping the GLib/GTK main loop
        while {!$portal_sync_done($id)} {
            gcl::update
            after 10
        }
        set res $portal_sync_result($id)
        unset -nocomplain portal_sync_done($id) portal_sync_result($id)
        return $res
    }

    proc _portal_ss_cb {id file return_mode callback response uri} {
        variable portal_sync_done
        variable portal_sync_result

        set out ""
        if {$response == 0 && $uri ne ""} {
            set src_path [_portal_uri_to_path $uri]
            if {$return_mode eq "file"} {
                if {$file ne "" && $file ne $src_path} {
                    file copy -force -- $src_path $file
                    set out $file
                } else {
                    set out $src_path
                }
            } elseif {$return_mode eq "base64"} {
                set fh [open $src_path rb]
                set raw [read $fh]
                close $fh
                set out [binary encode base64 $raw]
            } elseif {$return_mode eq "texture"} {
                set out [gtk_ffi::call gdk_texture_new_from_filename pointer string $src_path pointer 0]
            }
        }

        if {$callback ne ""} {
            uplevel #0 [list {*}$callback $response $out]
        } else {
            set portal_sync_result($id) $out
            set portal_sync_done($id) 1
        }
    }

    # --- Portal PickColor ---
    # Usage: gcl::pickColor ?-parent ""? ?-format rgb|hex? ?-callback script?
    proc pickColor {args} {
        variable portal_seq
        variable portal_sync_done
        variable portal_sync_result

        set parent ""
        set fmt "hex"
        set callback ""

        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -parent   { set parent $val }
                -format   {
                    if {$val ni {rgb hex}} {
                        error "gcl::pickColor: -format must be 'rgb' or 'hex'"
                    }
                    set fmt $val
                }
                -callback { set callback $val }
                default   { error "gcl::pickColor: unknown option '$opt'" }
            }
        }

        set id "pc_[incr portal_seq]"
        set portal_sync_done($id) 0
        set portal_sync_result($id) ""

        set cb [list ::gcl::_portal_pc_cb $id $fmt $callback]
        gtk_ffi::portal_pick_color $parent $cb

        if {$callback ne ""} {
            return $id
        }

        while {!$portal_sync_done($id)} {
            gcl::update
            after 10
        }
        set res $portal_sync_result($id)
        unset -nocomplain portal_sync_done($id) portal_sync_result($id)
        return $res
    }

    proc _portal_pc_cb {id fmt callback response r g b} {
        variable portal_sync_done
        variable portal_sync_result

        set out ""
        if {$response == 0} {
            if {$fmt eq "hex"} {
                set ri [expr {int(round($r * 255.0))}]
                set gi [expr {int(round($g * 255.0))}]
                set bi [expr {int(round($b * 255.0))}]
                set out [format "#%02x%02x%02x" $ri $gi $bi]
            } else {
                set out [list $r $g $b]
            }
        }

        if {$callback ne ""} {
            uplevel #0 [list {*}$callback $response $out]
        } else {
            set portal_sync_result($id) $out
            set portal_sync_done($id) 1
        }
    }

    # --- Portal ScreenCast (PipeWire + GStreamer) ---
    # Usage: set sc [gcl::screenCast ?-types {monitor window}? ?-cursorMode embedded|metadata|hidden? ?-multiple 0? ?-parent ""?]
    proc screenCast {args} {
        variable portal_seq
        variable screencast_state

        set types_list {monitor window}
        set cursor_mode "embedded"
        set multiple 0
        set parent ""
        set persist_mode 0
        set restore_token ""

        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -types        { set types_list $val }
                -cursorMode   { set cursor_mode $val }
                -multiple     { set multiple [expr {$val ? 1 : 0}] }
                -parent       { set parent $val }
                -persistMode  { set persist_mode [expr {int($val)}] }
                -restoreToken { set restore_token $val }
                default       { error "gcl::screenCast: unknown option '$opt'" }
            }
        }

        set type_mask 0
        foreach t $types_list {
            ::switch -exact -- $t {
                monitor { set type_mask [expr {$type_mask | 1}] }
                window  { set type_mask [expr {$type_mask | 2}] }
                virtual { set type_mask [expr {$type_mask | 4}] }
                default { error "gcl::screenCast: unknown source type '$t' (expected monitor, window, virtual)" }
            }
        }
        if {$type_mask == 0} { set type_mask 3 }

        ::switch -exact -- $cursor_mode {
            hidden   { set cm_int 1 }
            embedded { set cm_int 2 }
            metadata { set cm_int 4 }
            default  { error "gcl::screenCast: unknown -cursorMode '$cursor_mode' (expected hidden, embedded, metadata)" }
        }

        set id "::gcl::sc[incr portal_seq]"
        set screencast_state($id) [dict create \
            state          "idle" \
            type_mask      $type_mask \
            cursor_mode    $cm_int \
            multiple       $multiple \
            parent         $parent \
            persist_mode   $persist_mode \
            restore_token  $restore_token \
            session_handle "" \
            node_id        0 \
            width          0 \
            height         0 \
            fd             -1 \
            gst_pid        "" \
            gst_chan       "" \
            file           "" \
        ]

        interp alias {} $id {} ::gcl::_screencast_dispatch $id
        return $id
    }

    proc _screencast_dispatch {id subcmd args} {
        variable screencast_state
        if {![info exists screencast_state($id)]} {
            error "screenCast '$id' has been destroyed"
        }

        ::switch -exact -- $subcmd {
            start {
                set on_ready ""
                foreach {opt val} $args {
                    if {$opt eq "-onReady"} { set on_ready $val }
                }
                set st $screencast_state($id)
                set sync_key "sc_start_$id"
                variable portal_sync_done
                variable portal_sync_result
                set portal_sync_done($sync_key) 0
                set portal_sync_result($sync_key) ""

                set cb [list ::gcl::_screencast_start_cb $id $sync_key $on_ready]
                gtk_ffi::portal_screencast_start \
                    [dict get $st type_mask] \
                    [dict get $st cursor_mode] \
                    [dict get $st multiple] \
                    [dict get $st parent] \
                    $cb \
                    [dict get $st persist_mode] \
                    [dict get $st restore_token]

                if {$on_ready ne ""} {
                    return $id
                }
                while {!$portal_sync_done($sync_key)} {
                    gcl::update
                    after 10
                }
                set res $portal_sync_result($sync_key)
                unset -nocomplain portal_sync_done($sync_key) portal_sync_result($sync_key)
                return $res
            }
            record {
                set st $screencast_state($id)
                if {[dict get $st state] ne "ready"} {
                    error "screenCast '$id': must be in 'ready' state before recording (current: [dict get $st state])"
                }
                set out_file ""
                set fps 30
                set codec "h264"
                foreach {opt val} $args {
                    ::switch -exact -- $opt {
                        -file  { set out_file $val }
                        -fps   { set fps $val }
                        -codec { set codec $val }
                        default { error "screenCast record: unknown option '$opt'" }
                    }
                }
                if {$out_file eq ""} {
                    error "screenCast record: -file is required"
                }
                set fd [dict get $st fd]
                set node_id [dict get $st node_id]
                if {$fd < 0 || $node_id == 0} {
                    error "screenCast record: invalid PipeWire fd ($fd) or node_id ($node_id)"
                }

                ::switch -exact -- $codec {
                    h264 {
                        set enc_args [list x264enc tune=zerolatency speed-preset=ultrafast ! h264parse ! mp4mux]
                    }
                    vp8 {
                        set enc_args [list vp8enc deadline=1 ! webmmux]
                    }
                    vp9 {
                        set enc_args [list vp9enc deadline=1 ! webmmux]
                    }
                    default {
                        error "screenCast record: unsupported codec '$codec' (use h264, vp8, or vp9)"
                    }
                }

                set cmd [list gst-launch-1.0 -e \
                    pipewiresrc fd=$fd path=$node_id do-timestamp=true ! \
                    videoconvert ! \
                    videorate ! video/x-raw,framerate=$fps/1 ! \
                    {*}$enc_args ! \
                    filesink location=$out_file]

                set chan [open [list |$cmd 2>@1] r]
                fconfigure $chan -blocking 0
                set gpid [lindex [pid $chan] 0]

                dict set screencast_state($id) state "recording"
                dict set screencast_state($id) gst_pid $gpid
                dict set screencast_state($id) gst_chan $chan
                dict set screencast_state($id) file $out_file
                return $gpid
            }
            stop {
                set st $screencast_state($id)
                set gpid [dict get $st gst_pid]
                set chan [dict get $st gst_chan]
                if {$gpid ne ""} {
                    catch { exec kill -INT $gpid }
                    # Wait briefly for gst-launch-1.0 -e to finalize EOS
                    if {$chan ne ""} {
                        set deadline [expr {[clock milliseconds] + 5000}]
                        while {![eof $chan] && [clock milliseconds] < $deadline} {
                            catch { read $chan }
                            gcl::update
                            after 25
                        }
                        catch { close $chan }
                    }
                    dict set screencast_state($id) gst_pid ""
                    dict set screencast_state($id) gst_chan ""
                }
                set sh [dict get $st session_handle]
                set fd [dict get $st fd]
                if {$sh ne "" || $fd >= 0} {
                    catch { gtk_ffi::portal_screencast_close $sh $fd }
                    dict set screencast_state($id) session_handle ""
                    dict set screencast_state($id) fd -1
                    dict set screencast_state($id) node_id 0
                }
                dict set screencast_state($id) state "idle"
                return [dict get $st file]
            }
            state {
                return [dict get $screencast_state($id) state]
            }
            info {
                return $screencast_state($id)
            }
            destroy {
                catch { _screencast_dispatch $id stop }
                unset -nocomplain screencast_state($id)
                catch { interp alias {} $id {} }
                return ""
            }
            default {
                error "screenCast '$id': unknown subcommand '$subcmd' (use start, record, stop, state, info, destroy)"
            }
        }
    }

    proc _screencast_start_cb {id sync_key on_ready response session_handle node_id width height fd {restore_token ""}} {
        variable screencast_state
        variable portal_sync_done
        variable portal_sync_result

        set info {}
        if {$response == 0 && [info exists screencast_state($id)]} {
            dict set screencast_state($id) state "ready"
            dict set screencast_state($id) session_handle $session_handle
            dict set screencast_state($id) node_id $node_id
            dict set screencast_state($id) width $width
            dict set screencast_state($id) height $height
            dict set screencast_state($id) fd $fd
            dict set screencast_state($id) restore_token $restore_token
            set info [dict create response $response session_handle $session_handle node_id $node_id width $width height $height fd $fd restore_token $restore_token]
        } else {
            set info [dict create response $response session_handle "" node_id 0 width 0 height 0 fd -1 restore_token ""]
        }

        if {$on_ready ne ""} {
            uplevel #0 [list {*}$on_ready $info]
        } else {
            set portal_sync_result($sync_key) $info
            set portal_sync_done($sync_key) 1
        }
    }
}
