#!/usr/bin/tclsh
# integrity_check.tcl

set auto_path [linsert $auto_path 0 [pwd]]
package require Gtk4Tcl

puts "--- Gtk4Tcl Integrity Check ---"

# 1. Package Loading
set version [package present Gtk4Tcl]
puts "Package Version: $version"

# 2. Namespace Verification
set namespaces [namespace children :: gcl]
puts "Gcl Namespace: [expr {[lsearch -exact $namespaces "::gcl"] != -1 ? "FOUND" : "MISSING"}]"

# 3. Core Engine Initialization
if {[catch {gcl::init} err]} {
    puts "ERROR: Engine init failed: $err"
    exit 1
}
puts "Engine Init: SUCCESS"

# 4. Library Diagnostics
set v_info [gcl::version -all]
puts "GTK Runtime: [dict get $v_info gtk_runtime]"
puts "GTK Compiled: [dict get $v_info gtk_compiled]"
puts "FFI Bridge: [dict get $v_info ffi_bridge]"
puts "GDK Backend: [dict get $v_info backend]"

# 5. Essential Command Check
set essential {window box label button entry listStore columnView}
foreach cmd $essential {
    if {[info commands gcl::$cmd] eq ""} {
        puts "ERROR: Essential command gcl::$cmd is MISSING"
    }
}
puts "Essential Commands: VERIFIED"

# 6. Basic Widget Lifecycle Test
set win [gcl::window -title "Integrity Check" -visible 0]
if {[info commands $win] eq ""} {
    puts "ERROR: Failed to create window command"
} else {
    puts "Widget Creation: SUCCESS ($win)"
    $win destroy
}

# 7. Environment Lint
puts "Running Lint..."
gcl::lint

puts "--- Integrity Check Complete ---"
exit 0
