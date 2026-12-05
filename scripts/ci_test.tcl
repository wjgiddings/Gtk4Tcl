#!/usr/bin/tclsh
# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl CI Test Suite

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

puts "--- Gtk4Tcl CI Test Suite ---"

# 1. Run System Lint
if {![gcl::lint]} {
    puts "FAIL: System lint failed."
    exit 1
}

# 2. Check all core scripts syntax
set core_files [glob -nocomplain src/*.tcl]
foreach f $core_files {
    if {[string match "*stripped*" $f] || [string match "*bak*" $f]} continue
    puts "Linting core module: [file tail $f]"
    if {![gcl::lint $f]} {
        puts "FAIL: Syntax error in [file tail $f]"
        exit 1
    }
}

# 3. Smoke test for select demos (syntax only)
set demo_files [glob -nocomplain demos/*.tcl]
foreach f $demo_files {
    puts "Syntax check for demo: [file tail $f]"
    if {![gcl::lint $f]} {
        puts "FAIL: Syntax error in demo [file tail $f]"
        exit 1
    }
}

puts "\nSUCCESS: All CI smoke tests passed."
exit 0
