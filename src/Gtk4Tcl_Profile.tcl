# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_Profile.tcl - Performance Profiling and Memory Monitoring
namespace eval gcl::profile {
    variable object_history {}
    variable max_history 100
    variable poll_interval 1000 ;# ms
    variable active_allocs [dict create]
    variable leak_check_enabled 0
    variable monitor_after_id ""

    ## @brief Gathers statistics about active FFI objects
    proc stats {} {
        set counts [dict create]
        set total 0
        
        # Access gcl namespace variable directly
        foreach {ptr cmd} [array get ::gcl::ptr_to_cmd] {
            if {[catch {$cmd type} type]} {
                set type "unknown"
            }
            dict incr counts $type
            incr total
        }
        
        return [list total $total types $counts]
    }
    
    ## @brief Returns process memory usage in KB
    proc memory_usage {} {
        if {[gcl::is_windows]} {
            if {[info commands ::gtk_ffi::memory_kb] ne ""} {
                return [gtk_ffi::memory_kb]
            }
            return 0
        }
        if {[file exists "/proc/self/statm"]} {
            if {[catch {
                set f [open "/proc/self/statm" r]
                set data [read $f]
                close $f
                # First index is total program size in pages
                set pages [lindex $data 0]
                # Page size is typically 4KB
                return [expr {$pages * 4}] 
            } err]} {
                return 0
            }
        }
        return 0
    }
    
    ## @brief Tracks a manual allocation
    proc track_malloc {ptr size tag} {
        variable active_allocs
        dict set active_allocs $ptr [list size $size tag $tag time [clock milliseconds]]
    }
    
    ## @brief Tracks a manual free
    proc track_free {ptr} {
        variable active_allocs
        dict unset active_allocs $ptr
    }

    ## @brief Returns current allocation stats
    proc alloc_stats {} {
        variable active_allocs
        set total_size 0
        set count 0
        dict for {ptr info} $active_allocs {
            incr total_size [dict get $info size]
            incr count
        }
        return [list count $count total_size $total_size]
    }

    ## @brief Periodic monitor task
    proc _monitor {} {
        variable leak_check_enabled
        variable monitor_after_id
        variable poll_interval
        
        if {!$leak_check_enabled} return
        
        snapshot
        set monitor_after_id [after $poll_interval [namespace code _monitor]]
    }

    ## @brief Takes a snapshot of current state for history
    proc snapshot {} {
        variable object_history
        variable max_history
        
        set s [stats]
        set mem [memory_usage]
        set alloc [alloc_stats]
        
        set entry [dict create \
            timestamp [clock milliseconds] \
            memory_kb $mem \
            widget_count [dict get $s total] \
            widget_types [dict get $s types] \
            alloc_count [dict get $alloc count] \
            alloc_size [dict get $alloc total_size] \
        ]
        
        lappend object_history $entry
        if {[llength $object_history] > $max_history} {
            set object_history [lrange $object_history 1 end]
        }
    }

    ## @brief Starts the background monitor
    proc start_monitor {{interval 1000}} {
        variable leak_check_enabled
        variable poll_interval
        set poll_interval $interval
        set leak_check_enabled 1
        _monitor
    }

    ## @brief Stops the background monitor
    proc stop_monitor {} {
        variable leak_check_enabled
        variable monitor_after_id
        set leak_check_enabled 0
        after cancel $monitor_after_id
    }
    
    ## @brief Returns the gathered history
    proc get_history {} {
        variable object_history
        return $object_history
    }
}

# --- Wrap Core Malloc/Free ---
namespace eval gcl {
    ## @brief Wrapped malloc with tracking
    proc malloc {size {tag "untagged"}} {
        set ptr [gtk_ffi::malloc $size]
        gcl::profile::track_malloc $ptr $size $tag
        return $ptr
    }

    ## @brief Wrapped free with tracking
    proc free {ptr} {
        gcl::profile::track_free $ptr
        gtk_ffi::free $ptr
    }
}
