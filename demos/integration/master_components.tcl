# master_components.tcl
# Extracted views from the Master Dashboard for integration.

namespace eval master_demo {
    variable contact_filter_text ""
    variable terminal_widget ""

    proc create_contact_view {} {
        variable contact_filter_text
        set page [gcl::box -orientation vertical -spacing 0 -hexpand 1 -vexpand 1]
        set top [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 15px; background: #f5f6fa; border-bottom: 1px solid #dcdde1; }"]
        $top add [gcl::label -text "<b>Contacts Dashboard</b>" -useMarkup 1 -style "label { font-size: 1.2em; color: #2c3e50; }"]
        $top add [gcl::box -spacing 0] -expand 1
        set search [gcl::entry -placeholder "Filter contacts..." -style "entry { min-width: 250px; }"]
        $top add $search
        $page add $top

        set store [gcl::listStore]
        set contacts {
            { "Alice Johnson" "alice@corp.com" "Active" "Admin" "2m ago" }
            { "Bob Smith" "bob.s@webmail.co" "Pending" "User" "15m ago" }
            { "Charlie Davis" "charlie.d@host.net" "Inactive" "Editor" "1h ago" }
            { "Diana Prince" "diana.p@themis.io" "Active" "Admin" "Now" }
            { "Edward Norton" "ed.n@fightclub.com" "Active" "User" "3h ago" }
        }
        foreach c $contacts { $store append $c }

        set filter [gcl::customFilter {master_demo::run_contact_filter}]
        set filterModel [gcl::filterListModel $store $filter]

        set cv [gcl::columnView -showRowSeparators 1 -style "columnview { background: white; }"]
        set sortModel [gcl::sortListModel $filterModel [$cv getSorter]]
        $cv configure -model [gcl::selectionModel $sortModel single]

        $cv addColumn "Name" -fixedWidth 250 -resizable 1 -sorter [gcl::stringSorter 0] -setup {
            set box [gcl::box -orientation horizontal -spacing 10]
            set icon [gcl::image -iconName "avatar-default-symbolic" -style "image { opacity: 0.5; }"]
            set name [gcl::label -style "label { font-weight: bold; }"]
            $box add $icon; $box add $name
            gcl::assets set $box [list name $name]
            return $box
        } -bind {
            set name [lindex [gcl::assets %W] 1]
            $name configure -text [lindex $::gcl::v 0]
        }

        $cv addColumn "Status" -fixedWidth 120 -resizable 1 -setup {
            return [gcl::label -style "label { border-radius: 20px; padding: 2px 10px; font-size: 0.8em; font-weight: bold; color: white; }"]
        } -bind {
            set s [lindex $::gcl::v 2]
            set bg "#7f8c8d"
            if {$s eq "Active"} { set bg "#2ecc71" }
            if {$s eq "Pending"} { set bg "#f1c40f" }
            if {$s eq "Inactive"} { set bg "#e74c3c" }
            %W configure -text $s -style "label { background: $bg; }"
        }

        $cv addColumn "Last Active" -expand 1 -resizable 1 -setup {
            return [gcl::label -style "label { opacity: 0.6; }"]
        } -bind {
            %W configure -text [lindex $::gcl::v 4]
        }

        set scroll [gcl::scrolledWindow -vexpand 1 -hexpand 1]
        $scroll add $cv
        $page add $scroll -expand 1

        $search signal_connect "changed" {} [subst {
            set master_demo::contact_filter_text \[%W get\]
            gtk_ffi::call gtk_filter_changed void pointer [$filter pointer] int 0
        }]
        
        # Store filter for signal access
        set ${page}_filter $filter
        return $page
    }

    proc run_contact_filter {item} {
        variable contact_filter_text
        set name [lindex [gcl::_cv_get_data $item] 0]
        if {$contact_filter_text eq ""} { return 1 }
        return [string match -nocase "*$contact_filter_text*" $name]
    }

    variable perf_store ""

    proc create_performance_view {} {
        variable perf_store
        set page [gcl::box -orientation vertical -spacing 0 -hexpand 1 -vexpand 1]
        set top [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 15px; background: #f5f6fa; border-bottom: 1px solid #dcdde1; }"]
        $top add [gcl::label -text "<b>Performance Stress Test</b> (10,000 Records)" -useMarkup 1]
        $page add $top

        set perf_store [gcl::listStore]
        $perf_store append {0 "Initial Record - Verification" 0} 0
        
        set cv [gcl::columnView -showRowSeparators 1]
        set sortModel [gcl::sortListModel $perf_store [$cv getSorter]]
        $cv configure -model [gcl::selectionModel $sortModel single]

        $cv addColumn "ID" -fixedWidth 80 -sorter [gcl::numericSorter 0] -setup { gcl::label -xalign 0.5 } -bind { %W configure -text [lindex $::gcl::v 0] }
        gcl::addWrappedColumn $cv "Description" 1 400 1

        set scroll [gcl::scrolledWindow -vexpand 1 -hexpand 1]
        $scroll add $cv
        $page add $scroll -expand 1
        return $page
    }

    variable perf_populated 0

    proc populate_perf_store_delayed {} {
        variable perf_store
        variable perf_populated
        if {$perf_store eq "" || $perf_populated} return
        set perf_populated 1
        
        puts "Starting performance data generation..."
        for {set i 1} {$i <= 10000} {incr i} {
            $perf_store append [list $i "Automated Record #$i - This is a stress test for line wrapping and performance. Each row contains a unique ID and a long descriptive string to ensure the ColumnView logic is pushed to its limits." [expr {int(rand()*1000)}]] $i
            if {$i % 1000 == 0} { 
                puts "Populated $i records..."
                update 
            }
        }
        puts "Performance data generation complete."
    }

    proc create_file_explorer_view {} {
        set page [gcl::box -orientation vertical -spacing 0 -hexpand 1 -vexpand 1]
        set top [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 15px; background: #f5f6fa; border-bottom: 1px solid #dcdde1; }"]
        $top add [gcl::label -text "<b>System File Explorer</b>" -useMarkup 1 -style "label { color: #2c3e50; }"]
        $page add $top

        set rootStore [gcl::listStore]
        $rootStore append [list [file tail [pwd]] [pwd] 1]

        set treeModel [gcl::treeListModel $rootStore master_demo::tree_cb -passthrough 0]
        set cv [gcl::columnView -model [gcl::selectionModel $treeModel single]]

        $cv addColumn "Name" -expand 1 -resizable 1 -setup {
            set exp [gcl::treeExpander]; set box [gcl::box -orientation horizontal -spacing 8]
            set icon [gcl::image -iconName "folder-symbolic" -style "image { opacity: 0.6; }"]
            set name [gcl::label]
            $box add $icon; $box add $name; $exp add $box
            gcl::assets set $exp [list icon $icon name $name]
            return $exp
        } -bind {
            %W setRow %I; set refs [gcl::assets %W]
            set icon [lindex $refs 1]; set name [lindex $refs 3]
            set is_dir [lindex $::gcl::v 2]
            $icon configure -iconName [expr {$is_dir ? "folder-symbolic" : "text-x-generic-symbolic"}]
            $name configure -text [lindex $::gcl::v 0]
        }

        set scroll [gcl::scrolledWindow -vexpand 1 -hexpand 1]
        $scroll add $cv
        $page add $scroll -expand 1
        return $page
    }

    proc tree_cb {item} {
        set d [gcl::_cv_get_data $item]; set path [lindex $d 1]; set is_dir [lindex $d 2]
        if {!$is_dir} { return 0 }
        set s [gcl::listStore]
        foreach f [lsort -dictionary [glob -nocomplain -directory $path *]] {
            $s append [list [file tail $f] $f [file isdirectory $f]]
        }
        return [$s pointer]
    }

    proc create_gallery_view {} {
        set page [gcl::box -orientation vertical -spacing 0 -hexpand 1 -vexpand 1]
        set top [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 15px; background: #f5f6fa; border-bottom: 1px solid #dcdde1; }"]
        $top add [gcl::label -text "<b>Media Asset Gallery</b>" -useMarkup 1 -style "label { color: #2c3e50; }"]
        $page add $top

        set store [gcl::listStore]
        set icons { "audio-x-generic" "video-x-generic" "image-x-generic" "text-x-generic" "package-x-generic" "font-x-generic" }
        for {set i 1} {$i <= 100} {incr i} {
            set icon [lindex $icons [expr {$i % [llength $icons]}]]
            $store append [list "Asset #$i" "${icon}-symbolic" [expr {int(rand()*5000)}]]
        }

        set gv [gcl::gridView -minColumns 2 -maxColumns 8 -model [gcl::selectionModel $store single]]
        $gv setFactory -setup {
            set box [gcl::box -orientation vertical -spacing 5 -style "box { padding: 10px; border-radius: 8px; }"]
            set img [gcl::image -pixelSize 64 -style "image { opacity: 0.7; }"]
            set name [gcl::label -style "label { font-size: 0.8em; font-weight: bold; }"]
            set size [gcl::label -style "label { font-size: 0.7em; opacity: 0.5; }"]
            $box add $img; $box add $name; $box add $size
            gcl::assets set $box [list img $img name $name size $size]
            return $box
        } -bind {
            set refs [gcl::assets %W]
            [lindex $refs 1] configure -iconName [lindex $::gcl::v 1]
            [lindex $refs 3] configure -text [lindex $::gcl::v 0]
            [lindex $refs 5] configure -text "[lindex $::gcl::v 2] KB"
        }

        set scroll [gcl::scrolledWindow -vexpand 1 -hexpand 1]
        $scroll add $gv
        $page add $scroll -expand 1
        return $page
    }

    proc create_arcade_view {} {
        set page [gcl::box -orientation vertical -spacing 0 -hexpand 1 -vexpand 1]
        set top [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 15px; background: #f5f6fa; border-bottom: 1px solid #dcdde1; }"]
        $top add [gcl::label -text "<b>Arcade &amp; Showcases</b>" -useMarkup 1 -style "label { color: #2c3e50; font-size: 1.2em; }"]
        $page add $top

        set store [gcl::listStore]
        set games {
            { "Asteroids" "applications-games-symbolic" "Classic space shooter using complex canvas paths." "demos/games/asteroids.tcl" }
            { "Breakout" "applications-games-symbolic" "Brick-breaking arcade game with high-speed collision." "demos/games/breakout.tcl" }
            { "GL Catch" "applications-games-symbolic" "Native OpenGL falling block game with GPU shaders." "demos/games/gl_catch.tcl" }
            { "Pong" "applications-games-symbolic" "Retro tennis with CPU AI and keyboard support." "demos/games/pong.tcl" }
            { "Reversi" "applications-games-symbolic" "Strategic board game with smooth piece flipping animations." "demos/games/reversi.tcl" }
            { "Invaders" "applications-games-symbolic" "Classic alien invasion with destructible bunkers." "demos/games/invaders.tcl" }
            { "Pacman" "applications-games-symbolic" "Full-featured arcade clone with ghost AI and pathfinding." "demos/games/pacman.tcl" }
            { "Missile Cmd" "applications-games-symbolic" "Defend cities from falling ballistic missiles." "demos/games/missile_command.tcl" }
            { "Connect 4" "applications-games-symbolic" "Two-player strategy game with gravity-simulated pieces." "demos/games/connect4.tcl" }
            { "Modern Gears" "applications-graphics-symbolic" "Smooth OpenGL gear rendering with dynamic speed control." "demos/graphics/glgears_demo.tcl" }
            { "Walking Man" "applications-graphics-symbolic" "Hierarchical 3D skeletal animation using matrix stacks." "demos/graphics/glwalkingman_demo.tcl" }
            { "GL Teapot" "applications-graphics-symbolic" "High-poly teapot with environment mapping and lighting." "demos/graphics/glteapot_demo.tcl" }
            { "Marble Venus" "applications-graphics-symbolic" "Sinusoidal texture mapping on a 3D Venus de Milo torso." "demos/graphics/gltexture_marble_demo.tcl" }
            { "OBJ Statue" "applications-graphics-symbolic" "Real-time OBJ parser and custom texture rendering of Venus de Milo." "demos/graphics/globj_statue_demo.tcl" }
            { "B-Splines" "applications-graphics-symbolic" "Interactive manipulation of uniform cubic B-Splines." "demos/graphics/canvas_bspline_demo.tcl" }
        }
        foreach g $games { $store append $g }

        set gv [gcl::gridView -minColumns 2 -maxColumns 5 -model [gcl::selectionModel $store single]]
        $gv setFactory -setup {
            set box [gcl::box -orientation vertical -spacing 10 -style "box { padding: 20px; background: #ffffff; border: 1px solid #e2e8f0; border-radius: 12px; } box:hover { background: #f8fafc; border-color: #cbd5e1; }"]
            set icon [gcl::image -pixelSize 48 -style "image { color: #3b82f6; }"]
            set name [gcl::label -style "label { font-size: 1.1em; font-weight: bold; color: #1e293b; }"]
            set desc [gcl::label -wrap 1 -style "label { font-size: 0.85em; color: #64748b; min-height: 40px; }"]
            set btn [gcl::button -label "Launch Demo" -styleClass "suggested-action"]
            
            $box add $icon; $box add $name; $box add $desc; $box add $btn
            
            gcl::assets set $btn [list path ""]
            
            $btn signal_connect clicked {pointer} [list apply {{btn_w} {
                set demo_path [lindex [gcl::assets $btn_w] 1]
                if {$demo_path eq ""} return
                if {[info commands launch_demo] ne ""} {
                    set rel_path [string map {"demos/" ""} $demo_path]
                    launch_demo $rel_path
                } else {
                    set fpath [file join [pwd] $demo_path]
                    if {[catch {uplevel #0 [list source $fpath]} err]} {
                        puts "Error launching demo: $err"
                    }
                }
            }} $btn]

            gcl::assets set $box [list icon $icon name $name desc $desc btn $btn]
            return $box
        } -bind {
            set refs [gcl::assets %W]
            [lindex $refs 1] configure -iconName [lindex $::gcl::v 1]
            [lindex $refs 3] configure -text [lindex $::gcl::v 0]
            [lindex $refs 5] configure -text [lindex $::gcl::v 2]
            
            set btn [lindex $refs 7]
            gcl::assets set $btn [list path [lindex $::gcl::v 3]]
        }

        set scroll [gcl::scrolledWindow -vexpand 1 -hexpand 1 -style "scrolledwindow { background: #f1f5f9; padding: 20px; }"]
        $scroll add $gv
        $page add $scroll -expand 1
        return $page
    }

    proc create_terminal_view {} {
        variable terminal_widget
        set page [gcl::box -orientation vertical -spacing 0 -hexpand 1 -vexpand 1]
        set top [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 15px; background: #f5f6fa; border-bottom: 1px solid #dcdde1; }"]
        $top add [gcl::label -text "<b>Integrated VTE Terminal</b>" -useMarkup 1 -style "label { font-size: 1.2em; color: #2c3e50; }"]
        $top add [gcl::box -spacing 0] -expand 1

        set cmd_box [gcl::box -orientation horizontal -spacing 8]
        $top add $cmd_box
        $page add $top

        if {[catch {
            set term [gcl::terminal -font "Monospace 12" -scrollback 10000 -inputEnabled 1 -hexpand 1 -vexpand 1]
        } err]} {
            set terminal_widget ""
            $page add [gcl::label -text "Integrated VTE Terminal is not supported on Windows in v1." -halign center -valign center -hexpand 1 -vexpand 1] -expand 1 -fill 1
            return $page
        }
        set terminal_widget $term
        $page add $term -expand 1 -fill 1

        set spawn_btn [gcl::button -label "Spawn Shell" -styleClass "suggested-action"]
        $spawn_btn signal_connect clicked {pointer} [list apply {{term_w} {
            $term_w spawn "" "/bin/bash"
        }} $term]
        $cmd_box add $spawn_btn

        set clear_btn [gcl::button -label "Clear"]
        $clear_btn signal_connect clicked {pointer} [list apply {{term_w} {
            $term_w feed "\033\[2J\033\[H"
        }} $term]
        $cmd_box add $clear_btn

        after 150 [list catch [list $term spawn "" "/bin/bash"]]

        return $page
    }

    proc create_overview_view {stack help_search} {
        set page [gcl::box -orientation vertical -spacing 20 -style "box { padding: 40px; background: #0f172a; }"]
        
        set head [gcl::box -orientation vertical -spacing 10]
        $head add [gcl::label -text "<span size='32pt' weight='bold' color='white'>Welcome to Gtk4Tcl</span>" -useMarkup 1 -halign start]
        $head add [gcl::label -text "The next generation of Tcl/GTK integration." -style "label { color: #94a3b8; font-size: 1.2em; }" -halign start]
        $page add $head
        
        set search_box [gcl::box -orientation vertical -spacing 15 -style "box { background: #1e293b; padding: 30px; border-radius: 12px; border: 1px solid #334155; }"]
        $search_box add [gcl::label -text "Search User Documentation" -style "label { color: white; font-weight: bold; font-size: 1.1em; }" -halign start]
        
        set search_ent [gcl::searchEntry -placeholder "Type to search help topics (e.g. FFI, GL, Builder)..." -style "searchentry { min-height: 45px; font-size: 16px; }"]
        $search_box add $search_ent
        $page add $search_box
        
        $search_ent signal_connect "activate" {} [subst {
            set pattern \[%W get\]
            # 1. Switch to help page
            $stack configure -visibleChild "help"
            # 2. Set the search pattern in the help sidebar search
            $help_search set \$pattern
            # 3. Trigger search (via signal or manual call)
            # The signal will fire automatically when we set the text if it's bound.
        }]
        
        set stats_grid [gcl::grid -columnSpacing 20 -rowSpacing 20]
        set s1 [gcl::box -orientation vertical -spacing 5 -style "box { background: rgba(59, 130, 246, 0.1); padding: 20px; border-radius: 10px; border: 1px solid rgba(59, 130, 246, 0.2); }"]
        $s1 add [gcl::label -text "WIDGETS" -style "label { color: #3b82f6; font-weight: bold; font-size: 0.8em; }"]
        $s1 add [gcl::label -text "60+" -style "label { color: white; font-size: 2em; font-weight: bold; }"]
        $stats_grid add $s1 -column 0 -row 0
        
        set s2 [gcl::box -orientation vertical -spacing 5 -style "box { background: rgba(16, 185, 129, 0.1); padding: 20px; border-radius: 10px; border: 1px solid rgba(16, 185, 129, 0.2); }"]
        $s2 add [gcl::label -text "PERFORMANCE" -style "label { color: #10b981; font-weight: bold; font-size: 0.8em; }"]
        $s2 add [gcl::label -text "~85ms" -style "label { color: white; font-size: 2em; font-weight: bold; }"]
        $stats_grid add $s2 -column 1 -row 0
        
        $page add $stats_grid
        
        return $page
    }

    proc create_help_view {search_var_name} {
        upvar $search_var_name search_ent
        set page [gcl::box -orientation horizontal -spacing 0 -hexpand 1 -vexpand 1]
        
        # Help Sidebar (Topics)
        set sidebar [gcl::box -orientation vertical -spacing 0 -style "box { background: #0f172a; min-width: 200px; border-right: 1px solid #334155; }"]
        $page add $sidebar
        
        $sidebar add [gcl::label -text "DOCUMENTATION" -style "label { padding: 15px 15px 5px 15px; font-weight: bold; opacity: 0.5; font-size: 0.8em; color: white; }"]
        
        set search [gcl::searchEntry -placeholder "Search topics..." -style "searchentry { margin: 10px; background: rgba(255,255,255,0.05); color: white; }"]
        $sidebar add $search
        
        set topicList [gcl::listBox -style "listbox { background: transparent; border: none; } listbox row { color: #94a3b8; padding: 10px 15px; } listbox row:selected { background: #334155; color: white; }"]
        $sidebar add $topicList
        
        # Viewer Area
        set sw [gcl::scrolledWindow -hexpand 1 -vexpand 1 -style "scrolledwindow { background: #1e293b; }"]
        set tv [gcl::text -editable 0 -cursorVisible 0 -leftMargin 40 -rightMargin 40 -wrapMode word -style "textview { font-size: 14px; background: #1e293b; color: #cbd5e1; }"]
        $sw add $tv
        $page add $sw -expand 1
        
        # Define Tags via Widget Command
        $tv tag create h1 -font "Sans Bold 18" -foreground "#f8fafc"
        $tv tag create h2 -font "Sans Bold 14" -foreground "#f1f5f9"
        $tv tag create bold -weight 700 -foreground "#ffffff"
        $tv tag create code -font "Monospace 11" -foreground "#94a3b8"
        
        set topics {
            { "Getting Started" "tutorial_basics.md" }
            { "Multimedia & GL" "tutorial_multimedia.md" }
            { "UI Serialization" "tutorial_builder.md" }
            { "FFI Reference" "tutorial_ffi.md" }
        }
        
        foreach t $topics { $topicList add [gcl::label -text [lindex $t 0] -halign start] }
        
        $topicList signal_connect "row-selected" {pointer} [subst {
            if {%1 == 0} return
            set idx \[gtk_ffi::call gtk_list_box_row_get_index int pointer %1\]
            if {\$idx == -1} return
            # Map index back to original topics list (ignoring hidden rows)
            # Actually, gtk_list_box_row_get_index returns the index in the full list
            set fpath \[file join "build/doc_src" \[lindex \[lindex {$topics} \$idx\] 1\]\]
            master_demo::render_help_file $tv \$fpath
        }]

        $search signal_connect "search-changed" {} [subst {
            set pattern \[%W get\]
            set child \[gtk_ffi::call gtk_widget_get_first_child pointer pointer \[$topicList pointer\]\]
            set i 0
            while {\$child != 0} {
                set title \[lindex \[lindex {$topics} \$i\] 0\]
                if {\$pattern eq "" || \[string match -nocase "*\$pattern*" \$title\]} {
                    gtk_ffi::call gtk_widget_set_visible void pointer \$child bool 1
                } else {
                    gtk_ffi::call gtk_widget_set_visible void pointer \$child bool 0
                }
                set child \[gtk_ffi::call gtk_widget_get_next_sibling pointer pointer \$child\]
                incr i
            }
        }]
        
        return $page
    }

    proc render_help_file {tv fpath} {
        $tv set "" ;# Clear
        if {![file exists $fpath]} {
            $tv insert "Documentation file not found: $fpath"
            return
        }
        set fp [open $fpath r]; set data [read $fp]; close $fp
        
        foreach line [split $data "\n"] {
            set line [string trim $line]
            if {$line eq ""} { $tv insert "\n"; continue }
            
            set start_pos [$tv getLength]
            
            # Simple Markdown Parser
            if {[string match "# *" $line]} {
                set text "[string range $line 2 end]\n"
                $tv insert $text
                $tv tag add h1 $start_pos [$tv getLength]
            } elseif {[string match "## *" $line]} {
                set text "[string range $line 3 end]\n"
                $tv insert $text
                $tv tag add h2 $start_pos [$tv getLength]
            } elseif {[string match "### *" $line]} {
                set text "[string range $line 4 end]\n"
                $tv insert $text
                $tv tag add h2 $start_pos [$tv getLength]
            } else {
                # Inline parsing for **bold** and `code`
                set parts [split $line "**"]
                set i 0
                foreach p $parts {
                    if {$i % 2 == 0} {
                        # Handle code inside non-bold parts
                        set cparts [split $p "`"]
                        set j 0
                        foreach cp $cparts {
                            set sub_start [$tv getLength]
                            if {$j % 2 == 0} { 
                                $tv insert $cp 
                            } else { 
                                $tv insert " $cp " 
                                $tv tag add code $sub_start [$tv getLength]
                            }
                            incr j
                        }
                    } else {
                        set sub_start [$tv getLength]
                        $tv insert $p
                        $tv tag add bold $sub_start [$tv getLength]
                    }
                    incr i
                }
                $tv insert "\n"
            }
        }
    }

    proc create_master_dashboard_view {} {
        set mainBox [gcl::box -orientation horizontal -spacing 0 -hexpand 1 -vexpand 1]
        
        # Sidebar
        set sidebar [gcl::box -orientation vertical -spacing 0 -style "box { background: #1e293b; min-width: 180px; }"]
        $mainBox add $sidebar
        
        $sidebar add [gcl::label -text "MODULES" -style "label { padding: 20px 15px 10px 15px; font-weight: bold; opacity: 0.5; font-size: 0.8em; color: white; }"]
        
        set menuList [gcl::listBox -style "
            listbox { background: transparent; border: none; }
            listbox row { padding: 12px 15px; color: #cbd5e1; border-left: 4px solid transparent; }
            listbox row:hover { background: rgba(255,255,255,0.05); }
            listbox row:selected { background: rgba(255,255,255,0.1); color: white; border-left-color: #3b82f6; }
        "]
        $sidebar add $menuList
        
        # Content Stack
        set stack [gcl::stack -transitionType slide-left-right -hexpand 1 -vexpand 1]
        $mainBox add $stack -expand 1 -fill 1
        
        # Add sub-views
        set help_search_ent ""
        set help_view [create_help_view help_search_ent]
        set overview_view [create_overview_view $stack $help_search_ent]
        
        $stack add $overview_view -name "overview"
        $stack add [create_contact_view] -name "contacts"
        $stack add [create_terminal_view] -name "terminal"
        $stack add [create_performance_view] -name "perf"
        $stack add [create_file_explorer_view] -name "files"
        $stack add [create_gallery_view] -name "gallery"
        $stack add [create_arcade_view] -name "arcade"
        $stack add $help_view -name "help"
        
        set items {
            { "go-home-symbolic" "Overview" "overview" }
            { "system-users-symbolic" "Contacts" "contacts" }
            { "utilities-terminal-symbolic" "Terminal" "terminal" }
            { "view-list-bullet-symbolic" "Stress Test" "perf" }
            { "folder-symbolic" "File Explorer" "files" }
            { "emblem-photos-symbolic" "Gallery" "gallery" }
            { "applications-games-symbolic" "Arcade" "arcade" }
            { "help-browser-symbolic" "Documentation" "help" }
        }
        
        foreach item $items {
            set row [gcl::box -orientation horizontal -spacing 12]
            $row add [gcl::image -iconName [lindex $item 0] -style "image { opacity: 0.7; }"]
            $row add [gcl::label -text [lindex $item 1]]
            $menuList add $row
        }
        
        $menuList signal_connect "row-selected" {pointer} [subst {
            if {%1 == 0} return
            set row_idx \[gtk_ffi::call gtk_list_box_row_get_index int pointer %1\]
            if {\$row_idx == -1} return
            set page_name \[lindex \[lindex {$items} \$row_idx\] 2\]
            $stack configure -visibleChild \$page_name
            if {\$page_name eq "perf"} { master_demo::populate_perf_store_delayed }
            if {\$page_name eq "terminal" && \$master_demo::terminal_widget ne ""} {
                catch { gtk_ffi::call gtk_widget_grab_focus bool pointer \[\$master_demo::terminal_widget pointer\] }
            }
        }]
        
        # Initial Selection
        set first_row [gtk_ffi::call gtk_widget_get_first_child pointer pointer [$menuList pointer]]
        gtk_ffi::call gtk_list_box_select_row void pointer [$menuList pointer] pointer $first_row
        
        return $mainBox
    }
}
