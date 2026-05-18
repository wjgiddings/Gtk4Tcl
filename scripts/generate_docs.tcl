#!/usr/bin/tclsh
# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright 2026 William Giddings <gtk4tcl@gmail.com>
# 
# This program is free software; you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation; either version 3 of the License, or
# (at your option) any later version.
# 
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# 
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
# MA 02110-1301, USA.

# generate_docs.tcl - Documentation generator for Gtk4Tcl
# This script introspects the gcl namespace and creates HTML reference pages.

source src/Gtk4Tcl.tcl

set out_dir "docs"
file mkdir $out_dir

set cmd_details {
    init {
        syntax "gcl::init"
        args {}
        example "package require Gtk4Tcl\ngcl::init"
        details "Initializes the GTK4 toolkit runtime and establishes the dynamic FFI CIF bridge. This must be invoked before executing any other Gtk4Tcl commands."
    }
    mainLoop {
        syntax "gcl::mainLoop"
        args {}
        example "gcl::mainLoop"
        details "Enters the standard GTK4 event loop. This call blocks the main thread, handling window drawing, user events, and timeouts until all top-level windows are closed."
    }
    widgets {
        syntax "gcl::widgets ?type?"
        args {{"type (optional)" "The name of a widget type to inspect (e.g., button, label)."}}
        example "set all_widgets [gcl::widgets]\nset button_commands [gcl::widgets button]"
        details "Returns a list of all available widget constructor commands, or a list of supported subcommands if a widget type is specified."
    }
    commands {
        syntax "gcl::commands"
        args {}
        example "set all_cmds [gcl::commands]"
        details "Returns a sorted list of all registered utility and widget constructor commands within Gtk4Tcl."
    }
    update {
        syntax "gcl::update"
        args {}
        example "gcl::update"
        details "Processes all pending GTK events once without blocking. Ideal for running background worker traces or smooth animation ticks."
    }
    signalEmit {
        syntax "gcl::signalEmit widget_command signal_name ?args?"
        args {
            {"widget_command" "The command name of the target widget (e.g., ::btn1)."}
            {"signal_name" "The name of the GObject signal to trigger (e.g., clicked)."}
            {"args (optional)" "Parameters that match the GObject signal's native C signature."}
        }
        example "gcl::signalEmit ::btn1 clicked"
        details "Programmatically triggers a native GTK/GObject signal on the specified widget."
    }
    monitors {
        syntax "gcl::monitors ?flag?"
        args {{"-info" "Returns a detailed key-value list for each connected screen instead of just the count."}}
        example "set count [gcl::monitors]\nset info [gcl::monitors -info]"
        details "Returns the number of connected physical monitors, or a detailed list of monitor parameters (geometry, manufacturer, scale, refresh rate)."
    }
    version {
        syntax "gcl::version ?flag?"
        args {
            {"-library" "Returns the Gtk4Tcl library package version."}
            {"-gtk" "Returns the runtime GTK version."}
            {"-backend" "Returns the platform display driver (wayland or x11)."}
            {"-ffi" "Returns the libffi bridge version."}
            {"-all" "Returns all metadata inside an alternate key-value list."}
        }
        example "set backend [gcl::version -backend]"
        details "Inspects and returns version and system configuration metadata for Gtk4Tcl, GDK, Wayland/X11, and libffi."
    }
    clipboard {
        syntax "gcl::clipboard subcommand ?args?"
        args {
            {"set <text>" "Copies the string to the standard system clipboard."}
            {"get" "Synchronously queries and returns plain text from the clipboard."}
            {"clear" "Clears the standard clipboard contents."}
        }
        example "gcl::clipboard set \"Hello\"\nset text [gcl::clipboard get]"
        details "Manipulates and queries the standard system clipboard buffer (typically bound to Ctrl+C/Ctrl+V)."
    }
    selection {
        syntax "gcl::selection subcommand ?args?"
        args {
            {"get" "Reads the currently highlighted selection on screen."}
            {"set <text>" "Manually populates the primary selection text."}
            {"monitor <script>" "Registers a background listener that runs <script> with the selection as an argument whenever highlights change."}
            {"cancel" "Removes the selection monitor."}
        }
        example "gcl::selection monitor {puts \"Highlighted: %v\"}\ngcl::selection cancel"
        details "Accesses, updates, or monitors the primary highlighted text selection buffer (PRIMARY selection across all applications)."
    }
    dialog {
        syntax "gcl::dialog ?options?"
        args {
            {"-title <string>" "Sets the window title (defaults to Dialog)."}
            {"-text <string>" "Applies a label with the given text in the dialog body."}
            {"-child <widget>" "Packs a custom child layout instead of a text label."}
        }
        example "gcl::dialog -title \"Notice\" -text \"Action successful!\""
        details "Convenience command that constructs and renders a high-level modal message dialog box with standard controls."
    }
    assets {
        syntax "gcl::assets subcommand ?args?"
        args {
            {"add <name> <path>" "Registers a relative named file asset."}
            {"get <name>" "Retrieves the saved asset path."}
            {"path <name>" "Returns the absolute system file URL for the asset."}
        }
        example "gcl::assets add banner \"banner.png\"\nset abs_path [gcl::assets path banner]"
        details "Manages and resolves absolute paths for project media assets (images, fonts, stylesheets, videos)."
    }
    css {
        syntax "gcl::css subcommand ?args?"
        args {
            {"set <widget> -data <css>" "Applies inline CSS styling string to a widget."}
            {"set <widget> -cssFile <path>" "Parses and applies a stylesheet file."}
            {"node <widget>" "Queries GTK's native CSS node identifier for the widget."}
            {"blueprint <widget_type>" "Returns the blueprint layout skeleton."}
        }
        example "gcl::css set ::win1 -data \"window { background: #333; }\""
        details "Integrates and registers custom styling directly to GTK's native CSS style provider engine."
    }
}

