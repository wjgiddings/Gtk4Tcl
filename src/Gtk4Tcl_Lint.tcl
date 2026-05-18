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

namespace eval gcl {
    # --- Stage 8.2: Developer Experience (DX) Tools ---
    
    ## @brief Pre-flight check for system dependencies and script syntax.
    proc lint {{script_path ""}} {
        puts "--- Gtk4Tcl Pre-flight Lint ---"
        set errors 0
        
        # 1. Check Libraries
        set status [catch {exec pkg-config --exists gtk4} err]
        if {$status == 0} {
            puts "\[OK\] GTK4 Core found ([exec pkg-config --modversion gtk4])"
        } else {
            puts "\[ERROR\] GTK4 Core NOT FOUND via pkg-config"
            incr errors
        }
        
        set status [catch {exec pkg-config --exists libadwaita-1} err]
        if {$status == 0} {
            puts "\[OK\] LibAdwaita found ([exec pkg-config --modversion libadwaita-1])"
        } else {
            puts "\[INFO\] LibAdwaita not found (Optional)"
        }
        
        # 2. Check FFI Library
        set libpath [file join $::gcl::project_root src gtk4tcl.so]
        if {[file exists $libpath]} {
            puts "\[OK\] Gtk4Tcl FFI binary found: $libpath"
        } else {
            puts "\[ERROR\] Gtk4Tcl FFI binary MISSING: $libpath"
            incr errors
        }
        
        # 3. Script Syntax Check (if provided)
        if {$script_path ne ""} {
            if {![file exists $script_path]} {
                puts "\[ERROR\] Script not found: $script_path"
                incr errors
            } else {
                set si [interp create]
                # Setup interp with enough mocks to parse gcl scripts without full execution
                $si eval { 
                    namespace eval gcl { 
                        proc init {args} {} 
                        proc widget {args} {}
                        proc box {args} { return "box" }
                        proc vBox {args} { return "box" }
                        proc hBox {args} { return "box" }
                        proc window {args} { return "win" }
                        proc label {args} { return "lbl" }
                        proc button {args} { return "btn" }
                        proc text {args} { return "txt" }
                        proc sourceView {args} { return "src" }
                        proc webView {args} { return "web" }
                        proc canvas {args} { return "cnv" }
                        proc video {args} { return "vid" }
                        proc audio {args} { return "aud" }
                        proc scrolledWindow {args} { return "scr" }
                        proc overlay {args} { return "ovl" }
                        proc stack {args} { return "stk" }
                        proc stackSwitcher {args} { return "sts" }
                        proc flowBox {args} { return "flw" }
                        proc listBox {args} { return "lst" }
                        proc grid {args} { return "grd" }
                        proc notebook {args} { return "nbk" }
                        proc progressBar {args} { return "prg" }
                        proc treeExpander {args} { return "exp" }
                        proc columnView {args} { return "clv" }
                        proc listStore {args} { return "lst" }
                        proc selectionModel {args} { return "sel" }
                        proc treeListModel {args} { return "tre" }
                    }
                    proc package {args} {} 
                    rename source _source
                    proc source {args} { return "" }
                    proc unknown {args} { return "" }
                }
                if {[catch {$si eval [list _source $script_path]} err]} {
                    puts "\[WARNING\] Syntax Check: $err"
                } else {
                    puts "\[OK\] Script syntax verified"
                }
                interp delete $si
            }
        }
        # 4. Property Validation
        puts "\[INFO\] Validating widget properties against FFI mappings..."
        if {[info commands ::gtk_ffi::has_property] ne ""} {
            # Ensure GTK is initialized (safe to call multiple times)
            catch {gtk_ffi::call gtk_init void}
            set prop_errors 0
            foreach widget [array names ::gcl::options] {
                # Skip abstract or complex widgets that require specific arguments or environment
                if {[lsearch -exact {common window dialog listStore filterListModel sortListModel customFilter customSorter multiSorter nativeStringSorter selectionModel treeListModel popover popoverMenu fileDialog colorDialog printOperation dropTarget dropTargetAsync dragSource menu menuItem menuBar glArea textTag textMark sourceView webView comboBox dropDown menuButton video audio canvas emojiChooser shortcutsWindow} $widget] != -1} { continue }
                
                if {[catch {set cmd [gcl::$widget]} err]} {
                    # Skip if it can't be instantiated without arguments
                    continue
                }
                puts "\[DEBUG\] Checking widget: $widget"
                if {[catch {set ptr [$cmd pointer]} err]} {
                    $cmd destroy
                    continue
                }
                
                foreach {opt def} $::gcl::options($widget) {
                    set opt_type [lindex $def 0]
                    if {$opt_type eq "property"} {
                        set prop_name [lindex $def 1]
                        if {![gtk_ffi::has_property $ptr $prop_name]} {
                            puts "\[ERROR\] Widget '$widget' mapped to non-existent property: $prop_name ($opt)"
                            incr prop_errors
                        }
                    }
                }
                $cmd destroy
            }
            if {$prop_errors == 0} {
                puts "\[OK\] All tested widget properties validated against FFI."
            } else {
                incr errors $prop_errors
            }
        } else {
            puts "\[WARNING\] gtk_ffi::has_property missing. Run 'make' to update FFI."
        }
        
        puts "--------------------------------"
        if {$errors == 0} {
            puts "System is ready for Gtk4Tcl development."
            return 1
        } else {
            puts "Found $errors issues. Please resolve before proceeding."
            return 0
        }
    }
}
