#!/usr/bin/tclsh
# Gtk4Tcl Demo: text (DOT Graphviz Rendering)
#
# This script demonstrates how to render and insert DOT format graphs inline.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# Helper to get the correct install command depending on distro
proc get_graphviz_install_cmd {} {
    if {[file exists "/usr/bin/apt-get"]} {
        return "sudo apt-get install graphviz"
    } elseif {[file exists "/usr/bin/dnf"]} {
        return "sudo dnf install graphviz"
    } elseif {[file exists "/usr/bin/zypper"]} {
        return "sudo zypper install graphviz"
    } else {
        return "Install 'graphviz' using your package manager."
    }
}

set win [gcl::window -title "Graphviz DOT Rendering Demo" -width 600 -height 500]
set vbox [gcl::box -orientation 1 -spacing 10 -margin 10]
$win add $vbox

# InfoBar for missing dependencies
set info_bar [gcl::infoBar -messageType 3 -showCloseButton 1]
set alert_box [gcl::box -orientation 1 -spacing 5]

set label [gcl::label -text "<b>Warning:</b> Graphviz (dot) is required to render graphs as images. Falling back to raw text rendering.\nRun the following command in your terminal to install the dependencies:" -useMarkup 1]
$alert_box add $label
set install_cmd [get_graphviz_install_cmd]
set entry [gcl::entry -text $install_cmd -editable 0 -focusable 1 -valign 2]
$alert_box add $entry

$info_bar child $alert_box
$vbox add $info_bar
$info_bar hide

# Main TextView
set view [gcl::text -wrapMode wordChar -leftMargin 10 -rightMargin 10 -topMargin 10 -bottomMargin 10]
set scroll [gcl::scrolledWindow -child $view -hexpand 1 -vexpand 1]
$vbox add $scroll

$view insert "insert" "Welcome to the Gtk4Tcl DOT Rendering Demo!\n\n"

set graph1 "digraph G { A -> B; B -> C; C -> A; }"
$view insert "insert" "Source:\n$graph1\n\n"
if {[catch {$view insertDot $graph1 "insert"} err options]} {
    if {[dict get $options -errorcode] eq "MISSING_GRAPHVIZ"} {
        $info_bar show
    }
}
$view insert "insert" "\n\n"

set graph2 "graph G { run -- intr; intr -- runbl; runbl -- run; run -- kernel; }"
$view insert "insert" "Source:\n$graph2\n\n"
if {[catch {$view insertDot $graph2 "insert" -engine "neato"} err options]} {
    if {[dict get $options -errorcode] eq "MISSING_GRAPHVIZ"} {
        $info_bar show
    }
}
$view insert "insert" "\n\n"

set graph3 "digraph G { node \[shape=box, style=filled, color=lightblue\]; A -> B \[label=\"Edge\"\]; }"
$view insert "insert" "Source:\n$graph3\n\n"
if {[catch {$view insertDot $graph3 "insert"} err options]} {
    if {[dict get $options -errorcode] eq "MISSING_GRAPHVIZ"} {
        $info_bar show
    }
}
$view insert "insert" "\n\n"

$win show
gcl::mainLoop
