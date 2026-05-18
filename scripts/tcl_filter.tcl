#!/usr/bin/env tclsh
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

# Tcl to C-like filter for Doxygen
set content [read stdin]
# Convert: proc name {args} { ... } 
# To: void name(args) { ... }
# Handle namespace separators :: by replacing with __ or just leaving them if Doxygen handles it
regsub -all {proc\s+([\w:]+)\s+\{([^\}]*)\}} $content {void \1(\2)} content
# Convert Tcl comments ## to /** and # to *
# This is a bit tricky for a simple regex. 
# Let's just output the modified content.
puts $content
