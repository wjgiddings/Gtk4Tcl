# Gtk4Tcl_Pixbuf.tcl - GdkPixbuf and Vector Drawing Support for Gtk4Tcl
# Exposes pixel buffers, graphic/drawing DSL, fast direct pixel writes, and filters.

namespace eval gcl {
    
    ##
    # @brief Constructor for gcl::pixbuf
    #
    proc pixbuf {args} {
        if {[lindex $args 0] eq "fromLatex"} {
            return [gcl::pixbuf_fromLatex {*}[lrange $args 1 end]]
        } elseif {[lindex $args 0] eq "fromDot"} {
            return [gcl::pixbuf_fromDot {*}[lrange $args 1 end]]
        }

        set file ""
        set width -1
        set height -1
        set aspect 1
        set has_alpha 1
        set data ""

        # Parse arguments
        foreach {opt val} $args {
            ::switch -exact -- $opt {
                "-file"        { set file $val }
                "-width"       { set width $val }
                "-height"      { set height $val }
                "-aspectRatio" { set aspect $val }
                "-hasAlpha"    { set has_alpha $val }
                "-data"        { set data $val }
            }
        }

        set ptr 0
        if {$file ne ""} {
            if {$width != -1 && $height != -1} {
                set ptr [gtk_ffi::call gdk_pixbuf_new_from_file_at_scale pointer string $file int $width int $height bool $aspect pointer 0]
            } else {
                set ptr [gtk_ffi::call gdk_pixbuf_new_from_file pointer string $file pointer 0]
            }
        } elseif {$data ne ""} {
            set ptr [gcl::pixbuf_from_base64 $data]
        } else {
            set w [expr {$width != -1 ? $width : 100}]
            set h [expr {$height != -1 ? $height : 100}]
            set ptr [gtk_ffi::call gdk_pixbuf_new pointer int 0 bool $has_alpha int 8 int $w int $h]
        }

        if {$ptr == 0} {
            error "Pixbuf Error: Failed to create or load Pixbuf"
        }

        set id [new_id pix]
        gcl::create_widget_command $id $ptr "pixbuf"
        return $id
    }

    ##
    # @brief Helper to load a Pixbuf from Base64 encoded string
    #
    proc pixbuf_from_base64 {b64} {
        set loader [gtk_ffi::call gdk_pixbuf_loader_new pointer]
        if {$loader == 0} { return 0 }
        
        set binary_data [binary decode base64 $b64]
        set len [string length $binary_data]
        
        set success [gtk_ffi::call gdk_pixbuf_loader_write bool pointer $loader string $binary_data int $len pointer 0]
        gtk_ffi::call gdk_pixbuf_loader_close bool pointer $loader pointer 0
        
        set pixbuf 0
        if {$success} {
            set pixbuf [gtk_ffi::call gdk_pixbuf_loader_get_pixbuf pointer pointer $loader]
            if {$pixbuf != 0} {
                gtk_ffi::call g_object_ref void pointer $pixbuf
            }
        }
        gtk_ffi::call g_object_unref void pointer $loader
        return $pixbuf
    }

    ##
    # @brief Helper: Generate a Pixbuf from a LaTeX math string
    #
    proc pixbuf_fromLatex {math_string args} {
        set fg ""
        set bg "Transparent"
        set dpi 120

        foreach {opt val} $args {
            ::switch -exact -- $opt {
                "-fg" { set fg $val }
                "-bg" { set bg $val }
                "-dpi" { set dpi $val }
            }
        }

        # Handle hashing for caching
        set hash_input "$math_string|$fg|$bg|$dpi"
        set hash_hex [format "%08x" [zlib crc32 $hash_input]]
        
        set cache_dir [gcl::temp_dir gcl_math_cache]
        if {![file exists $cache_dir]} {
            file mkdir $cache_dir
        }
        
        set cached_png [file join $cache_dir "${hash_hex}.png"]
        
        if {[file exists $cached_png]} {
            return [gcl::pixbuf -file $cached_png]
        }
        
        # We need to compile
        set tex_file [file join $cache_dir "${hash_hex}.tex"]
        if {[catch {
            set fd [open $tex_file "w"]
            puts $fd "\\documentclass\[12pt\]{article}"
            puts $fd "\\usepackage{amsmath}"
            puts $fd "\\usepackage{amssymb}"
            puts $fd "\\pagestyle{empty}"
            puts $fd "\\begin{document}"
            puts $fd "\\\[ $math_string \\\]"
            puts $fd "\\end{document}"
            close $fd
        } err]} {
            error "Failed to write LaTeX source: $err"
        }
        
        # Run latex
        if {[catch {exec latex -interaction=nonstopmode -output-directory=$cache_dir $tex_file} err]} {
            error "LaTeX compilation failed: $err"
        }
        
        set dvi_file [file join $cache_dir "${hash_hex}.dvi"]
        
        # Process color for dvipng
        set dvipng_cmd [list dvipng -q -T tight -D $dpi -bg $bg -o $cached_png $dvi_file]
        if {$fg ne ""} {
            # Convert fg (assume #RRGGBB format) to dvipng rgb format.
            if {[string match "#*" $fg]} {
                set hex [string trimleft $fg "#"]
                if {[string length $hex] == 6} { append hex "FF" }
                binary scan [binary decode hex $hex] c4 bytes
                set r [expr {([lindex $bytes 0] & 0xFF) / 255.0}]
                set g [expr {([lindex $bytes 1] & 0xFF) / 255.0}]
                set b [expr {([lindex $bytes 2] & 0xFF) / 255.0}]
                lappend dvipng_cmd -fg "rgb $r $g $b"
            } else {
                lappend dvipng_cmd -fg $fg
            }
        }
        
        if {[catch {exec {*}$dvipng_cmd} err]} {
            error "dvipng failed: $err"
        }
        
        return [gcl::pixbuf -file $cached_png]
    }

