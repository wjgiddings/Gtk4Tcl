# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

#REF: Gtk4Tcl.tcl
package provide Gtk4Tcl 1.2.4

# Require dependencies
set gcl_modulePath [file dirname [info script]]
set gcl_sharedLib [file join $gcl_modulePath "gtk4tcl[info sharedlibextension]"]
if {[file exists $gcl_sharedLib]} {
    load $gcl_sharedLib Gtk4tcl
} else {
    package require gtk4tcl 1.0
}
package require TclOO

# Source modules in the prescribed order
# Sourcing outside namespace eval to avoid nesting gcl::gcl
source [file join $gcl_modulePath Gtk4Tcl_Data.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Config.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Core.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Widgets.tcl]
source [file join $gcl_modulePath Gtk4Tcl_MultiPaned.tcl]
source [file join $gcl_modulePath Gtk4Tcl_DnD.tcl]
source [file join $gcl_modulePath Gtk4Tcl_List.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Builder.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Theme.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Profile.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Lint.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Debug.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Assistant.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Equalizer.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Webcam.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Waveform.tcl]
source [file join $gcl_modulePath Gtk4Tcl_FilmStrip.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Pixbuf.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Vector.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Cairo.tcl]
source [file join $gcl_modulePath Gtk4Tcl_GL.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Pango.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Text.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Table.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Shuttle.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Portal.tcl]
source [file join $gcl_modulePath Gtk4Tcl_Preferences.tcl]
# Auto-initialize on package load
gcl::init

# --- End of File ---
