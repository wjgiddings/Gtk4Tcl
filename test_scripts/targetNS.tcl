#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

expr 4+2


namespace eval TargetNamespace {}
proc TargetNamespace::hello {} { puts "Hello, World!" }
variable TargetNamespace::data 120


# Example: Logic to capture the 'memory' version of a namespace
proc capture_namespace_state {ns} {
    set output "# Reconstructed state of $ns\n"
    append output "namespace eval $ns \{\n"
    
    # Capture Variables
    foreach var [info vars ${ns}::*] {
        if {[info exists $var]} {
            set localName [namespace tail $var]
            append output "    variable $localName {[set $var]}\n"
        }
    }
    
    # Capture Procedures
    foreach prc [info procs ${ns}::*] {
        set args [info args $prc]
        set body [info body $prc]
        set localName [namespace tail $prc]
        append output "    proc $localName {$args} {$body}\n"
    }
    
    append output "\}"
    return $output
}

# 1. Capture state
set scriptState [capture_namespace_state "::TargetNamespace"]

# 2. Modify memory (Delete the namespace)
namespace delete ::TargetNamespace

# 3. Return the captured "active" script
puts "--- Captured Script from Memory ---"
puts $scriptState
puts "-----------------------------------"

# FINALIZATION & PREVIEW
puts "\nNamespace deleted. Script contents preserved in 'scriptState' variable."
