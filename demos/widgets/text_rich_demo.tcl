#!/usr/bin/tclsh
# Gtk4Tcl Demo: Advanced Text (Tags, Marks, and FFI-driven Embeds)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set ::embedded_btn_count 0

set win [gcl::window -title "Rich Text & Embedding Laboratory" -width 750 -height 500]

# Modern premium dark theme styling
gcl::css set $win -data "
    window { background: #0f172a; }
    .toolbar { padding: 8px; background: #1e293b; border-bottom: 1px solid #334155; }
    .toolbar button { 
        background: #334155; 
        color: #f1f5f9; 
        border-radius: 6px; 
        padding: 5px 10px; 
        font-weight: 600;
        margin: 2px;
    }
    .toolbar button:hover { background: #475569; }
    .toolbar button:active { background: #64748b; }
    
    .text-container { border: 1px solid #334155; border-radius: 12px; margin: 15px; background: #1e293b; }
    textview { font-family: 'Outfit', 'Inter', sans-serif; font-size: 14px; padding: 15px; color: #cbd5e1; background: #1e293b; }
"

set box [gcl::box -orientation vertical -spacing 0]
$win add $box

# Toolbar
set tb [gcl::box -orientation horizontal -spacing 4 -classes "toolbar"]
$box add $tb -expand 0 -fill 1

# Text Widget Container
set sw [gcl::scrolledWindow -classes "text-container"]
set txt [gcl::text -wrapMode word]
$sw add $txt
$box add $sw -expand 1 -fill 1

# Create some tags for basic formatting
$txt tag create "bold" -weight bold
$txt tag create "red" -foreground "#ef4444" -weight bold
$txt tag create "heading" -scale 1.8 -weight bold -foreground "#38bdf8" -pixelsAboveLines 15 -pixelsBelowLines 10
$txt tag create "margin" -leftMargin 40 -rightMargin 40 -style italic -foreground "#94a3b8"

# --- Toolbar Buttons ---

$tb add [gcl::button -text "Add Heading" -onClicked {
    $txt insert "Advanced Text Management\n" "insert"
    $txt tag add "heading" "insert -1lines start" "insert -1lines end"
}]

$tb add [gcl::button -text "Bold" -onClicked {
    $txt tag add "bold" "selection start" "selection end"
}]

$tb add [gcl::button -text "Red Text" -onClicked {
    $txt tag add "red" "selection start" "selection end"
}]

# --- New Feature: Embed Local Image Paintable via FFI ---
$tb add [gcl::button -text "Embed Image" -onClicked {
    set txt_ptr [$txt pointer]
    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $txt_ptr]
    set iter [gcl::malloc 80]
    set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
    gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark
    
    set img_path [file normalize [file join [file dirname [info script]] .. .. "demos" "assets" "Gtk4Tcl_logo.png"]]
    if {[file exists $img_path]} {
        # 1. Load image into a standard GdkPixbuf
        set pixbuf [gtk_ffi::call gdk_pixbuf_new_from_file pointer string $img_path pointer 0]
        if {$pixbuf != 0} {
            # 2. Extract original size dimensions
            set w [gtk_ffi::call gdk_pixbuf_get_width int pointer $pixbuf]
            set h [gtk_ffi::call gdk_pixbuf_get_height int pointer $pixbuf]
            
            # 3. Calculate target height to lock width to 250px while keeping correct aspect ratio
            set target_width 250
            set target_height [expr {int(double($h) * $target_width / $w)}]
            
            # 4. Scale pixbuf with bilinear interpolation (interp type 2)
            set scaled_pixbuf [gtk_ffi::call gdk_pixbuf_scale_simple pointer pointer $pixbuf int $target_width int $target_height int 2]
            if {$scaled_pixbuf != 0} {
                # 5. Build GdkTexture paintable from scaled pixbuf
                set texture [gtk_ffi::call gdk_texture_new_for_pixbuf pointer pointer $scaled_pixbuf]
                if {$texture != 0} {
                    gtk_ffi::call gtk_text_buffer_insert_paintable void pointer $buf pointer $iter pointer $texture
                    gtk_ffi::call g_object_unref void pointer $texture
                    $txt insert "\n" "insert"
                }
                gtk_ffi::call g_object_unref void pointer $scaled_pixbuf
            }
            gtk_ffi::call g_object_unref void pointer $pixbuf
        }
    } else {
        puts "Image not found at $img_path"
    }
    gcl::free $iter
}]

# --- New Feature: Embed Dynamic Interactive Buttons via FFI ---
$tb add [gcl::button -text "Embed Button" -onClicked {
    set txt_ptr [$txt pointer]
    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $txt_ptr]
    set iter [gcl::malloc 80]
    set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
    gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark
    
    # 1. Create a child anchor at the cursor position
    set anchor [gtk_ffi::call gtk_text_buffer_create_child_anchor pointer pointer $buf pointer $iter]
    
    # 2. Create the child button widget dynamically
    set btn_count [incr ::embedded_btn_count]
    set btn [gcl::button -text "Action #$btn_count" -onClicked "puts {Embedded button #$btn_count clicked!}" -style "
        button { 
            background: linear-gradient(to bottom, #8b5cf6, #7c3aed); 
            color: white; 
            border-radius: 6px; 
            padding: 4px 8px; 
            margin: 2px;
            font-weight: bold;
            font-family: sans-serif;
        }
        button:hover { background: #6d28d9; }
    "]
    set child_ptr [$btn pointer]
    
    # 3. Embed the widget into the text view layout at the anchor
    gtk_ffi::call gtk_text_view_add_child_at_anchor void pointer $txt_ptr pointer $child_ptr pointer $anchor
    
    $txt insert " " "insert"
    gcl::free $iter
}]

$tb add [gcl::button -text "Set Mark" -onClicked {
    $txt mark create "custom_mark" "insert"
    puts "Mark 'custom_mark' set at [$txt getCursor]"
}]

$tb add [gcl::button -text "Go to Mark" -onClicked {
    set pos [$txt mark getIndex "custom_mark"]
    if {$pos ne ""} {
        $txt scrollToMark "custom_mark"
        $txt setCursor $pos
    }
}]

# Initial Content
$txt insert "Select some text and click buttons to apply formatting, or use the embedding buttons to insert components directly into the document stream!\n\n"
$txt insert "This text block has a custom margin and is styled with a premium slate color.\n"
$txt tag add "margin" "insert -1lines start" "insert -1lines end"

$win show
gcl::mainLoop