    ##
    # @brief Helper: Generate a Pixbuf from a DOT graph string
    #
    proc pixbuf_fromDot {dot_string args} {
        set engine "dot"
        
        foreach {opt val} $args {
            ::switch -exact -- $opt {
                "-engine" { set engine $val }
            }
        }

        # Handle hashing for caching
        set hash_input "$dot_string|$engine"
        set hash_hex [format "%08x" [zlib crc32 $hash_input]]
        
        set cache_dir [gcl::temp_dir gcl_graph_cache]
        if {![file exists $cache_dir]} {
            file mkdir $cache_dir
        }
        
        set cached_png [file join $cache_dir "${hash_hex}.png"]
        
        if {[file exists $cached_png]} {
            return [gcl::pixbuf -file $cached_png]
        }
        
        set dot_file [file join $cache_dir "${hash_hex}.dot"]
        if {[catch {
            set fd [open $dot_file "w"]
            puts $fd $dot_string
            close $fd
        } err]} {
            error "Failed to write DOT source: $err"
        }
        
        if {[catch {exec $engine -Tpng $dot_file -o $cached_png} err]} {
            error "Graphviz compilation failed: $err"
        }
        
        return [gcl::pixbuf -file $cached_png]
    }

    ##
    # @brief Global Query: Get list of supported image formats
    #
    proc pixbuf_types {} {
        set formats [gtk_ffi::call gdk_pixbuf_get_formats pointer]
        set result {}
        set curr $formats
        while {$curr != 0} {
            set fmt [gtk_ffi::peek $curr 0 pointer]
            set name [gtk_ffi::call gdk_pixbuf_format_get_name string pointer $fmt]
            lappend result $name
            set curr [gtk_ffi::peek $curr 8 pointer] ;# Next GSList node
        }
        gtk_ffi::call g_slist_free void pointer $formats
        return $result
    }

    ##
    # @brief Global Query: Get format description
    #
    proc pixbuf_description {format} {
        set formats [gtk_ffi::call gdk_pixbuf_get_formats pointer]
        set result ""
        set curr $formats
        while {$curr != 0} {
            set fmt [gtk_ffi::peek $curr 0 pointer]
            set name [gtk_ffi::call gdk_pixbuf_format_get_name string pointer $fmt]
            if {$name eq $format} {
                set result [gtk_ffi::call gdk_pixbuf_format_get_description string pointer $fmt]
                break
            }
            set curr [gtk_ffi::peek $curr 8 pointer]
        }
        gtk_ffi::call g_slist_free void pointer $formats
        return $result
    }

    ##
    # @brief Global Query: Check if format is writable
    #
    proc pixbuf_writable {format} {
        set formats [gtk_ffi::call gdk_pixbuf_get_formats pointer]
        set result 0
        set curr $formats
        while {$curr != 0} {
            set fmt [gtk_ffi::peek $curr 0 pointer]
            set name [gtk_ffi::call gdk_pixbuf_format_get_name string pointer $fmt]
            if {$name eq $format} {
                set result [gtk_ffi::call gdk_pixbuf_format_is_writable bool pointer $fmt]
                break
            }
            set curr [gtk_ffi::peek $curr 8 pointer]
        }
        gtk_ffi::call g_slist_free void pointer $formats
        return $result
    }

