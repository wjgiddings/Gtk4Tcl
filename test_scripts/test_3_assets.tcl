#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

namespace eval gcl {
    variable assetsPath [dict create pictures "~/pictures"]
}

proc gcl::assets {args} {
    set len [llength $args]
    
    # 1. No arguments: return the full dictionary
    if {$len == 0} {
        return $::gcl::assetsPath
    }
    
    set cmd [lindex $args 0]
    
    # 2. "set" command: update the dictionary
    if {$cmd eq "set"} {
        foreach {key value} [lrange $args 1 end] {
            dict set ::gcl::assetsPath $key $value
        }
        return $::gcl::assetsPath
    }
    
    # 3. Path Resolution: [gcl::assets key filename]
    # If two args are provided and the first is a known key, join them.
    if {$len == 2 && [dict exists $::gcl::assetsPath $cmd]} {
        set base [dict get $::gcl::assetsPath $cmd]
        set filename [lindex $args 1]
        return [file join $base $filename]
    }
    
    # 4. Known key lookup: [gcl::assets key]
    if {$len == 1 && [dict exists $::gcl::assetsPath $cmd]} {
        return [dict get $::gcl::assetsPath $cmd]
    }
    
    return -code error "Invalid asset call: $args"
}

# --- Testing ---
gcl::assets set video "~/video"

# Returns full path: ~/video/clip.mp4
puts "Resolved Path: [gcl::assets video clip.mp4]"

# Returns base path: ~/video
puts "Base Path: [gcl::assets video]"

# FINALIZATION & PREVIEW:
# Added logic to detect a two-argument call where the first arg is a key. 
# It uses 'file join' to safely construct the path between the stored 
# directory and the provided filename.