# Helper: HTML Escape and Format
proc html_escape {text} {
    set text [string map {& &amp; < &lt; > &gt; \" &quot; ' &#39;} $text]
    # Re-allow specific formatting tags
    set text [string map {&lt;b&gt; <b> &lt;/b&gt; </b> &lt;i&gt; <i> &lt;/i&gt; </i> &lt;code&gt; <code> &lt;/code&gt; </code>} $text]
    # Convert newlines to breaks
    set text [string map {"\n" "<br/>"} $text]
    # Highlight substitutions
    set text [regsub "Substitutions:" $text "<br/><small><strong>Substitutions:</strong>"]
    if {[string match "*Substitutions:*" $text]} { append text "</small>" }
    return $text
}

# Helper: Generate Header
proc generate_header {title} {
    return "<html><head><title>$title</title>
    <link rel='stylesheet' href='style.css'>
    <link href='https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;600&family=Fira+Code&display=swap' rel='stylesheet'>
    <link rel='stylesheet' href='https://cdnjs.cloudflare.com/ajax/libs/prism/1.29.0/themes/prism-tomorrow.min.css'>
    <link rel='stylesheet' href='https://cdnjs.cloudflare.com/ajax/libs/prism/1.29.0/plugins/line-numbers/prism-line-numbers.min.css'>
    <script src='https://cdnjs.cloudflare.com/ajax/libs/prism/1.29.0/prism.min.js'></script>
    <script src='https://cdnjs.cloudflare.com/ajax/libs/prism/1.29.0/components/prism-tcl.min.js'></script>
    <script src='https://cdnjs.cloudflare.com/ajax/libs/prism/1.29.0/plugins/line-numbers/prism-line-numbers.min.js'></script>
    <script src='theme.js'></script>
    </head><body><div class='container'>"
}

# Helper: Generate Sidebar
proc generate_sidebar {widgets active_page} {
    set submenu_config {
        text {
            "Tags"            "widget_textTag.html"
            "Marks"           "widget_textMark.html"
            "Offset Keywords" "text_offsets.html"
            "Markup Strings"  "markup.html"
        }
        canvas {
            "Items (create)"  "canvas_items.html"
            "Gradients"       "canvas_gradients.html"
            "Patterns"        "canvas_patterns.html"
        }
    }

    set sidebar "<aside><button id='theme-toggle' title='Toggle Dark/Light Mode'>🌙</button><img src='logo.png' alt='Gtk4Tcl Logo' class='logo'><div class='version'>Version $gcl::LIBRARY_VERSION</div><h2>Gtk4Tcl</h2>"
    append sidebar "<div class='search-container'><input type='text' id='search' placeholder='Filter widgets...' autocomplete='off'></div>"
    append sidebar "<nav>"
    append sidebar "<a href='index.html' class='nav-link [expr {$active_page eq "index" ? "active" : ""}]'>Introduction</a>"
    append sidebar "<a href='tutorial.html' class='nav-link [expr {$active_page eq "tutorial" ? "active" : ""}]'>Beginner's Tutorial</a>"
    append sidebar "<a href='reference.html' class='nav-link [expr {$active_page eq "reference" ? "active" : ""}]'>Reference Guide</a>"
    append sidebar "<a href='widget_common.html' class='nav-link [expr {$active_page eq "widget_common" ? "active" : ""}]'>Common Options Spec</a>"

    # --- Widgets Section ---
    set widgets_open ""
    if {([string match "widget_*" $active_page] && $active_page ne "widget_common") || $active_page in {text_offsets markup canvas_items canvas_gradients canvas_patterns}} { set widgets_open "open" }
    append sidebar "<details class='sidebar-section' $widgets_open>"
    append sidebar "<summary>Widgets</summary>"
    foreach w [lsort $widgets] {
        if {$w in {textTag textMark common}} { continue }
        
        set link "widget_$w.html"
        set active_class [expr {$active_page eq "widget_$w" ? "active" : ""}]
        
        if {[dict exists $submenu_config $w]} {
            set is_submenu_active 0
            if {$active_page eq "widget_$w"} {
                set is_submenu_active 1
            } else {
                dict for {label target} [dict get $submenu_config $w] {
                    set target_page [file rootname [file tail $target]]
                    if {$active_page eq $target_page} {
                        set is_submenu_active 1
                        break
                    }
                }
            }
            
            append sidebar "<div class='sidebar-submenu-container'>"
            append sidebar "<a href='$link' class='nav-link $active_class'>[string totitle $w]</a>"
            
            if {$is_submenu_active} {
                append sidebar "<div class='submenu-items'>"
                dict for {label target} [dict get $submenu_config $w] {
                    set sub_active ""
                    set target_page [file rootname [file tail $target]]
                    if {$active_page eq $target_page} {
                        set sub_active "active"
                    }
                    append sidebar "<a href='$target' class='submenu-link $sub_active'>$label</a>"
                }
                append sidebar "</div>"
            }
            append sidebar "</div>"
        } else {
            append sidebar "<a href='$link' class='nav-link $active_class'>[string totitle $w]</a>"
        }
    }
    append sidebar "</details>"

    # --- Commands Section ---
    set all_cmds [gcl::commands]
    set commands_only {}
    foreach c $all_cmds {
        if {[lsearch -exact $widgets $c] == -1 && ![string match "_*" $c]} {
            lappend commands_only $c
        }
    }
    
    set commands_open ""
    # Add logic here if we had dedicated command pages, for now it's just a list
    append sidebar "<details class='sidebar-section' $commands_open>"
    append sidebar "<summary>Commands</summary>"
    foreach c [lsort $commands_only] {
        append sidebar "<a href='reference.html#$c' class='nav-link'>$c</a>"
    }
    append sidebar "</details>"

    # --- Guides Section ---
    append sidebar "<details class='sidebar-section' open>"
    append sidebar "<summary>Guides</summary>"
    append sidebar "<a href='markup.html' class='nav-link [expr {$active_page eq "markup" ? "active" : ""}]'>Pango Markup Strings</a>"
    append sidebar "<a href='binding.html' class='nav-link [expr {$active_page eq "binding" ? "active" : ""}]'>MVC &amp; Data Binding</a>"
    append sidebar "<a href='styling.html' class='nav-link [expr {$active_page eq "styling" ? "active" : ""}]'>Styling &amp; CSS</a>"
    append sidebar "<a href='accessibility.html' class='nav-link [expr {$active_page eq "accessibility" ? "active" : ""}]'>Accessibility &amp; A11y</a>"
    append sidebar "<a href='multimedia.html' class='nav-link [expr {$active_page eq "multimedia" ? "active" : ""}]'>Multimedia & Graphics</a>"
    append sidebar "<a href='dnd.html' class='nav-link [expr {$active_page eq "dnd" ? "active" : ""}]'>Drag and Drop (DnD)</a>"
    append sidebar "<a href='lint.html' class='nav-link [expr {$active_page eq "lint" ? "active" : ""}]'>Linting &amp; Debugging</a>"
    append sidebar "<a href='ai.html' class='nav-link [expr {$active_page eq "ai" ? "active" : ""}]'>AI Assisted Development</a>"
    append sidebar "</details>"

    append sidebar "</nav></aside>"
    return $sidebar
}

# 1. Gather Data
set widgets [gcl::widgets]
set universal_cmds {
    {add {childWidget}}
    {cget {-option}}
    {class {}}
    {commands {}}
    {configure {-option value ...}}
    {description {}}
    {destroy {}}
    {hide {}}
    {options {}}
    {parent {}}
    {pointer {}}
    {show {}}
    {type {}}
}

# Gather option maps
array set widget_data {}
foreach w $widgets {
    set widget_data($w) $gcl::options($w)
}

# Gather command list (for reference page)
set widget_cmds {}
foreach w $widgets {
    if {[info exists gcl::commands($w)]} {
        set cmd_list {}
        foreach c $gcl::commands($w) {
            # Try to find subcommands
            set sub_cmds {}
            if {[info exists gcl::subCommands($w,$c)]} {
                set sub_cmds $gcl::subCommands($w,$c)
            }
            lappend cmd_list [list $c $sub_cmds]
        }
        dict set widget_cmds $w $cmd_list
    }
}

# Samples (Hardcoded for now)
# Samples (Hardcoded for now)
set widget_samples {
    window "set win \[gcl::window -title \"Hello\"\]\n\$win show"
    button "gcl::button -text \"Click Me\" -onClicked { puts \"Clicked!\" }"
    label "gcl::label -text \"<b>Bold Text</b>\" -naturalWrapMode word -justify center"
    entry "gcl::entry -placeholder \"Search...\" -primaryIcon \"edit-find-symbolic\" -onIconPress { puts \"Searching...\" }"
    image "gcl::image -iconName \"utilities-terminal-symbolic\" -pixelSize 64 -alternativeText \"System Terminal Icon\""
    checkButton "set r1 \[gcl::checkButton -text \"Option A\"\]\nset r2 \[gcl::checkButton -text \"Option B\" -group \$r1\]"
    box "set b \[gcl::box -orientation vertical\]\n\$b add \[gcl::button -text \"Top\"\]\n\$b add \[gcl::button -text \"Bottom\"\]"
    builder "set wids \[gcl::builder -xml \$ui_string\]\nset btn \[dict get \$wids myButton\]\n\$btn configure -onClicked { puts \"Builder button clicked!\" }"
    assets "# Get path to a picture\nset path \[gcl::assets pictures my_icon.png\]\n\n# Register new category\ngcl::assets set audio \"/path/to/sounds\""
    sourceView "set src \[gcl::sourceView -showLineNumbers 1 -autoIndent 1\]\n\$src loadLanguage tcl\n\$src set {puts \"Hello World\"}"
    centerBox "set cbx \[gcl::centerBox\]\n\$cbx add \[gcl::button -text \"Start\"\] -side start\n\$cbx add \[gcl::label -text \"Centered\"\] -side center\n\$cbx add \[gcl::button -text \"End\"\] -side end"
    dropDown "set store \[gcl::listStore\]\n\$store append \"Option 1\"\n\$store append \"Option 2\"\ngcl::dropDown -model \[\$store pointer\] -enableSearch 1 -onChanged { puts \"Selected index: %v\" }"
    gridView "set gdv \[gcl::gridView -model \$mySelectionModel\]\n\$gdv setFactory -setup { gcl::image } -bind { %W configure -file \[lindex %v 0\] }"
    emojiChooser "set emo \[gcl::emojiChooser -onEmojiPicked { puts \"Picked: %v\" }\]\n\$emo popup"
    shortcutsWindow "set swin \[gcl::shortcutsWindow -title \"Help\"\]\n\$swin present"
    editableLabel "gcl::editableLabel -text \"Edit me\" -onChanged { puts \"New text: %v\" }"
    glArea "set gla \[gcl::glArea -onRender { gcl::glClearColor 0.2 0.3 0.3 1.0; gcl::glClear 0x4000; return 1 }\]"
    glGears "set gla \[gcl::glArea -onRender on_render -onResize on_resize -hasDepthBuffer 1\]"
    drawingArea "set da \[gcl::drawingArea -onDraw {cr w h} { \n  # Cairo drawing code here\n  gtk_ffi::call cairo_set_source_rgb void pointer \$cr double 1.0 double 0.0 double 0.0\n  gtk_ffi::call cairo_arc void pointer \$cr double \[expr {\$w/2.0}\] double \[expr {\$h/2.0}\] double 50.0 double 0.0 double \[expr {2.0 * 3.14159}\]\n  gtk_ffi::call cairo_fill void pointer \$cr\n  return 1\n}\]"
    popover "set pop \[gcl::popover -relativeTo \$target\]\n\$pop configure -child \[gcl::label -text \"Context Menu\"\]\n\$target configure -onRightClick \"\$pop popup\""
    dropTarget "set target \[gcl::dropTarget -formats {text/plain} -actions copy\]\n\$target attach \$dst_box\n\$target configure -onDrop { puts \"Dropped!\" }"
    dropTargetAsync "set target \[gcl::dropTargetAsync -formats {text/plain} -actions copy\]\n\$target attach \$dst_box\n\$target configure -onDrop { \n  set drop %1\n  gtk_ffi::drop_read_value_async \$drop \[gtk_ffi::gtype string\] {\n    puts \"Received: %V\"\n    gtk_ffi::call gdk_drop_finish void pointer \$drop int 1\n  }\n}"
    terminal "set term \[gcl::terminal -font \"Monospace 12\" -scrollback 10000\]\n\$term spawn \"\" \"/bin/bash\""
    canvas "set can \[gcl::canvas -width 400 -height 300 -grid 50 -snap 10 -background \"#ffffff\"\]
# 1. Hierarchical Groups & Transformations
set r1 \[\$can create rect 0 0 100 100 -fill \"#e74c3c\"\]
set c1 \[\$can create oval 25 25 75 75 -fill \"#f1c40f\"\]
set grp \[\$can create group -origin {50 50} -rotate 45\]
\$can group add \$grp all
\$can itemConfigure \$grp -translate {100 100}

# 2. Vector Exports
\$can save \"diagram.svg\" ;# Native SVG
\$can save \"report.pdf\"  ;# Native PDF

# 3. State Serialization
set state \[\$can dump\]
\$can load \$state"
    aboutDialog "set about \[gcl::aboutDialog -programName \"Gtk4Tcl App\" -version \"1.1.0\" -copyright \"Copyright 2026\" -website \"https://github.com/wjgiddings/Gtk4Tcl\"\]\n\$about show"
    actionBar "set bar \[gcl::actionBar\]\n\$bar add \[gcl::button -text \"Cancel\"\]\n\$bar addEnd \[gcl::button -text \"Save\"\]"
    aspectFrame "set frame \[gcl::aspectFrame -ratio 1.77 -obeyChild 0\]\n\$frame configure -child \[gcl::image -file \"video.png\"\]"
    calendar "set cal \[gcl::calendar -showHeading 1 -showDayNames 1 -onDaySelected { puts \"Day selected: %d\" }\]"
    colorButton "set btn \[gcl::colorButton -title \"Choose Theme Color\" -rgba \"#3498dbff\"\]"
    colorDialog "set dlg \[gcl::colorDialog -withAlpha 1\]"
    colorDialogButton "set dlg \[gcl::colorDialog\]\nset btn \[gcl::colorDialogButton -dialog \$dlg -rgba \"#e74c3cff\"\]"
    columnViewColumn "set col \[\$columnView addColumn \"First Name\" -setup { gcl::label } -bind { %W configure -text \[lindex %v 0\] }\]"
    comboBox "set cb \[gcl::comboBox -active 0\]"
    dragSource "set src \[gcl::dragSource -actions copy\]\n\$src attach \$my_widget"
    fileChooser "set fc \[gcl::fileChooser -title \"Open Document\" -selectMultiple 0 -onResponse { puts \"Response ID: %r\" }\]"
    fileDialog "set fd \[gcl::fileDialog -title \"Select CSV File\" -fileFilters {{\"CSV Files\" {*.csv}}}\]\n\$fd open -parent \$main_win -callback { puts \"Opened: %v\" }"
    flowBox "set fb \[gcl::flowBox -spacing 10 -minChildrenPerLine 2 -maxChildrenPerLine 6\]\n\$fb add \[gcl::button -text \"Item\"\]"
    fontButton "set btn \[gcl::fontButton -title \"Select Text Font\"\]"
    frame "set fr \[gcl::frame -label \"Settings\"\]\n\$fr configure -child \[gcl::vBox\]"
    headerBar "set hb \[gcl::headerBar -title \"My Application\" -showTitleButtons 1\]\n\$hb add \[gcl::button -iconName \"document-new-symbolic\"\]"
    infoBar "set ib \[gcl::infoBar -messageType warning -showCloseButton 1\]\n\$ib add \[gcl::label -text \"System load is high!\"\]"
    levelBar "set lb \[gcl::levelBar -minValue 0.0 -maxValue 100.0 -value 75.0\]"
    linkButton "set link \[gcl::linkButton -uri \"https://www.tcl.tk\" -label \"Visit Tcl Home\"\]"
    listItem "set factory \[gcl::signal_connect setup {} { %W configure -child \[gcl::label\] }\]"
    menu "set m \[gcl::menu\]\n\$m add \"Quit\" \"exit\""
    menuBar "set mb \[gcl::menuBar\]\n\$mb add \[gcl::menuItem -label \"File\"\]"
    menuButton "set btn \[gcl::menuButton -label \"Options\" -direction down -popover \$pop\]"
    menuItem "set item \[gcl::menuItem -label \"New Window\" -action \"gcl::window\"\]"
    overlay "set ov \[gcl::overlay -child \$background_img\]\n\$ov addOverlay \$floating_button"
    paned "set pane \[gcl::paned -orientation horizontal\]\n\$pane add \$sidebar_widget\n\$pane add \$main_content_widget"
    passwordEntry "set pass \[gcl::passwordEntry -showPeekIcon 1 -placeholder \"Enter Secret...\"\]"
    progressBar "set pb \[gcl::progressBar -fraction 0.45 -showText 1 -text \"Downloading...\"\]"
    revealer "set rev \[gcl::revealer -transitionType slide-down -transitionDuration 500\]\n\$rev configure -child \$panel"
    scrolledWindow "set sw \[gcl::scrolledWindow -hPolicy automatic -vPolicy always\]\n\$sw configure -child \$large_text_widget"
    searchBar "set sb \[gcl::searchBar\]\n\$sb configure -child \$entry_widget\n\$sb connect \$target_widget"
    searchEntry "set se \[gcl::searchEntry -placeholder \"Filter records...\" -onSearchChanged { puts \"Filter: %v\" }\]"
    separator "set sep \[gcl::separator -orientation horizontal\]"
    spinButton "set sb \[gcl::spinButton -from 1.0 -to 100.0 -value 10.0 -digits 0\]"
    stack "set st \[gcl::stack -transitionType crossfade -transitionDuration 300\]\n\$st add \$page1 -name \"home\" -title \"Home\""
    stackSwitcher "set sw \[gcl::stackSwitcher -stack \$my_stack\]"
    textMark "set mark \[gcl::textMark create \"my_bookmark\" \"insert\"\]"
    toggleButton "set tb \[gcl::toggleButton -text \"Enable Sound\" -active 1\]"
    webView "set wv \[gcl::webView -uri \"https://www.google.com\"\]\n\$wv loadHtml \"<h1>Dynamic Web View</h1>\""
}

# Reference Page
set ref_html [generate_header "Commands Reference - Gtk4Tcl"]
append ref_html [generate_sidebar $widgets "reference"]
append ref_html "<main>
    <h1>Commands Reference</h1>
    <p>This page provides a comprehensive list of all implemented widgets and global utility commands available in Gtk4Tcl.</p>
    
    <div class='widget-card'>
        <h2>Global Commands</h2>
        <ul class='command-list'>
"
foreach k [lsort [array names gcl::descriptions "global,*"]] {
    set cmd [lindex [split $k ","] 1]
    set desc $gcl::descriptions($k)
    
    set syntax ""
    set example ""
    set details ""
    set args_list {}
    
    if {[dict exists $cmd_details $cmd]} {
        set spec [dict get $cmd_details $cmd]
        set syntax [dict get $spec syntax]
        set example [dict get $spec example]
        set details [dict get $spec details]
        if {[dict exists $spec args]} {
            set args_list [dict get $spec args]
        }
    } else {
        set syntax "gcl::$cmd"
        set details $desc
    }
    
    append ref_html "            <li style='margin-bottom: 2rem; border-bottom: 1px solid var(--border); padding-bottom: 1.5rem; list-style-type: none;'>"
    append ref_html "                <code style='font-size: 1.05rem; color: var(--accent); background: var(--code-bg); padding: 0.2rem 0.4rem; border-radius: 4px; font-family: \"Fira Code\", monospace;'>gcl::$cmd</code> - <span style='font-size: 1.05rem;'>$details</span>"
    append ref_html "                <ul style='list-style-type: disc; padding-left: 1.5rem; margin-top: 0.75rem; line-height: 1.7; color: var(--text-main);'>"
    append ref_html "                    <li><strong>Syntax:</strong> <code style='background: var(--code-bg); color: var(--code-text); padding: 2px 6px; border-radius: 4px; font-family: \"Fira Code\", monospace;'>$syntax</code></li>"
    
    if {[llength $args_list] > 0} {
        set param_title "Arguments &amp; Options"
        if {[lsearch -exact {clipboard selection assets css} $cmd] != -1} {
            set param_title "Subcommands"
        }
        append ref_html "                    <li><strong>$param_title:</strong>"
        append ref_html "                        <ul style='list-style-type: circle; padding-left: 1.5rem; margin-top: 0.25rem; margin-bottom: 0.25rem; line-height: 1.6;'>"
        foreach arg_pair $args_list {
            set name [lindex $arg_pair 0]
            set d [lindex $arg_pair 1]
            append ref_html "                            <li><code style='background: var(--code-bg); color: var(--code-text); padding: 1px 4px; border-radius: 3px; font-family: \"Fira Code\", monospace;'>$name</code> : $d</li>"
        }
        append ref_html "                        </ul></li>"
    }
    
    if {$example ne ""} {
        append ref_html "                    <li style='margin-top: 0.5rem;'><strong>Example:</strong>"
        append ref_html "                        <pre style='margin-top: 0.5rem; border-radius: 6px; padding: 0.75rem; background: var(--code-bg);'><code class='language-tcl'>$example</code></pre></li>"
    }
    
    append ref_html "                </ul>"
    append ref_html "            </li>\n"
}
append ref_html "        </ul>
    </div>

    <div class='widget-card'>
        <h2>Callback Substitutions</h2>
        <p>The following percent-prefixed strings are automatically substituted within signal handler scripts:</p>
        <table>
            <tr><th>Placeholder</th><th>Description</th></tr>
"
dict for {p desc} $gcl::percent_strings {
    append ref_html "            <tr><td><code>[html_escape $p]</code></td><td>[html_escape $desc]</td></tr>\n"
}
append ref_html "        </table>
    </div>

    <div class='widget-card'>
        <h2>Widget Constructors</h2>
        <p>Click on a widget name to see its specific options and sub-commands.</p>
        <div style='display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 0.5rem;'>
"
foreach w [lsort $widgets] {
    append ref_html "        <a href='widget_$w.html' style='color:var(--accent); text-decoration:none;'><code>[string totitle $w]</code></a>\n"
}
append ref_html "        </div>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "reference.html"] w]
puts $f $ref_html
close $f

# Individual Widget Pages
foreach w $widgets {
    set widget_page_html [generate_header "[string totitle $w] - Gtk4Tcl"]
    append widget_page_html [generate_sidebar $widgets "widget_$w"]
    
    set desc "No description available."
    if {[info exists gcl::descriptions($w)]} { set desc [html_escape $gcl::descriptions($w)] }

    append widget_page_html "<main><h1>[string totitle $w]</h1>"
    append widget_page_html "<p class='widget-description'>$desc</p>"

    set css_node [::gcl::css node_class $w]
    if {$css_node ne ""} {
        append widget_page_html "<div class='widget-card'><strong>Default CSS Node Selector:</strong> <code style='font-size: 1.05rem; color: var(--accent); background: var(--code-bg); padding: 0.2rem 0.4rem; border-radius: 4px; font-family: \"Fira Code\", monospace;'>$css_node</code></div>"
    }

    if {$w eq "window"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent);'>
            <p><strong>Note on Window Positioning:</strong> GTK4 does not natively support direct window positioning (moving a window to specific x,y coordinates) on modern backends like Wayland. For applications that require precise window placement (e.g., using <code>-x</code>, <code>-y</code>, <code>-geometry</code>, or <code>center</code>), you must enable the X11 backend by setting the environment variable:</p>
            <code>export GDK_BACKEND=x11</code>
        </div>"
    }

    if {$w eq "common"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>⚠️ <strong>Configuration Specification Only</strong></p>
            <p>This page documents the global configuration parameters shared across <strong>all Gtk4Tcl widgets</strong> (e.g., <code>-margin</code>, <code>-visible</code>, <code>-sensitive</code>, <code>-halign</code>). It is not a standalone widget constructor.</p>
        </div>"
    }

    if {$w eq "textTag"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>Text Buffer Object Model Only</strong></p>
            <p>These options represent the attributes configured on text tag objects. This is not a standalone widget constructor and is instead created, configured, and managed via the parent <code>gcl::text</code> widget's <code>tag</code> subcommand:</p>
            <pre><code class='language-tcl'># Example usage:
\$text tag create myTag -foreground \"red\" -weight \"bold\"
\$text tag configure myTag -background \"yellow\"
\$text tag add myTag 1.0 1.10</code></pre>
        </div>"
    }

    if {$w eq "textMark"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>Text Buffer Object Model Only</strong></p>
            <p>These options represent the attributes configured on text mark objects. This is not a standalone widget constructor and is instead created, moved, and managed via the parent <code>gcl::text</code> widget's <code>mark</code> subcommand:</p>
            <pre><code class='language-tcl'># Example usage:
\$text mark create myMark \"insert\"
\$text mark move myMark 2.5
set pos \[\$text mark getIndex myMark\]</code></pre>
        </div>"
    }

    if {[lsearch -exact {common textTag textMark} $w] == -1} {
        append widget_page_html "<div class='widget-card'><h3>Constructor</h3><code>gcl::$w ?options?</code></div>"
    }

    append widget_page_html "<h2>Supported Options</h2>"
    append widget_page_html "<table><tr><th>Option</th><th>Type</th><th>Description</th><th>Values / Args</th><th>GTK Map</th></tr>"

    set universal_options {
        {-style {Raw CSS data to apply directly to the widget.} {string} {}}
        {-cssFile {Path to an external CSS file to load and apply.} {string} {}}
    }

    # Combine widget specific and common options
    set all_options {}
    
    # 1. Widget specific
    dict for {opt entry} $widget_data($w) {
        set mode [lindex $entry 0]
        set gtk_val [lindex $entry 1]
        set gtk_type [lindex $entry 2]
        set odesc ""
        if {[info exists gcl::descriptions($w,$opt)]} {
            set odesc [html_escape $gcl::descriptions($w,$opt)]
        } elseif {[info exists gcl::descriptions(common,$opt)]} {
            set odesc [html_escape $gcl::descriptions(common,$opt)]
        }
        
        set values ""
        if {$mode eq "signal"} { 
            set gtk_type "callback" 
            set values "<code>([join $gtk_type ", "])</code>" ;# Wait, gtk_type is 'callback' now
            set values "<code>([join $gtk_val ", "])</code>"
        } elseif {$gtk_type eq "enum"} {
            # Try to find valid values
            if {$opt eq "-orientation"} { set values "horizontal, vertical"
            } elseif {$opt eq "-hPolicy" || $opt eq "-vPolicy"} { set values [join [dict keys $gcl::policy_map] ", "]
            } elseif {$gtk_val eq "wrap-mode"} { set values [join [dict keys $gcl::wrap_mode_map] ", "]
            } elseif {$gtk_val eq "selection-mode"} { set values [join [dict keys $gcl::selection_mode_map] ", "]
            } elseif {$gtk_val eq "justification" || $gtk_val eq "justify"} { set values [join [dict keys $gcl::justification_map] ", "]
            } elseif {$gtk_val eq "natural-wrap-mode"} { set values [join [dict keys $gcl::natural_wrap_mode_map] ", "]
            } elseif {$gtk_val eq "icon-size"} { set values [join [dict keys $gcl::icon_size_map] ", "]
            } elseif {$gtk_val eq "value-pos"} { set values [join [dict keys $gcl::position_type_map] ", "]
            } elseif {$gtk_val eq "input-purpose"} { set values [join [dict keys $gcl::input_purpose_map] ", "]
            }
        } elseif {$gtk_type eq "bool"} {
            set values "0, 1"
        }

        lappend all_options [list $opt $gtk_type $odesc $values "$mode: $gtk_val"]
    }
    
    # 2. Common options (if not already defined for widget)
    dict for {opt entry} $gcl::options(common) {
        if {[dict exists $widget_data($w) $opt]} continue
        set mode [lindex $entry 0]
        set gtk_val [lindex $entry 1]
        set gtk_type [lindex $entry 2]
        set odesc ""
        if {[info exists gcl::descriptions(common,$opt)]} {
            set odesc [html_escape $gcl::descriptions(common,$opt)]
        }
        
        set values ""
        if {$mode eq "signal"} { 
            set gtk_type "callback" 
            set values "<code>([join $gtk_val ", "])</code>"
        } elseif {$gtk_type eq "enum"} {
             if {$opt eq "-halign" || $opt eq "-valign"} { set values "fill, start, end, center, baseline" }
        } elseif {$gtk_type eq "bool"} {
            set values "0, 1"
        }

        lappend all_options [list $opt $gtk_type $odesc $values "$mode: $gtk_val"]
    }

    # 3. Universal CSS/Style options
    foreach item $universal_options {
        set opt [lindex $item 0]
        set desc [lindex $item 1]
        set type [lindex $item 2]
        lappend all_options [list $opt $type $desc "" "special: css"]
    }

    foreach item [lsort -index 0 $all_options] {
        lassign $item opt type odesc values map
        append widget_page_html "<tr><td><code>[html_escape $opt]</code></td><td>[html_escape $type]</td><td>$odesc</td><td><small>$values</small></td><td><small>[html_escape $map]</small></td></tr>"
    }
    append widget_page_html "</table>"

    if {$w eq "text"} {
        append widget_page_html "<h2 id='offsets'>Offset Keywords</h2>"
        append widget_page_html "<p>The following keywords can be used in place of <code>line.char</code> indices for precise positioning:</p>"
        append widget_page_html "<table><tr><th>Keyword</th><th>Description</th></tr>"
        dict for {kw kdesc} $gcl::text_offsets {
            append widget_page_html "<tr><td><code>$kw</code></td><td>[html_escape $kdesc]</td></tr>"
        }
        append widget_page_html "</table>"
    }
    
    append widget_page_html "<h2>Supported Commands</h2>"
    append widget_page_html "<div class='widget-card'>"
    append widget_page_html "<h3>Universal Commands</h3>"
    append widget_page_html "<ul class='command-list'>"
    foreach item $universal_cmds { 
        set c [lindex $item 0]
        set opts [lindex $item 1]
        set opt_str [expr {[llength $opts] > 0 ? " <small style='opacity:0.7'>([html_escape [join $opts ", "]])</small>" : ""}]
        set cdesc ""
        
        # Priority: Widget-specific version of universal command (e.g. box,add) -> Universal version
        if {[info exists gcl::descriptions($w,$c)]} {
            set cdesc " - [html_escape $gcl::descriptions($w,$c)]"
        } elseif {[info exists gcl::descriptions(universal,$c)]} { 
            set cdesc " - [html_escape $gcl::descriptions(universal,$c)]" 
        }
        append widget_page_html "<li><code>[html_escape $c]</code>$opt_str$cdesc</li>" 
    }
    append widget_page_html "</ul>"
    
    if {[dict exists $widget_cmds $w]} {
        append widget_page_html "<h3>$w Specific Commands</h3>"
        append widget_page_html "<ul class='command-list'>"
        foreach item [dict get $widget_cmds $w] { 
            set c [lindex $item 0]
            # Strip tags for lookup
            set pure_c [regsub -all {<[^>]+>} $c ""]
            set sub_cmds [lindex $item 1]
            set cdesc ""
            if {[info exists gcl::descriptions($w,$pure_c)]} { set cdesc " - [html_escape $gcl::descriptions($w,$pure_c)]" }
            
            append widget_page_html "<li><code>$c</code>$cdesc"
            if {[llength $sub_cmds] > 0} {
                append widget_page_html "<br/><small style='opacity:0.8'><strong>Sub-commands:</strong> [join $sub_cmds ", "]</small>"
                append widget_page_html "<ul class='sub-command-list'>"
                foreach sc [lsort $sub_cmds] {
                    if {$sc eq "cmds" || $sc eq "options"} continue
                    set scdesc ""
                    if {[info exists gcl::descriptions($w,$pure_c,$sc)]} {
                        set scdesc " - [html_escape $gcl::descriptions($w,$pure_c,$sc)]"
                    }
                    append widget_page_html "<li><code>$sc</code>$scdesc</li>"
                }
                append widget_page_html "</ul>"
            }
            append widget_page_html "</li>"
        }
        append widget_page_html "</ul>"
    }
    
    if {$w eq "canvas"} {
        append widget_page_html "<h2>Item Properties (for itemConfigure)</h2>"
        append widget_page_html "<p>The following options can be used with <code>itemConfigure</code> and <code>create</code> to modify specific items:</p>"
        append widget_page_html "<table><tr><th>Option</th><th>Type</th><th>Description</th></tr>"
        foreach {opt type desc} {
            -fill {color|patternID} {Interior color or pattern.}
            -outline {color} {Border/stroke color.}
            -width {float} {Border thickness.}
            -tags {list} {Tags for grouping and binding.}
            -rotate {float} {Rotation in degrees (clockwise).}
            -scale {float|list} {Scale factor or {sx sy} list.}
            -pivot {list} {Center of transformation {x y} (alias: -origin).}
            -origin {list} {Alias for -pivot.}
            -translate {list} {Post-transform offset {dx dy}.}
            -dash {list} {Dash pattern (e.g. {4 4}).}
            -cap {string} {Line cap style: butt, round, square.}
            -join {string} {Line join style: miter, round, bevel.}
            -shadow {list} {Drop shadow: {dx dy color alpha}.}
            -clip {list} {Clipping path: {type coords}.}
            -text {string} {Text content (text items only).}
            -font {string} {Pango font description.}
            -image {id|path} {Image ID or file path.}
            -hidden {bool} {Whether the item is hidden.}
        } {
            append widget_page_html "<tr><td><code>$opt</code></td><td><code>$type</code></td><td>$desc</td></tr>"
        }
        append widget_page_html "</table>"

        append widget_page_html "<h2>Gradient & Pattern Options</h2>"
        append widget_page_html "<p>Options for <code>gradient create</code> and <code>pattern configure</code>:</p>"
        append widget_page_html "<table><tr><th>Option</th><th>Type</th><th>Description</th></tr>"
        foreach {opt type desc} {
            -stops {list} {A list of {offset color} pairs for linear/radial gradients.}
            -extend {string} {Extend mode: none, repeat, reflect, pad.}
            -scale {float|list} {Scale factor for the pattern matrix.}
        } {
            append widget_page_html "<tr><td><code>$opt</code></td><td><code>$type</code></td><td>$desc</td></tr>"
        }
        append widget_page_html "</table>"

        append widget_page_html "<h2>Image Creation</h2>"
        append widget_page_html "<p>Supported types for <code>image create</code>:</p>"
        append widget_page_html "<table><tr><th>Type</th><th>Arguments</th><th>Description</th></tr>"
        foreach {type args desc} {
            file {path} {Load a raster image (PNG, JPG, etc.) from disk.}
            svg {path} {Load and render an SVG file as a Cairo surface.}
            svg_data {string} {Render SVG data from a string.}
            empty {{w h}} {Create a blank transparent surface of size w x h.}
        } {
            append widget_page_html "<tr><td><code>$type</code></td><td><code>$args</code></td><td>$desc</td></tr>"
        }
        append widget_page_html "</table>"

        append widget_page_html "<h2>Export Formats</h2>"
        append widget_page_html "<p>Formats supported by the <code>save</code> command:</p>"
        append widget_page_html "<table><tr><th>Format</th><th>Extension</th><th>Description</th></tr>"
        foreach {fmt ext desc} {
            image {.png} {Standard PNG raster image.}
            svg {.svg} {Scalable Vector Graphics (native Cairo export).}
            pdf {.pdf} {Portable Document Format (native Cairo export).}
        } {
            append widget_page_html "<tr><td><code>$fmt</code></td><td><code>$ext</code></td><td>$desc</td></tr>"
        }
        append widget_page_html "</table>"
    }
    append widget_page_html "</div>"

    if {[dict exists $widget_samples $w]} {
        append widget_page_html "<h2>Usage Example</h2>"
        append widget_page_html "<div class='widget-card'><pre><code class='language-tcl'>[html_escape [dict get $widget_samples $w]]</code></pre></div>"
    }

    append widget_page_html "</main></div></body></html>"
    
    set f [open [file join $out_dir "widget_$w.html"] w]
    puts $f $widget_page_html
    close $f
}

# Index Page
set index_html [generate_header "Introduction - Gtk4Tcl"]
append index_html [generate_sidebar $widgets "index"]
append index_html "<main>
    <h1>Welcome to Gtk4Tcl</h1>
    <p>Gtk4Tcl is a modern, robust, and lightweight Tcl extension that provides high-performance bindings to the GTK 4 library using FFI (Foreign Function Interface).</p>
    
    <div class='widget-card'>
        <h2>Key Features</h2>
        <ul>
            <li><strong>Minimal Dependencies</strong>: No C compiler required for use; only Tcl and GTK4 libraries.</li>
            <li><strong>Fast & Light</strong>: Direct FFI calls ensure minimal overhead.</li>
            <li><strong>Tcl/Tk Methodology</strong>: Retains the native command and option-based workflow characteristic of the Tcl/Tk ecosystem.</li>
            <li><strong>Full GTK4 Power</strong>: Support for modern widgets, GProperty system, and CSS styling.</li>
        </ul>
    </div>

    <div class='widget-card' style='border-left: 4px solid var(--accent);'>
        <p><strong>Note on Window Positioning:</strong> GTK4 does not natively support direct window positioning (moving a window to specific x,y coordinates) on modern backends like Wayland. For applications that require precise window placement (e.g., using <code>-x</code>, <code>-y</code>, or <code>center</code>), you must enable the X11 backend by setting the environment variable:</p>
        <code>export GDK_BACKEND=x11</code>
    </div>

    <div class='widget-card'>
        <h2>Project Statistics</h2>
        <p>Gtk4Tcl is engineered for performance and minimal footprint.</p>
        <table>
            <tr><th>Metric</th><th>Value</th></tr>
            <tr><td><strong>Library Version</strong></td><td>$gcl::LIBRARY_VERSION</td></tr>
            <tr><td><strong>Tcl Version</strong></td><td>[info patchlevel]</td></tr>
            <tr><td><strong>GTK Runtime</strong></td><td>[gtk_ffi::call gtk_get_major_version uint].[gtk_ffi::call gtk_get_minor_version uint].[gtk_ffi::call gtk_get_micro_version uint]</td></tr>
            <tr><td><strong>Core Footprint</strong></td><td>~244 KB (Tcl logic + FFI bridge)</td></tr>
            <tr><td><strong>Max Verified Data Load</strong></td><td>10,000+ items (ColumnView)</td></tr>
            <tr><td><strong>Startup Latency</strong></td><td>~85ms (Dashboard)</td></tr>
            <tr><td><strong>Documentation Coverage</strong></td><td>100% of exposed gcl:: APIs</td></tr>
        </table>
    </div>

    <h2>Getting Started</h2>
    <p>Check out the <a href='tutorial.html' style='color:var(--accent);'>Beginner's Tutorial</a> to see how easy it is to build your first Gtk4Tcl application.</p>

    <div class='widget-card'>
        <h2>Demos and Examples</h2>
        <p>The library includes a comprehensive suite of interactive demonstrations:</p>
        <ul>
            <li><strong>Interactive Dashboard</strong>: Run <code>tclsh Gtk4Tcl_Dashboard.tcl</code> to explore all features.</li>
            <li><strong>Master Integration</strong>: See <code>demos/integration/list_tree_master_demo.tcl</code> for a complex real-world example.</li>
            <li><strong>Widget Samples</strong>: Dozens of scripts in the <code>demos/</code> directory showing individual widget usage.</li>
            <li><strong>Online Demos</strong>: View more examples in the <a href='https://github.com/wjgiddings/Gtk4Tcl/tree/main/demos' style='color:var(--accent);'>GitHub Demos Repository</a>.</li>
        </ul>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "index.html"] w]
puts $f $index_html
close $f

# Tutorial Page
set tutorial_html [generate_header "Beginner's Tutorial - Gtk4Tcl"]
append tutorial_html [generate_sidebar $widgets "tutorial"]
append tutorial_html "<main>
    <h1>Beginner's Tutorial</h1>
    <p>Building a Gtk4Tcl application is straightforward. Below is a simple \"Hello World\" example.</p>
    
    <div class='widget-card'>
        <pre><code class='language-tcl'>package require Gtk4Tcl\n\n# Initialize\ngcl::init\n\n# Create a window\nset win \[gcl::window -title \"Hello Gtk4Tcl\" -width 300 -height 200\]\n\n# Add a button\nset btn \[gcl::button -text \"Click Me!\" -onClicked { puts \"Hello, World!\" }\]\n\$win add \$btn\n\n# Show and run\n\$win show\ngcl::mainLoop</code></pre>
    </div>

    <h3>Step-by-Step Breakdown</h3>
    <ol>
        <li><strong>Initialize</strong>: <code>gcl::init</code> sets up the GTK environment.</li>
        <li><strong>Construct Widgets</strong>: <code>gcl::window</code> and <code>gcl::button</code> create the UI elements.</li>
        <li><strong>Configure</strong>: Options like <code>-title</code> and <code>-text</code> define look and feel.</li>
        <li><strong>Handle Events</strong>: Use signal options like <code>-onClicked</code> to respond to user actions.</li>
        <li><strong>Run</strong>: <code>gcl::mainLoop</code> starts the event-driven execution.</li>
    </ol>
</main></div></body></html>"

set f [open [file join $out_dir "tutorial.html"] w]
puts $f $tutorial_html
close $f



# Markup Page
set markup_html [generate_header "Pango Markup Strings - Gtk4Tcl"]
append markup_html [generate_sidebar $widgets "markup"]
append markup_html "<main>
    <h1>Pango Markup Strings</h1>
    <p>Many Gtk4Tcl widgets support Pango markup, allowing you to style text using simple HTML-like tags.</p>
    
    <div class='widget-card'>
        <h3>Example Markup</h3>
        <pre><code class='language-tcl'>&lt;b&gt;bold&lt;/b&gt;\n&lt;i&gt;italic&lt;/i&gt;\n&lt;span color=\"red\"&gt;colored text&lt;/span&gt;</code></pre>
    </div>

    <h3>Supported Tags</h3>
    <div class='widget-card'>
        <h4>Headers</h4>
        <table>
            <tr><th>Tag</th><th>Description</th></tr>
            <tr><td><code>&lt;h1&gt;</code> to <code>&lt;h5&gt;</code></td><td>Header levels 1 to 5 with decreasing size and weight.</td></tr>
        </table>
        
        <h4>Basic Formatting</h4>
        <table>
            <tr><th>Tag</th><th>Description</th></tr>
            <tr><td><code>&lt;b&gt;</code></td><td>Bold text</td></tr>
            <tr><td><code>&lt;i&gt;</code></td><td>Italic text</td></tr>
            <tr><td><code>&lt;u&gt;</code></td><td>Underlined text</td></tr>
            <tr><td><code>&lt;s&gt;</code></td><td>Strikethrough text</td></tr>
            <tr><td><code>&lt;small&gt;</code></td><td>Smaller font size</td></tr>
            <tr><td><code>&lt;big&gt;</code></td><td>Larger font size</td></tr>
            <tr><td><code>&lt;tt&gt;</code></td><td>Monospace font</td></tr>
            <tr><td><code>&lt;sub&gt;</code></td><td>Subscript text</td></tr>
            <tr><td><code>&lt;sup&gt;</code></td><td>Superscript text</td></tr>
            <tr><td><code>&lt;note&gt;</code></td><td>Yellow background highlighting with black text</td></tr>
        </table>

        <h4>Advanced Styling (Span Attributes)</h4>
        <p>Gtk4Tcl supports several attributes within the <code>&lt;span&gt;</code> tag for precise control:</p>
        <table>
            <tr><th>Attribute</th><th>Examples / Values</th></tr>
            <tr><td><code>color</code>, <code>foreground</code></td><td>black, blue, cyan, gray, green, magenta, orange, red, white, yellow</td></tr>
            <tr><td><code>background</code></td><td>Sets the background color (same colors as above)</td></tr>
            <tr><td><code>size</code></td><td>xx-small, x-small, small, medium, large, x-large, xx-large</td></tr>
            <tr><td><code>weight</code></td><td>light, normal, bold, ultrabold, heavy</td></tr>
            <tr><td><code>stretch</code></td><td>ultracondensed to ultraexpanded</td></tr>
            <tr><td><code>variant</code></td><td>normal, smallcaps</td></tr>
            <tr><td><code>underline</code></td><td>none, single, double, low, error</td></tr>
            <tr><td><code>face</code></td><td>sans, serif, monospace</td></tr>
        </table>
        <p>Example: <code>&lt;span color='red' weight='bold'&gt;Attention!&lt;/span&gt;</code></p>
    </div>

    <p>To use markup in a widget, ensure the <code>-useMarkup</code> option is set to 1.</p>
</main></div></body></html>"

set f [open [file join $out_dir "markup.html"] w]
puts $f $markup_html
close $f

# Text Offsets Page
set offsets_html [generate_header "Offset Keywords - Gtk4Tcl"]
append offsets_html [generate_sidebar $widgets "text_offsets"]
append offsets_html "<main>
    <h1>Offset Keywords</h1>
    <p>The following keywords can be used in place of standard <code>line.char</code> indices inside Gtk4Tcl text widgets (e.g. <code>gcl::text</code> or <code>gcl::sourceView</code>) for precise positioning:</p>
    
    <div class='widget-card'>
        <h2>Available Index Keywords</h2>
        <table>
            <tr><th>Keyword</th><th>Description</th></tr>"
dict for {kw kdesc} $gcl::text_offsets {
    append offsets_html "            <tr><td><code>$kw</code></td><td>[html_escape $kdesc]</td></tr>"
}
append offsets_html "        </table>
    </div>
    
    <div class='widget-card'>
        <h2>Example Usage</h2>
        <pre><code class='language-tcl'># Insert text at the start
\$text insert start \"Hello World\\n\"

# Delete current selection
\$text erase selectionStart selectionEnd

# Move cursor to end of the line
\$text mark move cursor lineEnd</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "text_offsets.html"] w]
puts $f $offsets_html
close $f

