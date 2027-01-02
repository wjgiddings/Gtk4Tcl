#!/usr/bin/tclsh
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


# Set the auto_path so demos can find the local package
set ::dashboard_root [file normalize [file dirname [info script]]]
set auto_path [linsert $auto_path 0 $::dashboard_root]
package require Gtk4Tcl

gcl::init
source [file join $::dashboard_root demos integration master_components.tcl]

# --- Exit Guard & Process Cleanup ---
rename ::exit ::gcl::real_exit
set ::gcl::exit_allowed 0

set ::spawned_channels {}
set ::spawned_pids {}

proc _kill_pid {p} {
    if {[gcl::is_windows]} {
        catch { exec taskkill /F /T /PID $p }
    } else {
        catch { exec kill -9 $p }
    }
}

proc cleanup_spawned_demos {} {
    global spawned_channels spawned_pids
    # 1. Close open pipeline channels and kill known PIDs
    foreach ch $spawned_channels {
        catch {
            set pids [pid $ch]
            foreach p $pids {
                _kill_pid $p
            }
            close $ch
        }
    }
    set spawned_channels {}

    foreach p $spawned_pids {
        _kill_pid $p
    }
    set spawned_pids {}

    # 2. Cleanup temp PID files from disk
    set glob_pids [glob -nocomplain [file join [gcl::temp_dir] "gtk4tcl_dashboard_*_pids"]]
    foreach f $glob_pids {
        catch {
            set fp [open $f r]
            set file_pids [read $fp]
            close $fp
            file delete -force $f
            foreach p $file_pids {
                set p [string trim $p]
                if {$p ne "" && [string is integer -strict $p]} {
                    _kill_pid $p
                }
            }
        }
    }

    # 3. Comprehensive process pattern cleanup fallback (Unix only)
    if {![gcl::is_windows]} {
        catch { exec pkill -9 -f "tclsh .*demos" }
        catch { exec pkill -9 -f "tclsh .*card_demo" }
        catch { exec pkill -9 -f "tclsh .*master_components" }
        catch { exec pkill -9 -f "tclsh .*_demo.tcl" }
    }
}
gcl::on_shutdown cleanup_spawned_demos

# Function to launch a demo in a fully isolated background process
proc launch_demo {rel_path args} {
    global db_win spawned_channels spawned_pids
    set full_path [file normalize [file join $::dashboard_root "demos" $rel_path]]
    puts "Launching $full_path..."
    
    if {[catch {
        set old_libpath ""
        if {[info exists ::env(TCLLIBPATH)]} { set old_libpath $::env(TCLLIBPATH) }
        set ::env(TCLLIBPATH) $::dashboard_root
        
        # Open pipe in non-blocking mode to keep channel handle for cleanup
        set exe [info nameofexecutable]
        if {$exe eq ""} { set exe "tclsh" }
        set pipe [open "|[list $exe $full_path]" r]
        fconfigure $pipe -blocking 0
        lappend spawned_channels $pipe
        
        set pids [pid $pipe]
        foreach p $pids {
            lappend spawned_pids $p
        }
        
        if {$old_libpath ne ""} {
            set ::env(TCLLIBPATH) $old_libpath
        } else {
            unset ::env(TCLLIBPATH)
        }
    } err]} {
        puts "Error launching demo: $err"
    }
}

proc ::exit {args} {
    cleanup_spawned_demos
    set ::gcl::exit_allowed 1
    ::gcl::real_exit {*}$args
}

