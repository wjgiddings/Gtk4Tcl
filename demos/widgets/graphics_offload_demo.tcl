set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: GtkGraphicsOffload ---

set win [gcl::window -title "Graphics Offload Demo" -width 500 -height 380]
set main_box [gcl::vBox -spacing 10 -margin 20]

$main_box add [gcl::label -text "Compositor Graphics Offloading" -cssClasses {title-1}]
$main_box add [gcl::label -text "GraphicsOffload offloads child rendering directly to hardware overlays." -cssClasses {body}]

# 1. Create a display child (e.g., GtkPicture loading a local image)
set script_dir [file dirname [info script]]
set img_path [file normalize [file join $script_dir .. assets ironbridge.jpg]]

set pic [gcl::picture -file $img_path -keepAspectRatio 1]

# 2. Instantiate GtkGraphicsOffload container, wrapping the picture
set gof [gcl::graphicsOffload -enabled 1]
$gof configure -child $pic

$main_box add $gof -expand 1 -fill 1

$win configure -child $main_box
$win show
gcl::mainLoop