    ##
    # @brief Dispatcher for gcl::pixbuf instance subcommands
    #
    proc pixbuf_cmd {wid ptr cmd args} {
        ::switch -exact -- $cmd {
            "pointer" {
                return $ptr
            }
            "class" {
                return "pixbuf"
            }
            "geometry" - "info" {
                set w [gtk_ffi::call gdk_pixbuf_get_width int pointer $ptr]
                set h [gtk_ffi::call gdk_pixbuf_get_height int pointer $ptr]
                if {$cmd eq "geometry"} {
                    return [list $w $h]
                }
                set has_alpha [gtk_ffi::call gdk_pixbuf_get_has_alpha bool pointer $ptr]
                set bps [gtk_ffi::call gdk_pixbuf_get_bits_per_sample int pointer $ptr]
                return [dict create width $w height $h hasAlpha $has_alpha bitsPerSample $bps]
            }
            "copy" {
                set new_ptr [gtk_ffi::call gdk_pixbuf_copy pointer pointer $ptr]
                if {$new_ptr == 0} { error "Pixbuf Copy Error" }
                set id [new_id pix]
                gcl::create_widget_command $id $new_ptr "pixbuf"
                return $id
            }
            "scale" - "resize" {
                set new_w [lindex $args 0]
                set new_h [lindex $args 1]
                set interp [expr {[llength $args] > 2 ? [lindex $args 2] : 2}] ;# Default GDK_INTERP_BILINEAR = 2
                set new_ptr [gtk_ffi::call gdk_pixbuf_scale_simple pointer pointer $ptr int $new_w int $new_h int $interp]
                if {$new_ptr == 0} { error "Pixbuf Scale Error" }
                set id [new_id pix]
                gcl::create_widget_command $id $new_ptr "pixbuf"
                return $id
            }
            "save" {
                set filename [lindex $args 0]
                set format [expr {[llength $args] > 1 ? [lindex $args 1] : "png"}]
                set success [gtk_ffi::call gdk_pixbuf_savev bool pointer $ptr string $filename string $format pointer 0 pointer 0 pointer 0]
                return $success
            }
            "setPixel" {
                gcl::pixbuf_set_pixel $ptr [lindex $args 0] [lindex $args 1]
                return ""
            }
            "drawHistogram" {
                set dest_pb [lindex $args 0]
                set dest_ptr [gcl::get_ptr $dest_pb]
                set w [gtk_ffi::call gdk_pixbuf_get_width int pointer $ptr]
                set h [gtk_ffi::call gdk_pixbuf_get_height int pointer $ptr]
                set pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $ptr]
                set stride [gtk_ffi::call gdk_pixbuf_get_rowstride int pointer $ptr]
                set channels [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $ptr]
                set dest_w [gtk_ffi::call gdk_pixbuf_get_width int pointer $dest_ptr]
                set dest_h [gtk_ffi::call gdk_pixbuf_get_height int pointer $dest_ptr]
                set dest_pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $dest_ptr]
                set dest_stride [gtk_ffi::call gdk_pixbuf_get_rowstride int pointer $dest_ptr]
                set dest_channels [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $dest_ptr]
                gtk_ffi::call gcl_draw_histogram void pointer $pixels int $w int $h int $stride int $channels pointer $dest_pixels int $dest_w int $dest_h int $dest_stride int $dest_channels
                return ""
            }
            "draw" - "actions" {
                set script [lindex $args 0]
                gcl::pixbuf_cairo_draw $wid $ptr $script
                return ""
            }
            "filter" {
                set filter_name [lindex $args 0]
                gcl::pixbuf_apply_filter $ptr $filter_name [lrange $args 1 end]
                return ""
            }
            "saturation" {
                gcl::pixbuf_apply_filter $ptr saturation {*}$args
                return ""
            }
            "gradient" {
                gcl::pixbuf_cairo_gradient $wid $ptr {*}$args
                return ""
            }
            "deskewAngle" {
                return [gcl::pixbuf_deskew_angle $ptr]
            }
            "line" {
                gcl::pixbuf_primitive_line $wid {*}$args
                return ""
            }
            "rectangle" {
                gcl::pixbuf_primitive_rectangle $wid {*}$args
                return ""
            }
            "text" {
                gcl::pixbuf_primitive_text $wid {*}$args
                return ""
            }
            "free" - "delete" - "destroy" {
                gtk_ffi::call g_object_unref void pointer $ptr
                set norm [gcl::normalize_ptr $ptr]
                unset -nocomplain ::gcl::ptr_to_cmd($norm)
                unset -nocomplain ::gcl::ptr_to_type($norm)
                rename ::$wid ""
                return ""
            }
            default {
                error "Pixbuf Command Error: Unknown sub-command '$cmd'"
            }
        }
    }

    ##
    # @brief Helper: Direct byte-level write to pixbuf memory
    #
    proc pixbuf_set_pixel {ptr coords color_hex} {
        lassign $coords x y
        
        # Convert hex color (#RRGGBB or #RRGGBBAA) to RGBA byte integers
        set hex [string trimleft $color_hex "#"]
        if {[string length $hex] == 6} { append hex "FF" }
        binary scan [binary decode hex $hex] c4 bytes
        set r [expr {[lindex $bytes 0] & 0xFF}]
        set g [expr {[lindex $bytes 1] & 0xFF}]
        set b [expr {[lindex $bytes 2] & 0xFF}]
        set a [expr {[lindex $bytes 3] & 0xFF}]

        set pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $ptr]
        set stride [gtk_ffi::call gdk_pixbuf_get_rowstride int pointer $ptr]
        set channels [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $ptr]

        set offset [expr {$y * $stride + $x * $channels}]
        
        gtk_ffi::memset $pixels $offset char $r
        gtk_ffi::memset $pixels [expr {$offset + 1}] char $g
        gtk_ffi::memset $pixels [expr {$offset + 2}] char $b
        if {$channels == 4} {
            gtk_ffi::memset $pixels [expr {$offset + 3}] char $a
        }
    }

    ##
    # @brief Cairo evaluation harness
    #
    proc pixbuf_cairo_draw {wid ptr script} {
        set w [gtk_ffi::call gdk_pixbuf_get_width int pointer $ptr]
        set h [gtk_ffi::call gdk_pixbuf_get_height int pointer $ptr]
        set has_alpha [gtk_ffi::call gdk_pixbuf_get_has_alpha bool pointer $ptr]

        set format [expr {$has_alpha ? 0 : 1}]
        set surface [gtk_ffi::call cairo_image_surface_create pointer int $format int $w int $h]
        set cr [gtk_ffi::call cairo_create pointer pointer $surface]

        # Init surface with current pixbuf contents
        gtk_ffi::call gdk_cairo_set_source_pixbuf void pointer $cr pointer $ptr double 0.0 double 0.0
        gtk_ffi::call cairo_paint void pointer $cr

        # Set evaluation context variables
        set ::gcl::cairo_dsl::cr $cr
        set ::gcl::cairo_dsl::surface $surface
        set ::gcl::cairo_dsl::results [dict create]

        # Evaluate script in cairo_dsl namespace
        if {[catch { namespace eval ::gcl::cairo_dsl $script } err]} {
            gtk_ffi::call cairo_destroy void pointer $cr
            gtk_ffi::call cairo_surface_destroy void pointer $surface
            error "Cairo Script Error: $err"
        }

        # Retrieve updated pixbuf
        set new_pixbuf [gtk_ffi::call gdk_pixbuf_get_from_surface pointer pointer $surface int 0 int 0 int $w int $h]
        
        gtk_ffi::call cairo_destroy void pointer $cr
        gtk_ffi::call cairo_surface_destroy void pointer $surface

        if {$new_pixbuf != 0} {
            gtk_ffi::call g_object_unref void pointer $ptr
            
            # Update mappings
            variable ptr_to_cmd
            variable ptr_to_type
            set norm_old_ptr [gcl::normalize_ptr $ptr]
            set norm_new_ptr [gcl::normalize_ptr $new_pixbuf]
            unset -nocomplain ptr_to_cmd($norm_old_ptr)
            unset -nocomplain ptr_to_type($norm_old_ptr)
            set ptr_to_cmd($norm_new_ptr) $wid
            set ptr_to_type($norm_new_ptr) "pixbuf"
            
            # Rewrite dispatcher body using normalized new pointer
            proc ::$wid {sub args} [subst -nocommands {
                return [::gcl::widget_command $wid $norm_new_ptr "pixbuf" \$sub {*}\$args]
            }]
        }
    }

    ##
    # @brief Helper: Calculate image skew angle
    #
    proc pixbuf_deskew_angle {ptr} {
        set pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $ptr]
        set width [gtk_ffi::call gdk_pixbuf_get_width int pointer $ptr]
        set height [gtk_ffi::call gdk_pixbuf_get_height int pointer $ptr]
        set stride [gtk_ffi::call gdk_pixbuf_get_rowstride int pointer $ptr]
        set channels [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $ptr]
        return [gtk_ffi::call get_skew_angle double pointer $pixels int $width int $height int $stride int $channels]
    }

    ##
    # @brief Helper: Apply optimized image filter via linked helper functions
    #
    proc pixbuf_apply_filter {ptr filter args} {
        set x 0
        set y 0
        set w [gtk_ffi::call gdk_pixbuf_get_width int pointer $ptr]
        set h [gtk_ffi::call gdk_pixbuf_get_height int pointer $ptr]
        set value {}
        
        # Flatten args
        set flat_args [concat {*}$args]
        
        # Parse options
        set clean_args {}
        for {set i 0} {$i < [llength $flat_args]} {incr i} {
            set opt [lindex $flat_args $i]
            ::switch -exact -- $opt {
                "-x" { incr i; set x [lindex $flat_args $i] }
                "-y" { incr i; set y [lindex $flat_args $i] }
                "-width" { incr i; set w [lindex $flat_args $i] }
                "-height" { incr i; set h [lindex $flat_args $i] }
                "-value" { incr i; set value [lindex $flat_args $i] }
                default {
                    lappend clean_args $opt
                }
            }
        }
        
        if {$value ne ""} {
            set clean_args $value
        }

        # Create subpixbuf if region is a subset of parent
        set parent_w [gtk_ffi::call gdk_pixbuf_get_width int pointer $ptr]
        set parent_h [gtk_ffi::call gdk_pixbuf_get_height int pointer $ptr]
        
        set use_sub 0
        if {$x != 0 || $y != 0 || $w != $parent_w || $h != $parent_h} {
            set use_sub 1
        }
        
        set target_ptr $ptr
        if {$use_sub} {
            set target_ptr [gtk_ffi::call gdk_pixbuf_new_subpixbuf pointer pointer $ptr int $x int $y int $w int $h]
            if {$target_ptr == 0} {
                error "Pixbuf Filter Error: Invalid subpixbuf region x=$x y=$y w=$w h=$h"
            }
        }

        set pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $target_ptr]
        set stride [gtk_ffi::call gdk_pixbuf_get_rowstride int pointer $target_ptr]
        set channels [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $target_ptr]

        ::switch -exact -- $filter {
            "invert" {
                gtk_ffi::call gcl_filter_invert void pointer $pixels int $w int $h int $stride int $channels
            }
            "grayscale" - "greyscale" {
                gtk_ffi::call gcl_filter_grayscale void pointer $pixels int $w int $h int $stride int $channels
            }
            "brightness" {
                set val [expr {[llength $clean_args] > 0 ? [lindex $clean_args 0] : 0.0}]
                gtk_ffi::call gcl_filter_brightness void pointer $pixels int $w int $h int $stride int $channels double $val
            }
            "contrast" {
                set val [expr {[llength $clean_args] > 0 ? [lindex $clean_args 0] : 0.0}]
                gtk_ffi::call gcl_filter_contrast void pointer $pixels int $w int $h int $stride int $channels double $val
            }
            "gamma" {
                set val [expr {[llength $clean_args] > 0 ? [lindex $clean_args 0] : 1.0}]
                gtk_ffi::call gcl_filter_gamma void pointer $pixels int $w int $h int $stride int $channels double $val
            }
            "posterize" {
                set levels [expr {[llength $clean_args] > 0 ? [lindex $clean_args 0] : 8}]
                gtk_ffi::call gcl_filter_posterize void pointer $pixels int $w int $h int $stride int $channels int $levels
            }
            "colorize" {
                set r 1.0; set g 1.0; set b 1.0
                set color_list [lindex $clean_args 0]
                if {[llength $color_list] == 3} {
                    lassign $color_list r g b
                } elseif {[llength $clean_args] >= 3} {
                    lassign $clean_args r g b
                }
                gtk_ffi::call gcl_filter_colorize void pointer $pixels int $w int $h int $stride int $channels double $r double $g double $b
            }
            "saturation" {
                set val [expr {[llength $clean_args] > 0 ? [lindex $clean_args 0] : 1.0}]
                gtk_ffi::call gdk_pixbuf_saturate_and_pixelate void pointer $target_ptr pointer $target_ptr double $val int 0
            }
            "blur" {
                # Box blur kernel
                set kernel_data {1.0 1.0 1.0 1.0 1.0 1.0 1.0 1.0 1.0}
                set kernel_ptr [gtk_ffi::call malloc pointer int 36]
                for {set i 0} {$i < 9} {incr i} {
                    gtk_ffi::memset $kernel_ptr [expr {$i * 4}] float [lindex $kernel_data $i]
                }
                gtk_ffi::call gcl_filter_convolve3x3 void pointer $pixels int $w int $h int $stride int $channels pointer $kernel_ptr float 9.0 float 0.0
                gtk_ffi::call free void pointer $kernel_ptr
            }
            "emboss" {
                set dx 1.0; set dy 1.0
                set offset_list [lindex $clean_args 0]
                if {[llength $offset_list] == 2} {
                    lassign $offset_list dx dy
                } elseif {[llength $clean_args] >= 2} {
                    lassign $clean_args dx dy
                } elseif {[llength $clean_args] == 1} {
                    set dx [lindex $clean_args 0]
                    set dy $dx
                }
                gtk_ffi::call gcl_filter_emboss void pointer $pixels int $w int $h int $stride int $channels double $dx double $dy
            }
            "convolve" {
                set kernel_data [lindex $clean_args 0]
                set divisor [expr {[llength $clean_args] > 1 ? [lindex $clean_args 1] : 1.0}]
                set offset [expr {[llength $clean_args] > 2 ? [lindex $clean_args 2] : 0.0}]
                if {[llength $kernel_data] < 9} {
                    set kernel_data {0.0 0.0 0.0 0.0 1.0 0.0 0.0 0.0 0.0}
                }
                set kernel_ptr [gtk_ffi::call malloc pointer int 36]
                for {set i 0} {$i < 9} {incr i} {
                    gtk_ffi::memset $kernel_ptr [expr {$i * 4}] float [lindex $kernel_data $i]
                }
                gtk_ffi::call gcl_filter_convolve3x3 void pointer $pixels int $w int $h int $stride int $channels pointer $kernel_ptr float $divisor float $offset
                gtk_ffi::call free void pointer $kernel_ptr
            }
            "pixelate" {
                set dx 1.0; set dy 1.0
                set size_list [lindex $clean_args 0]
                if {[llength $size_list] == 2} {
                    lassign $size_list dx dy
                } elseif {[llength $clean_args] >= 2} {
                    lassign $clean_args dx dy
                } elseif {[llength $clean_args] == 1} {
                    set dx [lindex $clean_args 0]
                    set dy $dx
                }
                gtk_ffi::call gcl_filter_pixelate void pointer $pixels int $w int $h int $stride int $channels double $dx double $dy
            }
            "sepia" {
                gtk_ffi::call gcl_filter_sepia void pointer $pixels int $w int $h int $stride int $channels
            }
            "vignette" {
                set radius 0.5
                set intensity 0.5
                set val_list [lindex $clean_args 0]
                if {[llength $val_list] == 2} {
                    lassign $val_list radius intensity
                } elseif {[llength $clean_args] >= 2} {
                    lassign $clean_args radius intensity
                } elseif {[llength $clean_args] == 1} {
                    set radius [lindex $clean_args 0]
                }
                gtk_ffi::call gcl_filter_vignette void pointer $pixels int $w int $h int $stride int $channels double $radius double $intensity
            }
            "threshold" {
                set val [expr {[llength $clean_args] > 0 ? [lindex $clean_args 0] : 128.0}]
                gtk_ffi::call gcl_filter_threshold void pointer $pixels int $w int $h int $stride int $channels double $val
            }
            "sobel" {
                gtk_ffi::call gcl_filter_sobel void pointer $pixels int $w int $h int $stride int $channels
            }
            "enhance" {
                gtk_ffi::call gcl_filter_enhance void pointer $pixels int $w int $h int $stride int $channels
            }
            "blend" {
                set src_pb ""
                set alpha 0.5
                set mask_pb ""
                set opt_src [lsearch -exact $clean_args "-source"]
                if {$opt_src != -1} {
                    set src_pb [lindex $clean_args [expr {$opt_src + 1}]]
                }
                set opt_alpha [lsearch -exact $clean_args "-alpha"]
                if {$opt_alpha != -1} {
                    set alpha [lindex $clean_args [expr {$opt_alpha + 1}]]
                }
                set opt_mask [lsearch -exact $clean_args "-mask"]
                if {$opt_mask != -1} {
                    set mask_pb [lindex $clean_args [expr {$opt_mask + 1}]]
                }
                if {$src_pb eq ""} {
                    set src_pb [lindex $clean_args 0]
                }
                if {[llength $clean_args] >= 2 && $opt_alpha == -1} {
                    set alpha [lindex $clean_args 1]
                }
                if {[llength $clean_args] >= 3 && $opt_mask == -1} {
                    set mask_pb [lindex $clean_args 2]
                }
                set src_ptr [gcl::get_ptr $src_pb]
                set mask_ptr [expr {$mask_pb ne "" ? [gcl::get_ptr $mask_pb] : 0}]
                set src_pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $src_ptr]
                set src_stride [gtk_ffi::call gdk_pixbuf_get_rowstride int pointer $src_ptr]
                set src_channels [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $src_ptr]
                set mask_pixels 0
                set mask_stride 0
                set mask_channels 0
                if {$mask_ptr != 0} {
                    set mask_pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $mask_ptr]
                    set mask_stride [gtk_ffi::call gdk_pixbuf_get_rowstride int pointer $mask_ptr]
                    set mask_channels [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $mask_ptr]
                }
                gtk_ffi::call gcl_filter_blend void pointer $pixels int $w int $h int $stride int $channels pointer $src_pixels int $src_stride int $src_channels double $alpha pointer $mask_pixels int $mask_stride int $mask_channels
            }
            default {
                error "Filter Error: Unknown filter type '$filter'"
            }
        }

        if {$use_sub} {
            gtk_ffi::call g_object_unref void pointer $target_ptr
        }
    }
}

