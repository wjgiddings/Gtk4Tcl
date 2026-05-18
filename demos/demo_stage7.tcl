lappend auto_path [pwd]
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl
gcl::init

# 1. Setup Theme
gcl::theme::use_dark_palette
gcl::theme::add_style ".my-button" {
    background-color: @accent;
    color: @fg_primary;
    border-radius: 8px;
    padding: 10px;
    font-weight: bold;
}
gcl::theme::apply

# 2. Setup Lifecycle
gcl::on_shutdown { puts "Cleaning up resources..." }
gcl::on_shutdown { puts "Saving application state..." }

# 3. Create UI
set win [gcl::window -title "Stage 7 Demo" -width 400 -height 200]
set box [gcl::box -orientation vertical -spacing 20 -halign center -valign center]
$win add $box

set btn [gcl::button -text "Exit Gracefully" -styleClass "my-button"]
$btn signal_connect clicked {} { 
    puts "Shutdown triggered by user."
    gcl::exit 0 
}
$box add $btn

set lbl [gcl::label -text "Theme: [dict get $gcl::theme::tokens bg_primary]"]
$box add $lbl

$win show
gcl::mainLoop
