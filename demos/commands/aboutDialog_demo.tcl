#!/usr/bin/tclsh

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::aboutDialog \
	  -width 500 -height 500 \
      -programName "Gtk4Tcl" \
      -artists { "Artie Stick" "G. Rafic" } \
      -authors { "William Giddings" "AI Assistant" } \
      -translatorCredits "Translated by the community" \
      -comments "A modern Tcl extension for GTK4 using FFI." \
      -copyright "Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>" \
      -documenters { "Doc McStuffins" "Wiki Editor" } \
      -license "Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.\n\nTHE SOFTWARE IS PROVIDED \"AS IS\" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE." \
      -version "0.1.0" \
      -website "https://github.com/wjgiddings/Gtk4Tcl" \
      -websiteLabel "Gtk4Tcl Home" \
      -logo [gcl::assets pictures Gtk4Tcl_logo.png] \
      -systemInformation "This library aims to be a spiritual successor to Gcl." \
      -wrapLicense 1]

$win present

gcl::mainLoop
