#!/usr/bin/tclsh
# demos/multi_window_stress.tcl
# Stress test for Gtk4Tcl 0.9.0 Beta: Multi-window isolation and modular stability.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

puts "--- Gtk4Tcl Multi-Window Stress Test ---"
puts "Launching 5 windows with independent modular extensions..."

# --- Window 1: Rich Text & SourceView ---
set win1 [gcl::window -title "Stress 1: Editor" -width 400 -height 300]
set sw1 [gcl::scrolledWindow]
set sv1 [gcl::sourceView -showLineNumbers 1 -autoIndent 1]
$sv1 loadLanguage "tcl"
$sv1 loadScheme "solarized-dark"
$sw1 add $sv1
$win1 add $sw1
$win1 show

# --- Window 2: Web Browser ---
set win2 [gcl::window -title "Stress 2: WebView" -width 500 -height 400]
set web2 [gcl::webView -uri "https://www.google.com"]
$win2 add $web2
$win2 show

# --- Window 3: 3D Graphics ---
set win3 [gcl::window -title "Stress 3: GLArea" -width 400 -height 400]
set gl3 [gcl::glArea]
$gl3 configure -onRender {
    # Simple clear color rotation in GL
    set t [expr {[clock milliseconds] % 2000 / 2000.0}]
    gcl::glClearColor $t [expr {1.0 - $t}] 0.5 1.0
    gcl::glClear 0x00004000 ;# GL_COLOR_BUFFER_BIT
    return 1
}
$win3 add $gl3
$win3 show

# --- Window 4: Data Visualization ---
set win4 [gcl::window -title "Stress 4: Table" -width 400 -height 400]
set store4 [gcl::listStore]
for {set i 0} {$i < 50} {incr i} { $store4 append [list $i "Item $i" [expr {rand()*100}]] }
set sel4 [gcl::selectionModel $store4]
set cv4 [gcl::columnView -model $sel4]
$cv4 addColumn "Idx" -dataIndex 0 -sort numeric -fixedWidth 50 -bind { %W configure -text [lindex %v 0] }
$cv4 addColumn "Label" -dataIndex 1 -sort string -expand 1 -bind { %W configure -text [lindex %v 1] }
$cv4 addColumn "Val" -dataIndex 2 -sort numeric -fixedWidth 80 -bind { %W configure -text [format "%.2f" [lindex %v 2]] }
$cv4 enableSorting
set sw4 [gcl::scrolledWindow]
$sw4 add $cv4
$win4 add $sw4
$win4 show

# --- Window 5: Control Panel ---
set win5 [gcl::window -title "Stress 5: Controls" -width 300 -height 200]
set vb5 [gcl::box -orientation vertical -spacing 10 -style "box { padding: 20px; }"]
$vb5 add [gcl::label -text "<b>Stress Test Running</b>" -useMarkup 1]
$vb5 add [gcl::button -text "Close All & Exit" -onClicked { exit }]
$vb5 add [gcl::progressBar -onChanged { 
    # Just an example of signal activity
} ]
$win5 add $vb5
$win5 show

# Pulse the progress bar to ensure event loop is alive
proc pulse {} {
    global prg
    # Find the progress bar (or just use a variable)
    # We'll just run a timer
    after 100 pulse
}
pulse

puts "Success: All windows launched."
gcl::mainLoop