# DnD Page
set dnd_html [generate_header "Drag and Drop - Gtk4Tcl"]
append dnd_html [generate_sidebar $widgets "dnd"]
append dnd_html "<main>
    <h1>Drag and Drop (DnD)</h1>
    <p>Gtk4Tcl provides a high-level API for Drag and Drop operations, supporting both simple synchronous transfers and advanced asynchronous multi-MIME negotiation.</p>
    
    <div class='widget-card'>
        <h2>1. Basic Synchronous DnD</h2>
        <p>For simple use cases like dragging text between widgets, use <code>gcl::dnd::source</code> and <code>gcl::dnd::target</code>.</p>
        <pre><code class='language-tcl'># Source Widget
gcl::dnd::source \$src_btn -actions copy -onPrepare {
    return \[gtk_ffi::content_provider_new_for_string \"My Payload\"\]
}

# Target Widget
gcl::dnd::target \$dst_box -actions copy -onDrop {
    # %v contains the dropped string automatically
    puts \"Received: %v\"
    return 1
}</code></pre>
    </div>

    <div class='widget-card'>
        <h2>2. Asynchronous DnD</h2>
        <p>For complex multi-format data or slow data retrieval, use <code>dropTargetAsync</code> and <code>drop_read_value_async</code>.</p>
        <pre><code class='language-tcl'># Create the async controller
set target \[gcl::dropTargetAsync -formats {text/plain} -actions copy\]
\$target attach \$dst_box

# Handle the drop signal
\$target configure -onDrop {
    set drop %1 ;# GdkDrop pointer
    
    # Read data without blocking the UI
    gtk_ffi::drop_read_value_async \$drop \[gtk_ffi::gtype string\] {
        set data {%V} ;# %V is the async result
        puts \"Async Received: \$data\"
        
        # Must finish the drop operation
        gtk_ffi::call gdk_drop_finish void pointer \$drop int 1
    }
    return 1
}</code></pre>
    </div>

    <div class='widget-card'>
        <h2>3. Canvas Item-Based DnD</h2>
        <p>The <code>gcl::canvas</code> engine supports dragging from and dropping onto individual graphics items via high-level bindings.</p>
        <pre><code class='language-tcl'># Setup the canvas controllers
\$can dndTarget {text/plain} {copy}
\$can dndSource {copy}

# Bind to specific items
\$can bind \$rect &lt;Drag&gt; {
    return \[gtk_ffi::content_provider_new_for_string \"From Rect\"\]
}

\$can bind \$oval &lt;Drop&gt; {
    puts \"Dropped %v on Oval %id\"
    \$can itemconfigure %id -fill \"green\"
}</code></pre>
    </div>

    <div class='widget-card'>
        <h2>4. Placeholder Substitutions</h2>
        <table>
            <tr><th>Placeholder</th><th>Signal</th><th>Description</th></tr>
            <tr><td><code>%0</code></td><td>Any</td><td>The widget or controller ID.</td></tr>
            <tr><td><code>%1</code></td><td>onDrop</td><td>The <code>GdkDrop</code> pointer.</td></tr>
            <tr><td><code>%v</code></td><td>onDrop (Sync)</td><td>The automatically marshalled payload.</td></tr>
            <tr><td><code>%V</code></td><td>Async Read</td><td>The result of <code>drop_read_value_async</code>.</td></tr>
        </table>
    </div>

    <p>See the <code>demos/widgets/dnd_async_demo.tcl</code> for a complete working example.</p>
</main></div></body></html>"

set f [open [file join $out_dir "dnd.html"] w]
puts $f $dnd_html
close $f

# Aliases Page
set aliases_html [generate_header "Aliases & ID Mapping - Gtk4Tcl"]
append aliases_html [generate_sidebar $widgets "aliases"]
append aliases_html "<main>
    <h1>Aliases &amp; ID Mapping</h1>
    <p>Gtk4Tcl employs various aliasing mechanisms to provide a more intuitive API and to facilitate seamless integration with external UI definition files.</p>
    
    <div class='widget-card'>
        <h2>Widget Option Aliases</h2>
        <p>To accommodate common developer expectations and ensure compatibility with established Tcl/Tk patterns, some widget options are aliased to their underlying GTK properties.</p>
        <table>
            <tr><th>Widget</th><th>Alias Option</th><th>Primary Option / Property</th></tr>
            <tr><td><code>Button</code></td><td><code>-label</code></td><td><code>-text</code> (GTK label)</td></tr>
            <tr><td><code>Label</code></td><td><code>-label</code></td><td><code>-text</code> (GTK label)</td></tr>
            <tr><td><code>CheckButton</code></td><td><code>-text</code></td><td><code>-label</code> (GTK label)</td></tr>
        </table>
        <p>Note: The documentation for each widget lists all supported options, including aliases.</p>
    </div>

    <div class='widget-card'>
        <h2>Shadow Properties (Custom Widgets)</h2>
        <p>When defining custom widgets using <code>gcl::defineWidget</code>, you can use <strong>Shadow Properties</strong> to delegate configuration to internal components without writing boilerplate code.</p>
        <pre><code class='language-tcl'>gcl::defineWidget SearchBox {
    -text {shadow entry -text}
    -onClicked {shadow btn -onClicked}
} {
    set b \[gcl::box -orientation horizontal\]
    set e \[gcl::entry\]
    set btn \[gcl::button -text \"Search\"\]
    \$b add \$e
    \$b add \$btn
    return \[list \$b \[dict create entry \$e btn \$btn\]\]
}</code></pre>
        <p>In this example, configuring <code>-text</code> on the <code>SearchBox</code> automatically configures the internal <code>entry</code> widget.</p>
    </div>

    <div class='widget-card'>
        <h2>Convenience Command Aliases</h2>
        <p>Several specialized widget constructors are provided as shortcuts for common configuration patterns:</p>
        <ul>
            <li><code>gcl::vBox</code>: Equivalent to <code>gcl::box -orientation vertical</code></li>
            <li><code>gcl::hBox</code>: Equivalent to <code>gcl::box -orientation horizontal</code></li>
        </ul>
    </div>

    <div class='widget-card'>
        <h2>GtkBuilder ID Exposure</h2>
        <p>When loading UI definitions from XML using <code>gcl::builder</code>, you can automatically map widget IDs defined in the XML to global Tcl commands using the <code>-expose</code> flag.</p>
        <pre><code class='language-tcl'># XML fragment: &lt;object class=\"GtkButton\" id=\"my_button\"&gt; ...
gcl::builder -file layout.ui -expose

# The widget can now be accessed directly as 'my_button'
my_button configure -text \"Updated!\"</code></pre>
        <p>Internally, Gtk4Tcl uses <code>interp alias</code> to link the human-readable ID to the unique internal widget command (e.g., <code>::btn12</code>).</p>
    </div>

    <div class='widget-card'>
        <h2>Automatic Signal Connection</h2>
        <p>By using the <code>-connect</code> flag with <code>gcl::builder</code>, Gtk4Tcl resolves signal handlers defined in your XML to Tcl procedures of the same name.</p>
        <pre><code class='language-tcl'># XML fragment: &lt;signal name=\"clicked\" handler=\"on_click\"/&gt;
proc on_click {args} { puts \"Button Clicked!\" }

gcl::builder -file layout.ui -connect</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "aliases.html"] w]
puts $f $aliases_html
close $f

# Binding Page
set binding_html [generate_header "MVC & Data Binding - Gtk4Tcl"]
append binding_html [generate_sidebar $widgets "binding"]
append binding_html "<main>
    <h1>MVC &amp; Data Binding</h1>
    <p>Gtk4Tcl provides a powerful <strong>Model-View-Controller (MVC)</strong> mechanism through the <code>gcl::bind</code> command. This allows you to link a Tcl variable (the Model) to a container widget (the View), ensuring the UI automatically updates whenever the data changes.</p>
    
    <div class='widget-card'>
        <h2>Simple List Binding</h2>
        <p>By default, binding a list of strings to a container (like a <code>listBox</code> or <code>box</code>) creates a series of <code>label</code> widgets.</p>
        <pre><code class='language-tcl'>"
append binding_html {set fruits {Apple Banana Cherry}
set lb [gcl::listBox]

# Link the variable to the listbox
gcl::bind fruits $lb

# Updating the variable automatically refreshes the UI
lappend fruits "Dragonfruit"}
append binding_html "</code></pre>
    </div>

    <div class='widget-card'>
        <h2>Template Binding (Custom Rows)</h2>
        <p>For more complex data, you can provide a <strong>template script</strong> (a Tcl lambda). This script is called for each item in the list and should return a widget command.</p>
        <pre><code class='language-tcl'>"
append binding_html {set users {
    {name "Alice" role "Admin"}
    {name "Bob" role "User"}
}

set vbox [gcl::vBox -spacing 10]

# Custom template to create a themed row for each user
gcl::bind users $vbox {{data} {
    set row [gcl::hBox -spacing 10]
    $row add [gcl::label -text [dict get $data name] -style "label { font-weight: bold; }"]
    $row add [gcl::label -text "([dict get $data role])" -opacity 0.6]
    return $row
}}}
append binding_html "</code></pre>
    </div>

    <div class='widget-card'>
        <h2>Supported Containers</h2>
        <p>The <code>gcl::bind</code> command can be used with any container widget that supports the <code>add</code> and <code>clear</code> commands, including:</p>
        <ul>
            <li><code>Box</code> (Horizontal and Vertical)</li>
            <li><code>ListBox</code></li>
            <li><code>FlowBox</code></li>
            <li><code>Stack</code></li>
            <li><code>ActionBar</code></li>
        </ul>
    </div>

    <div class='widget-card'>
        <h2>Virtualized Lists (ColumnView &amp; ListView)</h2>
        <p>For large datasets (10,000+ rows), standard binding can become slow. Gtk4Tcl provides virtualized widgets that only create UI elements for rows currently visible on screen.</p>
        <pre><code class='language-tcl'># 1. Create a data store
set store \[gcl::listStore\]
\$store append {Record 1}
\$store append {Record 2}

# 2. Wrap in a selection model
set sel \[gcl::selectionModel \$store single\]

# 3. Create the view
set cv \[gcl::columnView -model \$sel\]
\$cv addColumn \"Data\" -setup { gcl::label } -bind { %W configure -text \[lindex %v 0\] }</code></pre>
        <p>See the <strong>ColumnView</strong> and <strong>ListView</strong> reference pages for more details on optimized factories.</p>
    </div>

    <div class='widget-card'>
        <h2>Performance Considerations</h2>
        <p>While <code>gcl::bind</code> is convenient for small lists, it performs a full UI refresh when data changes. For high-performance needs, always prefer <strong>listStore</strong> with <strong>columnView</strong>.</p>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "binding.html"] w]