# --- Cairo DSL Namespace and Meta-programming ---
namespace eval ::gcl::cairo_dsl {
    variable cr 0
    variable surface 0
    variable results [dict create]
    variable pattern 0
    variable matrix 0

    # Cairo C API signatures: {ReturnType Arg1Type Arg2Type ...}
    variable cairo_signatures {
        rectangle               {void double double double double}
        set_source_rgba         {void double double double double}
        set_source_rgb          {void double double double}
        fill                    {void}
        fill_preserve           {void}
        stroke                  {void}
        stroke_preserve         {void}
        clip                    {void}
        new_path                {void}
        new_sub_path            {void}
        close_path              {void}
        paint                   {void}
        move_to                 {void double double}
        line_to                 {void double double}
        rel_line_to             {void double double}
        curve_to                {void double double double double double double}
        arc                     {void double double double double double}
        arc_negative            {void double double double double double}
        set_line_width          {void double}
        set_line_cap            {void int}
        set_line_join           {void int}
        set_fill_rule           {void int}
        set_font_size           {void double}
        show_text               {void string}
        select_font_face        {void string int int}
        rotate                  {void double}
        translate               {void double double}
        scale                   {void double double}
    }

    # Enum translation helper
    proc map_enum {cmd val} {
        ::switch -exact -- $cmd {
            "set_line_cap" {
                ::switch -exact -- $val { "butt" { return 0 } "round" { return 1 } "square" { return 2 } }
            }
            "set_line_join" {
                ::switch -exact -- $val { "miter" { return 0 } "round" { return 1 } "bevel" { return 2 } }
            }
            "set_fill_rule" {
                ::switch -exact -- $val { "winding" { return 0 } "even-odd" { return 1 } }
            }
        }
        return $val
    }

