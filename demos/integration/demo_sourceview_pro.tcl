#REF: demo_sourceview_pro.tcl
#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

# Add the project root to auto_path to find the Gtk4Tcl package
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

# --- UI Theme (Dark Mode) ---
set dark_css "
    window { background: #1e1e1e; }
    .sidebar { background: #252526; border-right: 1px solid #3c3c3c; padding: 12px; }
    .editor-container { background: #1e1e1e; }
    .header { background: #323233; padding: 10px; border-bottom: 1px solid #3c3c3c; }
    label { color: #cccccc; font-family: 'Inter', sans-serif; }
    button { background: #3c3c3c; color: #ffffff; border: 1px solid #454545; padding: 4px 12px; border-radius: 4px; }
    button:hover { background: #4a4a4a; }
    listview { background: transparent; }
    listview listitem { color: #cccccc; padding: 2px; border-radius: 4px; }
    listview listitem:hover { background: #2a2d2e; }
    listview listitem:selected { background: #37373d; color: #ffffff; border-left: 3px solid #007acc; }
    scrolledwindow { border: none; }
"

set win [gcl::window -title "Gtk4Tcl | Pro Source Editor" -width 1100 -height 750]
$win configure -style $dark_css
$win configure -onClose { exit }

# Main Horizontal Layout - Ensure full expansion
set hBox [gcl::box -orientation horizontal -spacing 0 -hexpand 1 -vexpand 1]
$win add $hBox

# --- Sidebar Refactoring ---
set sidebar [gcl::box -orientation vertical -spacing 15 -styleClass "sidebar" -widthRequest 240 -vexpand 1]
$hBox add $sidebar

set sideLbl [gcl::label -text "<b>EXPLORER</b>" -useMarkup 1 -xalign 0 -style "label { font-size: 0.85em; opacity: 0.6; letter-spacing: 1px; }"]
$sidebar add $sideLbl

set store [gcl::listStore]
$store append { "Gtk4Tcl_Core.tcl" "tcl" }
$store append { "tcl_gtk_ffi.c" "c" }
$store append { "builder_demo.ui" "xml" }
$store append { "README.md" "markdown" }

set sel [gcl::selectionModel $store single]
set lv [gcl::listView -model $sel -vexpand 1 -hexpand 1]
$sidebar add $lv -expand 1

# --- Editor Area ---
set editorBox [gcl::box -orientation vertical -spacing 0 -hexpand 1 -vexpand 1 -styleClass "editor-container"]
$hBox add $editorBox -expand 1

# Editor Header
set header [gcl::box -orientation horizontal -spacing 12 -styleClass "header"]
$editorBox add $header

set fileIcon [gcl::image -iconName "text-x-script-symbolic" -pixelSize 16]
$header add $fileIcon

set fileLbl [gcl::label -text "untitled.tcl" -style "label { font-weight: bold; font-size: 1.1em; }"]
$header add $fileLbl

set filler [gcl::box -orientation horizontal -hexpand 1]
$header add $filler

set langBadge [gcl::label -text "TCL" -style "label { background: #007acc; color: white; padding: 2px 8px; border-radius: 10px; font-size: 0.8em; font-weight: bold; }"]
$header add $langBadge

# Scrolled Editor
set scroll [gcl::scrolledWindow -hexpand 1 -vexpand 1]
$editorBox add $scroll -expand 1

set src [gcl::sourceView -showLineNumbers 1 -highlightCurrentLine 1 -autoIndent 1 -monospace 1 -hexpand 1 -vexpand 1]
$scroll add $src
$src loadLanguage "tcl"

# --- Content Samples ---

array set ::samples {
    tcl {
#REF: Gtk4Tcl_Core.tcl
namespace eval gcl {
    proc init {} { 
        gtk_ffi::call gtk_init void 
        catch {gtk_ffi::dlopen libgtksourceview-5.so.0}
        gcl::_process_events
    }
}
    }
    c {
/* REF: tcl_gtk_ffi.c */
#include <tcl.h>
#include <gtk/gtk.h>

static int GtkFfi_Init(Tcl_Interp *interp) {
    if (Tcl_InitStubs(interp, "8.6", 0) == NULL) return TCL_ERROR;
    return TCL_OK;
}
    }
    xml {
<!-- REF: builder_demo.ui -->
<interface>
  <object class="GtkWindow" id="window">
    <property name="title">Hello World</property>
    <child>
      <object class="GtkButton" id="btn">
        <property name="label">Click Me</property>
      </object>
    </child>
  </object>
</interface>
    }
    markdown {
# Gtk4Tcl v1.0.0

Modern GTK4 bridge for Tcl.
- **Fast**: C-FFI based.
- **Modern**: Supports GTK 4.10+ features.
- **Responsive**: 60 FPS visualizers.
    }
}

# --- Refactored Sidebar Factory ---
$lv setFactory -setup {
    set box [gcl::box -orientation horizontal -spacing 10 -style "box { padding: 8px 12px; }"]
    set img [gcl::image -pixelSize 16]
    set lbl [gcl::label -xalign 0]
    $box add $img
    $box add $lbl -expand 1 -fill 1
    return [list $box [dict create title $lbl icon $img]]
} -bind {
    # Using explicit global access since %v is core-dependent
    set data [set ::gcl::v]
    lassign $data name lang
    set comps %k
    [dict get $comps title] configure -text $name
    
    set icon "text-x-script-symbolic"
    if {$lang eq "c"} { set icon "text-x-c-symbolic" }
    if {$lang eq "xml"} { set icon "text-x-generic-symbolic" }
    if {$lang eq "markdown"} { set icon "text-x-preview-symbolic" }
    
    [dict get $comps icon] configure -iconName $icon
}

# Selection Logic
$sel configure -onSelectionChanged {
    set idx [$sel getSelection]
    if {$idx != -1 && $idx != 4294967295} {
        lassign [$store get $idx] name lang
        $fileLbl configure -text $name
        $langBadge configure -text [string toupper $lang]
        $fileIcon configure -iconName [expr {$lang eq "c" ? "text-x-c-symbolic" : "text-x-script-symbolic"}]
        $src loadLanguage $lang
        $src set $::samples($lang)
    }
}

# Initial Selection
$sel select 0

$win show
gcl::mainLoop

puts "FINALIZATION & PREVIEW"
