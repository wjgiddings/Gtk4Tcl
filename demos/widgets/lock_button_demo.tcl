set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# --- Demo: GtkLockButton & GSimplePermission ---

set win [gcl::window -title "GtkLockButton Demo" -width 400 -height 250]
set main_box [gcl::vBox -spacing 15 -margin 20]

$main_box add [gcl::label -text "System Policy Authorization" -cssClasses {title-2}]
$main_box add [gcl::label -text "The lock button below displays authorization state using GPermission." -cssClasses {body}]

# 1. Create a GSimplePermission (initially disallowed)
# GPermission *g_simple_permission_new (gboolean allowed);
set allowed 0
set perm_ptr [gtk_ffi::call g_simple_permission_new pointer bool $allowed]

# 2. Instantiate GtkLockButton and attach the permission
set lkb [gcl::lockButton -permission $perm_ptr]
$main_box add $lkb -expand 0 -fill 0

$win configure -child $main_box
$win show
gcl::mainLoop