    # Compile the DSL procedures dynamically
    foreach {cmd signature} $cairo_signatures {
        if {$cmd eq "show_text"} {
            set body "variable cr\n"
            append body "set val \[join \$args\]\n"
            append body "gtk_ffi::call cairo_show_text void pointer \$cr string \$val\n"
            proc show_text {args} $body
            continue
        }
        
        set ret [lindex $signature 0]
        set arg_types [lrange $signature 1 end]
        
        set body "variable cr\n"
        append body "set ffi_args \[list cairo_$cmd $ret pointer \$cr\]\n"
        append body "set flat_args \[concat {*}\$args\]\n"
        append body "set idx 0\n"
        append body "foreach type [list $arg_types] {\n"
        append body "    set val \[lindex \$flat_args \$idx\]\n"
        append body "    if {\$type eq \"int\"} { set val \[map_enum $cmd \$val\] }\n"
        if {$cmd eq "arc" || $cmd eq "arc_negative"} {
            append body "    if {\$idx == 3 || \$idx == 4} {\n"
            append body "        set val \[expr {\$val * 3.14159265358979323846 / 180.0}\]\n"
            append body "    }\n"
        } elseif {$cmd eq "rotate"} {
            append body "    if {\$idx == 0} {\n"
            append body "        set val \[expr {\$val * 3.14159265358979323846 / 180.0}\]\n"
            append body "    }\n"
        }
        append body "    lappend ffi_args \$type \$val\n"
        append body "    incr idx\n"
        append body "}\n"
        append body "gtk_ffi::call {*}\$ffi_args\n"

        proc $cmd {args} $body
    }

