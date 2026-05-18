#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl
gcl::init

# --- Theme Designer Implementation ---

namespace eval theme_designer {
    variable tokens {
        bg_primary    "#1e1e1e"
        bg_secondary  "#2c2c2c"
        fg_primary    "#ffffff"
        fg_secondary  "#b0b0b0"
        accent        "#0078d4"
        border        "#3d3d3d"
        success       "#4caf50"
        warning       "#ff9800"
        danger        "#f44336"
    }
    
    variable custom_css {
/* Custom Theme Styles */
window {
    background-color: @bg_primary;
    color: @fg_primary;
}

button {
    background-color: @bg_secondary;
    color: @fg_primary;
    border: 1px solid @border;
    border-radius: 8px;
    padding: 8px 16px;
    transition: all 0.2s;
}

button:hover {
    background-color: @accent;
    color: white;
    border-color: @accent;
}

button.suggested-action {
    background-color: @accent;
    color: white;
    font-weight: bold;
}

button.destructive-action {
    background-color: @danger;
    color: white;
}

label.heading {
    font-size: 1.8em;
    font-weight: 800;
    color: @accent;
}

label.subheading {
    font-size: 1.2em;
    font-weight: 600;
    color: @fg_secondary;
}

entry {
    background-color: @bg_secondary;
    color: @fg_primary;
    border: 1px solid @border;
    border-radius: 6px;
    padding: 8px;
}

entry:focus {
    border-color: @accent;
    box-shadow: 0 0 0 2px alpha(@accent, 0.3);
}

.card {
    background-color: @bg_secondary;
    border: 1px solid @border;
    border-radius: 12px;
    padding: 20px;
    margin-bottom: 20px;
}

/* Notebook Styling */
notebook {
    background-color: transparent;
}

notebook header {
    background-color: @bg_secondary;
    border-bottom: 1px solid @border;
    padding: 0 10px;
}

notebook tab {
    padding: 10px 20px;
    color: @fg_secondary;
    border-bottom: 3px solid transparent;
}

notebook tab:checked {
    color: @accent;
    border-bottom-color: @accent;
}

notebook stack {
    background-color: @bg_primary;
    padding: 20px;
}

/* List & Tree Styling */
columnview {
    background-color: @bg_secondary;
    border: 1px solid @border;
    border-radius: 8px;
}

columnview list {
    background-color: transparent;
}

columnview row {
    padding: 8px;
    border-bottom: 1px solid alpha(@border, 0.3);
}

columnview row:selected {
    background-color: alpha(@accent, 0.2);
    color: @fg_primary;
}

columnview header button {
    background-color: @bg_secondary;
    border: none;
    border-right: 1px solid @border;
    padding: 10px;
    font-weight: bold;
}

/* Feedback Classes */
.success-text { color: @success; }
.warning-text { color: @warning; }
.danger-text  { color: @danger; }

image.icon-accent { color: @accent; }
image.icon-success { color: @success; }
image.icon-warning { color: @warning; }
image.icon-danger { color: @danger; }
    }

    variable profiler_labels [dict create]

    proc icon_label {icon text {class ""}} {
        set b [gcl::box -orientation horizontal -spacing 10]
        set img [gcl::image -iconName $icon]
        if {$class ne ""} { $img add_css_class "icon-$class" }
        $b add $img
        $b add [gcl::label -text $text -cssClasses $class]
        return $b
    }

    proc update_theme {} {
        variable tokens; variable custom_css
        gcl::theme::reset
        dict for {k v} $tokens { gcl::theme::set_token $k $v }
        gcl::theme::add_raw_style $custom_css
        gcl::theme::apply
    }

    proc on_color_changed {token_name clb} {
        variable tokens
        set rgba [$clb cget -rgba]
        dict set tokens $token_name $rgba
        update_theme
    }

    proc export_theme {} {
        variable tokens; variable custom_css
        set script "# Gtk4Tcl Theme Definition\nnamespace eval my_theme {\n    proc apply {} {\n        gcl::theme::reset\n"
        dict for {k v} $tokens { append script "        gcl::theme::set_token $k \"$v\"\n" }
        append script "        gcl::theme::add_raw_style [list $custom_css]\n        gcl::theme::apply\n    }\n}\n"
        set win [gcl::window -title "Exported Theme Script" -defaultSize {600 500}]
        set sv [gcl::sourceView -language tcl -scheme oblivion]; $sv set $script
        $win configure -child [gcl::scrolledWindow -child $sv]; $win show
    }

