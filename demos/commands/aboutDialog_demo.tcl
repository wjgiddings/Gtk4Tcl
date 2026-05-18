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
      -copyright "Copyright 2026 William Giddings" \
      -documenters { "Doc McStuffins" "Wiki Editor" } \
      -license "GPL v3 or later" \
      -version "0.1.0" \
      -website "https://github.com/wjgiddings/Gtk4Tcl" \
      -websiteLabel "Gtk4Tcl Home" \
      -logo [gcl::assets pictures Gtk4Tcl_logo.png] \
      -information "This library aims to be a spiritual successor to Gcl."]

$win present

gcl::mainLoop