    # Manual Extensions for complex actions
    proc image_surface_create_from_png {filename} {
        variable cr
        variable surface_cache
        set img_surface [gtk_ffi::call cairo_image_surface_create_from_png pointer string $filename]
        set surface_cache $img_surface
        gtk_ffi::call cairo_set_source_surface void pointer $cr pointer $img_surface double 0.0 double 0.0
    }

    proc set_dash {args} {
        variable cr
        if {[llength $args] == 1} {
            set args [lindex $args 0]
        }
        set dash_list [lindex $args 0]
        set num_dashes [lindex $args 1]
        set offset [lindex $args 2]
        
        set dash_ptr [::gcl::doubleArray $dash_list]
        gtk_ffi::call cairo_set_dash void pointer $cr pointer $dash_ptr int $num_dashes double $offset
        ::gcl::free $dash_ptr
    }

    proc set_source_surface {args} {
        variable cr
        variable surface_cache
        set flat_args [concat {*}$args]
        set x 0.0
        set y 0.0
        if {[llength $flat_args] >= 2} {
            set x [lindex $flat_args 0]
            set y [lindex $flat_args 1]
        }
        if {[info exists surface_cache] && $surface_cache != 0} {
            gtk_ffi::call cairo_set_source_surface void pointer $cr pointer $surface_cache double $x double $y
        }
    }

    proc surface_destroy {} {
        variable surface_cache
        if {[info exists surface_cache] && $surface_cache != 0} {
            gtk_ffi::call cairo_surface_destroy void pointer $surface_cache
            set surface_cache 0
        }
    }

    proc pattern_create_linear {args} {
        variable pattern
        set flat [concat {*}$args]
        if {[llength $flat] == 1} { set flat [lindex $flat 0] }
        lassign $flat x0 y0 x1 y1
        set pattern [gtk_ffi::call cairo_pattern_create_linear pointer double $x0 double $y0 double $x1 double $y1]
    }

    proc pattern_create_radial {args} {
        variable pattern
        set flat [concat {*}$args]
        if {[llength $flat] == 1} { set flat [lindex $flat 0] }
        lassign $flat cx0 cy0 r0 cx1 cy1 r1
        set pattern [gtk_ffi::call cairo_pattern_create_radial pointer double $cx0 double $cy0 double $r0 double $cx1 double $cy1 double $r1]
    }

    proc pattern_add_color_stop_rgba {args} {
        variable pattern
        set flat [concat {*}$args]
        if {[llength $flat] == 1} { set flat [lindex $flat 0] }
        lassign $flat offset r g b alpha
        gtk_ffi::call cairo_pattern_add_color_stop_rgba void pointer $pattern double $offset double $r double $g double $b double $alpha
    }

    proc set_source {args} {
        variable cr
        variable pattern
        set src [lindex $args 0]
        if {$src eq "pattern"} {
            gtk_ffi::call cairo_set_source void pointer $cr pointer $pattern
        }
    }

    proc pattern_destroy {args} {
        variable pattern
        if {[info exists pattern] && $pattern != 0} {
            gtk_ffi::call cairo_pattern_destroy void pointer $pattern
            set pattern 0
        }
    }

    proc pattern_create_for_surface {args} {
        variable pattern
        variable surface_cache
        set pattern [gtk_ffi::call cairo_pattern_create_for_surface pointer pointer $surface_cache]
    }

    proc pattern_set_extend {args} {
        variable pattern
        set mode [lindex $args 0]
        set mode_val 0
        ::switch -exact -- $mode {
            "none" { set mode_val 0 }
            "repeat" { set mode_val 1 }
            "reflect" { set mode_val 2 }
            "pad" { set mode_val 3 }
            default { set mode_val $mode }
        }
        gtk_ffi::call cairo_pattern_set_extend void pointer $pattern int $mode_val
    }

    proc matrix_init_scale {args} {
        variable matrix
        if {$matrix == 0} {
            set matrix [gtk_ffi::malloc 48]
        }
        set flat [concat {*}$args]
        if {[llength $flat] == 1} { set flat [lindex $flat 0] }
        lassign $flat sx sy
        gtk_ffi::call cairo_matrix_init_scale void pointer $matrix double $sx double $sy
    }

    proc pattern_set_matrix {args} {
        variable pattern
        variable matrix
        if {$matrix != 0} {
            gtk_ffi::call cairo_pattern_set_matrix void pointer $pattern pointer $matrix
        }
    }

    # Query actions returning details back to Tcl
    proc image_surface_get_width {} {
        variable surface; variable results
        set w [gtk_ffi::call cairo_image_surface_get_width int pointer $surface]
        dict set results width $w
    }

