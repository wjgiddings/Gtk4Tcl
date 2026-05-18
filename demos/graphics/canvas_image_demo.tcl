# canvas_image_demo.tcl
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Cairo Image Surface Demo" -width 800 -height 600 -onClose { exit }]
set canv [gcl::canvas -width 800 -height 600]
$win add $canv

# 1. Create a Cairo Image Surface from PNG
# Note: Use a relative path from the project root
set img_path "docs/logo.png"
if {![file exists $img_path]} {
    # Fallback if run from different dir
    set img_path [file join [file dirname [info script]] "../docs/logo.png"]
}

puts "Attempting to load: $img_path"
if {[catch {
    set img [$canv image create png $img_path]
    puts "Image loaded successfully: $img"
    
    # Check surface status
    # Need to access the internal variable to get the pointer
    set surf [dict get $::gcl::canvas_images $img]
    set status [gtk_ffi::call cairo_surface_status int pointer $surf]
    puts "Surface status: $status (0 is success)"

    # 2. Use it directly in 'create image' items
    $canv create image 50 50 -image $img
    $canv create image 150 50 -image $img

    # 3. Create a Repeating Pattern from the image
    set pat [$canv pattern create surface $img -extend repeat]
    puts "Pattern created successfully: $pat"
    
    set pat_ptr [dict get $::gcl::canvas_patterns $pat]
    set pstatus [gtk_ffi::call cairo_pattern_status int pointer $pat_ptr]
    puts "Pattern status: $pstatus (0 is success)"

    # 4. Fill a large area with the pattern
    $canv create rect 50 200 750 550 -fill $pat -outline "white"
    $canv create text 400 180 -text "Tiled Texture using Surface Pattern" -font "Sans Bold 16" -outline "white"
} err]} {
    puts "ERROR: $err"
}

$win show
gcl::mainLoop
