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

# Developer Documentation Generator using Doxygen
set project_dir "/home/wjgiddings/Gtk4Tcl"
set build_dir "$project_dir/build/doc_src"
set out_dir "$project_dir/devdocs"

file delete -force $build_dir
file mkdir $build_dir
file mkdir $out_dir

puts "Preparing source files for Doxygen..."
foreach f [glob -nocomplain $project_dir/src/*] {
    set tail [file tail $f]
    if {[file extension $f] eq ".tcl"} {
        set fp [open $f r]
        set content [read $fp]
        close $fp
        
        # Transform Tcl procs to C-like functions for Doxygen
        regsub -all {proc\s+([\w:]+)\s+\{([^\}]*)\}} $content {void \1(\2)} content
        # Transform Tcl comments to C comments to avoid preprocessor confusion
        regsub -all {(^|\n)\s*#} $content {\1//} content
        
        set out [open [file join $build_dir $tail] w]
        puts $out $content
        close $out
    } else {
        file copy -force $f [file join $build_dir $tail]
    }
}

puts "Generating Developer documentation using Doxygen..."
if {[catch {exec doxygen $project_dir/Doxyfile} msg]} {
    puts "Doxygen warning/error: $msg"
}
puts "Developer documentation generated in devdocs/"
