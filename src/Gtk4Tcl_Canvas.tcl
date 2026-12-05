# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_Canvas.tcl - High-level Canvas Extension for Gtk4Tcl
# Provides a retained-mode drawing surface similar to the Tk canvas.

namespace eval gcl {
    variable canvas_items
    variable canvas_zorder
    variable canvas_next_id 1
    variable canvas_bindings
    variable canvas_controllers
    variable canvas_background
    variable canvas_patterns [dict create]
    variable canvas_images [dict create]
    variable canvas_pattern_defs [dict create]
    variable canvas_image_defs [dict create]
    variable pixbuf_cache [dict create]

    # Cairo Constants
    variable CAIRO_LINE_JOIN_ROUND 1
    variable CAIRO_LINE_JOIN_BEVEL 2
    
    variable CAIRO_FILL_RULE_WINDING 0
    variable CAIRO_FILL_RULE_EVEN_ODD 1

    variable CAIRO_OPERATOR_CLEAR 0
    variable CAIRO_OPERATOR_SOURCE 1
    
    variable CAIRO_PI 3.141592653589793
    variable CAIRO_OPERATOR_OVER 2
    variable CAIRO_OPERATOR_IN 3
    variable CAIRO_OPERATOR_OUT 4
    variable CAIRO_OPERATOR_ATOP 5
    variable CAIRO_OPERATOR_DEST 6
    variable CAIRO_OPERATOR_DEST_OVER 7
    variable CAIRO_OPERATOR_DEST_IN 8
    variable CAIRO_OPERATOR_DEST_OUT 9
    variable CAIRO_OPERATOR_DEST_ATOP 10
    variable CAIRO_OPERATOR_XOR 11
    variable CAIRO_OPERATOR_ADD 12
    variable CAIRO_OPERATOR_SATURATE 13
    variable CAIRO_OPERATOR_MULTIPLY 14
    variable CAIRO_OPERATOR_SCREEN 15
    variable CAIRO_OPERATOR_OVERLAY 16
    variable CAIRO_OPERATOR_DARKEN 17
    variable CAIRO_OPERATOR_LIGHTEN 18
    
    ## @section canvas_api Canvas Command Reference
    ## 
    ## The canvas widget supports the following subcommands:
    ## 
    ## - **create** *type coords ?options?*: Create a new item (rect, oval, line, curve, bspline, path, polygon, text, image, arc, group).
    ## - **itemconfigure** / **itemConfigure** *id ?options?*: Update item properties.
    ## - **itemcget** / **itemCget** *id option*: Retrieve item property.
    ## - **move** *id dx dy*: Move item by relative offset.
    ## - **coords** *id ?newcoords?*: Get or set item coordinates.
    ## - **bind** *tag event script*: Bind a script to a tag or item.
    ## - **addtag** / **addTag** *tag query*: Add a tag to items matching the query.
    ## - **dtag** / **dTag** *tag query*: Remove a tag from items matching the query.
    ## - **gettags** / **getTags** *id*: Get all tags for an item.
    ## - **delete** *query*: Delete matching items. Use 'all' for everything.
    ## - **find** *query*: Find item IDs matching a tag or ID.
    ## - **raise** / **lower** *id ?target?*: Change Z-order stacking.
    ## - **scale** *id x y*: Scale item relative to pivot.
    ## - **group** *add|remove|children group_id ?items?*: Manage item hierarchy.
    ## - **gradient** / **pattern** *create type ...*: Create reusable Cairo patterns.
    ## - **save** *filename ?format?*: Export canvas to PNG, SVG, or PDF.
    ## - **image** *create type ...*: Create reusable image surfaces.
    ## - **dump** / **load** *data*: Serialize or restore the entire scene graph.
    ## - **print** *printOperation*: Render canvas to a GtkPrintOperation.
    ## - **dndTarget** / **dndSource**: Setup Drag-and-Drop integration.
    ## - **configure** / **cget**: Standard widget configuration.
    ## 
    ## @subsection group_ops Group Operations:
    ## Items can be nested within 'group' items to create hierarchical transformations.
    ## - **group add** *group_id query*: Add matching items to a group.
    ## - **group remove** *group_id query*: Remove matching items from a group.
    ## - **group children** *group_id*: List IDs of items in the group.
    ## 
    ## @subsection item_options Item Options:
    ## - **-fill** *color*: Interior color or pattern ID.
    ## - **-outline** *color*: Border color.
    ## - **-width** *width*: Border thickness.
    ## - **-tags** *list*: Tags for grouping and binding.
    ## - **-rotate** *degrees*: Clockwise rotation.
    ## - **-scale** *{sx sy}*: Scaling factors.
    ## - **-pivot** / **-origin** *{x y}*: Transformation center.
    ## - **-translate** *{dx dy}*: Post-transform offset.
    ## - **-dash** *{list}*: Dash pattern (e.g., {4 4}).
    ## - **-cap** *butt|round|square*: Line end style.
    ## - **-join** *miter|round|bevel*: Line corner style.
    ## - **-shadow** *{dx dy color alpha}*: Drop shadow effect.
    ## - **-clip** *{type coords}*: Clipping path for the item.
    ## - **-text** *string*: Content for 'text' items.
    ## - **-font** *string*: Font description for 'text' items.
    ## - **-image** *id*: Image ID or file path for 'image' items.
    ## 
    ## @subsection transformation_details Transformation Pipeline:
    ## Unlike static properties, transformation options like **-rotate**, **-scale**, and **-translate** modify the local coordinate system of the item. 
    ## When updated via **itemConfigure**, these values are applied in sequence during the render pass:
    ## 1. The context is translated to the **-pivot** (or **-origin**).
    ## 2. **-translate** offsets are applied.
    ## 3. **-rotate** (degrees) and **-scale** (factors) are applied.
    ## 4. The context is translated back from the pivot.
    ## This ensures that rotations and scaling occur relative to the specified origin rather than the canvas (0,0) point.
    ## 
    
    ## This ensures that rotations and scaling occur relative to the specified origin rather than the canvas (0,0) point.
    ## 
    

