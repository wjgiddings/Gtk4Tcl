# Gtk4Tcl_MultiPaned.tcl
# Composite widget providing an arbitrary number of resizable panes
# backed by an iterative chain of nested GtkPaned widgets.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>

namespace eval gcl {

    # Per-instance state array keyed by "$ptr,<field>"
    variable multiPaned_state

    # --------------------------------------------------------------------------
    # multiPaned
    # --------------------------------------------------------------------------
    # @brief Creates a multi-pane container widget supporting N resizable panes.
    # @details Backed by a root GtkBox containing either:
    #   - 0 children: empty container
    #   - 1 child: the single child directly (no GtkPaned)
    #   - N >= 2 children: N-1 iteratively nested GtkPaned widgets
    # --------------------------------------------------------------------------
    proc multiPaned {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} {
            return [introspect multiPaned {*}$args]
        }

        # Create root GtkBox container (horizontal, hexpand/vexpand controlled by opts)
        set root_ptr [gtk_ffi::call gtk_box_new pointer int 0 int 0]
        set cmd [new_id mpan]
        create_widget_command $cmd $root_ptr multiPaned

        set nptr [gcl::normalize_ptr $root_ptr]
        variable multiPaned_state
        set multiPaned_state($nptr,orientation)      "horizontal"
        set multiPaned_state($nptr,children)         {}
        set multiPaned_state($nptr,paneds)           {}
        set multiPaned_state($nptr,positions)        {}
        set multiPaned_state($nptr,proportions)      {}
        set multiPaned_state($nptr,shrinkChildren)   0
        set multiPaned_state($nptr,resizeMode)       "last"
        set multiPaned_state($nptr,wideHandle)       0
        set multiPaned_state($nptr,onPositionChanged) ""
        set multiPaned_state($nptr,shrinkOverrides)  {}
        set multiPaned_state($nptr,resizeOverrides)  {}

        # Apply constructor options
        if {[llength $args] > 0} {
            $cmd configure {*}$args
        } else {
            gtk_ffi::call gtk_widget_set_hexpand void pointer $root_ptr bool 1
            gtk_ffi::call gtk_widget_set_vexpand void pointer $root_ptr bool 1
        }