puts $f $binding_html
close $f

# Custom Widgets Page
set custom_html [generate_header "Custom Widgets - Gtk4Tcl"]
append custom_html [generate_sidebar $widgets "custom_widgets"]
append custom_html "<main>
    <h1>Custom Widgets</h1>
    <p>Gtk4Tcl allows you to create reusable, composite widgets by encapsulating multiple standard widgets into a single high-level component using the <code>gcl::defineWidget</code> command.</p>
    
    <div class='widget-card'>
        <h2>Why Custom Widgets?</h2>
        <ul>
            <li><strong>Encapsulation</strong>: Hide complex internal layouts and logic.</li>
            <li><strong>Reusability</strong>: Define once, use many times across your application.</li>
            <li><strong>Cleaner Code</strong>: Interact with your component using a simple, high-level API.</li>
        </ul>
    </div>

    <h2>Anatomy of <code>defineWidget</code></h2>
    <p>The command takes three arguments: a unique name, an option specification, and a construction body.</p>
    <pre><code class='language-tcl'>gcl::defineWidget Name Spec Body</code></pre>

    <div class='widget-card'>
        <h3>1. The Specification (Spec)</h3>
        <p>The <code>Spec</code> is a dictionary that maps options to their behavior. You can use <strong>Shadow Properties</strong> for simple delegation or <strong>Lambda Scripts</strong> for custom logic.</p>
        <pre><code class='language-tcl'>{
    -title {shadow my_label -text}
    -progress {shadow my_bar -fraction}
    -onAction {{val ptr} { puts \"Custom logic for \$val\" }}
}</code></pre>
    </div>

    <div class='widget-card'>
        <h3>2. The Construction Body (Body)</h3>
        <p>The <code>Body</code> is a script that builds the widget hierarchy. It must return a list containing the <strong>root widget</strong> and a dictionary of <strong>named internal components</strong> (used by shadow properties).</p>
        <pre><code class='language-tcl'>"
append custom_html {{
    set root [gcl::box -orientation vertical]
    set lbl [gcl::label]
    $root add $lbl
    return [list $root [dict create my_label $lbl]]
}}
append custom_html "</code></pre>
    </div>

    <h2>Tutorial: Building a 'StatusPanel'</h2>
    <p>Let's create a widget that shows a label and a spinner together.</p>

    <div class='widget-card'>
        <pre><code class='language-tcl'>"
append custom_html {# 1. Define the widget
gcl::defineWidget StatusPanel {
    -text {shadow lbl -text}
    -active {shadow spin -active}
} {
    set main [gcl::hBox -spacing 10]
    set lbl [gcl::label -text "Waiting..."]
    set spin [gcl::spinner]
    
    $main add $lbl
    $main add $spin
    
    # Expose 'lbl' and 'spin' for shadow properties
    return [list $main [dict create lbl $lbl spin $spin]]
}

# 2. Use it like a native widget
set panel [gcl::StatusPanel -text "Downloading..." -active 1]
$win add $panel}
append custom_html "</code></pre>
    </div>

    <div class='widget-card'>
        <h3>Accessing Internal Components</h3>
        <p>If you need to access internal components from outside a shadow property, you can use the <code>gcl::custom_components</code> state variable, though this is generally discouraged in favor of proper encapsulation.</p>
        <pre><code class='language-tcl'>"
append custom_html {set comps $::gcl::custom_components([$panel pointer])
set internal_spinner [dict get $comps spin]}
append custom_html "</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "custom_widgets.html"] w]
puts $f $custom_html
close $f

# List & Tree Tutorial Page
set list_tree_html [generate_header "ListView & TreeView - Gtk4Tcl"]
append list_tree_html [generate_sidebar $widgets "list_tree"]
append list_tree_html "<main>
    <h1>Modern List &amp; Tree Views</h1>
    <p>GTK 4 introduces a high-performance, virtualized architecture for lists and trees using <code>GtkColumnView</code> and <code>GtkTreeListModel</code>. This architecture separates data (the Model) from display (the View) using Factories.</p>
    
    <div class='widget-card'>
        <h2>1. Architecture Overview</h2>
        <ul>
            <li><strong>Model</strong>: A <code>gcl::listStore</code> containing your raw data records.</li>
            <li><strong>View</strong>: A <code>gcl::columnView</code> (for tables), <code>gcl::listView</code> (for single columns), or <code>gcl::gridView</code> (for 2D grids).</li>
            <li><strong>Factory</strong>: Scripts defined in <code>-setup</code> and <code>-bind</code> that create and populate row widgets on demand.</li>
        </ul>
    </div>

    <div class='widget-card'>
        <h2>2. Building a ColumnView (Table)</h2>
        <p>A <code>columnView</code> consists of multiple columns, each with its own setup and bind logic.</p>
        <pre><code class='language-tcl'>"
append list_tree_html {set store [gcl::listStore]
$store append {"Item 1" "Active"}
$store append {"Item 2" "Pending"}

set cv [gcl::columnView -model [gcl::selectionModel $store single]]

# Add a column with custom binding
$cv addColumn "Status" -expand 1 -setup {
    return [gcl::label -style "label { font-weight: bold; }"]
} -bind {
    # %W is the widget from -setup, $::gcl::v is the data list
    set status [lindex $::gcl::v 1]
    %W configure -text $status
}
}
append list_tree_html "</code></pre>
    </div>

    <div class='widget-card'>
        <h2>3. Hierarchical TreeViews</h2>
        <p>Trees are created by wrapping a listStore in a <code>gcl::treeListModel</code> and providing an expansion callback.</p>
        <pre><code class='language-tcl'>"
append list_tree_html {proc my_tree_cb {item} {
    set data [gcl::_cv_get_data $item]
    if {![lindex $data 2]} { return 0 } ;# Not a folder
    
    set children [gcl::listStore]
    # ... populate children ...
    return [$children pointer]
}

set treeModel [gcl::treeListModel $rootStore my_tree_cb]
set cv [gcl::columnView -model [gcl::selectionModel $treeModel single]]

# Use treeExpander to show expansion arrows
$cv addColumn "Name" -setup {
    set exp [gcl::treeExpander]
    set lbl [gcl::label]
    $exp configure -child $lbl
    gcl::assets set $exp [list lbl $lbl]
    return $exp
} -bind {
    %W setRow %I ;# Sync expander with row
    set lbl [lindex [gcl::assets %W] 1]
    $lbl configure -text [lindex $::gcl::v 0]
}
}
append list_tree_html "</code></pre>
    </div>

    <div class='widget-card'>
        <h2>4. Grid Views</h2>
        <p>A <code>gridView</code> displays data in a 2D grid, which is ideal for photo galleries or icon browsers.</p>
        <pre><code class='language-tcl'>"
append list_tree_html {set gdv [gcl::gridView -model $sel -maxColumns 5]
$gdv setFactory -setup {
    return [gcl::image -widthRequest 100 -heightRequest 100]
} -bind {
    %W configure -file [lindex $::gcl::v 0]
}
}
append list_tree_html "</code></pre>
    </div>

    <div class='widget-card'>
        <h2>5. Virtualization & Assets</h2>
        <p>Because widgets are reused (virtualized), you should <strong>never</strong> store data directly in widgets. Instead, use <code>gcl::assets</code> to store references to child widgets within a complex row template, allowing the <code>-bind</code> script to find them quickly.</p>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "list_tree.html"] w]
