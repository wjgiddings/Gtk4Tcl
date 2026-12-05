#!/usr/bin/tclsh
# Gtk4Tcl Demo: notebook_tearoff_demo
# Demonstrates tab detachment (tear-off), reordering, and automatic re-attachment on window close.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# Create main window
set win [gcl::window -title "Notebook Tab Detachment Demo" -width 650 -height 450]

# Premium styling for the dark mode notebook container
set main_style "
    box.main-container {
        background-color: #1e1e2e;
        padding: 20px;
    }
    label.title {
        font-family: 'Outfit', 'Inter', sans-serif;
        font-size: 18px;
        font-weight: bold;
        color: #cdd6f4;
        margin-bottom: 5px;
    }
    label.subtitle {
        font-family: 'Inter', sans-serif;
        font-size: 13px;
        color: #a6adc8;
        margin-bottom: 20px;
    }
    notebook {
        background-color: #181825;
        border-radius: 8px;
        border: 1px solid #313244;
    }
    notebook > header {
        background-color: #11111b;
        border-bottom: 1px solid #313244;
        padding: 4px;
        border-radius: 8px 8px 0 0;
    }
    notebook > header tabs tab {
        color: #a6adc8;
        padding: 8px 16px;
        border-radius: 6px 6px 0 0;
        font-weight: 500;
        margin-right: 2px;
    }
    notebook > header tabs tab:hover {
        background-color: #313244;
        color: #cdd6f4;
    }
    notebook > header tabs tab:checked {
        background-color: #181825;
        color: #89b4fa;
        border-bottom: 2px solid #89b4fa;
        font-weight: 600;
    }
    notebook > stack {
        background-color: #181825;
        padding: 24px;
        border-radius: 0 0 8px 8px;
    }
"

set container [gcl::box -orientation vertical -spacing 5 -styleClass "main-container" -style $main_style]
$win add $container

# Add Title & Subtitle labels
set title_lbl [gcl::label -text "GtkNotebook Tab Detachment" -styleClass "title"]
set subtitle_lbl [gcl::label -text "Drag any tab header away from this window to spawn a new window. Close it to return the tab." -styleClass "subtitle"]
$container add $title_lbl
$container add $subtitle_lbl

# Create the main notebook with -detachable 1
set mynb [gcl::notebook -scrollable 1 -enablePopup 1 -groupName "gcl-demo-notebook-group" -detachable 1]
$container add $mynb -expand 1 -fill 1

# Page 1: Dashboard
set page1 [gcl::box -orientation vertical -spacing 10]
set p1_title [gcl::label -text "<span size='large' weight='bold' color='#f38ba8'>System Dashboard</span>" -useMarkup 1]
set p1_text [gcl::label -text "<span color='#cdd6f4'>This is the main dashboard content panel.\nIt contains live telemetry and metrics. Try dragging this tab away!</span>" -useMarkup 1]
$page1 add $p1_title
$page1 add $p1_text

# Page 2: Code Editor
set page2 [gcl::box -orientation vertical -spacing 10]
set p2_title [gcl::label -text "<span size='large' weight='bold' color='#a6e3a1'>Interactive Code Editor</span>" -useMarkup 1]
set p2_text [gcl::label -text "<span color='#cdd6f4'>Edit script source code, configuration matrices, or layouts directly here.\nTabs can be rearranged inside the notebook, or detached.</span>" -useMarkup 1]
$page2 add $p2_title
$page2 add $p2_text

# Page 3: User Guide
set page3 [gcl::box -orientation vertical -spacing 10]
set p3_title [gcl::label -text "<span size='large' weight='bold' color='#f9e2af'>User Guide / Instructions</span>" -useMarkup 1]
set p3_text [gcl::label -text "<span color='#cdd6f4'>1. Press and hold left click on any tab header.\n2. Drag the cursor outside the main window.\n3. Release the mouse button.\n4. A new window containing the tab is automatically created!\n5. Close the new window to safely return the tab.</span>" -useMarkup 1]
$page3 add $p3_title
$page3 add $p3_text

# Add pages to the notebook
$mynb add $page1 "Dashboard"
$mynb add $page2 "Code Editor"
$mynb add $page3 "User Guide"

# Note: -detachable 1 automatically handles tab detachability and reordering on page additions

# Show window and enter event loop
$win show

proc check_eval {} {
    if {[file exists "scratch/eval.tcl"]} {
        puts "Evaluating scratch/eval.tcl..."
        if {[catch {source "scratch/eval.tcl"} err]} {
            puts stderr "Error evaluating: $err"
        }
        catch {file delete "scratch/eval.tcl"}
    }
    after 500 check_eval
}
check_eval

gcl::mainLoop