        return $cmd
    }

    # --------------------------------------------------------------------------
    # _multiPaned_rebuild
    # --------------------------------------------------------------------------
    # Rebuilds the internal GtkPaned chain iteratively from the last child backwards.
    proc _multiPaned_rebuild {ptr} {
        variable multiPaned_state
        set nptr [gcl::normalize_ptr $ptr]
        if {![info exists multiPaned_state($nptr,children)]} { return }

        set children    $multiPaned_state($nptr,children)
        set old_paneds  $multiPaned_state($nptr,paneds)
        set orient_str  $multiPaned_state($nptr,orientation)
        set shrink      $multiPaned_state($nptr,shrinkChildren)
        set resize_mode $multiPaned_state($nptr,resizeMode)
        set wide        $multiPaned_state($nptr,wideHandle)
        set on_pos      $multiPaned_state($nptr,onPositionChanged)
        set shrink_ov   $multiPaned_state($nptr,shrinkOverrides)
        set resize_ov   $multiPaned_state($nptr,resizeOverrides)

        set orient_int [expr {$orient_str eq "vertical" ? 1 : 0}]

        # 1. Detach everything from old paned chain so children are not destroyed
        foreach p $old_paneds {
            if {[gtk_ffi::is_valid_gobject $p]} {
                catch { gtk_ffi::call gtk_paned_set_start_child void pointer $p pointer 0 }
                catch { gtk_ffi::call gtk_paned_set_end_child   void pointer $p pointer 0 }
            }
        }

        # 2. Remove current direct child of the root GtkBox
        set first [gtk_ffi::call gtk_widget_get_first_child pointer pointer $ptr]
        while {$first != 0 && $first ne "0x0" && $first ne "0x0000000000000000"} {
            set next [gtk_ffi::call gtk_widget_get_next_sibling pointer pointer $first]
            gtk_ffi::call gtk_box_remove void pointer $ptr pointer $first
            set first $next
        }

        # 3. Release old internal GtkPaned widgets
        foreach p $old_paneds {
            if {[gtk_ffi::is_valid_gobject $p]} {
                catch { gtk_ffi::call g_object_unref void pointer $p }
            }
        }

        # Clear paneds list
        set multiPaned_state($nptr,paneds) {}

        set n [llength $children]
        if {$n == 0} {
            return
        }

        if {$n == 1} {
            set cptr [gcl::get_ptr [lindex $children 0]]
            if {$cptr != 0} {
                gtk_ffi::call gtk_widget_set_hexpand void pointer $cptr bool 1
                gtk_ffi::call gtk_widget_set_vexpand void pointer $cptr bool 1
                gtk_ffi::call gtk_box_append void pointer $ptr pointer $cptr
            }
            return
        }

        # 4. N >= 2: Build N-1 nested GtkPaned widgets iteratively from end backwards
        set paneds_rev {}
        set current_ptr [gcl::get_ptr [lindex $children end]]

        # Compute middle divider index for resizeMode "middle"
        set mid_idx [expr {($n - 1) / 2}]

        for {set i [expr {$n - 2}]} {$i >= 0} {incr i -1} {
            set start_ptr [gcl::get_ptr [lindex $children $i]]
            set paned_ptr [gtk_ffi::call gtk_paned_new pointer int $orient_int]
            gtk_ffi::call g_object_ref_sink pointer pointer $paned_ptr

            gtk_ffi::call gtk_paned_set_start_child void pointer $paned_ptr pointer $start_ptr
            gtk_ffi::call gtk_paned_set_end_child   void pointer $paned_ptr pointer $current_ptr

            # Wide handle
            gtk_ffi::call gtk_paned_set_wide_handle void pointer $paned_ptr bool $wide

            # Shrink flags (respect per-child override if present)
            set s_start $shrink
            set s_end   $shrink
            if {[dict exists $shrink_ov $i]} {
                set s_start [dict get $shrink_ov $i]
            }
            if {$i == $n - 2 && [dict exists $shrink_ov [expr {$i + 1}]]} {
                set s_end [dict get $shrink_ov [expr {$i + 1}]]
            }
            gtk_ffi::call gtk_paned_set_shrink_start_child void pointer $paned_ptr bool $s_start
            gtk_ffi::call gtk_paned_set_shrink_end_child   void pointer $paned_ptr bool $s_end

            # Resize flags based on resizeMode
            ::switch -- $resize_mode {
                even {
                    set r_start 1
                    set r_end   1
                }
                middle {
                    set r_start [expr {$i == $mid_idx ? 1 : 0}]
                    set r_end   [expr {$i < $mid_idx ? 1 : 0}]
                }
                last -
                default {
                    set r_start 0
                    set r_end   1
                }
            }
            if {[dict exists $resize_ov $i]} {
                set r_start [dict get $resize_ov $i]
            }
            if {$i == $n - 2 && [dict exists $resize_ov [expr {$i + 1}]]} {
                set r_end [dict get $resize_ov [expr {$i + 1}]]
            }
            gtk_ffi::call gtk_paned_set_resize_start_child void pointer $paned_ptr bool $r_start
            gtk_ffi::call gtk_paned_set_resize_end_child   void pointer $paned_ptr bool $r_end

            gtk_ffi::call gtk_widget_set_hexpand void pointer $paned_ptr bool 1
            gtk_ffi::call gtk_widget_set_vexpand void pointer $paned_ptr bool 1

            # Connect notify::position if callback is set
            if {$on_pos ne ""} {
                set div_idx $i
                gtk_ffi::signal_connect $paned_ptr "notify::position" {} \
                    [list ::gcl::_multiPaned_on_position_notify $nptr $paned_ptr $div_idx]
            }

            lappend paneds_rev $paned_ptr
            set current_ptr $paned_ptr
        }

        # Reverse so index 0 is outermost (between child 0 and child 1)
        set paneds [lreverse $paneds_rev]
        set multiPaned_state($nptr,paneds) $paneds

        # Attach outermost GtkPaned to root GtkBox
        gtk_ffi::call gtk_box_append void pointer $ptr pointer $current_ptr

        # Apply saved positions if any
        set positions $multiPaned_state($nptr,positions)
        if {[llength $positions] > 0} {
            set idx 0
            foreach pos $positions {
                if {$idx < [llength $paneds]} {
                    gtk_ffi::call gtk_paned_set_position void pointer [lindex $paneds $idx] int [expr {int($pos)}]
                }
                incr idx
            }
        }
    }

    proc _multiPaned_on_position_notify {nptr paned_ptr div_idx args} {
        variable multiPaned_state
        if {![info exists multiPaned_state($nptr,onPositionChanged)]} { return }
        set script $multiPaned_state($nptr,onPositionChanged)
        if {$script eq ""} { return }
        set pos [gtk_ffi::call gtk_paned_get_position int pointer $paned_ptr]
        uplevel #0 [list {*}$script $div_idx $pos]
    }

    # --------------------------------------------------------------------------
    # multiPaned_cmd
    # --------------------------------------------------------------------------
    # Dispatcher for multiPaned-specific subcommands and options.
    proc multiPaned_cmd {cmd ptr sub args} {
        variable multiPaned_state
        set nptr [gcl::normalize_ptr $ptr]

        ::switch -- $sub {
            configure {
                if {[llength $args] % 2 != 0} {
                    error "Wrong number of arguments for configure: expected option value pairs"
                }
                set need_rebuild 0
                foreach {opt val} $args {
                    ::switch -- $opt {
                        -orientation {
                            if {$val ni {horizontal vertical}} {
                                error "Invalid -orientation '$val': must be horizontal or vertical"
                            }
                            set multiPaned_state($nptr,orientation) $val
                            set need_rebuild 1
                        }
                        -children {
                            set multiPaned_state($nptr,children) $val
                            set need_rebuild 1
                        }
                        -positions {
                            set multiPaned_state($nptr,positions) $val
                            set paneds $multiPaned_state($nptr,paneds)
                            set i 0
                            foreach p $val {
                                if {$i < [llength $paneds]} {
                                    gtk_ffi::call gtk_paned_set_position void pointer [lindex $paneds $i] int [expr {int($p)}]
                                }
                                incr i
                            }
                        }
                        -proportions {
                            set multiPaned_state($nptr,proportions) $val
                            # Apply proportionally if allocated width/height > 0
                            set paneds $multiPaned_state($nptr,paneds)
                            set size [expr {$multiPaned_state($nptr,orientation) eq "vertical"
                                ? [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
                                : [gtk_ffi::call gtk_widget_get_width  int pointer $ptr]}]
                            if {$size > 0} {
                                set i 0
                                foreach prop $val {
                                    if {$i < [llength $paneds]} {
                                        set pos [expr {int($size * $prop)}]
                                        gtk_ffi::call gtk_paned_set_position void pointer [lindex $paneds $i] int $pos
                                    }
                                    incr i
                                }
                            }
                        }
                        -shrinkChildren {
                            set b [expr {$val ? 1 : 0}]
                            set multiPaned_state($nptr,shrinkChildren) $b
                            set multiPaned_state($nptr,shrinkOverrides) {}
                            foreach p $multiPaned_state($nptr,paneds) {
                                gtk_ffi::call gtk_paned_set_shrink_start_child void pointer $p bool $b
                                gtk_ffi::call gtk_paned_set_shrink_end_child   void pointer $p bool $b
                            }
                        }
                        -resizeMode {
                            if {$val ni {last even middle}} {
                                error "Invalid -resizeMode '$val': must be last, even, or middle"
                            }
                            set multiPaned_state($nptr,resizeMode) $val
                            set multiPaned_state($nptr,resizeOverrides) {}
                            set need_rebuild 1
                        }
                        -wideHandle {
                            set b [expr {$val ? 1 : 0}]
                            set multiPaned_state($nptr,wideHandle) $b
                            foreach p $multiPaned_state($nptr,paneds) {
                                gtk_ffi::call gtk_paned_set_wide_handle void pointer $p bool $b
                            }
                        }
                        -onPositionChanged {
                            set multiPaned_state($nptr,onPositionChanged) $val
                            set need_rebuild 1
                        }
                        -hexpand {
                            gtk_ffi::call gtk_widget_set_hexpand void pointer $ptr bool [expr {$val ? 1 : 0}]
                        }
                        -vexpand {
                            gtk_ffi::call gtk_widget_set_vexpand void pointer $ptr bool [expr {$val ? 1 : 0}]
                        }
                        default {
                            # Fallback to standard widget_command configure for generic properties
                            gcl::_multiPaned_fallback_configure $cmd $ptr $opt $val
                        }
                    }
                }
                if {$need_rebuild} {
                    gcl::_multiPaned_rebuild $ptr
                }
                return $cmd
            }
            cget {
                set opt [lindex $args 0]
                ::switch -- $opt {
                    -orientation       { return $multiPaned_state($nptr,orientation) }
                    -children          { return $multiPaned_state($nptr,children) }
                    -positions         { return [gcl::multiPaned_cmd $cmd $ptr getPositions] }
                    -proportions       { return $multiPaned_state($nptr,proportions) }
                    -shrinkChildren    { return $multiPaned_state($nptr,shrinkChildren) }
                    -resizeMode        { return $multiPaned_state($nptr,resizeMode) }
                    -wideHandle        { return $multiPaned_state($nptr,wideHandle) }
                    -onPositionChanged { return $multiPaned_state($nptr,onPositionChanged) }
                    -hexpand           { return [gtk_ffi::call gtk_widget_get_hexpand bool pointer $ptr] }
                    -vexpand           { return [gtk_ffi::call gtk_widget_get_vexpand bool pointer $ptr] }
                    default {
                        error "Unknown option '$opt' for multiPaned"
                    }
                }
            }
            add {
                set w [lindex $args 0]
                lappend multiPaned_state($nptr,children) $w
                gcl::_multiPaned_rebuild $ptr
                return $cmd
            }
            insert {
                set idx [lindex $args 0]
                set w   [lindex $args 1]
                set children $multiPaned_state($nptr,children)
                set multiPaned_state($nptr,children) [linsert $children $idx $w]
                gcl::_multiPaned_rebuild $ptr
                return $cmd
            }
            remove {
                set target [lindex $args 0]
                set children $multiPaned_state($nptr,children)
                if {[string is integer -strict $target]} {
                    set idx $target
                } else {
                    set idx [lsearch -exact $children $target]
                }
                if {$idx >= 0 && $idx < [llength $children]} {
                    set multiPaned_state($nptr,children) [lreplace $children $idx $idx]
                    gcl::_multiPaned_rebuild $ptr
                }
                return $cmd
            }
            clear {
                set multiPaned_state($nptr,children) {}
                set multiPaned_state($nptr,positions) {}
                set multiPaned_state($nptr,shrinkOverrides) {}
                set multiPaned_state($nptr,resizeOverrides) {}
                gcl::_multiPaned_rebuild $ptr
                return $cmd
            }
            children {
                return $multiPaned_state($nptr,children)
            }
            count {
                return [llength $multiPaned_state($nptr,children)]
            }
            paneds {
                return $multiPaned_state($nptr,paneds)
            }
            setPosition {
                set idx [lindex $args 0]
                set pos [expr {int([lindex $args 1])}]
                set paneds $multiPaned_state($nptr,paneds)
                if {$idx < 0 || $idx >= [llength $paneds]} {
                    error "Divider index $idx out of range (0..[expr {[llength $paneds]-1}])"
                }
                gtk_ffi::call gtk_paned_set_position void pointer [lindex $paneds $idx] int $pos
                # Keep positions list in sync
                set positions $multiPaned_state($nptr,positions)
                while {[llength $positions] <= $idx} { lappend positions -1 }
                lset positions $idx $pos
                set multiPaned_state($nptr,positions) $positions
                return $cmd
            }
            getPosition {
                set idx [lindex $args 0]
                set paneds $multiPaned_state($nptr,paneds)
                if {$idx < 0 || $idx >= [llength $paneds]} {
                    error "Divider index $idx out of range (0..[expr {[llength $paneds]-1}])"
                }
                return [gtk_ffi::call gtk_paned_get_position int pointer [lindex $paneds $idx]]
            }
            setPositions {
                set pos_list [lindex $args 0]
                set multiPaned_state($nptr,positions) $pos_list
                set paneds $multiPaned_state($nptr,paneds)
                set i 0
                foreach p $pos_list {
                    if {$i < [llength $paneds]} {
                        gtk_ffi::call gtk_paned_set_position void pointer [lindex $paneds $i] int [expr {int($p)}]
                    }
                    incr i
                }
                return $cmd
            }
            getPositions {
                set res {}
                foreach p $multiPaned_state($nptr,paneds) {
                    lappend res [gtk_ffi::call gtk_paned_get_position int pointer $p]
                }
                return $res
            }
            setShrinkChild {
                set idx [lindex $args 0]
                set val [expr {[lindex $args 1] ? 1 : 0}]
                set children $multiPaned_state($nptr,children)
                set n [llength $children]
                if {$idx < 0 || $idx >= $n} {
                    error "Child index $idx out of range (0..[expr {$n-1}])"
                }
                dict set multiPaned_state($nptr,shrinkOverrides) $idx $val
                set paneds $multiPaned_state($nptr,paneds)
                if {[llength $paneds] > 0} {
                    if {$idx < $n - 1} {
                        gtk_ffi::call gtk_paned_set_shrink_start_child void pointer [lindex $paneds $idx] bool $val
                    } else {
                        gtk_ffi::call gtk_paned_set_shrink_end_child void pointer [lindex $paneds end] bool $val
                    }
                }
                return $cmd
            }
            getShrinkChild {
                set idx [lindex $args 0]
                set children $multiPaned_state($nptr,children)
                set n [llength $children]
                if {$idx < 0 || $idx >= $n} {
                    error "Child index $idx out of range (0..[expr {$n-1}])"
                }
                set paneds $multiPaned_state($nptr,paneds)
                if {[llength $paneds] == 0} {
                    return $multiPaned_state($nptr,shrinkChildren)
                }
                if {$idx < $n - 1} {
                    return [gtk_ffi::call gtk_paned_get_shrink_start_child bool pointer [lindex $paneds $idx]]
                } else {
                    return [gtk_ffi::call gtk_paned_get_shrink_end_child bool pointer [lindex $paneds end]]
                }
            }
            setResizeChild {
                set idx [lindex $args 0]
                set val [expr {[lindex $args 1] ? 1 : 0}]
                set children $multiPaned_state($nptr,children)
                set n [llength $children]
                if {$idx < 0 || $idx >= $n} {
                    error "Child index $idx out of range (0..[expr {$n-1}])"
                }
                dict set multiPaned_state($nptr,resizeOverrides) $idx $val
                set paneds $multiPaned_state($nptr,paneds)
                if {[llength $paneds] > 0} {
                    if {$idx < $n - 1} {
                        gtk_ffi::call gtk_paned_set_resize_start_child void pointer [lindex $paneds $idx] bool $val
                    } else {
                        gtk_ffi::call gtk_paned_set_resize_end_child void pointer [lindex $paneds end] bool $val
                    }
                }
                return $cmd
            }
            getResizeChild {
                set idx [lindex $args 0]
                set children $multiPaned_state($nptr,children)
                set n [llength $children]
                if {$idx < 0 || $idx >= $n} {
                    error "Child index $idx out of range (0..[expr {$n-1}])"
                }
                set paneds $multiPaned_state($nptr,paneds)
                if {[llength $paneds] == 0} {
                    return 1
                }
                if {$idx < $n - 1} {
                    return [gtk_ffi::call gtk_paned_get_resize_start_child bool pointer [lindex $paneds $idx]]
                } else {
                    return [gtk_ffi::call gtk_paned_get_resize_end_child bool pointer [lindex $paneds end]]
                }
            }
            destroy {
                # Release internal paneds and state
                if {[info exists multiPaned_state($nptr,paneds)]} {
                    foreach p $multiPaned_state($nptr,paneds) {
                        if {[gtk_ffi::is_valid_gobject $p]} {
                            catch { gtk_ffi::call g_object_unref void pointer $p }
                        }
                    }
                }
                array unset multiPaned_state "$nptr,*"
                return [gtk_ffi::call gtk_widget_unparent void pointer $ptr]
            }
        }
    }

    proc _multiPaned_fallback_configure {cmd ptr opt val} {
        error "Unknown option '$opt' for multiPaned"
    }
}
