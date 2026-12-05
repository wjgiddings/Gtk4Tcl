# Gtk4Tcl_Shuttle.tcl
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>

namespace eval gcl {

    # Internal counter for shuttle instances
    variable shuttle_id_counter 0

    # --------------------------------------------------------------------------
    # shuttle
    # --------------------------------------------------------------------------
    # @brief Creates a dual-list selector (shuttle) widget.
    # @details Allows moving items between 'Available' and 'Accepted' lists.
    # @param args Widget configuration options. 
    #   Supported options:
    #   -available {list} - Initial available items.
    #   -accepted {list} - Initial accepted items.
    # @return A two-element list containing the root widget command and a command to get the accepted items.
    # --------------------------------------------------------------------------
    proc shuttle {args} {
        variable shuttle_id_counter
        set id [incr shuttle_id_counter]
        
        # Parse args
        set available_items {}
        set accepted_items {}
        foreach {k v} $args {
            ::switch -- $k {
                -available { set available_items $v }
                -accepted { set accepted_items $v }
            }
        }
        
        # Main Layout
        set rootBox [gcl::box -orientation horizontal -spacing 10 -hexpand 1 -vexpand 1 -style "box { padding: 10px; }"]
        
        # --- LEFT COLUMN: Available ---
        set leftBox [gcl::box -orientation vertical -spacing 5 -hexpand 1 -vexpand 1]
        set lblLeft [gcl::label -text "<b>AVAILABLE</b>" -useMarkup 1 -halign start -style "label { font-size: 1.3em; letter-spacing: 1px; padding-bottom: 4px; }"]
        set search [gcl::searchEntry -hexpand 1]
        set scrollL [gcl::scrolledWindow -hPolicy never -vPolicy automatic -vexpand 1 -style "scrolledwindow { border: 1px solid #ccc; border-radius: 4px; }"]
        
        set storeL [gcl::listStore]
        foreach item $available_items { $storeL append $item }
        set selL [gcl::multiSelection $storeL]
        set lvL [gcl::listView -model $selL -hexpand 1 -vexpand 1 -style "
            listview listitem { padding: 4px; border-bottom: 1px solid #f0f0f0; }
            listview listitem:hover { background: #f8f9fa; }
            listview listitem:selected { background: #e3f2fd; color: #0d47a1; }
        "]
        
        $lvL setFactory -setup {
            set b [gcl::box]
            set l [gcl::label -halign start -hexpand 1]
            $b add $l
            list $b $l
        } -bind {
            set l %k
            $l configure -text %v
        }
        $scrollL add $lvL
        
        $leftBox add $lblLeft
        $leftBox add $search
        $leftBox add $scrollL
        
        # --- CENTER COLUMN: Controls ---
        set centerBox [gcl::box -orientation vertical -spacing 5 -valign center]
        set btnRight [gcl::button -label ">" -style "button { min-width: 45px; }"]
        set btnAllRight [gcl::button -label ">>" -style "button { min-width: 45px; }"]
        set btnLeft [gcl::button -label "<" -style "button { min-width: 45px; }"]
        set btnAllLeft [gcl::button -label "<<" -style "button { min-width: 45px; }"]
        set btnReset [gcl::button -iconName "view-refresh-symbolic" -tooltip "Reset to Initial State" -style "button { min-width: 45px; margin-top: 15px; }"]
        
        $centerBox add $btnRight
        $centerBox add $btnAllRight
        $centerBox add $btnLeft
        $centerBox add $btnAllLeft
        $centerBox add $btnReset
        
        # --- RIGHT COLUMN: Accepted ---
        set rightBox [gcl::box -orientation vertical -spacing 5 -hexpand 1 -vexpand 1]
        set lblRight [gcl::label -text "<b>ACCEPTED</b>" -useMarkup 1 -halign start -style "label { font-size: 1.3em; letter-spacing: 1px; padding-bottom: 4px; }"]
        # Dummy search entry to balance the layout heights exactly
        set dummySearch [gcl::searchEntry -hexpand 1 -sensitive 0 -opacity 0]
        set scrollR [gcl::scrolledWindow -hPolicy never -vPolicy automatic -vexpand 1 -style "scrolledwindow { border: 1px solid #ccc; border-radius: 4px; }"]
        
        set storeR [gcl::listStore]
        foreach item $accepted_items { $storeR append $item }
        set selR [gcl::multiSelection $storeR]
        set lvR [gcl::listView -model $selR -hexpand 1 -vexpand 1 -style "
            listview listitem { padding: 4px; border-bottom: 1px solid #f0f0f0; }
            listview listitem:hover { background: #f8f9fa; }
            listview listitem:selected { background: #e3f2fd; color: #0d47a1; }
        "]
        
        $lvR setFactory -setup {
            set b [gcl::box]
            set l [gcl::label -halign start -hexpand 1]
            $b add $l
            list $b $l
        } -bind {
            set l %k
            $l configure -text %v
        }
        $scrollR add $lvR
        
        $rightBox add $lblRight
        $rightBox add $dummySearch
        $rightBox add $scrollR
        
        # Pack Main Box
        $rootBox add $leftBox
        $rootBox add $centerBox
        $rootBox add $rightBox
        
        # --- BEHAVIOR & LOGIC ---
        
        $btnRight configure -onClicked [list ::gcl::_shuttle_move $selL $storeL $storeR 0]
        $btnAllRight configure -onClicked [list ::gcl::_shuttle_move $selL $storeL $storeR 1]
        $btnLeft configure -onClicked [list ::gcl::_shuttle_move $selR $storeR $storeL 0]
        $btnAllLeft configure -onClicked [list ::gcl::_shuttle_move $selR $storeR $storeL 1]
        $btnReset configure -onClicked [list ::gcl::_shuttle_reset $storeL $storeR $available_items $accepted_items]
        
        # Filter Logic Hook
        $search signal_connect "search-changed" {} [list ::gcl::_shuttle_filter $search $storeL]
        
        # State encapsulation
        proc ::gcl::get_accepted_$id {} [list ::gcl::_shuttle_get_accepted $storeR]
        
        # Return the root container and the getters
        return [list $rootBox ::gcl::get_accepted_$id]
    }
    
    proc _shuttle_move {sel sourceStore destStore moveAll} {
        if {$moveAll} {
            set cnt [$sourceStore count]
            for {set i 0} {$i < $cnt} {incr i} {
                set item [$sourceStore get $i]
                $destStore append $item
            }
            $sourceStore clear
        } else {
            # Get selected indices
            set selected [$sel getSelection]
            # Must remove from source from highest index down to avoid shifting issues
            set selected [lsort -integer -decreasing $selected]
            foreach idx $selected {
                set item [$sourceStore get $idx]
                $destStore append $item
                $sourceStore remove $idx
            }
        }
        # Deselect all after move to prevent stale selection state
        catch { gtk_ffi::call gtk_selection_model_unselect_all bool pointer [$sel pointer] }
    }

    proc _shuttle_get_accepted {store} {
        set cnt [$store count]
        set res {}
        for {set i 0} {$i < $cnt} {incr i} {
            lappend res [$store get $i]
        }
        return $res
    }
    
    proc _shuttle_reset {storeL storeR available_items accepted_items} {
        $storeL clear
        $storeR clear
        foreach item $available_items {
            $storeL append $item
        }
        foreach item $accepted_items {
            $storeR append $item
        }
    }
    
    proc _shuttle_filter {search store} {
        # Optional hook for search.
    }
}
