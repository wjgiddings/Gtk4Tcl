#!/usr/bin/tclsh
# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright 2026 William Giddings <gtk4tcl@gmail.com>
# 
# This program is free software; you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation; either version 3 of the License, or
# (at your option) any later version.
# 
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# 
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
# MA 02110-1301, USA.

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
