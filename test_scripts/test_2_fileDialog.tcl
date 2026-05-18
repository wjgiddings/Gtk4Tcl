## test_2_fileDialog.tcl
# ~~~~~~~~~~~~~~~
#  Gtk4Tcl
# ~~~~~~~~~~~~~~~
#  
#  This package/script provides...
# ~~~~~~~~~~~~~~~
#  Version 1.0
# ~~~~~~~~~~~~~~~
#  Copyright 2020-2026 Dr William J Giddings <wjgiddings@gmail.com>
#  
#  This program is free software; you can redistribute it and/or modify
#  it under the terms of the GNU General Public License as published by
#  the Free Software Foundation; either version 2 of the License, or
#  (at your option) any later version.
#  
#  This program is distributed in the hope that it will be useful,
#  but WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#  GNU General Public License for more details.
#  
#  You should have received a copy of the GNU General Public License
#  along with this program; if not, write to the Free Software
#  Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
#  MA 02110-1301, USA.
#  
#  
 
#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

package require Gtk4Tcl

set win [gcl::window -title "Modern File Dialog" -width 400 -height 200]
$win show


set fd [gcl::fileDialog \
	-title "Select a File to Open" \
		-acceptLabel "Open File" \
		-fileFilters {"Text Files" {*.txt} "Markdown" {*.md} "HTML" {*.html *.htm} "Flat ODT" {*.fodt} "All Files" {*} }]

puts $fd
