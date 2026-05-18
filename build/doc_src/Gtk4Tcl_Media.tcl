// Gtk4Tcl - A modern GTK4 bridge for Tcl.
// Copyright 2026 William Giddings <gtk4tcl@gmail.com>
// 
// This program is free software; you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation; either version 3 of the License, or
// (at your option) any later version.
// 
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
// 
// You should have received a copy of the GNU General Public License
// along with this program; if not, write to the Free Software
// Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
// MA 02110-1301, USA.
//REF: Gtk4Tcl_Media.tcl
// Modular Multimedia extension for Gtk4Tcl
puts "LOADING MEDIA MODULE FROM: [info script]"

namespace eval gcl {
// --- Video Widget Constructor ---
    void video(args) { 
        set ptr [gtk_ffi::call gtk_video_new pointer]
        set cmd [gcl::new_id vid]
        gcl::create_widget_command $cmd $ptr video
        $cmd configure {*}$args
        return $cmd 
    }
// --- Audio Widget Constructor ---
// In GTK4, audio is often handled by GtkVideo without a display
    void audio(args) { 
        set ptr [gtk_ffi::call gtk_video_new pointer]
        set cmd [gcl::new_id aud]
        gcl::create_widget_command $cmd $ptr audio
        $cmd configure {*}$args
        return $cmd 
    }
}