    proc update_profiler_ui {} {
        variable profiler_labels
        set h [gcl::profile::get_history]
        if {[llength $h] == 0} return
        set latest [lindex $h end]
        [dict get $profiler_labels mem] configure -text "[dict get $latest memory_kb] KB"
        [dict get $profiler_labels widgets] configure -text "[dict get $latest widget_count] active objects"
        [dict get $profiler_labels allocs] configure -text "[dict get $latest alloc_count] manual allocations"
        set type_text ""
        set types [dict get $latest widget_types]
        foreach t [lsort [dict keys $types]] { append type_text "• $t: [dict get $types $t]\n" }
        [dict get $profiler_labels type_list] configure -text $type_text
        after 1000 theme_designer::update_profiler_ui
    }

    proc main {} {
        variable tokens; variable custom_css; variable profiler_labels
        gcl::profile::start_monitor 1000
        
        set win [gcl::window -title "Gtk4Tcl Visual Theme Designer Pro" -width 1200 -height 850 -onDelete exit]
        set main_pane [gcl::paned -orientation horizontal -position 400]
        $win configure -child $main_pane
        
        # --- Left Side: Controls ---
        set sidebar [gcl::box -orientation vertical -spacing 0]
        $main_pane set_start_child $sidebar
        set stack [gcl::stack -transitionType slide-left-right]
        set switcher [gcl::stackSwitcher -stack $stack -margin 10]; $sidebar add $switcher
        $sidebar add [gcl::separator -orientation horizontal]
        $sidebar add [gcl::scrolledWindow -child $stack -hexpand 1 -vexpand 1]
        
        # Tab 1: Theme Editor
        set editor_box [gcl::box -orientation vertical -spacing 12 -margin 20]
        $stack add $editor_box "style" "Style Editor"
        $editor_box add [icon_label "applications-graphics-symbolic" "Theme Tokens" "heading"]
        set grid [gcl::grid -rowSpacing 8 -columnSpacing 15 -margin 10]; $editor_box add $grid
        set row 0
        dict for {name val} $tokens {
            $grid add [gcl::label -text $name -halign start] 0 $row 1 1
            set clb [gcl::colorButton -title "Select $name" -rgba $val]
            $clb signal_connect color-set [list theme_designer::on_color_changed $name $clb]
            $grid add $clb 1 $row 1 1
            incr row
        }
        $editor_box add [gcl::separator -orientation horizontal -margin 15]
        $editor_box add [icon_label "accessories-text-editor-symbolic" "CSS Stylesheet" "subheading"]
        set css_editor [gcl::sourceView -language css -scheme oblivion -margin 5 -showLineNumbers 1]
        $css_editor set $custom_css
        $editor_box add [gcl::scrolledWindow -heightRequest 300 -child $css_editor]
        set btn_box [gcl::box -orientation horizontal -spacing 10 -halign end]
        $btn_box add [gcl::button -text "Apply CSS" -onClicked { set theme_designer::custom_css [$css_editor get]; theme_designer::update_theme } -cssClasses {suggested-action}]
        $btn_box add [gcl::button -text "Export" -onClicked theme_designer::export_theme]
        $editor_box add $btn_box
        
        # Tab 2: Performance
        set perf_box [gcl::box -orientation vertical -spacing 20 -margin 20]
        $stack add $perf_box "perf" "Performance"
        $perf_box add [icon_label "utilities-system-monitor-symbolic" "System Resources" "heading"]
        set stat_grid [gcl::grid -rowSpacing 15 -columnSpacing 20]; $perf_box add $stat_grid
        $stat_grid add [gcl::label -text "Memory (RSS):" -halign start] 0 0 1 1
        set mem_lbl [gcl::label -text "0 KB" -halign start -cssClasses {accent}]; $stat_grid add $mem_lbl 1 0 1 1
        $stat_grid add [gcl::label -text "FFI Objects:" -halign start] 0 1 1 1
        set obj_lbl [gcl::label -text "0" -halign start -cssClasses {success-text}]; $stat_grid add $obj_lbl 1 1 1 1
        $perf_box add [gcl::separator -orientation horizontal]
        $perf_box add [gcl::label -text "Object Breakdown" -halign start -cssClasses {subheading}]
        set type_lbl [gcl::label -text "" -halign start -valign start]; $perf_box add [gcl::scrolledWindow -child $type_lbl -heightRequest 300]
        dict set profiler_labels mem $mem_lbl; dict set profiler_labels widgets $obj_lbl; dict set profiler_labels allocs [gcl::label]; dict set profiler_labels type_list $type_lbl
        
        # --- Right Side: Live Preview ---
        set preview_root [gcl::box -orientation vertical -spacing 0]
        $main_pane set_end_child [gcl::scrolledWindow -child $preview_root]
        
        set header [gcl::box -orientation horizontal -spacing 20 -margin 30]
        $header add [icon_label "emblem-favorite-symbolic" "Live Theme Preview" "heading"]
        $preview_root add $header
        
        # --- COMPLEX ELEMENTS SECTION ---
        set content [gcl::notebook -margin 20]
        $preview_root add $content
        
        # Page 1: UI Components
        set p1 [gcl::box -orientation vertical -spacing 20 -margin 20]
        $content addPage $p1 "Components"
        
        set s1 [gcl::box -orientation vertical -spacing 15 -cssClasses {card}]
        $p1 add $s1
        $s1 add [gcl::label -text "Button Variants" -halign start -cssClasses {subheading}]
        set brow [gcl::box -orientation horizontal -spacing 12]
        $brow add [gcl::button -text "Default"]
        $brow add [gcl::button -text "Suggested" -cssClasses {suggested-action}]
        $brow add [gcl::button -text "Destructive" -cssClasses {destructive-action}]
        $brow add [gcl::toggleButton -text "Toggle" -active 1]
        $s1 add $brow
        
        set s2 [gcl::box -orientation vertical -spacing 15 -cssClasses {card}]
        $p1 add $s2
        $s2 add [gcl::label -text "Form Elements" -halign start -cssClasses {subheading}]
        $s2 add [gcl::entry -text "Sample Input Text" -hexpand 1]
        set irow [gcl::box -orientation horizontal -spacing 20]
        $irow add [gcl::checkButton -text "Option A" -active 1]
        $irow add [gcl::checkButton -text "Option B"]
        $s2 add $irow
        $s2 add [gcl::scale -orientation horizontal -value 40 -drawValue 1]
        
        # Page 2: Data Grid (ColumnView)
        set p2 [gcl::box -orientation vertical -spacing 15 -margin 20]
        $content addPage $p2 "Data Grid"
        $p2 add [gcl::label -text "High-Performance ColumnView" -halign start -cssClasses {subheading}]
        
        set cv [gcl::columnView -hexpand 1 -vexpand 1]
        set store [gcl::listStore]
        set sel [gcl::selectionModel $store]
        $cv configure -model $sel
        
        $cv addColumn "ID" -setup { set l [gcl::label]; $item add $l; return $l } -bind "%W configure -text %I" -fixedWidth 50
        $cv addColumn "Component" -setup { set l [gcl::label]; $item add $l; return $l } -bind "set d \[gcl::_cv_get_data %I\]; %W configure -text \[lindex \$d 0\]" -fixedWidth 150
        $cv addColumn "Status" -setup { set l [gcl::label]; $item add $l; return $l } -bind "set d \[gcl::_cv_get_data %I\]; %W configure -text \[lindex \$d 1\]" -fixedWidth 100
        
        $store append {Kernel Running}
        $store append {FileSystem Stable}
        $store append {Network Online}
        $store append {Graphics Optimized}
        $store append {Memory Monitoring}
        
        $p2 add [gcl::scrolledWindow -child $cv -heightRequest 300]
        
        # Page 3: Containers
        set p3 [gcl::box -orientation vertical -spacing 15 -margin 20]
        $content addPage $p3 "Containers"
        
        set exp [gcl::expander -label "Disclosure Widget" -expanded 1]
        $p3 add $exp
        set exp_box [gcl::box -orientation vertical -spacing 10 -margin 15]
        $exp_box add [gcl::label -text "This content is inside an expander." -halign start]
        $exp_box add [gcl::button -text "Action Inside"]
        $exp configure -child $exp_box
        
        set frame [gcl::frame -label "GtkFrame" -margin 10]
        $p3 add $frame
        set fbox [gcl::box -orientation vertical -margin 15]
        $fbox add [gcl::label -text "Frames provide visual grouping with a title."]
        $frame configure -child $fbox
        
        # Action Bar at bottom
        set action_bar [gcl::actionBar]
        $preview_root add $action_bar
        $action_bar add [gcl::button -text "Discard" -cssClasses {destructive-action}]
        $action_bar addCenter [gcl::label -text "Document.tcl - Unsaved Changes" -cssClasses {warning-text}]
        $action_bar addEnd [gcl::button -text "Save Changes" -cssClasses {suggested-action}]
        
        $win show
        update_theme
        update_profiler_ui
    }
}

theme_designer::main
gcl::mainLoop
