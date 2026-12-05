# Gtk4Tcl_Pango.tcl - Pango layout bindings for Gtk4Tcl

namespace eval gcl {
    namespace eval pango {
        # Create a Pango layout from a Cairo context
        proc cairo_create_layout {cr} {
            return [gtk_ffi::call pango_cairo_create_layout pointer pointer $cr]
        }

        # Create a Pango layout from a GTK widget
        proc widget_create_layout {widget text} {
            set ptr [gcl::get_ptr $widget]
            return [gtk_ffi::call gtk_widget_create_pango_layout pointer pointer $ptr string $text]
        }

        proc layout_set_markup {layout markup {length -1}} {
            gtk_ffi::call pango_layout_set_markup void pointer $layout string $markup int $length
        }

        proc layout_get_size {layout} {
            set w_ptr [gcl::malloc 4]
            set h_ptr [gcl::malloc 4]
            gtk_ffi::call pango_layout_get_size void pointer $layout pointer $w_ptr pointer $h_ptr
            set w [gtk_ffi::peek $w_ptr 0 int]
            set h [gtk_ffi::peek $h_ptr 0 int]
            gcl::free $w_ptr
            gcl::free $h_ptr
            return [list $w $h]
        }

        proc layout_get_pixel_size {layout} {
            set w_ptr [gcl::malloc 4]
            set h_ptr [gcl::malloc 4]
            gtk_ffi::call pango_layout_get_pixel_size void pointer $layout pointer $w_ptr pointer $h_ptr
            set w [gtk_ffi::peek $w_ptr 0 int]
            set h [gtk_ffi::peek $h_ptr 0 int]
            gcl::free $w_ptr
            gcl::free $h_ptr
            return [list $w $h]
        }

        proc layout_set_wrap {layout wrap_mode} {
            # PangoWrapMode: PANGO_WRAP_WORD=0, PANGO_WRAP_CHAR=1, PANGO_WRAP_WORD_CHAR=2
            gtk_ffi::call pango_layout_set_wrap void pointer $layout int $wrap_mode
        }

        proc layout_set_indent {layout indent} {
            gtk_ffi::call pango_layout_set_indent void pointer $layout int $indent
        }

        proc layout_set_spacing {layout spacing} {
            gtk_ffi::call pango_layout_set_spacing void pointer $layout int $spacing
        }

        # Creates a PangoTabArray pointer from a list of positions
        proc tab_array_new {positions {unit "pixels"}} {
            set size [llength $positions]
            set is_pixels [expr {$unit eq "pixels" ? 1 : 0}]
            set array_ptr [gtk_ffi::call pango_tab_array_new pointer int $size bool $is_pixels]
            set idx 0
            foreach pos $positions {
                gtk_ffi::call pango_tab_array_set_tab void pointer $array_ptr int $idx int 0 int $pos
                incr idx
            }
            return $array_ptr
        }

        # Frees the tab array
        proc tab_array_free {array_ptr} {
            if {$array_ptr != 0} {
                gtk_ffi::call pango_tab_array_free void pointer $array_ptr
            }
        }
    }
}