puts $f $list_tree_html
close $f

# Styling & CSS Page
set styling_html [generate_header "Styling & CSS - Gtk4Tcl"]
append styling_html [generate_sidebar $widgets "styling"]
append styling_html "<main>
    <h1>Styling &amp; CSS</h1>
    <p>Gtk4Tcl leverages GTK 4's native CSS engine for layout and aesthetics. You can apply styles directly to widgets or load external stylesheets.</p>
    
    <div class='widget-card'>
        <h2>1. Applying Styles</h2>
        <ul>
            <li><strong>-style</strong>: Apply a CSS string directly to a widget.
                <pre><code class='language-tcl'>gcl::button -text \"Blue Button\" -style \"button { background: #3498db; color: white; }\"</code></pre>
            </li>
            <li><strong>-cssFile</strong>: Load an external <code>.css</code> file for the widget.</li>
        </ul>
    </div>

    <div class='widget-card'>
        <h2>2. Common CSS Selectors</h2>
        <p>In GTK 4, you select widgets by their <strong>node names</strong> or <strong>class names</strong>.</p>
        <table>
            <tr><th>Widget</th><th>CSS Node / Selector</th></tr>
            <tr><td><code>gcl::button</code></td><td><code>button</code></td></tr>
            <tr><td><code>gcl::label</code></td><td><code>label</code></td></tr>
            <tr><td><code>gcl::entry</code></td><td><code>entry</code></td></tr>
            <tr><td><code>gcl::listBox</code></td><td><code>listbox</code> (rows are <code>row</code>)</td></tr>
            <tr><td><code>gcl::listView</code></td><td><code>listview</code> (items are <code>listitem</code>)</td></tr>
            <tr><td><code>gcl::columnView</code></td><td><code>columnview</code></td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>3. Troubleshooting Theme Parser Errors</h2>
        <p>If you see <code>Theme parser error</code> in your console, check for these common mistakes:</p>
        <ul>
            <li><strong>Missing Semicolons</strong>: Every property declaration must end with a <code>;</code>.</li>
            <li><strong>Invalid Pseudoclasses</strong>: Ensure you use valid GTK4 pseudoclasses like <code>:hover</code>, <code>:selected</code>, or <code>:checked</code>.</li>
            <li><strong>Modern Syntax</strong>: GTK 4 CSS is closer to standard web CSS than GTK 2/3, but it does not support all features (e.g., <code>z-index</code>).</li>
            <li><strong>Node Names</strong>: You can inspect widget nodes during runtime using <code>widget print_css_nodes</code> to see exactly what classes are applied.</li>
        </ul>
    </div>
    
    <div class='widget-card'>
        <h2>4. Live Demos</h2>
        <p>Check the <code>examples/</code> directory in the source repo for runnable CSS themes, including a dark-mode toggle implementation.</p>
    </div>