    proc image_surface_get_height {} {
        variable surface; variable results
        set h [gtk_ffi::call cairo_image_surface_get_height int pointer $surface]
        dict set results height $h
    }

    proc image_surface_get_stride {} {
        variable surface; variable results
        set s [gtk_ffi::call cairo_image_surface_get_stride int pointer $surface]
        dict set results stride $s
    }
}

# --- Color and Gradient Helpers ---
namespace eval gcl {
    proc color_to_rgb {color} {
        set color [string trim $color]
        # Check if color is already a list of numbers
        if {[regexp {^[0-9\.\s\-]+$} $color]} {
            set lst [regexp -all -inline {\S+} $color]
            if {[llength $lst] == 3} {
                return [linsert $lst end 1.0]
            } elseif {[llength $lst] == 4} {
                return $lst
            }
        }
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
        if {$color eq "black"} { return {0.0 0.0 0.0 1.0} }
        if {$color eq "white"} { return {1.0 1.0 1.0 1.0} }
        return {0.5 0.5 0.5 1.0}
    }

    proc pixbuf_cairo_gradient {wid ptr args} {
        set alpha 1.0
        set primary "blue"
        set secondary "white"
        set direction 0 ;# degrees
        set radial {}
        set region {}

        foreach {opt val} $args {
            ::switch -exact -- $opt {
                "-alpha"     { set alpha $val }
                "-primary"   { set primary $val }
                "-secondary" { set secondary $val }
                "-direction" { set direction $val }
                "-radial"    { set radial $val }
                "-region"    { set region $val }
            }
        }

        # Resolve colors to RGB
        lassign [gcl::color_to_rgb $primary] pr pg pb
        lassign [gcl::color_to_rgb $secondary] sr sg sb

        set dsl ""
        if {[llength $radial] == 6} {
            lassign $radial cx0 cy0 r0 cx1 cy1 r1
            append dsl "
                set pat \[gtk_ffi::call cairo_pattern_create_radial pointer double $cx0 double $cy0 double $r0 double $cx1 double $cy1 double $r1\]
                gtk_ffi::call cairo_pattern_add_color_stop_rgba void pointer \$pat double 0.0 double $pr double $pg double $pb double $alpha
                gtk_ffi::call cairo_pattern_add_color_stop_rgba void pointer \$pat double 1.0 double $sr double $sg double $sb double $alpha
                gtk_ffi::call cairo_set_source void pointer \$cr pointer \$pat
                rectangle {[lindex $region 0] [lindex $region 1] [expr {[lindex $region 2] - [lindex $region 0]} ] [expr {[lindex $region 3] - [lindex $region 1]} ]}
                fill
                gtk_ffi::call cairo_pattern_destroy void pointer \$pat
            "
        } else {
            if {[llength $region] == 4} {
                lassign $region x0 y0 x1 y1
            } else {
                set x0 0; set y0 0
                set x1 [gtk_ffi::call gdk_pixbuf_get_width int pointer $ptr]
                set y1 [gtk_ffi::call gdk_pixbuf_get_height int pointer $ptr]
            }
            set rad [expr {$direction * 3.14159265 / 180.0}]
            set w [expr {$x1 - $x0}]
            set h [expr {$y1 - $y0}]
            set mid_x [expr {$x0 + $w / 2.0}]
            set mid_y [expr {$y0 + $h / 2.0}]
            set dist [expr {sqrt($w*$w + $h*$h) / 2.0}]
            set lx0 [expr {$mid_x - cos($rad) * $dist}]
            set ly0 [expr {$mid_y - sin($rad) * $dist}]
            set lx1 [expr {$mid_x + cos($rad) * $dist}]
            set ly1 [expr {$mid_y + sin($rad) * $dist}]

            append dsl "
                set pat \[gtk_ffi::call cairo_pattern_create_linear pointer double $lx0 double $ly0 double $lx1 double $ly1\]
                gtk_ffi::call cairo_pattern_add_color_stop_rgba void pointer \$pat double 0.0 double $pr double $pg double $pb double $alpha
                gtk_ffi::call cairo_pattern_add_color_stop_rgba void pointer \$pat double 1.0 double $sr double $sg double $sb double $alpha
                gtk_ffi::call cairo_set_source void pointer \$cr pointer \$pat
                rectangle {$x0 $y0 [expr {$x1 - $x0}] [expr {$y1 - $y0}]}
                fill
                gtk_ffi::call cairo_pattern_destroy void pointer \$pat
            "
        }
        $wid actions $dsl
    }
}

# --- Drawing Primitive Parsers ---
namespace eval gcl {
    proc pixbuf_primitive_line {wid args} {
        set color {0 0 0 1}
        set width 1
        set from {0 0}
        set to {0 0}
        set coords {}
        
        foreach {opt val} $args {
            ::switch -exact -- $opt {
                "-color"  { set color $val }
                "-width"  { set width $val }
                "-from"   { set from $val }
                "-to"     { set to $val }
                "-coords" { set coords $val }
            }
        }
        
        set dsl ""
        lassign [gcl::color_to_rgb $color] r g b a
        append dsl "set_source_rgba {$r $g $b $a}\n"
        append dsl "set_line_width $width\n"
        if {$coords ne ""} {
            append dsl "move_to {[lrange $coords 0 1]}\n"
            foreach {x y} [lrange $coords 2 end] {
                append dsl "line_to {$x $y}\n"
            }
        } else {
            append dsl "move_to {$from}\n"
            append dsl "line_to {$to}\n"
        }
        append dsl "stroke\n"
        $wid actions $dsl
    }

