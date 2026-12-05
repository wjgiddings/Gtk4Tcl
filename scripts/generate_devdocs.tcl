#!/usr/bin/env tclsh
# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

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