    ## @brief Creates a new Gtk4Tcl canvas widget.
    ## @details The canvas is a high-level retained-mode drawing surface, similar to the Tk canvas but backed by Cairo.
    ## @param args Configuration options:
    ## - -width, -height: Set the widget size.
    ## - -grid, -gridcolor: Display a background grid for layout.
    ## - -snap: Interval for pixel snapping (e.g. 10).
    ## - -background, -bg: Set the canvas background color (e.g. "#1e293b").
    ## - -focusable: Whether the canvas can receive focus (default 1).
    ## @return The command name of the new canvas widget.
    proc canvas {args} {
        # Support for introspection
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect canvas {*}$args] }

        # Create with accessible-role "img" (15)
        set type_id [gtk_ffi::call gtk_drawing_area_get_type gtype]
        set ptr [gtk_ffi::call g_object_new pointer gtype $type_id string "accessible-role" int 15 pointer 0]
        set cmd [new_id canv]
        
        variable canvas_items
        variable canvas_zorder
        variable canvas_bindings
        variable canvas_background
        set canvas_items($cmd) [dict create]
        set canvas_zorder($cmd) {}
        set canvas_bindings($cmd) [dict create]
        set canvas_background($cmd) ""

        # Register command and set drawing function
        create_widget_command $cmd $ptr canvas
        
        # Override the generated proc with our custom canvas dispatcher
        proc ::$cmd {sub args} [subst -nocommands { return [gcl::canvas_cmd $cmd $ptr \$sub {*}\$args] }]
        
        # Handle width/height manually if present
        set filtered_args {}
        set w -1; set h -1
        foreach {o v} $args {
            if {$o eq "-width"} { set w $v } elseif {$o eq "-height"} { set h $v } else { lappend filtered_args $o $v }
        }
        if {$w != -1 || $h != -1} { gtk_ffi::call gtk_widget_set_size_request void pointer $ptr int $w int $h }

        $cmd configure -focusable 1 {*}$filtered_args
        
        # Default grid settings
        if {[$cmd cget -grid] eq ""} { $cmd configure -grid 0 }
        if {[$cmd cget -gridcolor] eq ""} { $cmd configure -gridcolor "#444444" }
        if {[$cmd cget -snap] eq ""} { $cmd configure -snap 0 }
        if {[$cmd cget -background] eq ""} { $cmd configure -background "" }

        gtk_ffi::set_draw_func $ptr [list gcl::canvas_render_callback $cmd]
        
        # Create controllers but don't connect motion signals yet (lazy connection)
        set motion_ctrl [gtk_ffi::call gtk_event_controller_motion_new pointer]
        gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $motion_ctrl
        
        set click_ctrl [gtk_ffi::call gtk_gesture_click_new pointer]
        gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $click_ctrl
        
        variable canvas_controllers
        set canvas_controllers($cmd) [dict create motion $motion_ctrl click $click_ctrl connected {}]
        
        # Always connect pressed/released as they are low frequency and usually desired
        gtk_ffi::signal_connect $click_ctrl "pressed" {int double double} [list gcl::canvas_event_callback $cmd pressed]
        gtk_ffi::signal_connect $click_ctrl "released" {int double double} [list gcl::canvas_event_callback $cmd released]
        
        return $cmd
    }

    # --- Canvas DnD Integration ---
    # Attaches a drop target to the canvas that dispatches to individual items.
    proc canvas_dnd_target {cmd actions types args} {
        set ptr [get_ptr $cmd]
        set target [gcl::dnd::target $cmd -types $types -actions $actions -preload 1 {*}$args]
        # drop signal: (GtkDropTarget*, GValue*, x, y) -> %0=target_cmd, %1=value, %2=x, %3=y
        # Wrap %1 in braces so that values containing spaces remain a single Tcl word.
        $target configure -onDrop "gcl::canvas_dnd_dispatch $cmd %2 %3 \{%1\}"
        return $target
    }

    proc canvas_dnd_dispatch {cmd x y val} {
        variable canvas_items
        variable canvas_zorder
        variable canvas_bindings
        
        # If val looks like a pointer (integer > 100000), try to extract value from GValue
        if {[string is integer -strict $val] && $val > 100000} {
            if {![catch {gtk_ffi::gvalue_info $val} info]} {
                set val [dict get $info value]
            }
        }
        
        puts "DEBUG: Canvas DnD Dispatch x=$x y=$y val=$val"
        
        # Bubble through items in z-order (topmost first) until we find one
        # with a <Drop> binding. This allows overlapping items (e.g. text labels
        # on top of shapes) to pass the event through to the item below.
        foreach id [lreverse $canvas_zorder($cmd)] {
            set item [dict get $canvas_items($cmd) $id]
            if {[gcl::_canvas_hit_test $item $x $y]} {
                if {[dict exists $canvas_bindings($cmd) $id,<Drop>]} {
                    set script [dict get $canvas_bindings($cmd) $id,<Drop>]
                    set map [list %x $x %y $y %id $id %W $cmd %v $val]
                    gcl::eval_callback $script $map
                    return 1
                }
                # Check tags binding
                if {[dict exists $item tags]} {
                    foreach tag [dict get $item tags] {
                        if {[dict exists $canvas_bindings($cmd) $tag,<Drop>]} {
                            set script [dict get $canvas_bindings($cmd) $tag,<Drop>]
                            set map [list %x $x %y $y %id $id %W $cmd %v $val]
                            gcl::eval_callback $script $map
                            return 1
                        }
                    }
                }
            }
        }
        
        if {[dict exists $canvas_bindings($cmd) all,<Drop>]} {
            set script [dict get $canvas_bindings($cmd) all,<Drop>]
            set map [list %x $x %y $y %id "" %W $cmd %v $val]
            gcl::eval_callback $script $map
            return 1
        }
        return 0
    }

    # Attaches a drag source to the canvas that dispatches to individual items.
    proc canvas_dnd_source {cmd actions args} {
        set source [gcl::dnd::source $cmd -actions $actions {*}$args]
        # prepare signal args: %0=GtkDragSource (self), %1=x, %2=y
        $source configure -onPrepare [list gcl::canvas_dnd_prepare $cmd %1 %2]
        return $source
    }

    proc canvas_dnd_prepare {cmd x y} {
        variable canvas_items
        variable canvas_zorder
        variable canvas_bindings
        
        puts "DEBUG: canvas_dnd_prepare cmd=$cmd x=$x y=$y"
        
        # Bubble through items in z-order (topmost first) until we find one
        # with a <Drag> binding. This allows labels/overlays to pass drag events
        # down to the draggable item underneath.
        foreach id [lreverse $canvas_zorder($cmd)] {
            set item [dict get $canvas_items($cmd) $id]
            if {[gcl::_canvas_hit_test $item $x $y]} {
                # Check direct id binding
                if {[dict exists $canvas_bindings($cmd) $id,<Drag>]} {
                    set script [dict get $canvas_bindings($cmd) $id,<Drag>]
                    set map [list %x $x %y $y %id $id %W $cmd]
                    return [gcl::eval_callback $script $map]
                }
                # Check tags binding
                if {[dict exists $item tags]} {
                    foreach tag [dict get $item tags] {
                        if {[dict exists $canvas_bindings($cmd) $tag,<Drag>]} {
                            set script [dict get $canvas_bindings($cmd) $tag,<Drag>]
                            set map [list %x $x %y $y %id $id %W $cmd]
                            return [gcl::eval_callback $script $map]
                        }
                    }
                }
            }
        }
        
        if {[dict exists $canvas_bindings($cmd) all,<Drag>]} {
            set script [dict get $canvas_bindings($cmd) all,<Drag>]
            set map [list %x $x %y $y %id "" %W $cmd]
            return [gcl::eval_callback $script $map]
        }
        return 0
    }

    # --- Canvas Dispatcher and Implementation ---
    proc canvas_cmd {cmd ptr sub args} {
        variable canvas_items
        variable canvas_zorder
        variable canvas_next_id
        variable canvas_bindings
        variable canvas_background

        ::switch -- $sub {
            "configure" {
                if {[llength $args] == 0} {
                    return [::gcl::widget_command $cmd $ptr canvas configure]
                }
                set first [lindex $args 0]
                if {[string is integer -strict $first]} {
                    # Redirect to itemconfigure
                    return [canvas_cmd $cmd $ptr "itemconfigure" {*}$args]
                }
                set filtered {}
                foreach {o v} $args {
                    if {$o eq "-background" || $o eq "-bg"} {
                        set canvas_background($cmd) $v
                        gtk_ffi::call gtk_widget_queue_draw void pointer $ptr
                    } else {
                        lappend filtered $o $v
                    }
                }
                if {[llength $filtered] > 0} {
                    return [::gcl::widget_command $cmd $ptr canvas configure {*}$filtered]
                }
                return ""
            }
            "cget" {
                set opt [lindex $args 0]
                if {$opt eq "-background" || $opt eq "-bg"} {
                    return $canvas_background($cmd)
                }
                return [::gcl::widget_command $cmd $ptr canvas cget $opt]
            }

            "create" {
                set type [lindex $args 0]
                set args [lrange $args 1 end]
                
                # Intelligent coordinate parsing (list vs flat)
                set coords {}
                if {[llength $args] == 0} {
                    set opts {}
                } elseif {[string is double -strict [lindex $args 0]] || ([llength $args] > 1 && [string is double -strict [lindex $args 1]])} {
                    # Flat coordinates
                    set i 0
                    while {$i < [llength $args] && ([string is double -strict [lindex $args $i]] || ([string index [lindex $args $i] 0] eq "-" && [string is double -strict [string range [lindex $args $i] 1 end]]))} {
                        lappend coords [lindex $args $i]
                        incr i
                    }
                    set opts [lrange $args $i end]
                } elseif {[string match "-*" [lindex $args 0]]} {
                    # No coordinates provided, first arg is an option
                    set opts $args
                } else {
                    # List coordinates
                    set coords [lindex $args 0]
                    set opts [lrange $args 1 end]
                }
                
                set id $canvas_next_id
                incr canvas_next_id
                
                set item [dict create type $type coords $coords fill "" outline "black" width 1.0 tags {} text "" font "" image "" data "" cap "butt" join "miter" dash {} start 0 extent 360 radius 0 operator "over" fillrule "winding" miterlimit 10.0 rotate 0.0 scale {1.0 1.0} translate {0.0 0.0} pivot {0.0 0.0} align "center"]
                # Merge user options
                foreach {o v} $opts {
                    set key [string range $o 1 end]
                    # For line, curve, and arrow, 'fill' is often used as an alias for 'outline' in Tk
                    if {($type eq "line" || $type eq "curve" || $type eq "arrow") && $key eq "fill" && $v ne ""} { 
                        set key "outline" 
                    }
                    if {$key eq "tags"} {
                        dict set item tags $v
                    } elseif {$key eq "origin"} {
                        dict set item pivot $v
                    } else {
                        dict set item $key $v
                    }
                }
                
                dict set canvas_items($cmd) $id $item
                lappend canvas_zorder($cmd) $id
                
                # Automatically add to parent group if specified
                if {[dict exists $item parent]} {
                    set pid [dict get $item parent]
                    if {[dict exists $canvas_items($cmd) $pid]} {
                        set pitem [dict get $canvas_items($cmd) $pid]
                        set pchildren [expr {[dict exists $pitem items] ? [dict get $pitem items] : {}}]
                        if {[lsearch $pchildren $id] == -1} {
                            lappend pchildren $id
                            dict set pitem items $pchildren
                            dict set canvas_items($cmd) $pid $pitem
                        }
                    }
                }
                
                gtk_ffi::call gtk_widget_queue_draw void pointer $ptr
                return $id
            }
            "find" {
                return [_canvas_get_items $cmd [lindex $args 0]]
            }
            "move" {
                set ids [_canvas_get_items $cmd [lindex $args 0]]
                lassign [lindex $args 1] dx dy
                
                # Snapping support
                set snap [$cmd cget -snap]
                if {$snap > 0} {
                    set dx [expr {round($dx / $snap) * $snap}]
                    set dy [expr {round($dy / $snap) * $snap}]
                }

                foreach id $ids {
                    set item [dict get $canvas_items($cmd) $id]
                    set coords [dict get $item coords]
                    set new_coords {}
                    foreach {x y} $coords {
                        lappend new_coords [expr {$x + $dx}] [expr {$y + $dy}]
                    }
                    dict set canvas_items($cmd) $id coords $new_coords
                }
                gtk_ffi::call gtk_widget_queue_draw void pointer $ptr
            }
            "scale" {
                set query [lindex $args 0]
                set xOrigin [lindex $args 1]
                set yOrigin [lindex $args 2]
                set xScale [lindex $args 3]
                set yScale [lindex $args 4]
                if {$yScale eq ""} { set yScale $xScale }
                
                foreach id [_canvas_get_items $cmd $query] {
                    set item [dict get $canvas_items($cmd) $id]
                    set coords [dict get $item coords]
                    set new_coords {}
                    foreach {x y} $coords {
                        if {![string is double -strict $x]} continue
                        set nx [expr {$xOrigin + $xScale * ($x - $xOrigin)}]
                        set ny [expr {$yOrigin + $yScale * ($y - $yOrigin)}]
                        lappend new_coords $nx $ny
                    }
                    dict set item coords $new_coords
                    dict set canvas_items($cmd) $id $item
                }
                gtk_ffi::call gtk_widget_queue_draw void pointer $ptr
            }
            "itemconfigure" - "itemConfigure" {
                set query [lindex $args 0]
                set opts [lrange $args 1 end]
                foreach id [_canvas_get_items $cmd $query] {
                    set item [dict get $canvas_items($cmd) $id]
                    foreach {o v} $opts {
                        set key [string range $o 1 end]
                        if {([dict get $item type] eq "line" || [dict get $item type] eq "curve") && $key eq "fill"} { set key "outline" }
                        if {$key eq "origin"} { set key "pivot" }
                        dict set item $key $v
                    }
                    # Invalidate pango layout cache if it exists
                    if {[dict exists $item _pango_layout]} {
                        gtk_ffi::call g_object_unref void pointer [dict get $item _pango_layout]
                        dict unset item _pango_layout
                    }
                    if {[dict exists $item _rsvg_handle]} {
                        gtk_ffi::call g_object_unref void pointer [dict get $item _rsvg_handle]
                        dict unset item _rsvg_handle
                    }
                    dict set canvas_items($cmd) $id $item
                }
                gtk_ffi::call gtk_widget_queue_draw void pointer $ptr
            }
            "itemcget" - "itemCget" {
                set id [lindex $args 0]
                set opt [lindex $args 1]
                set key [string range $opt 1 end]
                if {[dict exists $canvas_items($cmd) $id $key]} {
                    return [dict get $canvas_items($cmd) $id $key]
                }
                return ""
            }
            "bind" {
                set query [lindex $args 0]
                set event [lindex $args 1]
                set script [lindex $args 2]
                
                # Lazy connect signals
                variable canvas_controllers
                if {$event eq "motion" || $event eq "enter" || $event eq "leave"} {
                    set conn [dict get $canvas_controllers($cmd) connected]
                    if {[lsearch $conn $event] == -1} {
                        set ctrl [dict get $canvas_controllers($cmd) motion]
                        if {$event eq "motion"} {
                            gtk_ffi::signal_connect $ctrl "motion" {double double} [list gcl::canvas_event_callback $cmd motion]
                        } elseif {$event eq "enter"} {
                            gtk_ffi::signal_connect $ctrl "enter" {double double} [list gcl::canvas_event_callback $cmd enter]
                        } elseif {$event eq "leave"} {
                            gtk_ffi::signal_connect $ctrl "leave" {} [list gcl::canvas_event_callback $cmd leave]
                        }
                        lappend conn $event
                        dict set canvas_controllers($cmd) connected $conn
                    }
                }

                foreach id [_canvas_get_items $cmd $query] {
                    dict set canvas_bindings($cmd) $id,$event $script
                }
                # Also store for the tag/query itself to support dynamic 'all' or tag bindings
                if {![string is integer -strict $query]} {
                    dict set canvas_bindings($cmd) $query,$event $script
                }
            }
            "delete" {
                set query [lindex $args 0]
                if {$query eq "all"} {
                    dict for {id c_item} $canvas_items($cmd) {
                        if {[dict exists $c_item _pango_layout]} { gtk_ffi::call g_object_unref void pointer [dict get $c_item _pango_layout] }
                        if {[dict exists $c_item _rsvg_handle]} { gtk_ffi::call g_object_unref void pointer [dict get $c_item _rsvg_handle] }
                    }
                    set canvas_items($cmd) [dict create]
                    set canvas_zorder($cmd) {}
                    # Preserve global/tag bindings, only clear item-specific ones
                    set new_bindings [dict create]
                    dict for {key val} $canvas_bindings($cmd) {
                        set k_id [lindex [split $key ,] 0]
                        if {![string is integer -strict $k_id]} {
                            dict set new_bindings $key $val
                        }
                    }
                    set canvas_bindings($cmd) $new_bindings
                } else {
                    foreach id [_canvas_get_items $cmd $query] {
                        # Recursive delete for groups
                        if {[dict exists $canvas_items($cmd) $id] && [dict get $canvas_items($cmd) $id type] eq "group"} {
                            set gitem [dict get $canvas_items($cmd) $id]
                            if {[dict exists $gitem items]} {
                                foreach cid [dict get $gitem items] {
                                    if {[dict exists $canvas_items($cmd) $cid]} {
                                        set c_item [dict get $canvas_items($cmd) $cid]
                                        if {[dict exists $c_item _pango_layout]} { gtk_ffi::call g_object_unref void pointer [dict get $c_item _pango_layout] }
                                        if {[dict exists $c_item _rsvg_handle]} { gtk_ffi::call g_object_unref void pointer [dict get $c_item _rsvg_handle] }
                                        dict unset canvas_items($cmd) $cid
                                        set cidx [lsearch $canvas_zorder($cmd) $cid]
                                        if {$cidx >= 0} { set canvas_zorder($cmd) [lreplace $canvas_zorder($cmd) $cidx $cidx] }
                                    }
                                }
                            }
                        }
                        dict unset canvas_items($cmd) $id
                        set idx [lsearch $canvas_zorder($cmd) $id]
                        if {$idx >= 0} { set canvas_zorder($cmd) [lreplace $canvas_zorder($cmd) $idx $idx] }
                        # Clean up bindings too?
                        foreach k [dict keys $canvas_bindings($cmd) $id,*] { dict unset canvas_bindings($cmd) $k }
                    }
                }
                gtk_ffi::call gtk_widget_queue_draw void pointer $ptr
            }
            "addtag" - "addTag" {
                set tag [lindex $args 0]
                set query [lindex $args 1]
                foreach id [_canvas_get_items $cmd $query] {
                    set item [dict get $canvas_items($cmd) $id]
                    set tags [dict get $item tags]
                    if {[lsearch -exact $tags $tag] == -1} {
                        lappend tags $tag
                        dict set item tags $tags
                        dict set canvas_items($cmd) $id $item
                    }
                }
            }
            "dtag" - "dTag" {
                set query [lindex $args 0]
                set tag [lindex $args 1]
                foreach id [_canvas_get_items $cmd $query] {
                    set item [dict get $canvas_items($cmd) $id]
                    set tags [dict get $item tags]
                    set idx [lsearch -exact $tags $tag]
                    if {$idx >= 0} {
                        set tags [lreplace $tags $idx $idx]
                        dict set item tags $tags
                        dict set canvas_items($cmd) $id $item
                    }
                }
            }
            "gettags" - "getTags" {
                set id [lindex $args 0]
                if {[dict exists $canvas_items($cmd) $id tags]} {
                    return [dict get $canvas_items($cmd) $id tags]
                }
                return {}
            }
            "coords" {
                set query [lindex $args 0]
                set rest [lrange $args 1 end]
                
                if {[llength $rest] == 0} {
                    set items [_canvas_get_items $cmd $query]
                    if {[llength $items] > 0} {
                        return [dict get $canvas_items($cmd) [lindex $items 0] coords]
                    }
                    return {}
                }
                
                # Intelligent coordinate parsing
                if {[llength $rest] == 1 && ![string is double -strict [lindex $rest 0]]} {
                    set new_coords [lindex $rest 0]
                } else {
                    set new_coords $rest
                }
                
                foreach id [_canvas_get_items $cmd $query] {
                    set item [dict get $canvas_items($cmd) $id]
                    dict set item coords $new_coords
                    dict set canvas_items($cmd) $id $item
                }
                gtk_ffi::call gtk_widget_queue_draw void pointer $ptr
            }
            "raise" {
                set query [lindex $args 0]
                set target [lindex $args 1]
                set ids [_canvas_get_items $cmd $query]
                foreach id $ids {
                    set idx [lsearch $canvas_zorder($cmd) $id]
                    if {$idx >= 0} {
                        set canvas_zorder($cmd) [lreplace $canvas_zorder($cmd) $idx $idx]
                        if {$target eq ""} {
                            lappend canvas_zorder($cmd) $id
                        } else {
                            set tids [_canvas_get_items $cmd $target]
                            if {[llength $tids] > 0} {
                                set tidx [lsearch $canvas_zorder($cmd) [lindex $tids end]]
                                set canvas_zorder($cmd) [linsert $canvas_zorder($cmd) [expr {$tidx + 1}] $id]
                            } else {
                                lappend canvas_zorder($cmd) $id
                            }
                        }
                    }
                }
                gtk_ffi::call gtk_widget_queue_draw void pointer $ptr
            }
            "lower" {
                set query [lindex $args 0]
                set target [lindex $args 1]
                set ids [_canvas_get_items $cmd $query]
                foreach id $ids {
                    set idx [lsearch $canvas_zorder($cmd) $id]
                    if {$idx >= 0} {
                        set canvas_zorder($cmd) [lreplace $canvas_zorder($cmd) $idx $idx]
                        if {$target eq ""} {
                            set canvas_zorder($cmd) [linsert $canvas_zorder($cmd) 0 $id]
                        } else {
                            set tids [_canvas_get_items $cmd $target]
                            if {[llength $tids] > 0} {
                                set tidx [lsearch $canvas_zorder($cmd) [lindex $tids 0]]
                                set canvas_zorder($cmd) [linsert $canvas_zorder($cmd) $tidx $id]
                            } else {
                                set canvas_zorder($cmd) [linsert $canvas_zorder($cmd) 0 $id]
                            }
                        }
                    }
                }
                gtk_ffi::call gtk_widget_queue_draw void pointer $ptr
            }
            "gradient" - "pattern" {
                set type [lindex $args 0]
                if {$type eq "create"} {
                    set gtype [lindex $args 1]
                    set pat 0
                    set coords ""
                    if {$gtype eq "linear" || $gtype eq "radial"} {
                        set coords [lindex $args 2]
                        set stops {}
                        foreach {o v} [lrange $args 3 end] {
                            if {$o eq "-stops"} { set stops $v }
                        }
                        
                        if {$gtype eq "linear"} {
                            lassign $coords x0 y0 x1 y1
                            set pat [gtk_ffi::call cairo_pattern_create_linear pointer double $x0 double $y0 double $x1 double $y1]
                        } elseif {$gtype eq "radial"} {
                            lassign $coords cx0 cy0 r0 cx1 cy1 r1
                            set pat [gtk_ffi::call cairo_pattern_create_radial pointer double $cx0 double $cy0 double $r0 double $cx1 double $cy1 double $r1]
                        }
                        
                        # Add stops
                        foreach {offset color} $stops {
                            lassign [_parse_color $color] r g b a
                            gtk_ffi::call cairo_pattern_add_color_stop_rgba void pointer $pat double $offset double $r double $g double $b double $a
                        }
                    } elseif {$gtype eq "surface" || $gtype eq "image"} {
                        set img_id [lindex $args 2]
                        variable canvas_images
                        if {[dict exists $canvas_images $img_id]} {
                            set surf [dict get $canvas_images $img_id]
                            set pat [gtk_ffi::call cairo_pattern_create_for_surface pointer pointer $surf]
                            
                            # Optional extend mode
                            foreach {o v} [lrange $args 3 end] {
                                if {$o eq "-extend"} {
                                    set mode 0 ;# none
                                    ::switch -- $v {
                                        "repeat" { set mode 1 }
                                        "reflect" { set mode 2 }
                                        "pad" { set mode 3 }
                                    }
                                    gtk_ffi::call cairo_pattern_set_extend void pointer $pat int $mode
                                }
                            }
                        }
                    }
                    
                    if {$pat == 0} { return -code error "Failed to create pattern: $gtype" }
                    
                    variable canvas_next_id
                    set id "grad[incr canvas_next_id]"
                    variable canvas_patterns; variable canvas_pattern_defs
                    dict set canvas_patterns $id $pat
                    dict set canvas_pattern_defs $id [lrange $args 1 end]
                    variable canvas_patterns_owned
                    lappend canvas_patterns_owned($cmd) $id
                    return $id
                } elseif {$type eq "configure"} {
                    set id [lindex $args 1]
                    variable canvas_patterns
                    if {[dict exists $canvas_patterns $id]} {
                        set pat [dict get $canvas_patterns $id]
                        foreach {o v} [lrange $args 2 end] {
                            if {$o eq "-extend"} {
                                set mode 0 ;# none
                                ::switch -- $v { "repeat" { set mode 1 } "reflect" { set mode 2 } "pad" { set mode 3 } }
                                gtk_ffi::call cairo_pattern_set_extend void pointer $pat int $mode
                            } elseif {$o eq "-scale"} {
                                lassign $v sx sy
                                if {$sy eq ""} { set sy $sx }
                                set mat [gcl::malloc 48] ;# cairo_matrix_t (6 doubles)
                                gtk_ffi::call cairo_matrix_init_scale void pointer $mat double [expr {1.0/$sx}] double [expr {1.0/$sy}]
                                gtk_ffi::call cairo_pattern_set_matrix void pointer $pat pointer $mat
                                gcl::free $mat
                            }
                        }
                    }
                } elseif {$type eq "delete"} {
                    set id [lindex $args 1]
                    variable canvas_patterns
                    if {[dict exists $canvas_patterns $id]} {
                        set pat [dict get $canvas_patterns $id]
                        gtk_ffi::call cairo_pattern_destroy void pointer $pat
                        dict unset canvas_patterns $id
                    }
                    variable canvas_patterns_owned
                    if {[info exists canvas_patterns_owned($cmd)]} {
                        set idx [lsearch -exact $canvas_patterns_owned($cmd) $id]
                        if {$idx >= 0} {
                            set canvas_patterns_owned($cmd) [lreplace $canvas_patterns_owned($cmd) $idx $idx]
                        }
                    }
                }
                return ""
            }
            "save" {
                set filename [lindex $args 0]
                set format [lindex $args 1]
                if {$format eq ""} {
                    set ext [string lower [file extension $filename]]
                    ::switch -- $ext {
                        ".png" { set format "image" }
                        ".svg" { set format "svg" }
                        ".pdf" { set format "pdf" }
                        default { set format "image" }
                    }
                }
                
                set w [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
                set h [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
                if {$w <= 0} { set w [$cmd cget -width] }
                if {$h <= 0} { set h [$cmd cget -height] }
                if {$w <= 0} { set w 800 }; if {$h <= 0} { set h 600 }
                
                set surf 0
                if {$format eq "image" || $format eq "png"} {
                    set surf [gtk_ffi::call cairo_image_surface_create pointer int 0 int $w int $h]
                } elseif {$format eq "svg"} {
                    set surf [gtk_ffi::call cairo_svg_surface_create pointer string $filename double $w double $h]
                } elseif {$format eq "pdf"} {
                    set surf [gtk_ffi::call cairo_pdf_surface_create pointer string $filename double $w double $h]
                }
                
                if {$surf == 0} { return -code error "Failed to create surface for format: $format" }
                
                set cr [gtk_ffi::call cairo_create pointer pointer $surf]
                gcl::canvas_render_callback $cmd 0 $cr $w $h
                
                if {$format eq "image" || $format eq "png"} {
                    gtk_ffi::call cairo_surface_write_to_png int pointer $surf string $filename
                } else {
                    gtk_ffi::call cairo_surface_show_page void pointer $surf
                    gtk_ffi::call cairo_surface_finish void pointer $surf
                }
                
                gtk_ffi::call cairo_destroy void pointer $cr
                gtk_ffi::call cairo_surface_destroy void pointer $surf
                return ""
            }
            "image" {
                set type [lindex $args 0]
                if {$type eq "create"} {
                    set itype [lindex $args 1]
                    set surf 0
                    if {$itype eq "file" || $itype eq "png"} {
                        set filename [lindex $args 2]
                        set pixbuf [_get_pixbuf $filename]
                        if {$pixbuf == 0} { return -code error "Failed to load image: $filename" }
                        
                        set w [gtk_ffi::call gdk_pixbuf_get_width int pointer $pixbuf]
                        set h [gtk_ffi::call gdk_pixbuf_get_height int pointer $pixbuf]
                        
                        # Create surface (CAIRO_FORMAT_ARGB32 = 0)
                        set surf [gtk_ffi::call cairo_image_surface_create pointer int 0 int $w int $h]
                        
                        # Paint pixbuf to surface to make it a Cairo image surface
                        set tmp_cr [gtk_ffi::call cairo_create pointer pointer $surf]
                        gtk_ffi::call gdk_cairo_set_source_pixbuf void pointer $tmp_cr pointer $pixbuf double 0.0 double 0.0
                        gtk_ffi::call cairo_paint void pointer $tmp_cr
                        gtk_ffi::call cairo_destroy void pointer $tmp_cr
                    } elseif {$itype eq "svg"} {
                        set filename [lindex $args 2]
                        set handle [gtk_ffi::call rsvg_handle_new_from_file pointer string $filename pointer 0]
                        if {$handle == 0} { return -code error "Failed to load SVG: $filename" }
                        
                        # Get dimensions
                        set dim [gcl::malloc 12] ;# RsvgDimensionData (int w, int h, double em, double ex) -> actually (int, int, double, double)
                        # On 64-bit, RsvgDimensionData is {int, int, double, double} usually 4+4+8+8 = 24? 
                        # Wait, librsvg docs say: {int width, int height, double em, double ex}
                        gtk_ffi::call rsvg_handle_get_dimensions void pointer $handle pointer $dim
                        set w [gtk_ffi::peek $dim 0 int]
                        set h [gtk_ffi::peek $dim 4 int]
                        gcl::free $dim
                        
                        set surf [gtk_ffi::call cairo_image_surface_create pointer int 0 int $w int $h]
                        set tmp_cr [gtk_ffi::call cairo_create pointer pointer $surf]
                        gtk_ffi::call rsvg_handle_render_cairo int pointer $handle pointer $tmp_cr
                        gtk_ffi::call cairo_destroy void pointer $tmp_cr
                        gtk_ffi::call g_object_unref void pointer $handle
                    } elseif {$itype eq "svg_data"} {
                        set data [lindex $args 2]
                        set handle [gtk_ffi::call rsvg_handle_new_from_data pointer string $data size [string length $data] pointer 0]
                        if {$handle == 0} { return -code error "Failed to load SVG data" }
                        
                        set dim [gcl::malloc 24]
                        gtk_ffi::call rsvg_handle_get_dimensions void pointer $handle pointer $dim
                        set w [gtk_ffi::peek $dim 0 int]
                        set h [gtk_ffi::peek $dim 4 int]
                        gcl::free $dim
                        
                        set surf [gtk_ffi::call cairo_image_surface_create pointer int 0 int $w int $h]
                        set tmp_cr [gtk_ffi::call cairo_create pointer pointer $surf]
                        gtk_ffi::call rsvg_handle_render_cairo int pointer $handle pointer $tmp_cr
                        gtk_ffi::call cairo_destroy void pointer $tmp_cr
                        gtk_ffi::call g_object_unref void pointer $handle
                    } elseif {$itype eq "empty"} {
                        lassign [lindex $args 2] w h
                        # CAIRO_FORMAT_ARGB32 = 0
                        set surf [gtk_ffi::call cairo_image_surface_create pointer int 0 int $w int $h]
                    }
                    
                    if {$surf == 0} { return -code error "Failed to create image surface: $itype" }
                    
                    variable canvas_next_id
                    set id "img[incr canvas_next_id]"
                    variable canvas_images; variable canvas_image_defs
                    dict set canvas_images $id $surf
                    dict set canvas_image_defs $id [list $itype $args]
                    variable canvas_images_owned
                    lappend canvas_images_owned($cmd) $id
                    return $id
                } elseif {$type eq "delete"} {
                    set id [lindex $args 1]
                    variable canvas_images
                    if {[dict exists $canvas_images $id]} {
                        set surf [dict get $canvas_images $id]
                        gtk_ffi::call cairo_surface_destroy void pointer $surf
                        dict unset canvas_images $id
                    }
                    variable canvas_images_owned
                    if {[info exists canvas_images_owned($cmd)]} {
                        set idx [lsearch -exact $canvas_images_owned($cmd) $id]
                        if {$idx >= 0} {
                            set canvas_images_owned($cmd) [lreplace $canvas_images_owned($cmd) $idx $idx]
                        }
                    }
                }
                return ""
            }
            "dump" {
                set items {}
                foreach id $canvas_zorder($cmd) {
                    set item [dict get $canvas_items($cmd) $id]
                    set clean_item {}
                    dict for {k v} $item { if {[string index $k 0] ne "_"} { lappend clean_item $k $v } }
                    lappend items [list $id $clean_item]
                }
                
                set config {}
                foreach opt {-grid -gridcolor -snap -width -height} {
                    catch { lappend config $opt [$cmd cget $opt] }
                }
                
                variable canvas_pattern_defs; variable canvas_image_defs
                return [list items $items bindings $canvas_bindings($cmd) config $config patterns $canvas_pattern_defs images $canvas_image_defs]
            }
            "load" {
                set data [lindex $args 0]
                # Clear current items
                set canvas_items($cmd) [dict create]
                set canvas_zorder($cmd) {}
                
                # Restore patterns and images if present
                variable canvas_patterns; variable canvas_images
                if {[dict exists $data patterns]} {
                    dict for {id def} [dict get $data patterns] {
                        if {![dict exists $canvas_patterns $id]} {
                            catch { $cmd gradient create {*}$def }
                        }
                    }
                }
                if {[dict exists $data images]} {
                    dict for {id def} [dict get $data images] {
                        if {![dict exists $canvas_images $id]} {
                            catch { $cmd image create {*}$def }
                        }
                    }
                }
                
                # Restore items
                set items [dict get $data items]
                set max_id 0
                foreach entry $items {
                    lassign $entry id item
                    dict set canvas_items($cmd) $id $item
                    lappend canvas_zorder($cmd) $id
                    if {[string is integer -strict $id] && $id > $max_id} { set max_id $id }
                }
                set canvas_next_id [expr {$max_id + 1}]
                
                # Restore bindings
                if {[dict exists $data bindings]} {
                    set canvas_bindings($cmd) [dict get $data bindings]
                }
                
                # Restore config
                if {[dict exists $data config]} {
                    $cmd configure {*}[dict get $data config]
                }
                
                gtk_ffi::call gtk_widget_queue_draw void pointer $ptr
                return ""
            }
            "print" {
                set op [lindex $args 0]
                # Use standard signal_connect. %1 is the GtkPrintContext*
                $op signal_connect draw-page {pointer int} "
                    set _cr \[gtk_ffi::call gtk_print_context_get_cairo_context pointer pointer %1\]
                    gcl::canvas_render_callback $cmd 0 \$_cr 0 0
                "
            }
            "dndTarget" {
                # API: $can dndTarget actions types ?args?
                # e.g. $can dndTarget {copy move} {text/plain}
                return [gcl::canvas_dnd_target $cmd [lindex $args 0] [lindex $args 1] {*}[lrange $args 2 end]]
            }
            "dndSource" {
                return [gcl::canvas_dnd_source $cmd [lindex $args 0] {*}[lrange $args 1 end]]
            }
            "group" {
                set op [lindex $args 0]
                set group_id [lindex $args 1]
                set query [lindex $args 2]
                
                if {![dict exists $canvas_items($cmd) $group_id] || [dict get $canvas_items($cmd) $group_id type] ne "group"} {
                    return -code error "ID '$group_id' is not a group"
                }
                
                ::switch -- $op {
                    "add" {
                        set gitem [dict get $canvas_items($cmd) $group_id]
                        set children [expr {[dict exists $gitem items] ? [dict get $gitem items] : {}}]
                        foreach id [_canvas_get_items $cmd $query] {
                            if {$id eq $group_id} continue
                            if {[lsearch $children $id] == -1} {
                                lappend children $id
                                dict set canvas_items($cmd) $id parent $group_id
                            }
                        }
                        dict set gitem items $children
                        dict set canvas_items($cmd) $group_id $gitem
                    }
                    "remove" {
                        set gitem [dict get $canvas_items($cmd) $group_id]
                        set children [expr {[dict exists $gitem items] ? [dict get $gitem items] : {}}]
                        foreach id [_canvas_get_items $cmd $query] {
                            set idx [lsearch $children $id]
                            if {$idx >= 0} {
                                set children [lreplace $children $idx $idx]
                                dict unset canvas_items($cmd) $id parent
                            }
                        }
                        dict set gitem items $children
                        dict set canvas_items($cmd) $group_id $gitem
                    }
                    "children" {
                        set gitem [dict get $canvas_items($cmd) $group_id]
                        return [expr {[dict exists $gitem items] ? [dict get $gitem items] : {}}]
                    }
                }
                gtk_ffi::call gtk_widget_queue_draw void pointer $ptr
                return ""
            }
            default {
                return [::gcl::widget_command $cmd $ptr canvas $sub {*}$args]
            }
        }
    }

    # Helper to resolve item IDs/tags
    proc _canvas_get_items {cmd query} {
        variable canvas_items
        variable canvas_zorder
        
        # 1. Exact ID match
        if {[dict exists $canvas_items($cmd) $query]} { 
            return [list $query] 
        }
        
        # 2. "all" match
        if {$query eq "all"} { return $canvas_zorder($cmd) }
        
        # 3. Tag search
        set result {}
        foreach id $canvas_zorder($cmd) {
            set item [dict get $canvas_items($cmd) $id]
            if {[dict exists $item tags] && [lsearch -exact [dict get $item tags] $query] != -1} {
                lappend result $id
            }
        }
        return $result
    }

    # --- Event Callback (Hit-Testing) ---
    proc _canvas_hit_test {item x y} {
        set type [dict get $item type]
        if {[dict exists $item hidden] && [dict get $item hidden]} { return 0 }
        
        # Coordinate calculation (simplified for rc1)
        set lx $x; set ly $y
        
        set coords [dict get $item coords]
        ::switch -- $type {
            "rect" - "rounded_rect" - "oval" - "image" - "svg" - "arc" {
                if {[llength $coords] >= 4} {
                    lassign $coords x1 y1 x2 y2
                    set minx [expr {min($x1, $x2)}]; set maxx [expr {max($x1, $x2)}]
                    set miny [expr {min($y1, $y2)}]; set maxy [expr {max($y1, $y2)}]
                    if {$lx >= $minx && $lx <= $maxx && $ly >= $miny && $ly <= $maxy} { return 1 }
                }
            }
            "line" - "curve" - "polygon" - "bspline" - "arrow" {
                set minx 1e9; set miny 1e9; set maxx -1e9; set maxy -1e9
                foreach {cx cy} $coords {
                    if {![string is double -strict $cx]} continue
                    if {$cx < $minx} { set minx $cx }; if {$cx > $maxx} { set maxx $cx }
                    if {$cy < $miny} { set miny $cy }; if {$cy > $maxy} { set maxy $cy }
                }
                if {$lx >= $minx && $lx <= $maxx && $ly >= $miny && $ly <= $maxy} { return 1 }
            }
            "path" {
                set minx 1e9; set miny 1e9; set maxx -1e9; set maxy -1e9
                set i 0
                while {$i < [llength $coords]} {
                    set scmd [lindex $coords $i]; incr i
                    ::switch -- $scmd {
                        "m" - "moveto" - "l" - "lineto" {
                            set px [lindex $coords $i]; set py [lindex $coords [expr {$i+1}]]; incr i 2
                            if {$px < $minx} { set minx $px }; if {$px > $maxx} { set maxx $px }
                            if {$py < $miny} { set miny $py }; if {$py > $maxy} { set maxy $py }
                        }
                        "c" - "curveto" {
                            foreach {px py} [lrange $coords $i [expr {$i+5}]] {
                                if {$px < $minx} { set minx $px }; if {$px > $maxx} { set maxx $px }
                                if {$py < $miny} { set miny $py }; if {$py > $maxy} { set maxy $py }
                            }
                            incr i 6
                        }
                        "a" - "arcto" {
                            set px [lindex $coords $i]; set py [lindex $coords [expr {$i+1}]]; set r [lindex $coords [expr {$i+2}]]; incr i 5
                            if {[expr {$px-$r}] < $minx} { set minx [expr {$px-$r}] }; if {[expr {$px+$r}] > $maxx} { set maxx [expr {$px+$r}] }
                            if {[expr {$py-$r}] < $miny} { set miny [expr {$py-$r}] }; if {[expr {$py+$r}] > $maxy} { set maxy [expr {$py+$r}] }
                        }
                        "z" - "closepath" {}
                    }
                }
                if {$lx >= $minx && $lx <= $maxx && $ly >= $miny && $ly <= $maxy} { return 1 }
            }
            "text" {
                lassign $coords tx ty
                if {$lx >= ($tx-50) && $ly >= ($ty-10) && $lx <= ($tx+50) && $ly <= ($ty+10)} { return 1 }
            }
        }
        return 0
    }

    proc canvas_event_callback {cmd event_type controller args} {
        if {$event_type eq "motion" || $event_type eq "enter"} {
            lassign $args x y
        } elseif {$event_type eq "pressed" || $event_type eq "released"} {
            lassign $args n x y
        } else {
            set x -1; set y -1
        }
        
        variable canvas_items
        variable canvas_zorder
        variable canvas_bindings
        
        set found_id ""
        foreach id [lreverse $canvas_zorder($cmd)] {
            set item [dict get $canvas_items($cmd) $id]
            if {[gcl::_canvas_hit_test $item $x $y]} {
                set found_id $id
                break
            }
        }
        
        set state 0
        if {$controller ne ""} {
            set state [gtk_ffi::call gtk_event_controller_get_current_event_state int pointer $controller]
        }

        if {$found_id ne ""} {
            if {[dict exists $canvas_bindings($cmd) $found_id,$event_type]} {
                set script [dict get $canvas_bindings($cmd) $found_id,$event_type]
                set map [list %x $x %y $y %id $found_id %W $cmd %s $state]
                gcl::eval_callback $script $map
            }
        }
        
        # Call "all" bindings
        if {[dict exists $canvas_bindings($cmd) all,$event_type]} {
            set script [dict get $canvas_bindings($cmd) all,$event_type]
            set map [list %x $x %y $y %id $found_id %W $cmd %s $state]
            gcl::eval_callback $script $map
        }
    }

    # Helper to define the path for a primitive (without stroking/filling)
    proc _draw_item_path {cr type coords item {fill ""} {outline ""} {width 1.0} {is_print 0}} {
        ::switch -- $type {
            "line" - "curve" {
                if {[llength $coords] < 4} return
                gtk_ffi::call cairo_move_to void pointer $cr double [lindex $coords 0] double [lindex $coords 1]
                if {$type eq "line"} {
                    foreach {x y} [lrange $coords 2 end] {
                        gtk_ffi::call cairo_line_to void pointer $cr double $x double $y
                    }
                } else {
                    for {set i 2} {$i + 5 < [llength $coords]} {incr i 6} {
                        lassign [lrange $coords $i [expr {$i+5}]] x1 y1 x2 y2 x3 y3
                        gtk_ffi::call cairo_curve_to void pointer $cr double $x1 double $y1 double $x2 double $y2 double $x3 double $y3
                    }
                }
            }
            "rect" {
                if {[llength $coords] < 4} return
                lassign $coords x1 y1 x2 y2
                gtk_ffi::call cairo_rectangle void pointer $cr double $x1 double $y1 double [expr {$x2-$x1}] double [expr {$y2-$y1}]
            }
            "rounded_rect" {
                if {[llength $coords] < 4} return
                lassign $coords x1 y1 x2 y2
                set r [dict get $item radius]
                set w [expr {$x2-$x1}]; set h [expr {$y2-$y1}]
                if {$r > $w/2.0} { set r [expr {$w/2.0}] }
                if {$r > $h/2.0} { set r [expr {$h/2.0}] }
                set deg [expr {3.14159265 / 180.0}]
                gtk_ffi::call cairo_new_sub_path void pointer $cr
                gtk_ffi::call cairo_arc void pointer $cr double [expr {$x2-$r}] double [expr {$y1+$r}] double $r double [expr {-90*$deg}] double [expr {0*$deg}]
                gtk_ffi::call cairo_arc void pointer $cr double [expr {$x2-$r}] double [expr {$y2-$r}] double $r double [expr {0*$deg}] double [expr {90*$deg}]
                gtk_ffi::call cairo_arc void pointer $cr double [expr {$x1+$r}] double [expr {$y2-$r}] double $r double [expr {90*$deg}] double [expr {180*$deg}]
                gtk_ffi::call cairo_arc void pointer $cr double [expr {$x1+$r}] double [expr {$y1+$r}] double $r double [expr {180*$deg}] double [expr {270*$deg}]
                gtk_ffi::call cairo_close_path void pointer $cr
            }
            "oval" {
                if {[llength $coords] < 4} return
                lassign $coords x1 y1 x2 y2
                set cx [expr {($x1+$x2)/2.0}]; set cy [expr {($y1+$y2)/2.0}]
                set rx [expr {abs($x2-$x1)/2.0}]; set ry [expr {abs($y2-$y1)/2.0}]
                if {$rx < 0.1 || $ry < 0.1} return
                set k 0.552284749831
                gtk_ffi::call cairo_move_to void pointer $cr double [expr {$cx + $rx}] double $cy
                gtk_ffi::call cairo_curve_to void pointer $cr double [expr {$cx + $rx}] double [expr {$cy + $ry*$k}] double [expr {$cx + $rx*$k}] double [expr {$cy + $ry}] double $cx double [expr {$cy + $ry}]
                gtk_ffi::call cairo_curve_to void pointer $cr double [expr {$cx - $rx*$k}] double [expr {$cy + $ry}] double [expr {$cx - $rx}] double [expr {$cy + $ry*$k}] double [expr {$cx - $rx}] double $cy
                gtk_ffi::call cairo_curve_to void pointer $cr double [expr {$cx - $rx}] double [expr {$cy - $ry*$k}] double [expr {$cx - $rx*$k}] double [expr {$cy - $ry}] double $cx double [expr {$cy - $ry}]
                gtk_ffi::call cairo_curve_to void pointer $cr double [expr {$cx + $rx*$k}] double [expr {$cy - $ry}] double [expr {$cx + $rx}] double [expr {$cy - $ry*$k}] double [expr {$cx + $rx}] double $cy
                gtk_ffi::call cairo_close_path void pointer $cr
                if {$fill ne ""} { _apply_color $cr $fill $is_print; gtk_ffi::call cairo_fill_preserve void pointer $cr }
                if {$outline ne "" && $width > 0} { _apply_color $cr $outline $is_print; gtk_ffi::call cairo_set_line_width void pointer $cr double $width; gtk_ffi::call cairo_stroke void pointer $cr }
            }
            "arc" {
                if {[llength $coords] < 4} return
                lassign $coords x1 y1 x2 y2
                set start [expr {[dict get $item start] * (3.14159265/180.0)}]
                set extent [expr {[dict get $item extent] * (3.14159265/180.0)}]
                set cx [expr {($x1+$x2)/2.0}]; set cy [expr {($y1+$y2)/2.0}]
                set rx [expr {abs($x2-$x1)/2.0}]; set ry [expr {abs($y2-$y1)/2.0}]
                gtk_ffi::call cairo_save void pointer $cr
                gtk_ffi::call cairo_translate void pointer $cr double $cx double $cy
                gtk_ffi::call cairo_scale void pointer $cr double $rx double $ry
                gtk_ffi::call cairo_arc void pointer $cr double 0.0 double 0.0 double 1.0 double $start double [expr {$start+$extent}]
                if {$fill ne ""} {
                    gtk_ffi::call cairo_line_to void pointer $cr double 0.0 double 0.0
                    gtk_ffi::call cairo_close_path void pointer $cr
                }
                if {$fill ne ""} { _apply_color $cr $fill $is_print; gtk_ffi::call cairo_fill_preserve void pointer $cr }
                if {$outline ne "" && $width > 0} { 
                    gtk_ffi::call cairo_restore void pointer $cr
                    _apply_color $cr $outline $is_print
                    gtk_ffi::call cairo_stroke void pointer $cr
                } else {
                    gtk_ffi::call cairo_restore void pointer $cr
                }
            }
            "path" {
                set i 0; set deg [expr {3.14159265 / 180.0}]
                while {$i < [llength $coords]} {
                    set scmd [lindex $coords $i]; incr i
                    ::switch -- $scmd {
                        "M" - "m" - "moveto" { gtk_ffi::call cairo_move_to void pointer $cr double [lindex $coords $i] double [lindex $coords [expr {$i+1}]]; incr i 2 }
                        "L" - "l" - "lineto" { gtk_ffi::call cairo_line_to void pointer $cr double [lindex $coords $i] double [lindex $coords [expr {$i+1}]]; incr i 2 }
                        "C" - "c" - "curveto" { 
                            gtk_ffi::call cairo_curve_to void pointer $cr \
                                double [lindex $coords $i] double [lindex $coords [expr {$i+1}]] \
                                double [lindex $coords [expr {$i+2}]] double [lindex $coords [expr {$i+3}]] \
                                double [lindex $coords [expr {$i+4}]] double [lindex $coords [expr {$i+5}]]; incr i 6 
                        }
                        "A" - "a" - "arcto" { 
                            set rx [lindex $coords $i]; set ry [lindex $coords [expr {$i+1}]]; set rot [expr {[lindex $coords [expr {$i+2}]] * $deg}]; set large [lindex $coords [expr {$i+3}]]; set sweep [lindex $coords [expr {$i+4}]]; set x [lindex $coords [expr {$i+5}]]; set y [lindex $coords [expr {$i+6}]]; incr i 7
                            gtk_ffi::call cairo_arc void pointer $cr double $x double $y double $rx double 0.0 double [expr {2*3.14159265}]
                        }
                        "Z" - "z" - "closepath" { gtk_ffi::call cairo_close_path void pointer $cr }
                    }
                }
            }
            "polygon" {
                if {[llength $coords] < 4} return
                gtk_ffi::call cairo_move_to void pointer $cr double [lindex $coords 0] double [lindex $coords 1]
                foreach {x y} [lrange $coords 2 end] { gtk_ffi::call cairo_line_to void pointer $cr double $x double $y }
                gtk_ffi::call cairo_close_path void pointer $cr
            }
            "bspline" {
                if {[llength $coords] < 4} return
                set x0 [lindex $coords 0]
                set y0 [lindex $coords 1]
                set xN [lindex $coords end-1]
                set yN [lindex $coords end]
                set padded_coords [list $x0 $y0 $x0 $y0 {*}$coords $xN $yN $xN $yN]
                
                gtk_ffi::call cairo_move_to void pointer $cr double $x0 double $y0
                for {set i 0} {$i + 5 < [llength $padded_coords]} {incr i 2} {
                    set p1x [lindex $padded_coords $i];     set p1y [lindex $padded_coords [expr {$i+1}]]
                    set p2x [lindex $padded_coords [expr {$i+2}]]; set p2y [lindex $padded_coords [expr {$i+3}]]
                    set p3x [lindex $padded_coords [expr {$i+4}]]; set p3y [lindex $padded_coords [expr {$i+5}]]
                    set cp1x [expr {(2*$p1x + $p2x) / 3.0}]; set cp1y [expr {(2*$p1y + $p2y) / 3.0}]
                    set cp2x [expr {($p1x + 2*$p2x) / 3.0}]; set cp2y [expr {($p1y + 2*$p2y) / 3.0}]
                    set endX [expr {($p1x + 4*$p2x + $p3x) / 6.0}]; set endY [expr {($p1y + 4*$p2y + $p3y) / 6.0}]
                    gtk_ffi::call cairo_curve_to void pointer $cr double $cp1x double $cp1y double $cp2x double $cp2y double $endX double $endY
                }
            }
            "arrow" {
                if {[llength $coords] < 4} return
                lassign $coords x1 y1 x2 y2
                
                # Main line
                gtk_ffi::call cairo_move_to void pointer $cr double $x1 double $y1
                gtk_ffi::call cairo_line_to void pointer $cr double $x2 double $y2
                
                set dx [expr {$x2 - $x1}]
                set dy [expr {$y2 - $y1}]
                set len [expr {hypot($dx, $dy)}]
                if {$len > 0.0} {
                    set ux [expr {$dx / $len}]
                    set uy [expr {$dy / $len}]
                    
                    set arrow_len 12.0
                    set arrow_width 8.0
                    if {[dict exists $item arrowshape]} {
                        lassign [dict get $item arrowshape] d1 d2 d3
                        if {$d1 ne ""} { set arrow_len $d1 }
                        if {$d2 ne ""} { set arrow_width $d2 }
                    }
                    
                    set arrow_type "last"
                    if {[dict exists $item arrow]} {
                        set arrow_type [dict get $item arrow]
                    }
                    
                    if {$arrow_type eq "last" || $arrow_type eq "both"} {
                        set bx [expr {$x2 - $ux * $arrow_len}]
                        set by [expr {$y2 - $uy * $arrow_len}]
                        set ax1 [expr {$bx - $uy * ($arrow_width / 2.0)}]
                        set ay1 [expr {$by + $ux * ($arrow_width / 2.0)}]
                        set ax2 [expr {$bx + $uy * ($arrow_width / 2.0)}]
                        set ay2 [expr {$by - $ux * ($arrow_width / 2.0)}]
                        
                        gtk_ffi::call cairo_move_to void pointer $cr double $x2 double $y2
                        gtk_ffi::call cairo_line_to void pointer $cr double $ax1 double $ay1
                        gtk_ffi::call cairo_line_to void pointer $cr double $ax2 double $ay2
                        gtk_ffi::call cairo_close_path void pointer $cr
                    }
                    if {$arrow_type eq "first" || $arrow_type eq "both"} {
                        set bx [expr {$x1 + $ux * $arrow_len}]
                        set by [expr {$y1 + $uy * $arrow_len}]
                        set ax1 [expr {$bx - $uy * ($arrow_width / 2.0)}]
                        set ay1 [expr {$by + $ux * ($arrow_width / 2.0)}]
                        set ax2 [expr {$bx + $uy * ($arrow_width / 2.0)}]
                        set ay2 [expr {$by - $ux * ($arrow_width / 2.0)}]
                        
                        gtk_ffi::call cairo_move_to void pointer $cr double $x1 double $y1
                        gtk_ffi::call cairo_line_to void pointer $cr double $ax1 double $ay1
                        gtk_ffi::call cairo_line_to void pointer $cr double $ax2 double $ay2
                        gtk_ffi::call cairo_close_path void pointer $cr
                    }
                }
            }
        }
    }

    # Internal helper to draw a single item (recursive for groups)
    proc _draw_item {cmd cr item id {is_print 0}} {
        variable canvas_items
        set type [dict get $item type]
        
        gtk_ffi::call cairo_save void pointer $cr
        
        # Transformations (Hierarchical)
        lassign [dict get $item pivot] px py
        if {[dict exists $item translate]} {
            lassign [dict get $item translate] tx ty
            gtk_ffi::call cairo_translate void pointer $cr double [expr {double($tx) + double($px)}] double [expr {double($ty) + double($py)}]
        } else {
            gtk_ffi::call cairo_translate void pointer $cr double [expr {double($px)}] double [expr {double($py)}]
        }
        
        if {[dict exists $item rotate]} {
            set angle [expr {[dict get $item rotate] * (3.14159265/180.0)}]
            gtk_ffi::call cairo_rotate void pointer $cr double $angle
        }
        
        if {[dict exists $item scale]} {
            set s [dict get $item scale]
            if {[llength $s] == 2} { lassign $s sx sy } else { set sx $s; set sy $s }
            gtk_ffi::call cairo_scale void pointer $cr double $sx double $sy
        }
        
        # Undo pivot translation for drawing
        gtk_ffi::call cairo_translate void pointer $cr double [expr {-$px}] double [expr {-$py}]

        # Clipping (Hierarchical)
        if {[dict exists $item clip]} {
            set cinfo [dict get $item clip]
            if {[llength $cinfo] >= 2} {
                set ctype [lindex $cinfo 0]
                set ccoords [lindex $cinfo 1]
                _draw_item_path $cr $ctype $ccoords $item
                gtk_ffi::call cairo_clip void pointer $cr
                gtk_ffi::call cairo_new_path void pointer $cr
            }
        }

        if {$type eq "group"} {
            # Render children
            if {[dict exists $item items]} {
                foreach cid [dict get $item items] {
                    if {[dict exists $canvas_items($cmd) $cid]} {
                        _draw_item $cmd $cr [dict get $canvas_items($cmd) $cid] $cid $is_print
                    }
                }
            }
        } else {
            # Standard item rendering
            set coords [dict get $item coords]
            set fill [dict get $item fill]; set outline [dict get $item outline]; set width [dict get $item width]
            set parent [expr {[dict exists $item parent] ? [dict get $item parent] : "none"}]
            
            gtk_ffi::call cairo_new_path void pointer $cr
            gtk_ffi::call cairo_set_line_width void pointer $cr double $width
            
            if {[dict exists $item dash] && [llength [dict get $item dash]] > 0} {
                set dash_list [dict get $item dash]
                set num_dashes [llength $dash_list]
                set dash_array [gcl::malloc [expr {$num_dashes * 8}]]
                for {set i 0} {$i < $num_dashes} {incr i} {
                    gcl::poke $dash_array [expr {$i * 8}] double [lindex $dash_list $i]
                }
                gtk_ffi::call cairo_set_dash void pointer $cr pointer $dash_array int $num_dashes double 0.0
                gcl::free $dash_array
            }
            
            # Shadow pass
            if {[dict exists $item shadow]} {
                set sinfo [dict get $item shadow]
                if {[llength $sinfo] >= 4} {
                    lassign $sinfo sdx sdy scolor salpha
                    lassign [_parse_color $scolor] sr sg sb sa
                    gtk_ffi::call cairo_save void pointer $cr
                    gtk_ffi::call cairo_translate void pointer $cr double $sdx double $sdy
                    _draw_item_path $cr $type $coords $item $scolor "" $width $is_print
                    gtk_ffi::call cairo_restore void pointer $cr
                }
            }
            if {$type eq "oval" || $type eq "arc"} {
                _draw_item_path $cr $type $coords $item $fill $outline $width $is_print
            } else {
                ::switch -- $type {
                    "line" - "curve" - "rect" - "rounded_rect" - "path" - "polygon" - "bspline" - "arrow" {
                        _draw_item_path $cr $type $coords $item
                        set fill_color $fill
                        if {$type eq "arrow" && $fill_color eq ""} {
                            set fill_color $outline
                        }
                        if {$fill_color ne ""} { 
                            _apply_color $cr $fill_color $is_print
                            if {$type eq "arc"} {
                                 gtk_ffi::call cairo_line_to void pointer $cr double 0.0 double 0.0
                                 gtk_ffi::call cairo_close_path void pointer $cr
                            }
                            gtk_ffi::call cairo_fill_preserve void pointer $cr 
                        }
                        if {$outline ne "" && $width > 0} {
                            _apply_color $cr $outline $is_print
                            gtk_ffi::call cairo_stroke void pointer $cr
                        }
                    }
                    "text" {
                        if {[llength $coords] >= 2} {
                            lassign $coords x y
                            set txt [dict get $item text]; set font [dict get $item font]
                            set layout [gtk_ffi::call pango_cairo_create_layout pointer pointer $cr]
                            gtk_ffi::call pango_layout_set_markup void pointer $layout string $txt int -1
                            if {$font ne ""} {
                                set font_desc [gtk_ffi::call pango_font_description_from_string pointer string $font]
                                gtk_ffi::call pango_layout_set_font_description void pointer $layout pointer $font_desc
                                gtk_ffi::call pango_font_description_free void pointer $font_desc
                            }
                            
                            # Apply alignment calculations based on the -align option
                            set align "center"
                            if {[dict exists $item align]} {
                                set align [dict get $item align]
                            }
                            
                            set w_ptr [gcl::malloc 4]; set h_ptr [gcl::malloc 4]
                            gtk_ffi::call pango_layout_get_pixel_size void pointer $layout pointer $w_ptr pointer $h_ptr
                            set tw [gcl::peek $w_ptr 0 int]; set th [gcl::peek $h_ptr 0 int]
                            gcl::free $w_ptr; gcl::free $h_ptr
                            
                            ::switch -exact $align {
                                "topLeft" {
                                    # Coordinates are top-left, no offset needed
                                }
                                "left" {
                                    set y [expr {$y - ($th / 2.0)}]
                                }
                                "bottomLeft" {
                                    set y [expr {$y - $th}]
                                }
                                "top" {
                                    set x [expr {$x - ($tw / 2.0)}]
                                }
                                "center" {
                                    set x [expr {$x - ($tw / 2.0)}]
                                    set y [expr {$y - ($th / 2.0)}]
                                }
                                "bottom" {
                                    set x [expr {$x - ($tw / 2.0)}]
                                    set y [expr {$y - $th}]
                                }
                                "topRight" {
                                    set x [expr {$x - $tw}]
                                }
                                "right" {
                                    set x [expr {$x - $tw}]
                                    set y [expr {$y - ($th / 2.0)}]
                                }
                                "bottomRight" {
                                    set x [expr {$x - $tw}]
                                    set y [expr {$y - $th}]
                                }
                                default {
                                    # Fallback to standard centering behavior
                                    set x [expr {$x - ($tw / 2.0)}]
                                    set y [expr {$y - ($th / 2.0)}]
                                }
                            }
                            
                            gtk_ffi::call cairo_move_to void pointer $cr double $x double $y
                            if {$fill ne ""} { 
                                _apply_color $cr $fill $is_print 
                            } elseif {$outline ne ""} { 
                                _apply_color $cr $outline $is_print 
                            }
                            gtk_ffi::call pango_cairo_show_layout void pointer $cr pointer $layout
                            gtk_ffi::call g_object_unref void pointer $layout
                        }
                    }
                    "svg" {
                        if {[llength $coords] >= 2} {
                            lassign $coords x y
                            if {[dict exists $item _rsvg_handle]} {
                                set handle [dict get $item _rsvg_handle]
                            } else {
                                set data [dict get $item data]
                                set handle 0
                                if {$data ne ""} {
                                    set handle [gtk_ffi::call rsvg_handle_new_from_data pointer string $data size [string length $data] pointer 0]
                                    if {$handle != 0} {
                                        dict set canvas_items($cmd) $id _rsvg_handle $handle
                                    }
                                }
                            }
                            if {$handle != 0} {
                                gtk_ffi::call cairo_save void pointer $cr
                                gtk_ffi::call cairo_translate void pointer $cr double $x double $y
                                gtk_ffi::call rsvg_handle_render_cairo int pointer $handle pointer $cr
                                gtk_ffi::call cairo_restore void pointer $cr
                            }
                        }
                    }
                    "image" {
                        if {[llength $coords] >= 2} {
                            lassign $coords x y
                            set file [dict get $item image]
                            if {$file ne ""} {
                                variable canvas_images
                                if {[dict exists $canvas_images $file]} {
                                    set surf [dict get $canvas_images $file]
                                    gtk_ffi::call cairo_set_source_surface void pointer $cr pointer $surf double $x double $y
                                    gtk_ffi::call cairo_paint void pointer $cr
                                } else {
                                    set pixbuf [_get_pixbuf $file]
                                    if {$pixbuf != 0} {
                                        gtk_ffi::call gdk_cairo_set_source_pixbuf void pointer $cr pointer $pixbuf double $x double $y
                                        gtk_ffi::call cairo_paint void pointer $cr
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        
        gtk_ffi::call cairo_restore void pointer $cr
    }

    proc canvas_render_callback {cmd ptr cr w h} {
        variable canvas_items
        variable canvas_zorder
        
        if {![info exists canvas_items($cmd)]} { return }
        set is_print [expr {$ptr == 0}]
        
        # 0. Draw Background
        variable canvas_background
        set bg $canvas_background($cmd)
        if {$bg ne ""} {
            lassign [_parse_color $bg] br bg bb ba
            gtk_ffi::call cairo_set_source_rgba void pointer $cr double $br double $bg double $bb double $ba
            gtk_ffi::call cairo_paint void pointer $cr
        }
        
        # 0.1 Draw Grid
        set spacing [$cmd cget -grid]
        if {$spacing > 0} {
            set gcolor [$cmd cget -gridcolor]
            lassign [_parse_color $gcolor] gr gg gb ga
            gtk_ffi::call cairo_save void pointer $cr
            gtk_ffi::call cairo_set_source_rgba void pointer $cr double $gr double $gg double $gb double [expr {$ga * 0.3}]
            gtk_ffi::call cairo_set_line_width void pointer $cr double 0.5
            for {set x 0} {$x < $w} {set x [expr {$x + $spacing}]} {
                gtk_ffi::call cairo_move_to void pointer $cr double $x double 0
                gtk_ffi::call cairo_line_to void pointer $cr double $x double $h
            }
            for {set y 0} {$y < $h} {set y [expr {$y + $spacing}]} {
                gtk_ffi::call cairo_move_to void pointer $cr double 0 double $y
                gtk_ffi::call cairo_line_to void pointer $cr double $w double $y
            }
            gtk_ffi::call cairo_stroke void pointer $cr
            gtk_ffi::call cairo_restore void pointer $cr
        }

        foreach id $canvas_zorder($cmd) {
            set item [dict get $canvas_items($cmd) $id]
            # Only draw top-level items (orphans are drawn by groups)
            if {![dict exists $item parent]} {
                _draw_item $cmd $cr $item $id $is_print
            }
        }
    }

    proc _get_pixbuf {file} {
        variable pixbuf_cache
        if {[dict exists $pixbuf_cache $file]} { return [dict get $pixbuf_cache $file] }
        set pixbuf [gtk_ffi::call gdk_pixbuf_new_from_file pointer string $file pointer 0]
        dict set pixbuf_cache $file $pixbuf
        return $pixbuf
    }

    # Helper to parse color to RGBA list {r g b a}
    proc _parse_color {color} {
        # 1. Handle RGBA list {r g b a}
        if {[llength $color] == 4 && [string is double [lindex $color 0]]} {
            return $color
        }
        
        # 2. Handle hex
        if {[string index $color 0] eq "#"} {
            set hex [string range $color 1 end]
            if {[string length $hex] == 6} {
                scan $hex %2x%2x%2x r g b
                return [list [expr {$r/255.0}] [expr {$g/255.0}] [expr {$b/255.0}] 1.0]
            }
        }
        
        # 3. Standard GDK path
        if {$color eq ""} { return {0 0 0 0} }
        set rgba [gcl::malloc 16]
        if {[gtk_ffi::call gdk_rgba_parse int pointer $rgba string $color]} {
            set r [gtk_ffi::peek $rgba 0 float]
            set g [gtk_ffi::peek $rgba 4 float]
            set b [gtk_ffi::peek $rgba 8 float]
            set a [gtk_ffi::peek $rgba 12 float]
            gcl::free $rgba
            return [list $r $g $b $a]
        }
        gcl::free $rgba
        return {0.0 0.0 0.0 1.0}
    }

    # Helper to apply color string or RGBA list
    proc _apply_color {cr color {is_print 0}} {
        variable canvas_patterns
        # Check for pattern/gradient ID
        if {[dict exists $canvas_patterns $color]} {
            set pat [dict get $canvas_patterns $color]
            gtk_ffi::call cairo_set_source void pointer $cr pointer $pat
            return
        }

        # Handle RGBA list {r g b a}
        if {[llength $color] == 4 && [string is double [lindex $color 0]]} {
            lassign $color r g b a
            gtk_ffi::call cairo_set_source_rgba void pointer $cr double $r double $g double $b double $a
            return
        }
        
        # Print-safe path for stability
        if {$is_print} {
            lassign [_parse_color $color] r g b a
            gtk_ffi::call cairo_set_source_rgba void pointer $cr double $r double $g double $b double $a
            return
        }

        # Standard GDK path
        lassign [_parse_color $color] r g b a
        gtk_ffi::call cairo_set_source_rgba void pointer $cr double $r double $g double $b double $a
    }

    ## @brief Cleans up all resources associated with a canvas widget.
    ## @details Unreferences Pango/Cairo surfaces and unsets namespace arrays to prevent memory leaks.
    proc canvas_cleanup {cmd} {
        variable canvas_items
        variable canvas_zorder
        variable canvas_bindings
        variable canvas_background
        variable canvas_controllers
        variable canvas_patterns
        variable canvas_images
        variable canvas_pattern_defs
        variable canvas_image_defs
        variable canvas_patterns_owned
        variable canvas_images_owned

        # 1. Destroy all gradients/patterns owned by this canvas
        if {[info exists canvas_patterns_owned($cmd)]} {
            foreach id $canvas_patterns_owned($cmd) {
                if {[dict exists $canvas_patterns $id]} {
                    set pat [dict get $canvas_patterns $id]
                    gtk_ffi::call cairo_pattern_destroy void pointer $pat
                    dict unset canvas_patterns $id
                    dict unset canvas_pattern_defs $id
                }
            }
            unset canvas_patterns_owned($cmd)
        }

        # 2. Destroy all images owned by this canvas
        if {[info exists canvas_images_owned($cmd)]} {
            foreach id $canvas_images_owned($cmd) {
                if {[dict exists $canvas_images $id]} {
                    set surf [dict get $canvas_images $id]
                    gtk_ffi::call cairo_surface_destroy void pointer $surf
                    dict unset canvas_images $id
                    dict unset canvas_image_defs $id
                }
            }
            unset canvas_images_owned($cmd)
        }

        # 3. Clean up the instance-specific arrays
        unset -nocomplain canvas_items($cmd)
        unset -nocomplain canvas_zorder($cmd)
        unset -nocomplain canvas_bindings($cmd)
        unset -nocomplain canvas_background($cmd)
        unset -nocomplain canvas_controllers($cmd)
    }
}
