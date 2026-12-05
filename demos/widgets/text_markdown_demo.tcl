#!/usr/bin/tclsh
# Gtk4Tcl Demo: Interactive Markdown Previewer
# Demonstrates real-time Markdown translation and table rendering via -useMarkdown

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# Create the main window
set win [gcl::window -title "Interactive Markdown Live Previewer" -width 950 -height 600]

# Premium styling using slate and emerald accents
gcl::css set $win -data "
    window { background: #0f172a; }
    
    .header { 
        padding: 15px 20px; 
        background: #1e293b; 
        border-bottom: 1px solid #334155; 
    }
    .header-title { 
        color: #f8fafc; 
        font-family: 'Outfit', 'Inter', sans-serif; 
        font-size: 20px; 
        font-weight: 600; 
    }
    .header-subtitle { 
        color: #94a3b8; 
        font-family: 'Outfit', 'Inter', sans-serif; 
        font-size: 13px; 
    }
    
    .panel-container { 
        padding: 15px; 
    }
    
    .editor-card, .preview-card { 
        background: #1e293b; 
        border: 1px solid #334155; 
        border-radius: 12px; 
    }
    
    .panel-label { 
        padding: 8px 15px; 
        color: #38bdf8; 
        font-family: 'Outfit', 'Inter', sans-serif; 
        font-size: 12px; 
        font-weight: bold; 
        letter-spacing: 0.05em; 
        text-transform: uppercase; 
        border-bottom: 1px solid #334155; 
    }
    
    .panel-label-preview { 
        color: #34d399; 
    }
    
    /* Left panel: Raw Markdown Monospace Editor */
    .editor-text textview { 
        font-family: 'Fira Code', 'Courier New', monospace; 
        font-size: 13px; 
        color: #e2e8f0; 
        background: #0f172a; 
        padding: 15px; 
    }
    
    /* Right panel: Rendered Markdown Rich Viewer */
    .preview-text textview { 
        font-family: 'Outfit', 'Inter', sans-serif; 
        font-size: 14px; 
        color: #cbd5e1; 
        background: #1e293b; 
        padding: 15px; 
    }
    
    .toolbar-btn { 
        background: #10b981; 
        color: white; 
        font-weight: bold; 
        border-radius: 6px; 
        padding: 6px 12px; 
        margin-left: 10px;
    }
    .toolbar-btn:hover { background: #059669; }
"

# Main Layout
set main_box [gcl::box -orientation vertical -spacing 0]
$win add $main_box

# 1. Header Bar
set header [gcl::box -orientation horizontal -classes "header"]
set title_box [gcl::box -orientation vertical -spacing 2]
$title_box add [gcl::label -text "Gtk4Tcl Markdown Laboratory" -classes "header-title" -halign start]
$title_box add [gcl::label -text "Edit Markdown on the left; see live formatting and ColumnView tables on the right." -classes "header-subtitle" -halign start]
$header add $title_box -expand 1 -fill 1

# Add dynamic/styled table rendering toggle button
set toggle_btn [gcl::checkButton -text "Dynamic Table Widgets" -active 0]
$header add $toggle_btn -expand 0 -fill 0

# Add manual refresh/sync button
set sync_btn [gcl::button -text "Force Refresh" -classes "toolbar-btn"]
$header add $sync_btn -expand 0 -fill 0
$main_box add $header -expand 0 -fill 1

# 2. Split Workspace (Paned layout)
set paned [gcl::paned -orientation horizontal -classes "panel-container"]
$main_box add $paned -expand 1 -fill 1

# Left Panel: Editor
set left_box [gcl::box -orientation vertical -classes "editor-card"]
$left_box add [gcl::label -text "Markdown Editor" -classes "panel-label" -halign start]
set left_scroll [gcl::scrolledWindow]
set editor [gcl::text -wrapMode word -monospace 1 -classes "editor-text"]
$left_scroll add $editor
$left_box add $left_scroll -expand 1 -fill 1
$paned add $left_box

# Right Panel: Live Preview
set right_box [gcl::box -orientation vertical -classes "preview-card"]
$right_box add [gcl::label -text "Live Rendered View" -classes "panel-label panel-label-preview" -halign start]
set right_scroll [gcl::scrolledWindow]
set preview [gcl::text -wrapMode word -useMarkdown 1 -classes "preview-text" -editable 0]
$right_scroll add $preview
$right_box add $right_scroll -expand 1 -fill 1
$paned add $right_box

# Adjust split ratio (50/50)
$paned configure -position 0.5

# --- Synchronization Logic ---
set ::sync_after_id ""

proc perform_sync {editor viewer} {
    set ::sync_after_id ""
    # Retrieve raw markdown text from editor
    set markdown_text [$editor get 1.0 end]
    # Render inside markdown viewer
    $viewer set $markdown_text
}

proc trigger_sync {editor viewer} {
    if {$::sync_after_id ne ""} {
        after cancel $::sync_after_id
    }
    # Debounce updates to maintain extreme smoothness
    set ::sync_after_id [after 200 [list perform_sync $editor $viewer]]
}

# Toggle table rendering mode callback
proc toggle_table_mode {btn viewer editor} {
    set val [$btn cget -active]
    $viewer configure -dynamicMDTable $val
    perform_sync $editor $viewer
}

# Bind toggle button
$toggle_btn configure -onToggled [list toggle_table_mode $toggle_btn $preview $editor]

# Bind force refresh button
$sync_btn configure -onClicked [list perform_sync $editor $preview]

# Bind real-time editor key changes to trigger dynamic preview
$editor configure -onChanged [list trigger_sync $editor $preview]

# --- Initial Demo Markdown Content ---
set initial_content "# Live Markdown Laboratory\n\n"
append initial_content "Welcome to the interactive **Gtk4Tcl** Markdown testbed. This demo showcases rich formatting and native table embedding in the `gcl::text` widget.\n\n"
append initial_content "## 1. Typography & Inline Styles\n"
append initial_content "Markdown parsing supports standard markdown typographic elements:\n"
append initial_content "- **Bold text** and *italicized text* for styling emphasis.\n"
append initial_content "- Inline code blocks like `set txt [gcl::text -useMarkdown 1]` using backticks.\n"
append initial_content "- Headings (H1 to H6) dynamically resized using Pango tags.\n\n"
append initial_content "## 2. Native Dynamic Tables\n"
append initial_content "Tables are dynamically parsed and rendered inside the text buffer using embedded `gcl::columnView` widgets. Tables automatically stretch to full-width and dynamically resize their column and container dimensions as you adjust the panel width:\n\n"
append initial_content "| Option Flag | Value Type | Purpose & Description |\n"
append initial_content "|---|---|---|\n"
append initial_content "| `-useMarkdown` | boolean | Enables automatic translation of markdown tags and tables |\n"
append initial_content "| `-useMarkup` | boolean | Renders standard inline Pango markup tags like spans |\n"
append initial_content "| `-monospace` | boolean | Configures the default font family to monospace |\n"
append initial_content "| `-editable` | boolean | Toggles read-only or read-write access to the text area |\n\n"
append initial_content "## 3. Dynamic Rendering Integration\n"
append initial_content "Start typing or modify the content in the left editor panel. The previewer will rebuild the layout and update the embedded column views in real-time.\n"

# Load initial content
$editor set $initial_content

# Perform initial render
perform_sync $editor $preview

$win show
gcl::mainLoop
