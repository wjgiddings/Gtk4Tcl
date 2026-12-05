# Marks Gutter Demo for Gtk4Tcl SourceView
set root_dir [file normalize [file join [file dirname [info script]] ../..]]
set auto_path [linsert $auto_path 0 $root_dir]

# Force source local Gtk4Tcl to avoid using the globally installed one
source [file join $root_dir src Gtk4Tcl.tcl]

gcl::init

# --- Register custom scheme directory and collect all scheme IDs ---
set sm [gtk_ffi::call gtk_source_style_scheme_manager_get_default pointer]
set custom_schemes_dir [file normalize [file join $root_dir demos assets schemes]]
gtk_ffi::call gtk_source_style_scheme_manager_append_search_path void pointer $sm string $custom_schemes_dir
set scheme_ids_ptr [gtk_ffi::call gtk_source_style_scheme_manager_get_scheme_ids pointer pointer $sm]
set ::scheme_ids {}
set i 0
while 1 {
    set s [gtk_ffi::get_strv_item $scheme_ids_ptr $i]
    if {$s eq ""} break
    lappend ::scheme_ids $s
    incr i
}
set ::scheme_ids [lsort -dictionary $::scheme_ids]

set win [gcl::window -title "Gtk4Tcl SourceView Demo" -width 900 -height 700]
set vbox [gcl::box -orientation vertical]
$win configure -child $vbox

# Toolbar
set toolbar [gcl::box -orientation horizontal -spacing 4]
gcl::css append [$toolbar pointer] "box { padding: 5px; background: #2d2d2d; color: white; }"
set btn_minimap [gcl::toggleButton -text "Minimap" -onToggled {
    if {$::map_visible} {
        $::map_sw hide
        set ::map_visible 0
    } else {
        $::map_sw show
        set ::map_visible 1
    }
}]
set btn_split [gcl::toggleButton -text "Split View" -onToggled {
    if {$::split_visible} {
        $::sw2 hide
        set ::split_visible 0
    } else {
        $::sw2 show
        set ::split_visible 1
    }
}]

set ::lines_visible 1
set ::marks_visible 1
set ::folds_visible 1

set btn_line_numbers [gcl::toggleButton -text "Line Numbers" -active 1 -onToggled {
    set ::lines_visible [expr {!$::lines_visible}]
    if {[info exists ::gcl::fold_engine::renderer([$::src pointer])]} {
        set r1 $::gcl::fold_engine::renderer([$::src pointer])
        gtk_ffi::call gtk_widget_set_visible void pointer $r1 bool $::lines_visible
    } else {
        $::src configure -showLineNumbers $::lines_visible
    }
    
    if {[info exists ::gcl::fold_engine::renderer([$::src2 pointer])]} {
        set r2 $::gcl::fold_engine::renderer([$::src2 pointer])
        gtk_ffi::call gtk_widget_set_visible void pointer $r2 bool $::lines_visible
    } else {
        $::src2 configure -showLineNumbers $::lines_visible
    }
}]

set btn_marks [gcl::toggleButton -text "Marks" -active 1 -onToggled {
    set ::marks_visible [expr {!$::marks_visible}]
    if {[info exists ::gcl::fold_engine::marks_renderer([$::src pointer])]} {
        set r1 $::gcl::fold_engine::marks_renderer([$::src pointer])
        gtk_ffi::call gtk_widget_set_visible void pointer $r1 bool $::marks_visible
    }
    if {[info exists ::gcl::fold_engine::marks_renderer([$::src2 pointer])]} {
        set r2 $::gcl::fold_engine::marks_renderer([$::src2 pointer])
        gtk_ffi::call gtk_widget_set_visible void pointer $r2 bool $::marks_visible
    }
}]

set btn_folds [gcl::toggleButton -text "Folds" -active 1 -onToggled {
    set ::folds_visible [expr {!$::folds_visible}]
    if {[info exists ::gcl::fold_engine::fold_renderer([$::src pointer])]} {
        set r1 $::gcl::fold_engine::fold_renderer([$::src pointer])
        gtk_ffi::call gtk_widget_set_visible void pointer $r1 bool $::folds_visible
    }
    if {[info exists ::gcl::fold_engine::fold_renderer([$::src2 pointer])]} {
        set r2 $::gcl::fold_engine::fold_renderer([$::src2 pointer])
        gtk_ffi::call gtk_widget_set_visible void pointer $r2 bool $::folds_visible
    }
    if {!$::folds_visible} {
        $::src fold open_all
        $::src2 fold open_all
    }
}]

