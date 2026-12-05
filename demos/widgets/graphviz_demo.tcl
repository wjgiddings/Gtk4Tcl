set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: Graphviz DOT live rendering in TextView & Canvas ---

set win [gcl::window -title "Graphviz DOT Live Renderer" -width 900 -height 600]
set main_paned [gcl::paned -orientation horizontal]

# LEFT PANE: Editor
set left_box [gcl::box -orientation vertical -spacing 10 -margin 15]
$left_box add [gcl::label -text "Graphviz DOT Input Source:" -halign start -cssClasses {title-3}]

set scroll_editor [gcl::scrolledWindow]
set editor [gcl::text -wrapMode none -style "textview { font-family: monospace; font-size: 14px; }"]
$scroll_editor configure -child $editor
$left_box add $scroll_editor -expand 1 -fill 1

# Default DOT diagram
$editor insert "digraph G \{
    node \[shape=box, style=filled, fillcolor=\"#3498db\", color=\"#2980b9\", fontname=\"Sans\", fontcolor=white\];
    edge \[color=\"#7f8c8d\", penwidth=1.5\];

    Tcl -> Gtk4Tcl \[label=\"embeds\"\];
    Gtk4Tcl -> GTK4 \[label=\"binds\"\];
    GTK4 -> Graphviz \[label=\"renders\"\];
    Graphviz -> Canvas \[color=\"#e74c3c\", penwidth=2.5\];
\}"
$left_box add [gcl::button -text "Compile & Render Graph" -cssClasses {suggested-action} -onClicked "do_render"]

# RIGHT PANE: Output (Notebook with two tabs: Canvas view & Text view)
set right_box [gcl::box -orientation vertical -spacing 10 -margin 15]
$right_box add [gcl::label -text "Compiled Visualization Output:" -halign start -cssClasses {title-3}]

set notebook [gcl::notebook]
$right_box add $notebook -expand 1 -fill 1

# Tab 1: Vector Canvas View
set can_tab [gcl::box -orientation vertical -spacing 5 -margin 5]
set can [gcl::canvas -background "#ffffff" -width 400 -height 400]
$can_tab add $can -expand 1 -fill 1
$notebook addPage $can_tab -title "Canvas (Vector SVG)"

# Tab 2: Text Inline View
set txt_tab [gcl::box -orientation vertical -spacing 5 -margin 5]
set scroll_txt [gcl::scrolledWindow]
set txt [gcl::text -wrapMode word -style "textview { padding: 10px; }"]
$scroll_txt configure -child $txt
$txt_tab add $scroll_txt -expand 1 -fill 1
$notebook addPage $txt_tab -title "TextView (Inline Pixbuf)"

# Rendering Action
proc do_render {} {
    global editor txt can
    
    # Get DOT code from editor
    set dot_code [$editor get]
    
    # 1. Update Inline TextView view
    $txt clear
    $txt insert "Below is the graph compiled and inserted as an inline paintable text element:\n\n"
    if {[catch {
        $txt insertDot $dot_code "insert"
    } err]} {
        $txt insert "\nError rendering inline DOT: $err\n"
    }
    
    # 2. Update Vector Canvas View
    $can clear
    if {[catch {
        set svg_data [gcl::svg_fromDot $dot_code]
        # Create SVG element at (20, 20)
        $can create svg 20 20 -data $svg_data
    } err]} {
        $can create text 20 50 -text "Error rendering SVG: $err" -fill "red"
    }
}

$main_paned add $left_box
$main_paned add $right_box

$win configure -child $main_paned

# Run initial render once window is set up
after 100 do_render

$win show
gcl::mainLoop
