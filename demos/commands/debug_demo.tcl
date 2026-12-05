#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file join [file dirname [info script]] ../../src]]
package require Gtk4Tcl
package require Gtk4Tcl::Debug
gcl::init

set ::win [gcl::window -title "Gtk4Tcl::Debug Demo" -width 600 -height 450]

# Custom CSS for dark aesthetic
set css {
    window { background-color: #1e1e2e; }
    label { color: #cdd6f4; font-family: 'Outfit', sans-serif; }
    .header { font-size: 1.4em; font-weight: bold; color: #89b4fa; }
    .info-box { background-color: #313244; padding: 12px; border-radius: 8px; }
    button { padding: 8px 16px; font-weight: bold; }
    .btn-inspector { background-color: #f38ba8; color: #11111b; }
    .btn-inspect-self { background-color: #a6e3a1; color: #11111b; }
}
catch { gcl::apply_global_css $css }

set box [gcl::box -orientation vertical -spacing 12 -margin 20]
$::win add $box

# Header
set lblHeader [gcl::label -text "Gtk4Tcl::Debug Introspection API" -styleClass "header" -halign start]
$box add $lblHeader

# Info box explaining features
set lblDesc [gcl::label -text "This demo demonstrates Gtk4Tcl::Debug library. Use the buttons below to interactively debug and introspect widgets at runtime." -naturalWrapMode word -halign start]
$box add $lblDesc

# Buttons layout
set btnBox [gcl::box -orientation horizontal -spacing 10 -halign start]
$box add $btnBox

# State variable to track inspector
set ::inspector_active 0

set ::btnInspector [gcl::button -text "Open GTK Inspector" -styleClass "btn-inspector" -onClicked {
    set ::inspector_active [expr {!$::inspector_active}]
    gtk4tcl::debug::interactive $::inspector_active
    if {$::inspector_active} {
        $::btnInspector configure -text "Close GTK Inspector"
    } else {
        $::btnInspector configure -text "Open GTK Inspector"
    }
}]
$btnBox add $::btnInspector

set ::btnInspectSelf [gcl::button -text "Inspect This Window" -styleClass "btn-inspect-self" -onClicked {
    # Check if window is valid GObject
    if {[gtk4tcl::debug::is_valid $::win]} {
        set type [gtk4tcl::debug::typeof $::win]
        set props [gtk4tcl::debug::properties $::win]
        
        # Get count of properties/signals
        set p_count [dict size $props]
        set sigs [gtk4tcl::debug::signals $::win]
        set s_count [llength $sigs]
        
        $::lblResult configure -text "<b>Window Pointer:</b> $::win\n<b>GObject Type:</b> $type\n<b>Properties:</b> $p_count found\n<b>Signals:</b> $s_count found\n\n<i>Check terminal console for full list of properties and signals.</i>"
        
        puts "\n--- GObject Type for $::win ---"
        puts $type
        puts "\n--- Properties for $::win ---"
        dict for {k v} $props {
            puts "  $k: [dict get $v value] ([dict get $v type])"
        }
        puts "\n--- Signals for $::win ---"
        foreach s $sigs {
            puts "  $s"
        }
    } else {
        $::lblResult configure -text "Window reference is invalid!"
    }
}]
$btnBox add $::btnInspectSelf

# Result View Box
set resultFrame [gcl::box -orientation vertical -spacing 8 -styleClass "info-box" -hexpand 1 -vexpand 1]
$box add $resultFrame -expand 1 -fill 1

set ::lblResult [gcl::label -text "Click \"Inspect This Window\" to dump GObject introspection data." -useMarkup 1 -halign start -valign start]
$resultFrame add $::lblResult

$::win show
gcl::mainLoop