# Define CSS for the dashboard
set css {
    window {
        background-color: #0f172a;
    }
    .header {
        padding: 20px;
        background: linear-gradient(to right, #6366f1, #a855f7);
        border-radius: 0 0 15px 15px;
        margin-bottom: 10px;
    }
    .header label {
        color: white;
        font-family: 'Outfit', sans-serif;
    }
    .demo-card {
        background: #1e293b;
        border: 1px solid #334155;
        border-radius: 8px;
        margin: 5px;
        padding: 2px;
        min-width: 180px;
        min-height: 40px;
    }
    .demo-btn {
        background: transparent;
        color: #f8fafc;
        border: none;
        border-radius: 6px;
        padding: 8px 12px;
        font-weight: bold;
    }
    .src-btn {
        background: transparent;
        color: #94a3b8;
        border: none;
        border-radius: 6px;
        padding: 8px;
    }
    .src-btn:hover {
        background: #334155;
    }
    .source-text {
        font-family: 'Fira Code', 'Courier New', monospace;
        background-color: #1e1e1e;
        color: #d4d4d4;
        font-size: 13px;
        padding: 10px;
    }
}

# Create the main window
set db_win [gcl::window -title "Gtk4Tcl Dashboard" -width 900 -height 700 -style $css -onClose {
    cleanup_spawned_demos
    set ::gcl::exit_allowed 1
    ::gcl::real_exit 0
}]
$db_win signal_connect destroy {} { 
    cleanup_spawned_demos
    set ::gcl::exit_allowed 1
    ::gcl::real_exit 0
}

set db_vbox [gcl::box -orientation vertical]
$db_win add $db_vbox

# Header
set header [gcl::centerBox -style "padding: 20px; background: #0f172a;"]
$db_vbox add $header -fill 1 -expand 0

# 1. Left Section (Logo)
set left_box [gcl::box -orientation horizontal -spacing 15 -halign start]
set logo [gcl::image -file [file join $::dashboard_root demos assets dashboard_logo_original_cropped.png] -pixelSize 64]
$left_box add $logo
$header add $left_box -side start

# 2. Center Section (Title)
set title_vbox [gcl::box -orientation vertical -spacing 2 -halign center]
$title_vbox add [gcl::label -text "<span size='xx-large' weight='bold'>Gtk4Tcl Dashboard</span>" -useMarkup 1 -halign center -style "label { color: #ffffff; }"]
$title_vbox add [gcl::label -text "Interactive Widget Demonstration Suite" -style "label { color: #cbd5e1; }" -halign center]
$header add $title_vbox -side center

# 3. Right Section (Statistics)
set stats_box [gcl::box -orientation vertical -spacing 4 -valign center -halign end]
$header add $stats_box -side end

set gtk_major [gtk_ffi::call gtk_get_major_version uint]
set gtk_minor [gtk_ffi::call gtk_get_minor_version uint]
set gtk_micro [gtk_ffi::call gtk_get_micro_version uint]
set gtk_ver "$gtk_major.$gtk_minor.$gtk_micro"

set stats [list \
    [list "Gtk4Tcl" $gcl::LIBRARY_VERSION] \
    [list "Tcl/Tk" [info patchlevel]] \
    [list "GTK" $gtk_ver] \
]

foreach s $stats {
    set sbox [gcl::box -orientation horizontal -spacing 8 -halign end]
    $sbox add [gcl::label -text [lindex $s 0] -style "label { color: #94a3b8; font-size: 0.85em; }"]
    $sbox add [gcl::label -text [lindex $s 1] -style "label { color: white; font-weight: bold; font-size: 0.85em; }"]
    $stats_box add $sbox
}

set about_btn [gcl::button -label "About & License" -styleClass "suggested-action" -onClicked {show_about_dialog}]
$stats_box add $about_btn

# Search/Filter
set search_box [gcl::box -orientation horizontal -spacing 10 -style "padding: 10px;"]
$search_box add [gcl::label -text "Filter:" -style "color: #94a3b8;"]
set filter_pattern "*"
set filter_ent [gcl::entry -placeholder "Search widgets..." -variable filter_pattern -tooltip "Type to filter widgets. Use '*' to show all items."]
$search_box add $filter_ent -expand 1 -fill 1
$db_vbox add $search_box

# Notebook for separating demos
set db_nb [gcl::notebook -style "notebook { background-color: #0f172a; padding: 5px; }"]
$db_vbox add $db_nb -expand 1 -fill 1

# Tab 1: Widget Demos
set sw_widgets [gcl::scrolledWindow]
$db_nb add $sw_widgets -label "Widget Demos"

# Tab 2: Command Demos
set sw_commands [gcl::scrolledWindow]
$db_nb add $sw_commands -label "Command Demos"

# Tab 3: Graphics
set sw_graphics [gcl::scrolledWindow]
$db_nb add $sw_graphics -label "Graphics"

# Tab 4: Media
set sw_media [gcl::scrolledWindow]
$db_nb add $sw_media -label "Media"

# Tab 5: Games
set sw_games [gcl::scrolledWindow]
$db_nb add $sw_games -label "Games"

# Tab 6: Integration Demos
set sw_integration [gcl::scrolledWindow]
$db_nb add $sw_integration -label "Integration"

# Tab 7: Samples
set sw_samples [gcl::scrolledWindow]
$db_nb add $sw_samples -label "Samples"

# Tab 8: Master Suite (Unified)
set master_view [master_demo::create_master_dashboard_view]
$db_nb add $master_view -label "Master Suite"

# Track which tabs are loaded
array set tab_loaded {0 0 1 0 2 0 3 0 4 0 5 0 6 0 7 0}

# Filter matcher for demo categories
proc filter_demo_match {subdir fname filter} {
    if {$filter eq "" || $filter eq "*"} { return 1 }
    set f [string tolower $fname]
    if {$subdir eq "widgets"} {
        if {$filter eq "buttons"   && [regexp {button|switch|scale|shortcut_label|toggle} $f]} { return 1 }
        if {$filter eq "layouts"   && [regexp {box|grid|frame|paned|flowbox|stack|notebook|overlay|scrolled|revealer|expander|fixed|viewport|headerbar} $f]} { return 1 }
        if {$filter eq "lists"     && [regexp {combobox|dropdown|list|columnview|gridview|tree|table|spreadsheet|shuttle} $f]} { return 1 }
        if {$filter eq "text"      && [regexp {label|text|sourceview|markdown|rich_text|latex} $f]} { return 1 }
        if {$filter eq "dialogs"   && [regexp {window|dialog|infobar|actionbar|assistant} $f]} { return 1 }
        if {$filter eq "advanced"  && ![regexp {button|switch|scale|shortcut_label|toggle|box|grid|frame|paned|flowbox|stack|notebook|overlay|scrolled|revealer|expander|fixed|viewport|headerbar|combobox|dropdown|list|columnview|gridview|tree|table|spreadsheet|shuttle|label|text|sourceview|markdown|rich_text|latex|window|dialog|infobar|actionbar|assistant} $f]} { return 1 }
    } elseif {$subdir eq "commands"} {
        if {$filter eq "system"    && [regexp {debug|monitors|shortcuts|keyfile|clipboard|app_settings|profile|lint|config} $f]} { return 1 }
        if {$filter eq "uiconstruct" && ![regexp {debug|monitors|shortcuts|keyfile|clipboard|app_settings|profile|lint|config} $f]} { return 1 }
    } elseif {$subdir eq "graphics"} {
        if {$filter eq "redbook"   && [regexp {redbook} $f]} { return 1 }
        if {$filter eq "canvas"    && [regexp {canvas|vector|cairo|custom_draw} $f]} { return 1 }
        if {$filter eq "nehe"      && [regexp {nehe} $f]} { return 1 }
        if {$filter eq "gl"        && [regexp {gl|3d|opengl} $f] && ![regexp {nehe} $f] && ![regexp {redbook} $f]} { return 1 }
        if {$filter eq "images"    && [regexp {pixbuf|image|picture|icon|svg|filmstrip} $f]} { return 1 }
        if {$filter eq "print"     && [regexp {print} $f]} { return 1 }
        if {$filter eq "misc"      && ![regexp {canvas|vector|cairo|custom_draw|gl|3d|opengl|pixbuf|image|picture|icon|svg|filmstrip|print|redbook} $f]} { return 1 }
    } elseif {$subdir eq "games"} {
        if {$filter eq "arcade"    && [regexp {asteroids|breakout|invaders|missile|pacman|pong|gl_catch} $f]} { return 1 }
        if {$filter eq "board"     && ![regexp {asteroids|breakout|invaders|missile|pacman|pong|gl_catch} $f]} { return 1 }
    } elseif {$subdir eq "integration"} {
        if {$filter eq "data"      && [regexp {flowbox|list_tree|sorter|file_explorer|table|filtering|model|data} $f]} { return 1 }
        if {$filter eq "web"       && [regexp {web|bridge} $f]} { return 1 }
        if {$filter eq "editors"   && ![regexp {flowbox|list_tree|sorter|file_explorer|table|filtering|model|data|web|bridge} $f]} { return 1 }
    }
    return 0
}

# Helper to add filtered cards to a grid
proc add_filtered_demo_cards {subdir grid_target var_name filter} {
    upvar $var_name cards
    set files [lsort [glob -nocomplain [file join $::dashboard_root demos $subdir *.tcl]]]
    set row 0
    set col 0
    set max_cols 4
    foreach fpath $files {
        set fname [file tail $fpath]
        if {![filter_demo_match $subdir $fname $filter]} continue

        set label_text [string map {"_demo.tcl" "" ".tcl" ""} $fname]
        set label_text [string map {"_" " "} $label_text]
        set label_text [string totitle $label_text]
        
        set card [gcl::box -orientation horizontal -spacing 2 -styleClass "demo-card"]
        set run_btn [gcl::button -text $label_text -styleClass "demo-btn" -onClicked "launch_demo $subdir/$fname"]
        set src_btn [gcl::button -iconName "text-x-script-symbolic" -styleClass "src-btn" -onClicked "show_source $subdir/$fname" -tooltip "View Source"]
        
        $card add $run_btn -expand 1 -fill 1
        $card add $src_btn
        
        $grid_target add $card -column $col -row $row
        lappend cards "$subdir/$fname" $card
        
        incr col
        if {$col >= $max_cols} {
            set col 0
            incr row
        }
    }
}

# Helper to populate tab with sub-notebook groups
proc populate_tab {args} {
    global tab_loaded sw_widgets sw_commands sw_graphics sw_media sw_games sw_integration sw_samples demo_cards
    set index [lindex $args end]
    if {![string is integer -strict $index]} { return }
    if {[info exists tab_loaded($index)] && $tab_loaded($index)} return
    set tab_loaded($index) 1
    
    ::switch -- $index {
        0 { 
            set sub_nb [gcl::notebook]
            foreach {label grp} {
                "Buttons & Inputs" "buttons"
                "Containers & Layout" "layouts"
                "Lists & Data" "lists"
                "Text & Display" "text"
                "Dialogs & Windows" "dialogs"
                "Advanced & Misc" "advanced"
            } {
                set sw [gcl::scrolledWindow]
                set flow [gcl::grid -columnSpacing 10 -rowSpacing 10 -style "padding: 15px;"]
                $sw add $flow
                add_filtered_demo_cards "widgets" $flow demo_cards $grp
                $sub_nb add $sw -label $label
            }
            $sw_widgets add $sub_nb
        }
        1 { 
            set sub_nb [gcl::notebook]
            foreach {label grp} {
                "System & Environment" "system"
                "UI Construction" "uiconstruct"
            } {
                set sw [gcl::scrolledWindow]
                set flow [gcl::grid -columnSpacing 10 -rowSpacing 10 -style "padding: 15px;"]
                $sw add $flow
                add_filtered_demo_cards "commands" $flow demo_cards $grp
                $sub_nb add $sw -label $label
            }
            $sw_commands add $sub_nb
        }
        2 {
            set sub_nb [gcl::notebook]
            foreach {label grp} {
                "Canvas & Drawing" "canvas"
                "3D & OpenGL" "gl"
                "NeHe Demos" "nehe"
                "Red Book Demos" "redbook"
                "Images & Pixbuf" "images"
                "Printing" "print"
                "Graphics Misc" "misc"
            } {
                set sw [gcl::scrolledWindow]
                set flow [gcl::grid -columnSpacing 10 -rowSpacing 10 -style "padding: 15px;"]
                $sw add $flow
                add_filtered_demo_cards "graphics" $flow demo_cards $grp
                $sub_nb add $sw -label $label
            }
            $sw_graphics add $sub_nb
        }
        3 {
            set flow [gcl::grid -columnSpacing 10 -rowSpacing 10 -style "padding: 15px;"]
            $sw_media add $flow
            add_demo_cards "media" $flow demo_cards
        }
        4 {
            set sub_nb [gcl::notebook]
            foreach {label grp} {
                "Arcade & Action" "arcade"
                "Board & Puzzle" "board"
            } {
                set sw [gcl::scrolledWindow]
                set flow [gcl::grid -columnSpacing 10 -rowSpacing 10 -style "padding: 15px;"]
                $sw add $flow
                add_filtered_demo_cards "games" $flow demo_cards $grp
                $sub_nb add $sw -label $label
            }
            $sw_games add $sub_nb
        }
        5 { 
            set sub_nb [gcl::notebook]
            foreach {label grp} {
                "Data & Filesystem" "data"
                "Web & IPC" "web"
                "Editors & Styling" "editors"
            } {
                set sw [gcl::scrolledWindow]
                set flow [gcl::grid -columnSpacing 10 -rowSpacing 10 -style "padding: 15px;"]
                $sw add $flow
                add_filtered_demo_cards "integration" $flow demo_cards $grp
                $sub_nb add $sw -label $label
            }
            $sw_integration add $sub_nb
        }
        6 {
            set flow [gcl::grid -columnSpacing 10 -rowSpacing 10 -style "padding: 15px;"]
            $sw_samples add $flow
            add_demo_cards "samples" $flow demo_cards
        }
        7 {
            master_demo::populate_perf_store_delayed
        }
    }
}

# Connect notebook switch signal
# switch-page(GtkNotebook *notebook, GtkWidget *page, guint page_num)
$db_nb signal_connect "switch-page" {pointer pointer uint} populate_tab

proc source_safely {fpath parent_win} {
    set child [interp create]
    
    # Set up the child environment first so the ::gcl namespace exists
    $child eval {
        set auto_path [linsert $auto_path 0 [file normalize [file join [pwd] ".."]]]
        set auto_path [linsert $auto_path 0 [file normalize [pwd]]]
        package require Gtk4Tcl
        
        # Override mainLoop to prevent blocking the dashboard's GTK loop
        rename ::gcl::mainLoop ::gcl::mainLoop_real
        proc ::gcl::mainLoop {} {}
        
        # Override exit to prevent the child from killing the dashboard
        # and instead destroy any windows created by the demo.
        rename ::exit ::exit_real
        proc ::exit {args} { 
            # Find all GCL windows and destroy them after current event processing
            foreach cmd [info commands] {
                if {[catch {$cmd type} t] == 0 && $t eq "window"} {
                    if {[catch {$cmd pointer} p] == 0} {
                        after idle [list catch [list gtk_ffi::call gtk_window_destroy void pointer $p]]
                        catch { rename $cmd "" }
                    }
                }
            }
            return 0
        }
    }
    
    # Now pass the raw pointer of the parent window for auto-parenting across interps
    if {$parent_win ne ""} {
        set parent_ptr [gcl::get_ptr $parent_win]
        $child eval [list set ::gcl::auto_parent $parent_ptr]
    }
    
    set err ""
    if {[catch {$child eval [list source $fpath]} e]} {
        set err $e
    }
    
    if {$err ne ""} { return -code error $err }
    
    # We do NOT delete the interpreter because the demo's GTK callbacks 
    # (tick handlers, button clicks) will continue to execute inside the child interp!
    # The interp will live as long as the dashboard.
}





proc show_source {rel_path args} {
    global db_win
    set fpath [file normalize [file join $::dashboard_root "demos" $rel_path]]
    set swin [gcl::window -title "Source: [file tail $rel_path]" -width 800 -height 600 -transient $db_win -destroyWithParent 1]
    
    set hb [gcl::headerBar]
    $swin configure -titlebar $hb
    set btn [gcl::button -label "Export UI to XML" -styleClass "suggested-action"]
    $btn signal_connect clicked {pointer} [list export_demo_ui $rel_path]
    $hb add $btn
    
    set scr [gcl::scrolledWindow -hexpand 1 -vexpand 1]
    set txt [gcl::sourceView -styleClass "source-text" -hexpand 1 -vexpand 1 -showLineNumbers 1 -autoIndent 1 -scheme "oblivion" -language "gcl" -editable 0 -highlightCurrentLine 0]
    $txt load $fpath
    $scr add $txt
    $swin add $scr
    $swin show
}

proc export_demo_ui {rel_path args} {
    set fpath [file join $::dashboard_root "demos" $rel_path]
    set before_windows [gcl::widgets window]
    if {[catch {source_safely $fpath ""} err]} {
        puts "Error for export: $err"
        return
    }
    set after_windows [gcl::widgets window]
    
    set new_win ""
    foreach w $after_windows {
        if {[lsearch $before_windows $w] == -1} { set new_win $w; break }
    }
    
    if {$new_win eq ""} { set new_win [lindex $after_windows end] }
    
    if {$new_win ne ""} {
        set xml [$new_win export]
        set xwin [gcl::window -title "Exported XML: $rel_path" -width 600 -height 500 -transient $db_win -destroyWithParent 1]
        set xscr [gcl::scrolledWindow]
        set xtxt [gcl::sourceView -editable 0 -language "xml" -scheme "oblivion"]
        $xtxt set $xml
        $xscr add $xtxt
        $xwin add $xscr
        $xwin show
    }
}

# Function to refresh/filter the demo list
proc refresh_list {pattern} {
    global demo_cards
    foreach {file card} $demo_cards {
        set name [string map {"_demo.tcl" ""} [file tail $file]]
        if {$pattern eq "" || $pattern eq "*" || [string match -nocase "*$pattern*" $name]} {
            $card show
        } else {
            $card hide
        }
    }
}

trace add variable filter_pattern write {apply {{name1 name2 op} {
    global filter_pattern
    after idle [list refresh_list $filter_pattern]
}}}

# Populate the FlowBoxes
set demo_cards {}

# Helper to add cards
proc add_demo_cards {subdir grid_target var_name} {
    upvar $var_name cards
    set files [lsort [glob -nocomplain [file join $::dashboard_root demos $subdir *.tcl]]]
    set row 0
    set col 0
    set max_cols 4
    foreach fpath $files {
        set fname [file tail $fpath]
        set label_text [string map {"_demo.tcl" "" ".tcl" ""} $fname]
        set label_text [string map {"_" " "} $label_text]
        set label_text [string totitle $label_text]
        
        set card [gcl::box -orientation horizontal -spacing 2 -styleClass "demo-card"]
        set run_btn [gcl::button -text $label_text -styleClass "demo-btn" -onClicked "launch_demo $subdir/$fname"]
        set src_btn [gcl::button -iconName "text-x-script-symbolic" -styleClass "src-btn" -onClicked "show_source $subdir/$fname" -tooltip "View Source"]
        
        $card add $run_btn -expand 1 -fill 1
        $card add $src_btn
        
        $grid_target add $card -column $col -row $row
        lappend cards "$subdir/$fname" $card
        
        incr col
        if {$col >= $max_cols} {
            set col 0
            incr row
        }
    }
}

proc show_about_dialog {args} {
    global db_win
    set logo_path [file join [file dirname [info script]] demos assets Gtk4Tcl_logo.png]
    set win [gcl::aboutDialog \
        -width 500 -height 450 \
        -transient $db_win \
        -destroyWithParent 1 \
        -programName "Gtk4Tcl" \
        -authors { "William Giddings" "AI Assistant" } \
        -comments "A modern Tcl extension for GTK4 using FFI." \
        -copyright "Copyright 2026 William Giddings" \
        -license "GPL v3 or later" \
        -version "1.1.0" \
        -website "https://github.com/wjgiddings/Gtk4Tcl" \
        -websiteLabel "Gtk4Tcl Home" \
        -logo $logo_path \
        -systemInformation "This program is free software; you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation; either version 3 of the License, or (at your option) any later version."]
    $win present
}

set ::gcl::pop_count 0
# Populate the demo tabs BEFORE showing the window
# This ensures all categories are visible immediately.
populate_tab "" "" 0
populate_tab "" "" 1
populate_tab "" "" 2
populate_tab "" "" 3
populate_tab "" "" 4
populate_tab "" "" 5
populate_tab "" "" 6
populate_tab "" "" 7

$db_win show
gcl::mainLoop
