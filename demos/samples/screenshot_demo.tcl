#!/usr/bin/tclsh
# Gtk4Tcl Sample: Standalone Interactive Screenshot Utility Demonstration
# Shows widget-level snapshotting, cropping, scaling, and return modes.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# Define a premium dark-themed CSS styling system
set stylesheet {
    window {
        background-color: #0f172a;
    }
    .header {
        background: linear-gradient(to right, #3b82f6, #8b5cf6);
        padding: 16px;
    }
    .card {
        background-color: #1e293b;
        border: 1px solid #334155;
        border-radius: 12px;
        padding: 20px;
    }
    .sidebar {
        background-color: #0f172a;
        border-right: 1px solid #1e293b;
        padding: 16px;
    }
    .btn-capture {
        background: linear-gradient(to right, #10b981, #059669);
        color: white;
        font-weight: bold;
        border-radius: 8px;
        padding: 10px 16px;
    }
    .btn-capture:hover {
        background: linear-gradient(to right, #34d399, #10b981);
    }
    .console {
        background-color: #020617;
        color: #38bdf8;
        font-family: 'Fira Code', 'Courier New', monospace;
        font-size: 11px;
        border-radius: 8px;
        padding: 12px;
    }
    label {
        font-family: 'Outfit', 'Inter', 'Segoe UI', sans-serif;
    }
    .title {
        color: #ffffff;
        font-size: 20px;
        font-weight: bold;
    }
    .subtitle {
        color: #94a3b8;
        font-size: 13px;
    }
    .section-title {
        color: #f8fafc;
        font-weight: bold;
        font-size: 14px;
        margin-bottom: 8px;
    }
}

# Create the main demo window
set win [gcl::window -title "Gtk4Tcl - Native Screenshot Demonstration" -width 950 -height 650 -style $stylesheet]

# Main horizontal split layout: Sidebar | Workspace
set main_paned [gcl::paned -orientation horizontal]
$win add $main_paned

# --- 1. LEFT SIDEBAR (Controls) ---
set sidebar_box [gcl::box -orientation vertical -spacing 18 -styleClass "sidebar" -widthRequest 280]
$main_paned setStartChild $sidebar_box

$sidebar_box add [gcl::label -text "SCREENSHOT OPTIONS" -styleClass "section-title" -xalign 0]

# Option A: Target Widget Selector
set target_box [gcl::box -orientation vertical -spacing 6]
$target_box add [gcl::label -text "Target Widget:" -style "color: #94a3b8; font-size: 12px;" -xalign 0]
set target_mode "window" ;# "window", "card", "controls"
set target_combo [gcl::dropDown -items { "Entire Window" "Target Card Container" "Control Pane" }]
$target_box add $target_combo
$sidebar_box add $target_box

# Option B: Return Mode Selector
set return_box [gcl::box -orientation vertical -spacing 6]
$return_box add [gcl::label -text "Return Format:" -style "color: #94a3b8; font-size: 12px;" -xalign 0]
set return_combo [gcl::dropDown -items { "File (PNG on Disk)" "Base64 String" "GdkTexture Pointer" }]
$return_box add $return_combo
$sidebar_box add $return_box

# Option C: Scale factor
set scale_box [gcl::box -orientation vertical -spacing 6]
set scale_lbl [gcl::label -text "Resolution Scale: 1.0x" -style "color: #94a3b8; font-size: 12px;" -xalign 0]
$scale_box add $scale_lbl
set scale_val 1.0
set scale_slider [gcl::scale -orientation horizontal -drawValue 0 -style "margin: 0; padding: 0;"]
# Range: 1.0 to 4.0
gtk_ffi::call gtk_range_set_range void pointer [gcl::get_ptr $scale_slider] double 1.0 double 4.0
gtk_ffi::call gtk_range_set_value void pointer [gcl::get_ptr $scale_slider] double 1.0
$scale_slider signalConnect value-changed {pointer} {
    global scale_slider scale_lbl scale_val
    set val [gtk_ffi::call gtk_range_get_value double pointer [gcl::get_ptr $scale_slider]]
    set scale_val [expr {round($val * 10) / 10.0}]
    $scale_lbl configure -text "Resolution Scale: ${scale_val}x"
}
$scale_box add $scale_slider
$sidebar_box add $scale_box

# Option D: Crop Region
set crop_box [gcl::box -orientation vertical -spacing 6]
$crop_box add [gcl::label -text "Crop Region (x y w h):" -style "color: #94a3b8; font-size: 12px;" -xalign 0]
set crop_var ""
set crop_ent [gcl::entry -placeholder "Optional: e.g. 10 10 200 150" -variable crop_var]
$crop_box add $crop_ent
$sidebar_box add $crop_box

# Capture Button
set cap_btn [gcl::button -text "Capture Snapshot" -styleClass "btn-capture" -onClicked {trigger_capture}]
$sidebar_box add $cap_btn

# Live Preview Area
$sidebar_box add [gcl::label -text "LIVE PREVIEW" -styleClass "section-title" -xalign 0]
set preview_frame [gcl::frame]
set preview_pic [gcl::picture -widthRequest 240 -heightRequest 180]
$preview_frame configure -child $preview_pic
$sidebar_box add $preview_frame

# --- 2. RIGHT WORKSPACE (Target + Console) ---
set workspace_box [gcl::box -orientation vertical -spacing 16 -style "padding: 20px;"]
$main_paned setEndChild $workspace_box

# Header
set header_box [gcl::box -orientation vertical -spacing 4 -styleClass "header" -style "border-radius: 12px;"]
$header_box add [gcl::label -text "Interactive Canvas Area" -styleClass "title" -xalign 0]
$header_box add [gcl::label -text "This section represents your active application workspace." -styleClass "subtitle" -xalign 0]
$workspace_box add $header_box

# Target Card Container
set card_frame [gcl::frame]
set card_box [gcl::box -orientation vertical -spacing 12 -styleClass "card"]
$card_frame configure -child $card_box

$card_box add [gcl::label -text "<b>Card Sub-Component</b>" -useMarkup 1 -style "color: white; font-size: 16px;" -xalign 0]
$card_box add [gcl::label -text "This card container features a mix of text, buttons, and input widgets, ideal for demonstrating targeted subregion cropping." -style "color: #94a3b8; font-size: 13px;" -xalign 0]

set card_row [gcl::box -orientation horizontal -spacing 12]
set demo_entry [gcl::entry -placeholder "Type dummy text here..." -style "background: #0f172a; color: white; border: 1px solid #334155; border-radius: 6px; padding: 6px;"]
set demo_btn [gcl::button -text "Click Me" -style "padding: 6px 12px;"]
$card_row add $demo_entry -expand 1 -fill 1
$card_row add $demo_btn
$card_box add $card_row

$workspace_box add $card_frame

# Console output
$workspace_box add [gcl::label -text "EXECUTION CONSOLE LOG" -styleClass "section-title" -xalign 0]
set console_scr [gcl::scrolledWindow -vexpand 1 -hexpand 1]
set console_txt [gcl::sourceView -editable 0 -styleClass "console" -hexpand 1 -vexpand 1]
$console_scr add $console_txt
$workspace_box add $console_scr

# --- LOGGING HELPER ---
proc log_message {msg} {
    global console_txt
    set current_text [$console_txt get]
    if {$current_text eq ""} {
        $console_txt set "$msg"
    } else {
        $console_txt set "${current_text}\n$msg"
    }
    # Scroll to end
    set mark [$console_txt mark_new "end" "end"]
    $console_txt scroll_to_mark $mark
}

log_message "System initialized. Ready for snapshot actions."

# --- CORE CAPTURE TRIGGER ---
proc trigger_capture {} {
    global win card_frame sidebar_box target_combo return_combo scale_val crop_var preview_pic
    
    # 1. Resolve Target Widget
    set sel_target [gtk_ffi::call gtk_drop_down_get_selected uint pointer [gcl::get_ptr $target_combo]]
    ::switch -exact -- $sel_target {
        0 {
            set target_name "Entire Window"
            set target_widget $win
        }
        1 {
            set target_name "Target Card Container"
            set target_widget $card_frame
        }
        2 {
            set target_name "Control Pane"
            set target_widget $sidebar_box
        }
    }
    
    # 2. Resolve Return Format
    set sel_return [gtk_ffi::call gtk_drop_down_get_selected uint pointer [gcl::get_ptr $return_combo]]
    ::switch -exact -- $sel_return {
        0 {
            set return_mode "file"
            set out_file "screenshot_output.png"
        }
        1 {
            set return_mode "base64"
            set out_file ""
        }
        2 {
            set return_mode "texture"
            set out_file ""
        }
    }
    
    # 3. Build Command arguments
    set cmd_args [list -widget $target_widget -return $return_mode -scale $scale_val]
    if {$out_file ne ""} {
        lappend cmd_args -file $out_file
    }
    
    set crop_list [string trim $crop_var]
    if {$crop_list ne ""} {
        lappend cmd_args -crop $crop_list
    }
    
    log_message "Command: gcl::screenshot $cmd_args"
    
    # 4. Execute screenshot
    if {[catch {
        set start_time [clock milliseconds]
        set result [gcl::screenshot {*}$cmd_args]
        set duration [expr {[clock milliseconds] - $start_time}]
        
        # 5. Handle and display output according to mode
        ::switch -exact -- $return_mode {
            file {
                log_message "SUCCESS: Snapshot saved to file in ${duration}ms."
                log_message "Output Path: $result"
                
                # Load the saved file into the live preview picture
                $preview_pic configure -file $result
            }
            base64 {
                set len [string length $result]
                set preview_str [string range $result 0 45]
                log_message "SUCCESS: Captured Base64 representation in ${duration}ms."
                log_message "Data Length: $len characters"
                log_message "Base64 Header: $preview_str..."
                
                # Save base64 data to a local temp file to update preview pic
                set fd [open "preview_temp.png" w]
                fconfigure $fd -translation binary
                puts -nonewline $fd [binary decode base64 $result]
                close $fd
                $preview_pic configure -file "preview_temp.png"
                file delete -force "preview_temp.png"
            }
            texture {
                log_message "SUCCESS: Texture pointer returned in ${duration}ms."
                log_message "GdkTexture pointer address: $result"
                
                # Set the texture pointer directly as the paintable property of GtkPicture
                $preview_pic configure -paintable $result
                
                # Decrement reference count using gcl::unref to prevent resource leaks
                gcl::unref $result
                log_message "Lifecycle: Decremented reference count of $result using gcl::unref."
            }
        }
    } err]} {
        log_message "ERROR: $err"
    }
}

$win show
gcl::mainLoop
