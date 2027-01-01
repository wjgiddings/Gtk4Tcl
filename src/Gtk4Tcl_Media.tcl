# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

#REF: Gtk4Tcl_Media.tcl
# Modular Multimedia extension for Gtk4Tcl
puts "LOADING MEDIA MODULE FROM: [info script]"

namespace eval gcl {
    # --- Video Widget Constructor ---
    proc video {args} { 
        if {[gcl::is_windows]} {
            error "gcl::video is not supported on Windows in v1 (GStreamer omitted)."
        }
        set ptr [gtk_ffi::call gtk_video_new pointer]
        set cmd [gcl::new_id vid]
        gcl::create_widget_command $cmd $ptr video
        $cmd configure {*}$args
        return $cmd 
    }

    # --- Audio Widget Constructor ---
    # In GTK4, audio is often handled by GtkVideo without a display
    proc audio {args} { 
        if {[gcl::is_windows]} {
            error "gcl::audio is not supported on Windows in v1 (GStreamer omitted)."
        }
        set ptr [gtk_ffi::call gtk_video_new pointer]
        set cmd [gcl::new_id aud]
        gcl::create_widget_command $cmd $ptr audio
        $cmd configure {*}$args
        return $cmd 
    }

    # --- Native Screenshot Utility ---
    proc screenshot {args} {
        variable type_to_cmds
        
        # Options parsing
        set widget ""
        set file ""
        set return_mode "file"
        set scale 1.0
        set crop ""
        set use_portal 0
        set interactive 1
        set parent ""
        set callback ""
        
        foreach {opt val} $args {
            ::switch -exact -- $opt {
                -widget      { set widget $val }
                -file        { set file $val }
                -portal      { set use_portal [expr {$val ? 1 : 0}] }
                -interactive { set interactive [expr {$val ? 1 : 0}] }
                -parent      { set parent $val }
                -callback    { set callback $val }
                -return {
                    if {[lsearch -exact {file base64 texture} $val] == -1} {
                        error "gcl::screenshot: Invalid value for -return option: '$val'. Must be one of: file, base64, texture."
                    }
                    set return_mode $val
                }
                -scale  {
                    if {![string is double -strict $val] || $val <= 0} {
                        error "gcl::screenshot: Invalid value for -scale option: '$val'. Must be a positive floating-point number."
                    }
                    set scale [expr {double($val)}]
                }
                -crop   { set crop $val }
                default {
                    error "gcl::screenshot: Unknown option '$opt'. Valid options: -widget, -file, -return, -scale, -crop, -portal, -interactive, -parent, -callback"
                }
            }
        }

        if {$use_portal} {
            set p_args [list -interactive $interactive -parent $parent -return $return_mode]
            if {$file ne ""} { lappend p_args -file $file }
            if {$callback ne ""} { lappend p_args -callback $callback }
            return [gcl::portalScreenshot {*}$p_args]
        }
        
        if {$return_mode eq "file" && $file eq ""} {
            error "gcl::screenshot: The -file option is required when -return is 'file'."
        }
        
        if {$widget eq ""} {
            if {[info exists type_to_cmds(window)] && [llength $type_to_cmds(window)] > 0} {
                set widget [lindex $type_to_cmds(window) end]
            } else {
                error "gcl::screenshot: No target widget specified and no active window could be found."
            }
        }
        
        set widgetPtr [gcl::get_ptr $widget]
        if {$widgetPtr == 0 || $widgetPtr eq ""} {
            error "gcl::screenshot: Invalid widget identifier or pointer: '$widget'."
        }
        
        # Ensure the widget is realized.
        set realized [gtk_ffi::call gtk_widget_get_realized bool pointer $widgetPtr]
        if {!$realized} {
            gtk_ffi::call gtk_widget_realize void pointer $widgetPtr
            set realized [gtk_ffi::call gtk_widget_get_realized bool pointer $widgetPtr]
            if {!$realized} {
                error "gcl::screenshot: Failed to realize the target widget."
            }
        }
        
        set native [gtk_ffi::call gtk_widget_get_native pointer pointer $widgetPtr]
        if {$native == 0} {
            error "gcl::screenshot: Widget is not part of a realized window hierarchy (no GtkNative found)."
        }
        
        set renderer [gtk_ffi::call gtk_native_get_renderer pointer pointer $native]
        if {$renderer == 0} {
            error "gcl::screenshot: No GskRenderer context available for the widget's surface."
        }
        
        set width [gtk_ffi::call gtk_widget_get_width int pointer $widgetPtr]
        set height [gtk_ffi::call gtk_widget_get_height int pointer $widgetPtr]
        
        if {$width <= 0 || $height <= 0} {
            error "gcl::screenshot: Widget size is invalid (${width}x${height}). Ensure the widget is mapped and allocated."
        }
        
        set crop_x 0.0
        set crop_y 0.0
        set crop_w [expr {double($width) * $scale}]
        set crop_h [expr {double($height) * $scale}]
        
        if {$crop ne ""} {
            if {[llength $crop] != 4} {
                error "gcl::screenshot: -crop option must be a list of 4 numbers: {x y width height}"
            }
            set cx [lindex $crop 0]
            set cy [lindex $crop 1]
            set cw [lindex $crop 2]
            set ch [lindex $crop 3]
            
            if {![string is double -strict $cx] || ![string is double -strict $cy] ||
                ![string is double -strict $cw] || ![string is double -strict $ch] ||
                $cw <= 0 || $ch <= 0} {
                error "gcl::screenshot: Crop coordinates must be valid numbers with positive width and height: $crop"
            }
            
            set crop_x [expr {double($cx) * $scale}]
            set crop_y [expr {double($cy) * $scale}]
            set crop_w [expr {double($cw) * $scale}]
            set crop_h [expr {double($ch) * $scale}]
        }
        
        # Create a paintable wrapping the widget
        set paintable [gtk_ffi::call gtk_widget_paintable_new pointer pointer $widgetPtr]
        if {$paintable == 0} {
            error "gcl::screenshot: Failed to create GtkWidgetPaintable."
        }
        
        set snapshot [gtk_ffi::call gtk_snapshot_new pointer]
        if {$snapshot == 0} {
            gtk_ffi::call g_object_unref void pointer $paintable
            error "gcl::screenshot: Failed to create GtkSnapshot."
        }
        
        # Apply scaling if requested
        if {$scale != 1.0} {
            gtk_ffi::call gtk_snapshot_scale void pointer $snapshot float $scale float $scale
        }
        
        # Snapshot the paintable into the snapshot.
        gtk_ffi::call gdk_paintable_snapshot void pointer $paintable pointer $snapshot double $width double $height
        
        # Free the paintable wrapper (the snapshot has captured the render instructions/node)
        gtk_ffi::call g_object_unref void pointer $paintable
        
        # Retrieve the GskRenderNode
        set node [gtk_ffi::call gtk_snapshot_free_to_node pointer pointer $snapshot]
        if {$node == 0} {
            error "gcl::screenshot: Failed to retrieve GskRenderNode from snapshot."
        }
        
        # Create a viewport rect for the renderer
        set rect [gcl::malloc 16]
        gcl::poke $rect 0 float $crop_x
        gcl::poke $rect 4 float $crop_y
        gcl::poke $rect 8 float $crop_w
        gcl::poke $rect 12 float $crop_h
        
        # Render node to texture
        set texture [gtk_ffi::call gsk_renderer_render_texture pointer pointer $renderer pointer $node pointer $rect]
        
        # Clean up the rect and the render node immediately
        gcl::free $rect
        gtk_ffi::call gsk_render_node_unref void pointer $node
        
        if {$texture == 0} {
            error "gcl::screenshot: Failed to render snapshot node to texture."
        }
        
        ::switch -exact -- $return_mode {
            file {
                set success [gtk_ffi::call gdk_texture_save_to_png bool pointer $texture string $file]
                gtk_ffi::call g_object_unref void pointer $texture
                if {!$success} {
                    error "gcl::screenshot: Failed to save texture to PNG file '$file'."
                }
                return [file normalize $file]
            }
            base64 {
                set temp_chan [file tempfile temp_file [file join [file dirname [info script]] "screenshot_tmpXXXXXX.png"]]
                close $temp_chan
                
                set success [gtk_ffi::call gdk_texture_save_to_png bool pointer $texture string $temp_file]
                gtk_ffi::call g_object_unref void pointer $texture
                if {!$success} {
                    file delete -force $temp_file
                    error "gcl::screenshot: Failed to save texture to temporary PNG file."
                }
                
                if {[catch {
                    set fd [open $temp_file r]
                    fconfigure $fd -translation binary
                    set raw_data [read $fd]
                    close $fd
                    set base64_data [binary encode base64 $raw_data]
                } err]} {
                    catch { close $fd }
                    file delete -force $temp_file
                    error "gcl::screenshot: Failed to encode image to base64: $err"
                }
                
                file delete -force $temp_file
                return $base64_data
            }
            texture {
                return $texture
            }
        }
    }
}
