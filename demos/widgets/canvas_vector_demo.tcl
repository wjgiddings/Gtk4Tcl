#!/usr/bin/tclsh
# Gtk4Tcl Demo: Canvas SVG Vector Integration
# Demonstrates rendering raw vector SVG string data (from LaTeX and Graphviz) onto a scalable canvas.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

set win [gcl::window -title "Canvas Vector Integration Demo" -width 800 -height 600]
set vbox [gcl::box -orientation 1 -spacing 0]
$win add $vbox

# Canvas
set canvas [gcl::canvas -hexpand 1 -vexpand 1]
$vbox add $canvas

# Header
set header [gcl::label -text "<b>Scalable Vector Graphics on Canvas</b>\nUsing <i>dvisvgm</i> and <i>Graphviz</i>" -useMarkup 1 -margin 10]
$vbox prepend $header

# Zoom controls
set hbox [gcl::box -orientation 0 -spacing 10 -margin 10 -halign 1]
set zlabel [gcl::label -text "Zoom:"]
set scale [gcl::scale -orientation 0 -from 0.1 -to 10.0 -step 0.1 -value 1.0 -hexpand 1 -widthRequest 200]
$hbox add $zlabel
$hbox add $scale
$vbox add $hbox

# Zoom action
$scale configure -onValueChanged [list apply {{canvas scale} {
    set val [$scale get value]
    $canvas itemconfigure all -scale [list $val $val]
}} $canvas $scale]

# Helper to show alerts for missing dependencies
proc alert {msg} {
    set dlg [gcl::window -title "Error" -modal 1]
    set box [gcl::box -orientation 1 -spacing 10 -margin 20]
    $dlg add $box
    set lbl [gcl::label -text $msg -wrap 1]
    $box add $lbl
    $dlg show
}

# 1. LaTeX Vector Graphic
if {[catch {
    set math_svg [gcl::svg_fromLatex "\\int_{a}^{b} x^2 dx = \\frac{b^3 - a^3}{3}"]
    $canvas create svg 100 100 -data $math_svg -tags {latex_item}
} err]} {
    puts "Failed to render LaTeX SVG: $err"
    alert "Failed to render LaTeX via dvisvgm:\n$err"
}

# 2. Graphviz DOT Vector Graphic
if {[catch {
    set dot_str "digraph G { node \[shape=circle\]; SVG -> Canvas; DVI -> SVG \[label=\"dvisvgm\"\]; }"
    set dot_svg [gcl::svg_fromDot $dot_str]
    $canvas create svg 400 100 -data $dot_svg -tags {dot_item}
} err]} {
    puts "Failed to render DOT SVG: $err"
    alert "Failed to render DOT via graphviz:\n$err"
}

$win show


# Define a Markdown string with a standard pipe table
set doc "
# System Report

This is a status report of our core microservices:

| Service | Status | Version |
| :--- | :---: | ---: |
| Web Server | Running | 1.25.0 |
| Database | Running | 16.2 |
| API Gateway | Offline | 3.1.0 |
"

# Create the text widget and load the document
set txt [gcl::text -useMarkdown 1 ]
$txt set $doc

gcl::window -child $txt -title TEXT -visible 1

set lab [gcl::label -useMarkdown 1 ]
$lab set $doc

gcl::window -child $lab -title LABEL -visible 1


gcl::mainLoop