    proc pixbuf_primitive_rectangle {wid args} {
        set color {0 0 0 1}
        set fillColor {0 0 0 0}
        set fill 0
        set position {0 0}
        set size {10 10}
        set width 1
        set alpha 1.0

        foreach {opt val} $args {
            ::switch -exact -- $opt {
                "-color"     { set color $val }
                "-fillColor" { set fillColor $val }
                "-fill"      { set fill $val }
                "-position"  - "-xy" { set position $val }
                "-size"      { set size $val }
                "-width"     - "-lineWidth" { set width $val }
                "-alpha"     { set alpha $val }
            }
        }

        set dsl ""
        append dsl "rectangle {$position $size}\n"
        
        set has_alpha_arg 0
        foreach {opt val} $args {
            if {$opt eq "-alpha"} { set has_alpha_arg 1 }
        }
        
        if {$fill} {
            lassign [gcl::color_to_rgb $fillColor] r g b a
            if {$has_alpha_arg} { set a $alpha }
            append dsl "set_source_rgba {$r $g $b $a}\n"
            append dsl "fill\n"
        } else {
            lassign [gcl::color_to_rgb $color] r g b a
            if {$has_alpha_arg} { set a $alpha }
            append dsl "set_source_rgba {$r $g $b $a}\n"
            append dsl "set_line_width $width\n"
            append dsl "stroke\n"
        }
        $wid actions $dsl
    }

    proc pixbuf_primitive_text {wid args} {
        set text ""
        set color {0 0 0 1}
        set position {0 0}
        set font {Sans Normal 12}

        foreach {opt val} $args {
            ::switch -exact -- $opt {
                "-text"     { set text $val }
                "-color"    { set color $val }
                "-position" { set position $val }
                "-font"     { set font $val }
            }
        }

        set slant 0 ;# CAIRO_FONT_SLANT_NORMAL
        set weight 0 ;# CAIRO_FONT_WEIGHT_NORMAL
        set size 12
        set face "Sans"
        
        if {[llength $font] > 0} {
            set last [lindex $font end]
            if {[regexp {^[0-9]+$} $last]} {
                set size $last
                set styles [lrange $font 1 end-1]
                set face [lindex $font 0]
            } else {
                set styles [lrange $font 1 end]
                set face [lindex $font 0]
            }
            foreach style $styles {
                set s [string tolower $style]
                if {$s eq "italic"} {
                    set slant 1
                } elseif {$s eq "oblique"} {
                    set slant 2
                } elseif {$s eq "bold"} {
                    set weight 1
                }
            }
        }

        set dsl ""
        lassign [gcl::color_to_rgb $color] r g b a
        append dsl "set_source_rgba $r $g $b $a\n"
        append dsl "select_font_face {$face} $slant $weight\n"
        append dsl "set_font_size $size\n"
        lassign $position px py
        append dsl "move_to $px $py\n"
        append dsl "show_text {$text}\n"
        append dsl "stroke\n"
        $wid actions $dsl
    }

    # Register options, commands and descriptions for pixbuf
    set options(pixbuf) {
        -file           {special file string}
        -width          {special width int}
        -height         {special height int}
        -aspectRatio    {special aspectRatio bool}
        -hasAlpha       {special hasAlpha bool}
        -data           {special data string}
    }
    set commands(pixbuf) {
        pointer class geometry info copy scale resize save setPixel drawHistogram draw actions filter saturation gradient deskewAngle line rectangle text free delete destroy
    }

    set descriptions(pixbuf) "An image buffer for off-screen pixel and vector drawing operations, supporting custom filters, base64 data, and histogram generation."
    set descriptions(pixbuf,-file) "Path to an image file to load into the pixbuf."
    set descriptions(pixbuf,-width) "Requested width of the pixbuf."
    set descriptions(pixbuf,-height) "Requested height of the pixbuf."
    set descriptions(pixbuf,-aspectRatio) "Whether to preserve the aspect ratio when loading from a file at scale."
    set descriptions(pixbuf,-hasAlpha) "Whether the pixbuf has an alpha channel."
    set descriptions(pixbuf,-data) "Base64 encoded image data to populate the pixbuf."

    set descriptions(pixbuf,pointer) "Returns the raw pointer to the underlying GdkPixbuf."
    set descriptions(pixbuf,class) "Returns the class name 'pixbuf'."
    set descriptions(pixbuf,geometry) "Returns a list containing the width and height of the pixbuf."
    set descriptions(pixbuf,info) "Returns a dictionary containing properties of the pixbuf: width, height, hasAlpha, and bitsPerSample."
    set descriptions(pixbuf,copy) "Creates a duplicate copy of the pixbuf, returning a new pixbuf command name."
    set descriptions(pixbuf,scale) "Resizes the pixbuf to new width and height using simple bilinear scaling, returning a new pixbuf command name."
    set descriptions(pixbuf,resize) "Alias for scale subcommand."
    set descriptions(pixbuf,save) "Saves the pixbuf to a file. Arguments: filename ?format? (default format: 'png')."
    set descriptions(pixbuf,setPixel) "Sets the RGBA color of a single pixel at coords {x y}. Arguments: coords hex_color."
    set descriptions(pixbuf,drawHistogram) "Renders the color histogram of the pixbuf onto a target destination pixbuf. Arguments: dest_pixbuf."
    set descriptions(pixbuf,draw) "Executes a list of Cairo drawing commands on the pixbuf. Arguments: cairo_script."
    set descriptions(pixbuf,actions) "Alias for draw subcommand."
    set descriptions(pixbuf,filter) "Applies an image filter to the pixbuf. Arguments: filter_name ?filter_args?."
    set descriptions(pixbuf,saturation) "Adjusts the color saturation of the pixbuf. Arguments: double_saturation_factor."
    set descriptions(pixbuf,gradient) "Fills the pixbuf with a gradient. Arguments: ?gradient_options?."
    set descriptions(pixbuf,deskewAngle) "Calculates the deskew rotation angle of the document image in the pixbuf."
    set descriptions(pixbuf,line) "Draws a line on the pixbuf. Arguments: start_coords end_coords color ?width?."
    set descriptions(pixbuf,rectangle) "Draws a rectangle on the pixbuf. Arguments: coords size color ?fill? ?width?."
    set descriptions(pixbuf,text) "Draws text on the pixbuf. Arguments: text position font_descr color."
    set descriptions(pixbuf,free) "Frees the memory associated with the pixbuf and deletes the Tcl command."
    set descriptions(pixbuf,delete) "Alias for free subcommand."
    set descriptions(pixbuf,destroy) "Alias for free subcommand."
}

