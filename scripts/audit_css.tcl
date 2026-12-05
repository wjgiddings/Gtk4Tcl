#!/usr/bin/tclsh
# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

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
