# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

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
        } elseif {[info commands ::gtk_ffi::version] ne "" && ![catch {set vinfo [gtk_ffi::version]}]} {
            puts "\[OK\] GTK4 Core found ([dict get $vinfo gtk_runtime])"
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
        set libname "gtk4tcl[info sharedlibextension]"
        set libpath [file join $::gcl::project_root src $libname]
        if {![file exists $libpath]} {
            set libpath [file join $::gcl::project_root $libname]
        }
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
                        proc _treeListModel {args} { return "tre" }
                        proc tree {args} { return "tre" }
                        proc managedTree {args} { return "tre" }
                        proc timer {args} { return "timer" }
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
            set skip_widgets {common window dialog listStore filterListModel sortListModel customFilter customSorter multiSorter nativeStringSorter selectionModel treeListModel _treeListModel tree managedTree popover popoverMenu fileDialog colorDialog printOperation dropTarget dropTargetAsync dragSource menu menuItem menuBar glArea textTag textMark sourceView sourceMap webView comboBox dropDown menuButton video audio canvas emojiChooser shortcutsWindow shortcutsSection shortcutsGroup shortcutsShortcut timer}
            if {$::tcl_platform(platform) eq "windows"} {
                lappend skip_widgets terminal webcam waveform filmStrip
            }
            foreach widget [array names ::gcl::options] {
                # Skip abstract or complex widgets that require specific arguments or environment
                if {[lsearch -exact $skip_widgets $widget] != -1} { continue }
                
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
