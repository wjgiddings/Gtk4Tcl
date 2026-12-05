set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: GtkFontDialog & GtkFontDialogButton (GTK 4.10+) ---

set win [gcl::window -title "Select System Font" -width 500 -height 300]
set main_box [gcl::vBox -spacing 20 -margin 20]

set preview_lbl [gcl::label -text "The quick brown fox jumps over the lazy dog." -style "font-size: 20px;"]
$main_box add $preview_lbl -expand 1 -fill 1

# 1. Create FontDialog object with custom filter (e.g. filter for monospace font families)
set fnd [gcl::fontDialog -title "Select Font" -modal 1 -filter {item {
    set type [gtk_ffi::get_type_name $item]
    if {[string match "*Family*" $type]} {
        return [gtk_ffi::call pango_font_family_is_monospace bool pointer $item]
    }
    return 1
}}]

# 2. Create FontDialogButton and link to FontDialog
set fdb [gcl::fontDialogButton -dialog $fnd -font "Monospace 12" -useFont 1 -useSize 1]
$main_box add $fdb -expand 0 -fill 0

# 3. Handle font change notifications (notify::font-desc)
$fdb configure -onChanged [list apply {fdb preview_lbl} {
    # Get the font-desc property pointer
    set font_ptr [$fdb cget -fontDesc]
    if {$font_ptr != 0} {
        # Convert PangoFontDescription pointer to string representation
        set font_str [gtk_ffi::call pango_font_description_to_string string pointer $font_ptr]
        puts "Font selected: $font_str"
        # Style our preview label with the new font
        $preview_lbl configure -style "font: $font_str;"
    }
} $fdb $preview_lbl]

$win configure -child $main_box
$win show
gcl::mainLoop