</main></div></body></html>"

    set f [open [file join $out_dir "styling.html"] w]
    puts $f $styling_html
    close $f

    # Accessibility Page
    set a11y_html [generate_header "Accessibility - Gtk4Tcl"]
    append a11y_html [generate_sidebar $widgets "accessibility"]
    append a11y_html "<main>
        <h1>Accessibility &amp; A11y</h1>
        <p>Gtk4Tcl 1.0.0 includes a comprehensive accessibility suite to ensure applications are usable by everyone, including those using screen readers and keyboard-only navigation.</p>
        
        <div class='widget-card'>
            <h2>1. ARIA &amp; ATK Metadata</h2>
            <p>Every widget supports universal accessibility options to provide context to Assistive Technologies (AT).</p>
            <ul>
                <li><strong>-accessibleLabel</strong>: A short, descriptive label for the widget (e.g., \"Close Window\").</li>
                <li><strong>-accessibleDescription</strong>: A more detailed explanation of the widget's purpose or state.</li>
            </ul>
            <pre><code class='language-tcl'>gcl::button -iconName \"window-close\" -accessibleLabel \"Close\" -accessibleDescription \"Closes the current document without saving.\"</code></pre>
        </div>

        <div class='widget-card'>
            <h2>2. Keyboard Navigation</h2>
            <p>Gtk4Tcl enforces logical focus order. You can manually control focusability using the <code>-focusable</code> option.</p>
            <pre><code class='language-tcl'># Ensure a custom canvas item can receive focus\nset cv \[gcl::canvas -focusable 1\]\n\n# Move focus programmatically\n\$win setFocus \$btn</code></pre>
        </div>

        <div class='widget-card'>
            <h2>3. High Contrast &amp; Theming</h2>
            <p>The CSS engine automatically respects system-level high contrast settings. When building custom widgets, always use named colors (e.g., <code>@theme_fg_color</code>) instead of hardcoded hex values to ensure they adapt to accessibility themes.</p>
        </div>
    </main></div></body></html>"
    
    set f [open [file join $out_dir "accessibility.html"] w]
    puts $f $a11y_html
    close $f

    # Property Mapping Page
    set prop_html [generate_header "Property Mapping - Gtk4Tcl"]
    append prop_html [generate_sidebar $widgets "properties"]
    append prop_html "<main>
        <h1>Property Mapping</h1>
        <p>Gtk4Tcl translates Tcl strings into the appropriate GTK internal types. While many properties accept integers or booleans, several high-level properties support human-readable string enums for convenience.</p>

        <div class='widget-card'>
            <h2>Text Tag Properties</h2>
            <p>Applied to <code>textTag</code> widgets via <code>configure</code>.</p>
            <table>
                <tr><th>Option</th><th>Supported Values</th></tr>
                <tr><td><code>-style</code></td><td><code>normal</code>, <code>oblique</code>, <code>italic</code></td></tr>
                <tr><td><code>-weight</code></td><td><code>thin</code> (100), <code>light</code> (300), <code>normal</code> (400), <code>medium</code> (500), <code>bold</code> (700), <code>heavy</code> (900)</td></tr>
            </table>
        </div>

        <div class='widget-card'>
            <h2>Stack &amp; Revealer Transitions</h2>
            <p>Defines the animation used when switching children.</p>
            <table>
                <tr><th>Option</th><th>Supported Values</th></tr>
                <tr><td><code>-transitionType</code></td><td><code>none</code>, <code>crossfade</code>, <code>slide-left</code>, <code>slide-right</code>, <code>slide-up</code>, <code>slide-down</code>, <code>slide-left-right</code>, <code>slide-up-down</code>, <code>over-up</code>, <code>under-down</code>, etc.</td></tr>
            </table>
            <p><small>Note: Underscores (<code>_</code>) are automatically mapped to hyphens (<code>-</code>) for compatibility with GTK property naming conventions.</small></p>
        </div>

        <div class='widget-card'>
            <h2>Common Enums</h2>
            <table>
                <tr><th>Type</th><th>Values</th></tr>
                <tr><td>Orientation</td><td><code>horizontal</code>, <code>vertical</code></td></tr>
                <tr><td>Alignment</td><td><code>left</code>, <code>right</code>, <code>center</code>, <code>fill</code></td></tr>
                <tr><td>Selection Mode</td><td><code>none</code>, <code>single</code>, <code>browse</code>, <code>multiple</code></td></tr>
                <tr><td>Scroll Policy</td><td><code>always</code>, <code>automatic</code>, <code>never</code></td></tr>
            </table>
        </div>
    </main></div></body></html>"
    
    set f [open [file join $out_dir "properties.html"] w]
    puts $f $prop_html
    close $f


    # Lint Page
    set lint_html [generate_header "Linting & Debugging - Gtk4Tcl"]
    append lint_html [generate_sidebar $widgets "lint"]
    append lint_html "<main>
        <h1>Linting &amp; Debugging</h1>
        <p>To assist in the transition from GTK 2/3 and to ensure code quality, Gtk4Tcl includes a built-in static analysis engine and diagnostic tools.</p>
        
        <div class='widget-card'>
            <h2>1. gcl::lint</h2>
            <p>The linter scans your active application state or a specific script for deprecated patterns, such as absolute window positioning on Wayland or legacy Gcl command usage.</p>
            <pre><code class='language-tcl'># Run a full system audit\ngcl::lint all\n\n# Check a specific widget\ngcl::lint \$myWidget</code></pre>
        </div>

        <div class='widget-card'>
            <h2>2. GCL_BIND_ERROR Diagnostics</h2>
            <p>If a factory binding (in ColumnView or ListView) fails, Gtk4Tcl generates a detailed traceback in the console, including the exact substituted script that failed. This is essential for debugging malformed <code>%W</code> or <code>%v</code> substitutions.</p>
        </div>

        <div class='widget-card'>
            <h2>3. Widget Profiling</h2>
            <p>Use <code>gcl::profile</code> to measure the creation and realization time of complex widget trees. This is helpful for identifying bottlenecks in large GtkBuilder XML files.</p>
        </div>
    </main></div></body></html>"
    
    set f [open [file join $out_dir "lint.html"] w]
    puts $f $lint_html
    close $f

# Multimedia Page
set mm_html [generate_header "Multimedia & Graphics - Gtk4Tcl"]
append mm_html [generate_sidebar $widgets "multimedia"]
append mm_html "<main>
    <h1>Multimedia &amp; 3D Graphics</h1>
    <p>Gtk4Tcl provides powerful tools for integrating high-performance graphics and multimedia into your Tcl applications. This page covers video playback, hardware-accelerated 3D rendering with OpenGL, and the built-in 3D math library.</p>
    
    <div class='widget-card'>
        <h2>1. Video and Audio Playback</h2>
        <p>Gtk4Tcl uses the native <code>GtkVideo</code> and <code>GtkMediaStream</code> systems powered by GStreamer.</p>
        <pre><code class='language-tcl'># Create an autoplaying video widget\nset vid \[gcl::video -autoplay 1 -loop 1\]\n\$vid configure -file \"assets/intro_video.mp4\"\n\n# Controls\n\$vid play\n\$vid pause\n\$vid seek 5000000 ;# Seek to 5 seconds (in microseconds)</code></pre>
        
        <h3>Audio Playback</h3>
        <p>For background music or sound effects, use <code>gcl::audio</code>:</p>
        <pre><code class='language-tcl'>set aud \[gcl::audio -file \"assets/background.mp3\" -autoplay 1\]</code></pre>
    </div>

    <div class='widget-card'>
        <h2>2. 3D Graphics with GtkGLArea</h2>
        <p>The <code>gcl::glArea</code> widget provides a dedicated OpenGL rendering context.</p>
        <pre><code class='language-tcl'>set gla \[gcl::glArea -onRender on_render -hasDepthBuffer 1\]\n\nproc on_render {context} {\n    # 1. Initialize context if needed\n    gcl::glClearColor 0.1 0.1 0.2 1.0\n    gcl::glClear 0x4100 ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT\n    \n    # 2. Draw your geometry here...\n    \n    return 1 ;# Return 1 to indicate rendering was handled\n}</code></pre>
    </div>

    <div class='widget-card'>
        <h2>3. High-Performance 3D Math</h2>
        <p>Gtk4Tcl includes a high-speed Tcl-based 3D math library for managing vectors, matrices, and quaternions.</p>
        <pre><code class='language-tcl'># Create a perspective projection matrix\nset projection \[gcl::math::perspective 45.0 \[expr {640.0/480.0}\] 0.1 100.0\]\n\n# Create a camera (View) matrix\nset view \[gcl::math::lookAt {0 0 5} {0 0 0} {0 1 0}\]\n\n# Multiply matrices\nset mvp \[gcl::math::mat4_mult \$projection \$view\]</code></pre>
    </div>

    <div class='widget-card'>
        <h2>4. Shaders and Buffers (FFI Integration)</h2>
        <p>For advanced usage, you can interact directly with the GL state using the FFI bridge.</p>
        <pre><code class='language-tcl'># Example: Creating a Vertex Buffer Object (VBO)\nset vertices { -0.5 -0.5 0.0  0.5 -0.5 0.0  0.0 0.5 0.0 }\nset vbo \[gcl::glGenBuffers 1\]\ngcl::glBindBuffer 0x8892 \$vbo ;# GL_ARRAY_BUFFER\ngcl::glBufferData 0x8892 \$vertices 0x88E4 ;# GL_STATIC_DRAW</code></pre>
    </div>

    <div class='widget-card'>
        <h2>5. Optimization: Shared Memory Visualizers</h2>
        <p>For high-frequency UI updates (e.g., audio oscilloscopes), avoid disk I/O by using <code>/dev/shm</code>:</p>
        <ol>
            <li>Generate an SVG or Bitmap in Tcl.</li>
            <li>Write it to a file in <code>/dev/shm/</code>.</li>
            <li>Point your <code>gcl::image</code> or <code>gcl::picture</code> to that file.</li>
        </ol>
        <p>This technique allows for 60fps+ updates with minimal overhead.</p>
    </div>

    <div class='widget-card'>
        <h2>6. Vector Exports \u0026 Printing</h2>
        <p>The <code>gcl::canvas</code> widget supports high-fidelity export to vector formats and native printers.</p>
        <pre><code class='language-tcl'># Export to high-quality vector formats\n\$can save \"drawing.svg\"\n\$can save \"drawing.pdf\"\n\n# Or use the native print dialog\nset op \[gcl::printOperation -jobName \"My Drawing\"\]\n\$can print \$op\n\$op run print_dialog \$win</code></pre>
    </div>

    <div class='widget-card'>
        <h2>9. Serialization Format</h2>
        <p>The <code>dump</code> command generates a Tcl dictionary representing the complete state of the canvas. This format is designed for both readability and efficient restoration via <code>load</code>.</p>
        <div class='widget-card' style='background: var(--bg-secondary);'>
            <h3>Dictionary Structure:</h3>
            <ul>
                <li><strong>items</strong>: A list of <code>{id {properties}}</code> pairs.</li>
                <li><strong>bindings</strong>: A dictionary mapping <code>id,event</code> strings to Tcl scripts.</li>
                <li><strong>config</strong>: A list of widget-level options (e.g., <code>-grid</code>, <code>-snap</code>).</li>
                <li><strong>patterns</strong>: Definitions for linear/radial gradients and Cairo patterns.</li>
                <li><strong>images</strong>: Definitions for loaded surfaces (raster or SVG).</li>
            </ul>
        </div>
        <p>Because the format is a standard Tcl list, it can be easily saved to a file, transmitted over a network, or modified programmatically before being re-loaded.</p>
        
        <h3>Representative Example:</h3>
        <pre><code class='language-tcl'># The output of \[\$can dump\] looks like this:
items {
  1 {type rect coords {10 10 60 60} fill \"red\" outline \"black\" tags {all shape1}}
  2 {type group coords {} translate {100 100} rotate 45.0 items {1} tags {all grp}}
}
bindings {
  1,button-press {puts \"Clicked item 1\"}
  all,motion {puts \"Moving at %x %y\"}
}
config {
  -grid 50 -snap 10 -width 400 -height 300 -background \"#ffffff\"
}
patterns {}
images {}</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "multimedia.html"] w]
puts $f $mm_html
close $f

# Builder Page
set bld_html [generate_header "GtkBuilder (XML) - Gtk4Tcl"]
append bld_html [generate_sidebar $widgets "builder"]
append bld_html "<main>
    <h1>UI Design with GtkBuilder</h1>
    <p>Gtk4Tcl integrates with <code>GtkBuilder</code> XML files, allowing you to separate UI layout from application logic. It also features a unique <strong>Live UI Export</strong> capability.</p>
    
    <div class='widget-card'>
        <h2>1. Loading UI Files</h2>
        <p>The <code>gcl::builder</code> command parses GTK XML files and instantiates the defined widgets.</p>
        <pre><code class='language-tcl'># Load a UI file\nset objects \[gcl::builder -file \"main.ui\"\]\n\n# Get a widget reference by its XML 'id'\nset win \[dict get \$objects \"main_window\"\]\n\$win show</code></pre>
    </div>

    <div class='widget-card'>
        <h2>2. Exposing IDs as Global Commands</h2>
        <p>To avoid dictionary lookups, use the <code>-expose</code> flag to create Tcl command aliases matching the XML IDs.</p>
        <pre><code class='language-tcl'>gcl::builder -file \"layout.ui\" -expose\n\n# Now you can use the ID directly as a command\nbtn_save configure -text \"Submit\"\nentry_name get</code></pre>
    </div>

    <div class='widget-card'>
        <h2>3. Connecting Signals Automatically</h2>
        <p>Use the <code>-connect</code> flag to link XML-defined signal handlers to Tcl procedures.</p>
        <pre><code class='language-tcl'>proc on_save_clicked {args} {\n    puts \"Save button was clicked!\"\n}\n\ngcl::builder -file \"layout.ui\" -connect</code></pre>
    </div>

    <div class='widget-card'>
        <h2>4. UI Serialization (Live Export)</h2>
        <p>Export a live widget tree back into a GtkBuilder XML file for prototyping or dynamic layout persistence.</p>
        <pre><code class='language-tcl'># Create layout in Tcl\nset b \[gcl::box -orientation vertical\]\n\$b add \[gcl::label -text \"Dynamic UI\"\]\n\n# Export to XML\nset xml \[gcl::export_xml \$b\]\n\n# Save to file\nset f \[open \"exported.ui\" w\]; puts \$f \$xml; close \$f</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "builder.html"] w]
puts $f $bld_html
close $f

# AI Assisted Development Page
set ai_html [generate_header "AI Assisted Development - Gtk4Tcl"]
append ai_html [generate_sidebar $widgets "ai"]
append ai_html "<main>
    <h1>AI Assisted Development</h1>
    <p>Using AI-assisted coding applications like Google Gemini, Claude, or GitHub Copilot can greatly accelerate your workflow. However, standard models often hallucinate signatures for niche or dynamic libraries like Gtk4Tcl. To eliminate hallucinations, Gtk4Tcl includes an automated API stub definition generator.</p>

    <div class='widget-card'>
        <h2>The Core Strategy: Context Seeding</h2>
        <p>By presenting the API stub file (<code>Gtk4Tcl_Stubs.tcl</code>) to your AI assistant, you teach the model the exact namespaces, procedure signatures, FFI bindings, and constants. Since the stub file contains zero business logic, it has zero execution overhead and fits easily inside the AI context window.</p>
    </div>

    <div class='widget-card'>
        <h2>How to Generate Stubs</h2>
        <p>The stub file is automatically updated as part of the project build process. You can rebuild it at any time by running:</p>
        <pre><code class='language-bash'>make stubs</code></pre>
        <p>This runs the introspection script and outputs a clean <code>Gtk4Tcl_Stubs.tcl</code> file at the project root.</p>
    </div>

    <div class='widget-card'>
        <h2>AI Integration Workflows</h2>
        
        <h3>1. IDE Chat (VS Code Gemini / Copilot)</h3>
        <p>Reference the stub file directly in your chat prompt using the <code>@</code> command:</p>
        <pre><code class='language-tcl'># Prompt example:
Using @Gtk4Tcl_Stubs.tcl as reference, write a script that opens a window with a button and a text field.</code></pre>

        <h3>2. Web Interface Upload</h3>
        <p>If using the Gemini Advanced web interface, click the attachment icon and upload <code>Gtk4Tcl_Stubs.tcl</code>. Seed the session with:</p>
        <pre><code>Attached is the Gtk4Tcl API Stub file. Adhere strictly to these namespaces (::gcl, ::gtk, ::gcl::const, ::gtk_ffi) and command signatures. Do not invent procedures or arguments.</code></pre>

        <h3>3. Cursor Rules Configuration</h3>
        <p>Add a <code>.cursorrules</code> file in your project root with these instructions:</p>
        <pre><code>Always refer to the API footprints in Gtk4Tcl_Stubs.tcl to validate all ::gcl::, ::gtk::, ::gcl::math::, and ::gtk_ffi:: calls. Do not hallucinate arguments.</code></pre>
    </div>

    <div class='widget-card'>
        <h2>Example Prompts for Flawless Generation</h2>
        <ul>
            <li><strong>Widget UI</strong>: <i>\"Based on the API footprints in @Gtk4Tcl_Stubs.tcl, generate a three-tabbed notebook using ::gtk::notebook with a scrollable listView in the first tab.\"</i></li>
            <li><strong>OpenGL Context</strong>: <i>\"Use @Gtk4Tcl_Stubs.tcl to build an OpenGL viewport utilizing ::gtk::glArea and the ::gcl::const constants for clear colors and depth buffers.\"</i></li>
        </ul>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "ai.html"] w]
puts $f $ai_html
close $f

# Canvas Items Page
set canvas_items_html [generate_header "Canvas Items Reference - Gtk4Tcl"]
append canvas_items_html [generate_sidebar $widgets "canvas_items"]
append canvas_items_html "<main>
    <h1>Canvas Graphics Items</h1>
    <p>Gtk4Tcl's high-performance <code>gcl::canvas</code> engine supports rich vector graphics shapes, texts, groups, and images rendered via Cairo.</p>
    
    <div class='widget-card'>
        <h2>Supported Item Types</h2>
        <p>Items are created using the canvas <code>create</code> command:</p>
        <table>
            <tr><th>Item Type</th><th>Coordinates Structure</th><th>Description</th></tr>
            <tr><td><code>rect</code></td><td><code>x1 y1 x2 y2</code></td><td>Standard rectangle path.</td></tr>
            <tr><td><code>rounded_rect</code></td><td><code>x1 y1 x2 y2 -radius r</code></td><td>Rectangle with rounded corners.</td></tr>
            <tr><td><code>oval</code></td><td><code>x1 y1 x2 y2</code></td><td>Ellipse or circle inscribed inside the bounding box.</td></tr>
            <tr><td><code>line</code></td><td><code>x1 y1 x2 y2 ...</code></td><td>Open multi-segment polyline path.</td></tr>
            <tr><td><code>polygon</code></td><td><code>x1 y1 x2 y2 ...</code></td><td>Closed polygon shape.</td></tr>
            <tr><td><code>curve</code></td><td><code>x1 y1 x2 y2 x3 y3 x4 y4 ...</code></td><td>Bezier curve sequence.</td></tr>
            <tr><td><code>bspline</code></td><td><code>x1 y1 x2 y2 ...</code></td><td>High-order B-Spline curve.</td></tr>
            <tr><td><code>text</code></td><td><code>x y -text \"Content\" -font \"Font\"</code></td><td>Pango-rendered text item.</td></tr>
            <tr><td><code>image</code></td><td><code>x y -image \"ImageID\"</code></td><td>Embedded Cairo raster or SVG image.</td></tr>
            <tr><td><code>group</code></td><td><code>No coords</code></td><td>A conceptual node for grouping children. Supports group transformations.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Common Configure Options</h2>
        <p>These options can be passed during item creation or set subsequently via <code>itemConfigure</code>:</p>
        <table>
            <tr><th>Option</th><th>Type</th><th>Description</th></tr>"
foreach {opt type desc} {
    -fill {color|patternID} {Interior color or pattern (e.g. linear/radial gradient).}
    -outline {color} {Stroke/border color.}
    -width {float} {Border thickness.}
    -tags {list} {Tags for canvas-wide grouping, bindings, and event propagation.}
    -rotate {float} {Rotation angle in degrees (clockwise rotation).}
    -scale {float|list} {Scale factor or two-element {sx sy} list.}
    -translate {list} {Post-transform offset {dx dy} translation.}
    -pivot {list} {Origin/center of rotation and scaling {x y} (alias: -origin).}
    -dash {list} {Dash pattern list (e.g. {4 4}).}
    -cap {string} {Line cap style: butt, round, square.}
    -join {string} {Line join style: miter, round, bevel.}
    -shadow {list} {Drop shadow offset and color: {dx dy color alpha}.}
    -hidden {bool} {Whether the item is hidden from rendering and hit-testing.}
} {
    append canvas_items_html "            <tr><td><code>$opt</code></td><td><code>$type</code></td><td>$desc</td></tr>"
}
append canvas_items_html "        </table>
    </div>

    <div class='widget-card'>
        <h2>Example Usage</h2>
        <pre><code class='language-tcl'># Create a canvas
set cv \[gcl::canvas -width 500 -height 400\]

# Draw a rounded rectangle with drop shadow
set item1 \[\$cv create rounded_rect 50 50 150 150 -radius 10 -fill \"#3498db\" -shadow {4 4 \"#000000\" 0.3}\]

# Draw a text label at the center
set lbl \[\$cv create text 100 100 -text \"Vector Item\" -font \"Outfit 12 bold\" -fill \"#ffffff\"\]

# Rotate the rectangle programmatically
\$cv itemConfigure \$item1 -rotate 45 -pivot {100 100}</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "canvas_items.html"] w]
puts $f $canvas_items_html
close $f

# Canvas Gradients Page
set canvas_gradients_html [generate_header "Canvas Gradients Reference - Gtk4Tcl"]
append canvas_gradients_html [generate_sidebar $widgets "canvas_gradients"]
append canvas_gradients_html "<main>
    <h1>Canvas Gradients Reference</h1>
    <p>Gtk4Tcl allows you to create high-fidelity linear and radial cairo gradients for canvas shape fills.</p>
    
    <div class='widget-card'>
        <h2>Gradient Creation Forms</h2>
        <p>Gradients are created using the canvas <code>gradient create</code> command:</p>
        <table>
            <tr><th>Command Form</th><th>Description</th></tr>
            <tr><td><code>gradient create linear x1 y1 x2 y2 ?options?</code></td><td>Creates a linear gradient starting at {x1 y1} and ending at {x2 y2}.</td></tr>
            <tr><td><code>gradient create radial cx1 cy1 r1 cx2 cy2 r2 ?options?</code></td><td>Creates a radial gradient between two circles defined by centers and radii.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Gradient Options</h2>
        <table>
            <tr><th>Option</th><th>Type</th><th>Description</th></tr>"
foreach {opt type desc} {
    -stops {list} {A list of offset-color pairs. Offsets range from 0.0 to 1.0 (e.g. {{0.0 \"#3498db\"} {1.0 \"#2c3e50\"}}).}
    -extend {string} {Extend mode for pattern boundaries: none, repeat, reflect, pad.}
} {
    append canvas_gradients_html "            <tr><td><code>$opt</code></td><td><code>$type</code></td><td>$desc</td></tr>"
}
append canvas_gradients_html "        </table>
    </div>

    <div class='widget-card'>
        <h2>Example Usage</h2>
        <pre><code class='language-tcl'>set cv \[gcl::canvas -width 400 -height 300\]

# Define a linear gradient
set grad \[\$cv gradient create linear 0 0 400 0 -stops {
    {0.0 \"#3498db\"}
    {0.5 \"#9b59b6\"}
    {1.0 \"#e74c3c\"}
}\]

# Fill a rectangle with the linear gradient
\$cv create rect 50 50 350 250 -fill \$grad</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "canvas_gradients.html"] w]
puts $f $canvas_gradients_html
close $f

# Canvas Patterns Page
set canvas_patterns_html [generate_header "Canvas Patterns Reference - Gtk4Tcl"]
append canvas_patterns_html [generate_sidebar $widgets "canvas_patterns"]
append canvas_patterns_html "<main>
    <h1>Canvas Patterns Reference</h1>
    <p>Gtk4Tcl supports surface patterns (source image surfaces) that can be tiled or scaled inside vector paths.</p>
    
    <div class='widget-card'>
        <h2>Pattern Creation Forms</h2>
        <p>Patterns are created using the canvas <code>gradient create</code> or <code>image create</code> wrappers for cairo surfaces:</p>
        <table>
            <tr><th>Command Form</th><th>Description</th></tr>
            <tr><td><code>gradient create image imageID ?options?</code></td><td>Creates a pattern using a registered canvas image asset.</td></tr>
            <tr><td><code>gradient create surface surfaceID ?options?</code></td><td>Creates a pattern using an existing Cairo surface.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Pattern Options</h2>
        <table>
            <tr><th>Option</th><th>Type</th><th>Description</th></tr>"
foreach {opt type desc} {
    -scale {float|list} {Scale factor or two-element {sx sy} list to scale the pattern matrix.}
    -extend {string} {Extend mode for pattern tiling: repeat, reflect, pad, none.}
} {
    append canvas_patterns_html "            <tr><td><code>$opt</code></td><td><code>$type</code></td><td>$desc</td></tr>"
}
append canvas_patterns_html "        </table>
    </div>

    <div class='widget-card'>
        <h2>Example Usage</h2>
        <pre><code class='language-tcl'>set cv \[gcl::canvas -width 400 -height 300\]

# 1. Load an image into the canvas asset registry
set img \[\$cv image create file \"tile.png\"\]

# 2. Turn the image into a repeatable pattern
set pat \[\$cv gradient create image \$img -extend repeat -scale 0.5\]

# 3. Fill a shape with the pattern
\$cv create polygon 100 50 300 50 350 250 50 250 -fill \$pat</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "canvas_patterns.html"] w]
puts $f $canvas_patterns_html
close $f

puts "Documentation generated in [file normalize $out_dir]"
exit
