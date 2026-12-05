# Gtk4Tcl_Cairo.tcl - Cairo bindings for Gtk4Tcl

namespace eval gcl {
    namespace eval cairo {
        proc pdf_surface_create {filename width height} {
            return [gtk_ffi::call cairo_pdf_surface_create pointer string $filename double $width double $height]
        }

        proc create {surface} {
            return [gtk_ffi::call cairo_create pointer pointer $surface]
        }

        proc show_page {cr} {
            gtk_ffi::call cairo_show_page void pointer $cr
        }

        proc destroy {cr} {
            gtk_ffi::call cairo_destroy void pointer $cr
        }

        proc surface_destroy {surface} {
            gtk_ffi::call cairo_surface_destroy void pointer $surface
        }
    }
}
