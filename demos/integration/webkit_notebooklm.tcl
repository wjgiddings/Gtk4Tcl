# webkit_notebooklm.tcl - WebKit NotebookLM Integration Demo

#!/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

set env(WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS) 1
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# 1. Main Window Setup
set win [gcl::window -title "NotebookLM Workspace Integration" -width 1200 -height 800]
rename $win ::mainWin

# 2. Layout Structure
set container [gcl::box -orientation vertical -spacing 0]
::mainWin add $container

# Dynamic CSS Styling for Premium Theme
gcl::apply_css $container "
    window { background-color: #0b0f19; }
    box { background-color: #0b0f19; }
    label { color: #f3f4f6; font-family: 'Outfit', sans-serif; font-size: 13px; font-weight: bold; margin-bottom: 6px; }
    button {
        background-color: #1f2937;
        color: #f3f4f6;
        border-radius: 8px;
        border: 1px solid #374151;
        padding: 8px 16px;
        font-family: 'Outfit', sans-serif;
        font-weight: bold;
        transition: all 0.3s ease;
    }
    button:hover {
        background-color: #374151;
        border-color: #4b5563;
    }
    entry {
        background-color: #1f2937;
        color: #f3f4f6;
        border-radius: 8px;
        border: 1px solid #374151;
        padding: 6px 12px;
        font-family: 'Inter', sans-serif;
    }
    entry:focus {
        border-color: #3b82f6;
    }
    textview {
        background-color: #111827;
        color: #e5e7eb;
        border-radius: 12px;
        border: 1px solid #1f2937;
        padding: 16px;
        font-family: 'Inter', sans-serif;
        font-size: 14px;
        line-height: 1.6;
    }
"

# Define premium landing page HTML
set local_html {
<!DOCTYPE html>
<html>
<head>
    <style>
        @import url('https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;700&display=swap');
        body { 
            margin: 0; padding: 0; height: 100vh; overflow: hidden;
            background: radial-gradient(circle at center, #0f172a 0%, #020617 100%);
            font-family: 'Outfit', sans-serif;
            color: white;
            display: flex; align-items: center; justify-content: center;
        }
        .card {
            background: rgba(30, 41, 59, 0.4);
            backdrop-filter: blur(20px);
            border: 1px solid rgba(255, 255, 255, 0.08);
            border-radius: 24px;
            padding: 50px;
            text-align: center;
            box-shadow: 0 20px 40px rgba(0,0,0,0.5);
            max-width: 500px;
        }
        h1 { 
            font-size: 2.5em; margin: 0; font-weight: 700;
            background: linear-gradient(to right, #60a5fa, #3b82f6);
            -webkit-background-clip: text; -webkit-text-fill-color: transparent;
        }
        p { font-size: 1.1em; opacity: 0.8; margin-top: 15px; line-height: 1.6; }
        .btn {
            padding: 12px 30px; border-radius: 50px; border: none;
            font-size: 1em; font-weight: 700; cursor: pointer;
            background: linear-gradient(to right, #3b82f6, #2563eb);
            color: white;
            transition: all 0.3s ease;
            box-shadow: 0 10px 20px rgba(59, 130, 246, 0.3);
        }
        .btn:hover { transform: scale(1.05); filter: brightness(1.1); }
    </style>
</head>
<body>
    <div class="card">
        <h1>Research Workspace</h1>
        <p>Your interactive, split-pane research workspace. Compile notes, synthesize information, and draft content on the left while browsing source documents, loading NotebookLM, or opening Gemini on the right.</p>
        <div style="display: flex; gap: 15px; justify-content: center; flex-wrap: wrap; margin-top: 30px;">
            <button class="btn" onclick="window.webkit.messageHandlers.tcl.postMessage('load_notebooklm')">Launch NotebookLM</button>
            <button class="btn" onclick="window.webkit.messageHandlers.tcl.postMessage('load_gemini')" style="background: linear-gradient(to right, #a855f7, #7c3aed); box-shadow: 0 10px 20px rgba(168, 85, 247, 0.3);">Launch Gemini</button>
        </div>
    </div>
</body>
</html>
}

# 3. Toolbar Container
set tbar [gcl::box -orientation horizontal -spacing 8 -margin 8]
$container add $tbar -expand 0 -fill 1

# Setup WebView
set web [gcl::webView]

# Navigation Buttons
set btnBack [gcl::button -text "\u23F4 Back" -onClicked [list $web goBack]]
set btnForward [gcl::button -text "Forward \u23F5" -onClicked [list $web goForward]]
set btnReload [gcl::button -text "Reload \u21BB" -onClicked [list $web reload]]

# URL Entry & Go Button
set entUrl [gcl::entry -placeholder "Enter URL (e.g. https://notebooklm.google.com/)" -hexpand 1]

# Home Button (loads the landing page HTML)
set btnHome [gcl::button -text "Home \U0001F3E0" -onClicked [list apply {{web ent html} {
    $web loadHtml $html
    $ent set "https://notebooklm.google.com/"
}} $web $entUrl $local_html]]

$tbar add $btnBack
$tbar add $btnForward
$tbar add $btnReload
$tbar add $btnHome
$tbar add $entUrl

set btnGo [gcl::button -text "Go \u2192" -onClicked [list apply {{web ent} {
    set url [$ent get]
    if {![string match "http://*" $url] && ![string match "https://*" $url]} {
        set url "https://$url"
    }
    $web loadUri $url
}} $web $entUrl]]
$tbar add $btnGo

# Bind Enter key on URL Entry to navigate
$entUrl configure -onActivate [list apply {{web ent} {
    set url [$ent get]
    if {![string match "http://*" $url] && ![string match "https://*" $url]} {
        set url "https://$url"
    }
    $web loadUri $url
}} $web $entUrl]

# 4. Central Paned Container (Left: Notes, Right: Browser)
set workspace [gcl::box -orientation vertical -spacing 0 -hexpand 1 -vexpand 1 -margin 8]
$container add $workspace -expand 1 -fill 1

set pane [gcl::paned -orientation horizontal -hexpand 1 -vexpand 1 -position 0.35]
$workspace add $pane -expand 1 -fill 1

# Left side: Notes
set left_box [gcl::box -orientation vertical -spacing 4 -hexpand 1 -vexpand 1]

# Notes Components (Text & Scroll Window)
set txt_left [gcl::text -wrapMode word -useMarkup 1]
set scr_left [gcl::scrolledWindow -hexpand 1 -vexpand 1]
$scr_left add $txt_left -expand 1 -fill 1

# Notes Header with Action Buttons
set notes_header [gcl::box -orientation horizontal -spacing 8]
$notes_header add [gcl::label -text "Workspace Notes & Drafts" -hexpand 1 -halign start]

set btnPullNotes [gcl::button -text "\U0001F4E5 Pull Selection" -onClicked [list apply {{web} {
    $web evaluate "
        try {
            var sel = window.getSelection().toString();
            if (sel) {
                window.webkit.messageHandlers.tcl.postMessage('import_selection:::' + sel);
            }
        } catch(e) {
            console.error(e);
        }
    "
}} $web]]
set btnClearNotes [gcl::button -text "\U0001F5D1 Clear" -onClicked [list $txt_left set ""]]

$notes_header add $btnPullNotes
$notes_header add $btnClearNotes

# Assemble Left Box
$left_box add $notes_header -expand 0 -fill 1
$left_box add $scr_left -expand 1 -fill 1

# Populate Notes with some initial guidance
set default_notes "Workspace Notes & Drafts
=========================

Use this area to compile research notes, draft articles, structure prompts, or write code.

Quick Tips:
- Highlight text in the browser and click 'Pull Selection' to append it here.
- Enter any URL in the navigation bar above and click 'Go' (or press Enter) to load pages.
- Navigate back, forward, or reload pages using the toolbar controls.
- Click 'Home' to return to the interactive landing page.
- Resize the panes by dragging the divider between the notes and the browser.
"
$txt_left set $default_notes

# Right side: Browser
set right_box [gcl::box -orientation vertical -spacing 4 -hexpand 1 -vexpand 1]
$right_box add [gcl::label -text "NotebookLM Browser" -halign start]
$right_box add $web -expand 1 -fill 1

# Add components to the Pane
$pane add $left_box
$pane add $right_box
$pane set_resize_start_child 1
$pane set_resize_end_child 1

# Update URL Entry automatically when webView loads new page
$web configure -onLoadChanged [list apply {{ent web status} {
    if {$status == 3} {
        catch {
            set current_uri [$web cget -uri]
            $ent set $current_uri
        }
    }
}} $entUrl %W %0]

# Javascript-to-Tcl Bridge Handler
$web addMessageHandler tcl [list apply {{web txt_left manager msg} {
    puts "DEBUG: Message received from JavaScript bridge: '$msg'"
    if {$msg eq "load_notebooklm"} {
        puts "DEBUG: Match found, loading NotebookLM..."
        $web loadUri "https://notebooklm.google.com/"
    } elseif {$msg eq "load_gemini"} {
        puts "DEBUG: Match found, loading Gemini..."
        $web loadUri "https://gemini.google.com/app?utm_source=app_launcher&utm_medium=owned&utm_campaign=base_all"
    } elseif {[string match "import_selection:::*" $msg]} {
        set selText [string range $msg 19 end]
        if {$selText ne ""} {
            set current [$txt_left get]
            if {$current ne ""} {
                set separator "\n\n---\n"
            } else {
                set separator ""
            }
            $txt_left set "$current${separator}$selText"
        }
    } else {
        puts "DEBUG: No match for message: '$msg'"
    }
}} $web $txt_left]

# 5. Initialize and Show
$web loadHtml $local_html
$entUrl set "https://notebooklm.google.com/"

::mainWin show
gcl::mainLoop
