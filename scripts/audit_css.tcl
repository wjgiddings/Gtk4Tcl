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

set demos [glob -nocomplain demos/widgets/*.tcl demos/commands/*.tcl demos/integration/*.tcl Gtk4Tcl_Dashboard.tcl]
set out [open "scratch/css_audit.log" w]

foreach d $demos {
    puts "Auditing $d..."
    puts $out "--- $d ---"
    flush $out
    # Run for 2 seconds and capture stderr
    catch {exec timeout 2s env TCLLIBPATH=. tclsh $d 2> "scratch/tmp_css.log"}
    set f [open "scratch/tmp_css.log" r]
    puts $out [read $f]
    close $f
}
close $out
puts "Audit complete. Results in scratch/css_audit.log"
