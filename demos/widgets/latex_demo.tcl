set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: LaTeX Mathematical Typesetting live rendering ---

set win [gcl::window -title "LaTeX Math Equation Renderer" -width 850 -height 550]
set main_paned [gcl::paned -orientation horizontal]

# LEFT PANE: Equation Editor & Color selection
set left_box [gcl::box -orientation vertical -spacing 12 -margin 15]
$left_box add [gcl::label -text "LaTeX Math Source:" -halign start -cssClasses {title-3}]

set scroll_editor [gcl::scrolledWindow]
set editor [gcl::text -wrapMode word -style "textview { font-family: monospace; font-size: 15px; }"]
$scroll_editor configure -child $editor
$left_box add $scroll_editor -expand 1 -fill 1

# Default LaTeX formula
$editor insert "e^{i\\pi} + 1 = 0 \\quad \\text{and} \\quad \\oint_C \\mathbf{B} \\cdot d\\mathbf{l} = \\mu_0 I_{\\text{enc}}"

# Color selection
set color_row [gcl::box -orientation horizontal -spacing 10]
$color_row add [gcl::label -text "Foreground Color:"]
set color_btn [gcl::colorButton -rgba "#2c3e50ff"]
$color_row add $color_btn
$left_box add $color_row

$left_box add [gcl::button -text "Compile & Render Equation" -cssClasses {suggested-action} -onClicked "do_render"]

# RIGHT PANE: Output views (Canvas vector vs Text inline)
set right_box [gcl::box -orientation vertical -spacing 10 -margin 15]
$right_box add [gcl::label -text "Mathematical Typeset Output:" -halign start -cssClasses {title-3}]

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
set txt [gcl::text -wrapMode word -style "textview { padding: 15px; }"]
$scroll_txt configure -child $txt
$txt_tab add $scroll_txt -expand 1 -fill 1
$notebook addPage $txt_tab -title "TextView (Inline Pixbuf)"

# Rendering Action
proc do_render {} {
    global editor txt can color_btn
    
    # Get LaTeX formula code from editor
    set formula [$editor get]
    
    # Get color in Hex format
    set rgba [$color_btn cget -rgba]
    # Parse color to #RRGGBB format
    if {[regexp -nocase {^#([0-9a-f]{6})} $rgba -> hex]} {
        set color_hex "#$hex"
    } else {
        set color_hex "#000000"
    }
    
    # 1. Update Inline TextView view
    $txt clear
    $txt insert "Rendered inline mathematical formula:\n\n"
    if {[catch {
        $txt insertLatex $formula "insert" -fg $color_hex
    } err]} {
        $txt insert "\nError rendering inline LaTeX: $err\n"
    }
    
    # 2. Update Vector Canvas View
    $can clear
    if {[catch {
        set svg_data [gcl::svg_fromLatex $formula]
        # Render SVG item at (20, 50)
        $can create svg 20 50 -data $svg_data
    } err]} {
        $can create text 20 50 -text "Error rendering vector SVG: $err" -fill "red"
    }
}

$main_paned add $left_box
$main_paned add $right_box

$win configure -child $main_paned

# Run initial render once window is loaded
after 100 do_render

$win show
gcl::mainLoop
