set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

# Try to load GdkPixbuf functions
# gdk_pixbuf_new_from_file (const char *filename, GError **error)
# gdk_pixbuf_get_pixels (const GdkPixbuf *pixbuf)
# gdk_pixbuf_get_width (const GdkPixbuf *pixbuf)
# gdk_pixbuf_get_height (const GdkPixbuf *pixbuf)
# gdk_pixbuf_get_n_channels (const GdkPixbuf *pixbuf)
# gdk_pixbuf_get_has_alpha (const GdkPixbuf *pixbuf)
# gdk_pixbuf_get_rowstride (const GdkPixbuf *pixbuf)

set filename [file normalize [file join /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos/tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson06/Data/NeHe.bmp]]
if {![file exists $filename]} {
    puts "Cannot find NeHe.bmp at $filename"
    exit 1
}

puts "Loading $filename"

set errPtr [gcl::malloc 8]
gcl::poke $errPtr 0 pointer 0

set pixbuf [gtk_ffi::call gdk_pixbuf_new_from_file pointer string $filename pointer $errPtr]

if {$pixbuf == 0} {
    puts "Failed to load pixbuf!"
    set err [gcl::peek $errPtr 0 pointer]
    if {$err != 0} {
        puts "Error: $err"
    }
    exit 1
}

set w [gtk_ffi::call gdk_pixbuf_get_width int pointer $pixbuf]
set h [gtk_ffi::call gdk_pixbuf_get_height int pointer $pixbuf]
set c [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $pixbuf]
set rs [gtk_ffi::call gdk_pixbuf_get_rowstride int pointer $pixbuf]
set pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $pixbuf]

puts "Pixbuf loaded: $w x $h, $c channels, rowstride $rs, pixels at $pixels"

# Check first pixel
set r [gcl::peek $pixels 0 uchar]
set g [gcl::peek $pixels 1 uchar]
set b [gcl::peek $pixels 2 uchar]
puts "First pixel: R=$r G=$g B=$b"

exit 0