set ::all_folded 0
set ::btn_fold_all [gcl::toggleButton -text "Fold All" -active 0 -onToggled {
    set ::all_folded [expr {!$::all_folded}]
    if {$::all_folded} {
        $::btn_fold_all configure -text "Unfold All"
        $::src fold close_all
        $::src2 fold close_all
    } else {
        $::btn_fold_all configure -text "Fold All"
        $::src fold open_all
        $::src2 fold open_all
    }
}]

set ::scheme_combo [gcl::dropDown -model [gcl::stringList $::scheme_ids] -onChanged {
    if {%v >= 0} {
        set scheme_id "%s"
        if {[info exists ::src]} {
            $::src loadScheme $scheme_id
        }
        if {[info exists ::src2]} {
            $::src2 loadScheme $scheme_id
        }
    }
}]

$toolbar add $btn_minimap
$toolbar add $btn_split
$toolbar add [gcl::separator -orientation vertical]
$toolbar add $btn_line_numbers
$toolbar add $btn_marks
$toolbar add $btn_folds
$toolbar add [gcl::separator -orientation vertical]
$toolbar add $::btn_fold_all
$toolbar add [gcl::separator -orientation vertical]
$toolbar add [gcl::label -text " Theme: "]
$toolbar add $::scheme_combo
$vbox add $toolbar

# Main View Area
set hbox [gcl::box -orientation horizontal]
$vbox add $hbox -expand 1

# Paned for Split View
set paned [gcl::paned -orientation vertical -wideHandle 1]
$hbox add $paned -expand 1

# Primary ScrolledWindow and SourceView
set sw [gcl::scrolledWindow -hexpand 1 -vexpand 1]
set src [gcl::sourceView -language "tcl" -showLineNumbers 1 -autoIndent 1 -monospace 1 -highlightCurrentLine 1]
$sw configure -child $src

# Secondary ScrolledWindow and SourceView
set sw2 [gcl::scrolledWindow -hexpand 1 -vexpand 1]
set src2 [gcl::sourceView -buffer [$src cget -buffer] -language "tcl" -showLineNumbers 1 -autoIndent 1 -monospace 1 -highlightCurrentLine 1]
$sw2 configure -child $src2

$paned addCssClass "thick-paned"
gcl::apply_global_css "
    paned.thick-paned > separator { 
        min-height: 5px; 
        background: #000000; 
        transition: all 0.2s ease;
    }
    paned.thick-paned > separator:hover { 
        background: #1E90FF; 
    }
"

$paned add $sw
$paned add $sw2
$sw2 hide

# Minimap
set map_sw [gcl::scrolledWindow -hexpand 0 -vexpand 1]
gcl::css append [$map_sw pointer] "scrolledwindow { min-width: 150px; border-left: 1px solid #ccc; }"
set map [gcl::sourceMap -view $src]
$map configure -editable 0 -cursorVisible 0
gcl::css append [$map pointer] "textview { font-size: 3px; font-family: monospace; line-height: 1.3; }"
$map_sw configure -child $map

$hbox add $map_sw

# Initial State
set map_visible 1
set split_visible 0

# Empty signal connects replaced by -onClicked above

set fp [open [info script] r]
set code [read $fp]
close $fp

$src fold enable
$src2 fold enable
$src configure -text $code

# Apply the default scheme (this will trigger the dropdown's -onChanged and set it on both views)
set default_idx [lsearch -exact $::scheme_ids "gcl-neon-dark"]
if {$default_idx == -1} { set default_idx [lsearch -exact $::scheme_ids "Adwaita"] }
if {$default_idx != -1} { $::scheme_combo configure -selected $default_idx }

set bookmark_icon [file normalize [file join [file dirname [info script]] .. assets bookmark_mark.svg]]

$src mark add 1 "bookmark" $bookmark_icon
$src2 mark add 1 "bookmark" $bookmark_icon

$src mark on_clicked [list apply {{src src2 bookmark_icon line} {
    $src mark toggle $line "bookmark" $bookmark_icon
}} $src $src2 $bookmark_icon]

$src2 mark on_clicked [list apply {{src src2 bookmark_icon line} {
    $src2 mark toggle $line "bookmark" $bookmark_icon
}} $src $src2 $bookmark_icon]


# Create GAction for toggling active line mark
gcl::registerAction $win "toggle_active_mark" [list apply {{src bookmark_icon} {
    set cursor_idx [$src getCursor]
    set line [lindex [split $cursor_idx "."] 0]
    $src mark toggle $line "bookmark" $bookmark_icon
}} $src $bookmark_icon]

# Build GMenu model and attach via -extraMenu
set ctx_menu [gcl::menu]
$ctx_menu add [gcl::menuItem -label "Toggle Bookmark at Active Line" -action "win.toggle_active_mark"]
$src configure -extraMenu $ctx_menu


$win signal_connect destroy { gcl::mainQuit }
$win show
gcl::mainLoop
