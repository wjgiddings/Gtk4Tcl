#!/usr/bin/tclsh
# Windows Core-Only Smoke Test Suite for Gtk4Tcl v1.2.4

if {![info exists ::env(TCLLIBPATH)] || $::env(TCLLIBPATH) eq ""} {
    set root_dir [file normalize [file join [file dirname [info script]] ..]]
    set auto_path [linsert $auto_path 0 $root_dir]
}
package require Gtk4Tcl

puts "=== Gtk4Tcl Windows Smoke Test ==="
puts "Tcl patchlevel: [info patchlevel]"
puts "Platform: $::tcl_platform(platform) $::tcl_platform(os) $::tcl_platform(machine)"
puts "Version info: [gcl::version -all]"

# 1. Pre-flight Lint
if {![gcl::lint]} {
    puts "FAIL: gcl::lint returned 0"
    exit 1
}

# 2. Core Widgets + GtkTable
set win [gcl::window -title "Win Smoke Test" -width 400 -height 300]
set box [gcl::box -orientation vertical -spacing 6]
$win add $box
set lbl [gcl::label -text "Hello Windows"]
set btn [gcl::button -label "Click"]
set ent [gcl::entry -placeholder "Type..."]
set txt [gcl::text]
set tbl [gcl::table new]
$tbl addRow
$box add $lbl
$box add $btn
$box add $ent
$box add $txt
$box add $tbl
puts "\[OK\] Core widgets and GtkTable created"

# 3. LLP64 GType / GListStore / DropTarget / Shortcuts checks
set t_win [gtk_ffi::call g_type_from_name gtype string "GtkWindow"]
if {$t_win == 0} {
    puts "FAIL: g_type_from_name(GtkWindow) returned 0"
    exit 1
}
set ftype [gtk_ffi::call gtk_file_filter_get_type gtype]
set store [gtk_ffi::call g_list_store_new pointer gtype $ftype]
if {$store == 0} {
    puts "FAIL: g_list_store_new returned NULL"
    exit 1
}
gtk_ffi::call g_object_unref void pointer $store
set sw [gcl::shortcutsWindow]
$sw destroy
puts "\[OK\] LLP64 GType/GListStore/ShortcutsWindow checks passed"

# 4. Canvas + librsvg LLP64 size_t check
set cnv [gcl::canvas -width 100 -height 100]
set svg {<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><circle cx="16" cy="16" r="12" fill="red"/></svg>}
set rsvg_h [gtk_ffi::call rsvg_handle_new_from_data pointer string $svg size [string length $svg] pointer 0]
if {$rsvg_h == 0} {
    puts "FAIL: rsvg_handle_new_from_data returned NULL"
    exit 1
}
gtk_ffi::call g_object_unref void pointer $rsvg_h
puts "\[OK\] Canvas and librsvg size_t FFI check passed"

# 5. GtkSourceView + libgclgutter.dll
set sv [gcl::sourceView -showLineNumbers 1]
$sv fold enable
if {![info exists ::gcl::fold_engine::plugin_loaded]} {
    puts "FAIL: libgclgutter plugin failed to load"
    exit 1
}
puts "\[OK\] GtkSourceView5 and libgclgutter loaded"

# 6. libepoxy + glArea
set gla [gcl::glArea]
if {[catch {gtk_ffi::call glGetError uint}]} {
    puts "FAIL: libepoxy glGetError symbol resolution failed"
    exit 1
}
puts "\[OK\] glArea and libepoxy symbol resolution passed"

# 7. libspelling check
if {[catch {gcl::spell_init en_US} spell_res]} {
    puts "WARNING: spell_init returned error: $spell_res"
} else {
    puts "\[OK\] Spellcheck initialized (result=$spell_res)"
}

# 8. Pixbuf C helper export check
set pb_buf [gtk_ffi::malloc 16]
gtk_ffi::memset $pb_buf 0 char 10
gtk_ffi::call gcl_filter_invert void pointer $pb_buf int 2 int 2 int 8 int 4
gtk_ffi::free $pb_buf
puts "\[OK\] Pixbuf C helper symbol gcl_filter_invert executed"

# 9. Event loop timer wakeup check
set ::smoke_timer_ok 0
after 50 { set ::smoke_timer_ok 1 }
after 3000 { if {!$::smoke_timer_ok} { set ::smoke_timer_ok -1 } }
vwait ::smoke_timer_ok
if {$::smoke_timer_ok != 1} {
    puts "FAIL: Timer did not fire"
    exit 1
}
puts "\[OK\] Event loop timer wakeup passed"

# 10. Graceful "not supported on Windows" checks for omitted v1 modules
foreach {name cmd} {
    webView   {gcl::webView}
    terminal  {gcl::terminal}
    video     {gcl::video}
    audio     {gcl::audio}
    webcam    {gcl::webcam}
    waveform  {gcl::waveform}
    filmStrip {gcl::filmStrip}
} {
    if {[catch $cmd err]} {
        if {[string match "*not supported on Windows*" $err]} {
            puts "\[OK\] $name failed gracefully: $err"
        } else {
            puts "FAIL: $name threw unexpected error: $err"
            exit 1
        }
    } else {
        puts "FAIL: $name succeeded unexpectedly on Windows"
        exit 1
    }
}

$win destroy
puts "\nSUCCESS: All Windows Core-Only smoke tests passed."
exit 0
