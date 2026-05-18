// Gtk4Tcl - A modern GTK4 bridge for Tcl.
// Copyright 2026 William Giddings <gtk4tcl@gmail.com>
// 
// This program is free software; you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation; either version 3 of the License, or
// (at your option) any later version.
// 
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
// 
// You should have received a copy of the GNU General Public License
// along with this program; if not, write to the Free Software
// Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
// MA 02110-1301, USA.
//REF: Gtk4Tcl_Config.tcl
namespace eval gcl {
// --- Metadata ---
    variable LIBRARY_VERSION "1.1.0"
    variable assetsPath
    dict set assetsPath pictures [file join [file dirname [info script]] .. demos assets]
// --- Constants & Maps ---
    variable policy_map
    dict set policy_map always 0; dict set policy_map automatic 1; dict set policy_map never 2

    variable orientation_map
    dict set orientation_map horizontal 0; dict set orientation_map vertical 1

    variable wrap_mode_map
    dict set wrap_mode_map none 0; dict set wrap_mode_map char 1; dict set wrap_mode_map word 2; dict set wrap_mode_map wordChar 3

    variable selection_mode_map
    dict set selection_mode_map none 0; dict set selection_mode_map single 1; dict set selection_mode_map browse 2; dict set selection_mode_map multiple 3

    variable justification_map
    dict set justification_map left 0; dict set justification_map right 1; dict set justification_map center 2; dict set justification_map fill 3

    variable baseline_position_map
    dict set baseline_position_map top 0; dict set baseline_position_map center 1; dict set baseline_position_map bottom 2

    variable input_purpose_map
    dict set input_purpose_map free-form 0; dict set input_purpose_map alpha 1; dict set input_purpose_map digits 2
    dict set input_purpose_map number 3; dict set input_purpose_map phone 4; dict set input_purpose_map url 5
    dict set input_purpose_map email 6; dict set input_purpose_map name 7; dict set input_purpose_map password 8
    dict set input_purpose_map pin 9; dict set input_purpose_map terminal 10

    variable input_hints_map
    dict set input_hints_map none 0; dict set input_hints_map spellcheck 1; dict set input_hints_map no-spellcheck 2
    dict set input_hints_map word-completion 4; dict set input_hints_map lowercase 8; dict set input_hints_map uppercase-chars 16
    dict set input_hints_map uppercase-words 32; dict set input_hints_map uppercase-sentences 64; dict set input_hints_map inhibit-osk 128
    dict set input_hints_map vertical-writing 256; dict set input_hints_map emoji 512; dict set input_hints_map no-emoji 1024; dict set input_hints_map private 2048

    variable overline_map
    dict set overline_map none 0; dict set overline_map single 1

    variable natural_wrap_mode_map
    dict set natural_wrap_mode_map none 0; dict set natural_wrap_mode_map inherit 1; dict set natural_wrap_mode_map word 2; dict set natural_wrap_mode_map character 3
    
    variable icon_size_map
    dict set icon_size_map inherit 0; dict set icon_size_map normal 1; dict set icon_size_map large 2

    variable position_type_map
    dict set position_type_map left 0; dict set position_type_map right 1; dict set position_type_map top 2; dict set position_type_map bottom 3

    variable message_type_map
    dict set message_type_map info 0; dict set message_type_map warning 1; dict set message_type_map question 2; dict set message_type_map error 3; dict set message_type_map other 4

    variable text_offsets
    set text_offsets {
        start "Start of the text buffer."
        end "End of the text buffer."
        cursor "Current location of the insertion cursor (alias for 'insert')."
        selectionStart "Beginning of the current selection (or cursor if no selection)."
        selectionEnd "End of the current selection (or cursor if no selection)."
        wordStart "Beginning of the word at or before the cursor."
        wordEnd "End of the word at or after the cursor."
        sentenceStart "Beginning of the current sentence."
        sentenceEnd "End of the current sentence."
        lineStart "Start of the current line (paragraph)."
        lineEnd "End of the current line (paragraph)."
        paragraphStart "Alias for 'lineStart'."
        paragraphEnd "Alias for 'lineEnd'."
    }

    variable percent_strings
    set percent_strings {
        %W {The widget command name}
        %w {The top-level window command name}
        %T {The top-level window command name (alias for %w)}
        %v {The current value or text of the widget}
        %d {The user data associated with the widget (-data)}
        %0 {The first argument passed from the GTK signal}
        %1 {The second argument passed from the GTK signal}
        %x {The x-coordinate (if applicable)}
        %y {The y-coordinate (if applicable)}
    }
// --- Documentation Descriptions ---
    variable descriptions
    array set descriptions {
        global,init "Initializes the GTK4 library and FFI bridge. Must be called before any other gcl command."
        global,mainLoop "Enters the GTK main event loop. This command blocks until all top-level windows are closed."
        global,widgets "Returns a list of all available widget constructor commands."
        global,commands "Returns a sorted list of all implemented gcl commands including widgets, builder, and core utilities."
        global,signalEmit "Programmatically triggers a GTK signal on a specific widget."
        global,monitors "Returns the number of connected physical monitors."
        global,update "Processes all pending GTK events once without blocking."
        global,css "Applies CSS styles or queries CSS metadata for widgets."
        global,assets "Manages project assets and path resolution (e.g., pictures, videos)."
        global,version "Returns version information for Gtk4Tcl, GTK runtime, and display backend."
        global,clipboard "Accesses and manipulates the standard system clipboard."
        global,selection "Accesses, manipulates, or monitors the primary highlighted text selection."
        global,dialog "Displays a high-level message dialog with a custom title, child widget, or text."
        
        colorDialog "A high-level dialog for picking colors, supporting various color spaces and alpha transparency."
        colorDialog,-withAlpha "Whether the color dialog supports alpha (transparency) selection."
        colorDialogButton "A button that displays the current color and opens a GtkColorDialog when clicked."
        colorDialogButton,-dialog "The GtkColorDialog object associated with this button."
        colorDialogButton,-rgba "The current color in RGBA format."
        universal,add "Adds a child widget to this container."
        universal,child "Returns the child widget at a given position or all children."
        universal,clear "Removes all child widgets from this container."
        universal,configure "Changes one or more widget options at runtime."
        universal,cget "Returns the current value of a widget option."
        universal,show "Makes the widget and its children visible."
        universal,hide "Hides the widget from the display."
        universal,destroy "Destroys the widget and releases its associated memory."
        universal,pointer "Returns the internal C pointer to the GTK widget."
        universal,type "Returns the widget type name (e.g., 'window', 'button')."
        universal,class "Returns the GObject class name of the widget."
        universal,parent "Returns the Tcl command of the parent widget."
        universal,commands "Returns a list of all sub-commands supported by this widget."
        universal,options "Returns a list of all options supported by this widget."
        universal,description "Returns a human-readable description of the widget type."
        universal,signal_connect "Connects a GTK signal to a Tcl callback."
        universal,getItem "Retrieves an item from a list or tree model."
        universal,export "Exports the widget state or data."
        universal,add_css_class "Adds a CSS class to the widget."
        universal,remove_css_class "Removes a CSS class from the widget."
        universal,tick "Adds a frame-clock tick callback for animations."

        common,-data "User-defined string or list associated with the widget. Useful for storing context."
        common,-accessibleLabel "The label used by assistive technologies (ARIA label)."
        common,-accessibleDescription "A detailed description for assistive technologies (ARIA description)."
        common,-opacity "The requested opacity of the widget (0.0 to 1.0)."
        common,-marginTop "The margin at the top of the widget."
        common,-marginBottom "The margin at the bottom of the widget."
        common,-marginStart "The margin at the start (left in LTR) of the widget."
        common,-marginEnd "The margin at the end (right in LTR) of the widget."
        common,-visible "Whether the widget is currently visible (0 or 1)."
        common,-sensitive "Whether the widget is sensitive to user input (0 or 1)."
        common,-canFocus "Whether the widget can receive keyboard focus (0 or 1)."
        common,-focusable "Whether the widget is capable of being focused (0 or 1)."
        common,-focusOnClick "Whether the widget should grab focus when clicked."
        common,-receivesDefault "Whether the widget becomes the default when focused."
        common,-tooltipMarkup "Tooltip text supporting Pango markup."
        common,-tooltipText "Plain text tooltip."
        common,-halign "Horizontal alignment (fill, start, center, end, baseline)."
        common,-valign "Vertical alignment (fill, start, center, end, baseline)."
        common,-hexpand "Whether the widget expands horizontally."
        common,-vexpand "Whether the widget expands vertically."
        common,-margin "Set all four margins to the same value."
        common,-widthRequest "The minimum width the widget should request."
        common,-heightRequest "The minimum height the widget should request."
        common,-cssClasses "A list of CSS classes to apply to the widget."
        common,-styleClass "Adds a single CSS class to the widget for styling."
        common,-canTarget "Whether the widget can be a target for pointer events (0 or 1)."
        
        video "A widget for playing video files."
        video,-file "Path to the video file to load."
        video,-filename "Path to the video file to load."
        video,-autoplay "Whether to start playing automatically."
        video,-loop "Whether to restart the video when it ends."
        video,-graphicsOffload "Enable graphics offloading for video playback (0 or 1)."
        video,play "Starts or resumes video playback."
        video,pause "Pauses video playback."
        video,stop "Stops video playback and rewinds to the beginning."
        video,seek "Seeks to a specific position in microseconds (int64)."
        video,getDuration "Returns the total duration of the media in microseconds."
        video,getPosition "Returns the current playback position in microseconds."
        video,getPlaying "Returns 1 if media is currently playing, 0 otherwise."

        audio "A widget for playing audio files."
        audio,-file "Path to the audio file to load."
        audio,-filename "Path to the audio file to load."
        audio,-autoplay "Whether to start playing automatically."
        audio,-loop "Whether to restart the audio when it ends."
        audio,play "Starts or resumes audio playback."
        audio,pause "Pauses audio playback."
        audio,stop "Stops audio playback and rewinds to the beginning."
        audio,seek "Seeks to a specific position in microseconds (int64)."
        audio,getDuration "Returns the total duration of the media in microseconds."
        audio,getPosition "Returns the current playback position in microseconds."
        audio,getPlaying "Returns 1 if audio is currently playing, 0 otherwise."
        
        webView "A widget for displaying web content using WebKitGTK."
        webView,-uri "The URI of the web page to load."
        webView,-zoomLevel "The zoom level of the web content."
        webView,loadUri "Loads a specific URI into the webView."
        webView,loadHtml "Loads HTML content into the webView."
        webView,reload "Reloads the current page."
        webView,stop "Stops loading the current page."
        webView,goBack "Navigates back in the history."
        webView,goForward "Navigates forward in the history."
        webView,-onLoadChanged "Callback executed when the page load status changes.\nSubstitutions: %W (widget), %w (window), %v (status: 0:started, 1:redirected, 2:committed, 3:finished)."
        webView,-onContextMenu "Callback executed when a context menu is about to be shown.\nSubstitutions: %W (widget), %0 (menu), %1 (event), %2 (hit_test)."

        picture "A widget that displays a single image."
        picture,-file "Path to the image file to load."
        picture,-keepAspectRatio "Whether to preserve the image aspect ratio when resizing."
        picture,-canShrink "Whether the picture can be made smaller than its natural size."
        picture,-contentFit "Sets how the content is fit to the widget (0: fill, 1: contain, 2: cover, 3: scale-down, 4: none)."
        
        searchEntry "A text entry widget designed for searching."
        searchEntry,-onSearchChanged "Callback executed when the search text changes.\nSubstitutions: %W (widget), %w (window), %v (text), %d (data)."
        searchEntry,-onActivate "Callback executed when the Enter key is pressed.\nSubstitutions: %W (widget), %w (window), %d (data)."
        
        passwordEntry "A text entry widget designed for password input."
        passwordEntry,-showPeekIcon "Whether to show an icon that toggles password visibility."
        passwordEntry,-peek "Whether to show an icon that toggles password visibility. Alias for -showPeekIcon."
        passwordEntry,-icon "Whether to show an icon that toggles password visibility. Alias for -showPeekIcon."
        passwordEntry,-onActivate "Callback executed when the Enter key is pressed."
        
        levelBar "A widget that displays a value as a colored bar."
        levelBar,-value "The current value of the level bar."
        levelBar,-minValue "The minimum value."
        levelBar,-maxValue "The maximum value."
        levelBar,-mode "The display mode (0: continuous, 1: discrete)."
        
        popover "A transient window-like widget that pops up over another widget."
        popover,-child "The widget to display inside the popover."
        popover,-autohide "Whether to close the popover when clicking outside."
        popover,-hasArrow "Whether the popover has an arrow pointing to its target."
        popover,-relativeTo "The widget this popover is attached to."
        popover,popup "Displays the popover."
        popover,popdown "Hides the popover."
        
        stackSwitcher "A controller for a GtkStack."
        stackSwitcher,-stack "The gcl::stack widget to control."
        
        overlay "A container that allows placing widgets on top of others."
        overlay,-child "The main widget in the overlay."
        overlay,addOverlay "Adds a widget to be overlaid on the main child."
        
        box,add "Adds a child widget to the box. Options: <b>-expand</b> (0|1) to expand the child, <b>-fill</b> (0|1 or {h v}) to set alignment (1=fill, 0=center)."
        box,prepend "Adds a child widget to the start of the box. Options: <b>-expand</b> (0|1) to expand the child, <b>-fill</b> (0|1 or {h v}) to set alignment (1=fill, 0=center)."
        box,-baselinePosition "The alignment of children that are baseline-aligned. Values: <b>top</b>, <b>center</b>, <b>bottom</b>."
        box,baseline "Gets or sets the baseline position. Arguments: ?position?"
        stack,-transitionType "The animation type for switching between children."
        stack,-hhomogeneous "Whether the stack allocates the same width for all children."
        stack,-vhomogeneous "Whether the stack allocates the same height for all children."
        stack,-transitionDuration "The duration of the transition animation (ms)."
        stack,-interpolateSize "Whether to interpolate the size during transitions."
        grid,add "Adds a child widget to the grid. Options: <b>-column</b> (int), <b>-row</b> (int), <b>-columnSpan</b> (int), <b>-rowSpan</b> (int)."
        paned,add "Adds a child widget to the pane. The first call adds to the start, the second to the end."
        actionBar,add "Adds a widget to the start of the action bar."
        actionBar,addCenter "Adds a widget to the center of the action bar."
        actionBar,addEnd "Adds a widget to the end of the action bar."
        centerBox,add "Sets the start widget. Alias for configure -startWidget."
        centerBox,addCenter "Sets the center widget. Alias for configure -centerWidget."
        centerBox,addEnd "Sets the end widget. Alias for configure -endWidget."

        fileDialog "A modern dialog for selecting files (GTK 4.10+)."
        fileDialog,-title "The title of the dialog."
        fileDialog,-acceptLabel "The label for the accept button."
        fileDialog,-modal "Whether the dialog is modal."
        fileDialog,-fileFilters "A list of filters to restrict file selection. Format: { { 'Name' {*.ext} } ... }"
        fileDialog,-initialName "The suggested filename to show."
        fileDialog,-initialFolder "The folder to open the dialog in."
        fileDialog,-initialFile "The specific file to pre-select."
        
        sourceView "A code editor widget with syntax highlighting."
        sourceView,-showLineNumbers "Whether to display line numbers."
        sourceView,-highlightCurrentLine "Whether to highlight the current line."
        sourceView,-autoIndent "Whether to automatically indent new lines."
        sourceView,loadLanguage "Loads syntax highlighting for a specific language (e.g., 'tcl')."
        sourceView,loadScheme "Applies a syntax highlighting color scheme (e.g., 'classic', 'solarized-dark')."
        sourceView,-indentWidth "The width of indentation in characters (-1 to use tab-width)."
        sourceView,-tabWidth "The width of a tab character in characters."
        sourceView,-insertSpaces "Whether to insert spaces instead of tabs when pressing the Tab key."
        sourceView,-highlightBrackets "Whether to highlight matching brackets."
        sourceView,-showRightMargin "Whether to show a vertical line at the right margin."
        sourceView,-rightMarginPosition "The column position of the right margin."
        sourceView,-smartHomeEnd "How the Home and End keys behave (0: disabled, 1: after, 2: before, 3: always)."
        sourceView,-scheme "The name of the syntax highlighting color scheme."
        sourceView,-language "The name of the programming language for syntax highlighting."
        
        global,builder "Loads UI definitions from GtkBuilder XML strings or files."
        builder,-xml "A string containing the GtkBuilder XML definition."
        builder,-file "Path to a .ui file containing the GtkBuilder definition."
        builder,-expose "If set, IDs in the XML are automatically exposed as Tcl commands in the global namespace."
        builder,-connectSignals "If set, signal handlers in the XML are automatically connected to Tcl procedures of the same name."
        fileDialog,open "Opens the file selection dialog. Options: -parent, -callback."
        fileDialog,save "Opens the file save dialog. Options: -parent, -callback."
        
        common,-accessibleLabel "The label used by assistive technologies (ARIA label)."
        common,-accessibleDescription "A detailed description for assistive technologies (ARIA description)."
        common,-focusable "Whether the widget can receive keyboard focus (0 or 1)."
        common,-visible "Whether the widget is currently visible on the screen."
        common,-sensitive "Whether the widget responds to user input (grayed out if false)."
        common,-opacity "The opacity of the widget, from 0.0 (transparent) to 1.0 (opaque)."
        common,-halign "Horizontal alignment of the widget: start (0), end (1), center (2), fill (3)."
        common,-valign "Vertical alignment of the widget: start (0), end (1), center (2), fill (3)."
        common,-hexpand "Whether the widget should expand horizontally to fill available space."
        common,-vexpand "Whether the widget should expand vertically to fill available space."
        common,-name "The CSS name of the widget, used for targeted styling."
        common,-tooltip "Sets the text to be displayed when the mouse hovers over the widget."
        common,-editable "Whether the widget content can be edited by the user."
        common,-text "The primary text content or label of the widget."
        common,-variable "The name of a Tcl variable to synchronize with the widget state or content."
        common,-onChanged "Callback executed when the widget content or state changes.\nSubstitutions: %W (widget), %w (window), %v (value/text), %d (data)."
        common,-placeholder "The text to display when the widget is empty."
        common,-onActivate "Callback executed when the Enter key is pressed or the widget is activated.\nSubstitutions: %W (widget), %w (window), %d (data)."
        common,-indent "The amount of indentation for paragraphs in pixels."
        common,-leftMargin "The left margin of the content area in pixels."
        common,-rightMargin "The right margin of the content area in pixels."
        common,-pixelsAboveLines "Number of pixels of blank space above each line."
        common,-pixelsBelowLines "Number of pixels of blank space below each line."
        common,-pixelsInsideWrap "Number of pixels of blank space between wrapped lines."
        common,-justification "The alignment of the text (0: left, 1: right, 2: center, 3: fill)."
        common,-monospace "Whether the content should be displayed in a monospace font."
        common,-acceptsTab "Whether the widget accepts the Tab key for indentation (otherwise it moves focus)."
        common,-cursorVisible "Whether the insertion cursor is visible."
        common,-wrapMode "The line wrapping mode: none (default), char, word, or wordChar."
        common,-useMarkup "Whether the widget interprets Pango markup tags for rich text display."
        common,-onRealize "Callback executed when the widget is realized.\nSubstitutions: %W (widget), %w (window)."
        common,-onUnrealize "Callback executed when the widget is unrealized.\nSubstitutions: %W (widget), %w (window)."
        common,-onMap "Callback executed when the widget is mapped to the screen.\nSubstitutions: %W (widget), %w (window)."
        common,-onUnmap "Callback executed when the widget is unmapped from the screen.\nSubstitutions: %W (widget), %w (window)."
        common,-child "The child widget contained within this container."
        common,-label "The text label displayed on the widget."
        common,-title "The text displayed in the widget's title bar or header."
        common,-width "The preferred or default width of the widget in pixels."
        common,-height "The preferred or default height of the widget in pixels."
        common,-resizable "Whether the user can resize the widget."
        common,-modal "Whether the widget should be modal (block input to other windows)."
        common,-iconName "The name of the themed icon to display."
        common,-model "The data model or selection model providing data to the widget."
        common,-value "The current numeric or boolean value of the widget."
        common,-onValue "The value assigned to the variable when the widget is in its 'on' or 'active' state."
        common,-x "The horizontal position of the widget in pixels."
        common,-y "The vertical position of the widget in pixels."
        common,-defaultSize "Sets the initial width and height as a list {width height}."
        common,-decorated "Whether the widget should have window manager decorations."
        common,-deletable "Whether the widget can be closed by the user."
        common,-maximized "Whether the widget should be maximized."
        common,-fullscreen "Whether the widget should be in fullscreen mode."
        common,-transient "The parent window or widget for this transient element."
        common,-destroyWithParent "Whether the widget should be destroyed when its parent is destroyed."
        common,-hideOnClose "Whether the widget should be hidden instead of destroyed when closed."
        common,-onDestroy "Callback executed when the widget is destroyed.\nSubstitutions: %W (widget), %w (window)."
        common,-onClose "Callback executed when a close request is issued.\nSubstitutions: %W (widget), %w (window)."
        common,-geometry "Sets the position and size as a list {x y width height}."
        common,-onDelete "Alias for -onClose.\nSubstitutions: %W (widget), %w (window)."
        common,-onShow "Alias for -onMap.\nSubstitutions: %W (widget), %w (window)."
        common,-hasToplevelFocus "Read-only. Whether the widget currently has the keyboard focus."
        common,-screen "The display object associated with the widget."
        common,-setSize "Sets the size of the widget as a proportion of the screen."
        common,-monitor "The index of the monitor the widget is on."
        common,-headerBar "A custom header bar widget for client-side decorations."
        common,-titlebar "Alias for -headerBar."
        common,-useHeaderBar "Whether to use a custom header bar by default."
        common,show "Makes the widget and its children visible."
        common,hide "Hides the widget from the display."
        common,destroy "Destroys the widget and releases its associated memory."
        common,configure "Changes one or more widget options at runtime."
        common,cget "Returns the current value of a widget option."
        common,add "Adds a child widget to this container."
        common,class "Returns the class of the widget."
        common,commands "Returns a list of all sub-commands supported by this widget."
        common,description "Returns a human-readable description of the widget type."
        common,options "Returns a list of all options supported by this widget."
        common,-cssClasses "A list of CSS classes to apply to the widget for styling."
        common,-margin "The margin around the widget (sets top, bottom, start, end)."
        common,-widthRequest "The minimum width the widget should request in the layout (pixels)."
        common,-heightRequest "The minimum height the widget should request in the layout (pixels)."
        common,-onRightClick "Callback executed when the widget is right-clicked.\nSubstitutions: %W (widget), %w (window), %x (x position), %y (y position), %d (data)."
        common,parent "Returns the Tcl command of the parent widget."
        common,pointer "Returns the internal C pointer to the GTK widget."
        common,type "Returns the widget type name (e.g., 'window', 'button')."
        
        window "A top-level application window."
        window,moveToMonitor "Moves the window to a specific monitor (triggers fullscreen mode)."
        window,center "Positions the window at the center of the current monitor (uses X11 backdoor if available)."
        window,centre "Alias for center."
        window,close "Requests the window to be closed."
        window,setFocus "Moves keyboard focus to a specific child widget."
        window,maximize "Maximizes the window to fill the available screen area."
        window,unmaximize "Restores the window from a maximized state."
        window,fullscreen "Puts the window into fullscreen mode."
        window,unfullscreen "Exits fullscreen mode."
        window,minimize "Minimizes the window to the taskbar/dock."
        window,iconify "Alias for minimize. Minimizes the window to the taskbar/dock."
        window,present "Presents the window to the user (brings it to front)."
        window,beep "Emits a short system beep associated with the window."
        window,defaultSize "Sets the default (initial) size of the window as {width height}."
        window,remove "Removes the child widget from the window container."
        window,-headerBar "A gcl::headerBar object to be used as the window's custom title bar (Client-Side Decorations)."
        window,-onDestroy "Callback executed when the window is destroyed."
        window,-onClose "Callback executed when the window close request is issued."
        window,-onDelete "Alias for -onClose."
        window,-onShow "Alias for -onMap."
        window,-hasToplevelFocus "Read-only. Whether the window currently has the keyboard focus."
        window,-screen "The GdkDisplay object associated with the window."
        window,-deletable "Whether the window can be closed by the user."
        window,-iconName "The name of the themed icon to use for the window."
        window,-hideOnClose "Whether to hide the window instead of destroying it when closed."
        window,-handleMenubarAccel "Whether the window handles F10 to activate the menubar."
        window,-focusVisible "Whether the focus rectangle is currently visible."
        
        button "A simple push-button widget that emits a signal when clicked."
        button,-onClicked "The Tcl script to execute when the button is pressed.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        button,-iconName "The name of a themed icon to display on the button."
        button,-align "Horizontal alignment of the button content (0: start, 1: end, 2: center, 3: fill)."
        button,-useUnderline "Whether to use an underscore in the text as a mnemonic."
        button,-hasFrame "Whether the button has a visible border or frame (0 or 1)."
        button,-canShrink "Whether the button can be shrunk smaller than its natural size."
        
        checkButton "A check button widget (toggle)."
        checkButton,-active "Whether the button is checked (1 or 0)."
        checkButton,-useMarkup "Whether the label text contains Pango markup."
        checkButton,-useUnderline "Whether to use an underscore in the label as a mnemonic."
        checkButton,-inconsistent "Whether the check button is in an inconsistent (tri-state) mode."
        checkButton,-group "Associates this check button with another to form a radio group."
        checkButton,-sensitive "Whether the widget responds to input."
        checkButton,-visible "Whether the widget is currently visible."
        checkButton,-name "The name of the widget for CSS identification."
        checkButton,-tooltip "The tooltip text (Pango markup supported)."
        checkButton,-widthRequest "The preferred width of the widget (-1 for natural)."
        checkButton,-heightRequest "The preferred height of the widget (-1 for natural)."
        checkButton,-widthGroup "The name of the size group for width synchronization."
        checkButton,-heightGroup "The name of the size group for height synchronization."
        checkButton,-activeBackgroundColor "The background color when the button is active."
        checkButton,-normalBackgroundColor "The background color in normal state."
        checkButton,-prelightBackgroundColor "The background color when hovered."
        checkButton,-baseFont "The font description for the widget."
        checkButton,-offValue "The value assigned to the variable when unchecked (default: 0)."
        checkButton,-onToggled "The Tcl script to execute when the state changes.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        checkButton,-value "The current value of the widget (matches -onValue or -offValue)."
        checkButton,-activeBackgroundColor "The background color when the button is active (RGBA)."
        checkButton,-normalBackgroundColor "The background color in normal state (RGBA)."
        checkButton,-prelightBackgroundColor "The background color when the mouse hovers over the button (RGBA)."
        checkButton,-baseFont "The font description string for the button text."
        checkButton,-onButtonPress "Callback executed when a mouse button is pressed."
        checkButton,-onButtonRelease "Callback executed when a mouse button is released."
        checkButton,-onPopupMenu "Callback executed when the context menu is requested."
        checkButton,-data "User-defined data associated with the widget."
        
        toggleButton "A button that maintains an 'ON' or 'OFF' state (checked/unchecked)."
        toggleButton,-active "Whether the button is currently in the 'ON' state."
        toggleButton,-iconName "The name of a themed icon to display on the button."
        toggleButton,-onValue "The value assigned to the variable when active (default: 1)."
        toggleButton,-offValue "The value assigned to the variable when inactive (default: 0)."
        toggleButton,-onToggled "Callback executed when the toggle state changes.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        
        menuButton "A button that displays a popover or menu when clicked."
        menuButton,-label "The text to display on the button."
        menuButton,-iconName "The icon to display on the button."
        menuButton,-popover "The gcl::popover or widget to display when the button is clicked."
        menuButton,-direction "The direction in which the popover should be opened."
        
        label "A widget that displays a limited amount of read-only text."
        label,-useUnderline "Whether to use underlines in the label for mnemonics."
        label,-mnemonicWidget "The widget that should be focused when the mnemonic is activated."
        label,-justify "The alignment of the lines in the text of the label (left, right, center)."
        label,-wrap "Whether the text in the label should wrap if it exceeds the widget width."
        label,-align "The horizontal alignment of the text (left, right, center)."
        label,-useMarkup "Whether the label should interpret Pango markup tags."
        label,-selectable "Whether the user can select and copy the label text."
        label,-ellipsize "Where to ellipsize the text if it is too long (0: none, 1: start, 2: middle, 3: end)."
        label,-maxWidthChars "The desired maximum width of the label, in characters."
        label,-lines "The number of lines to which an ellipsized, wrapping label should be limited."
        label,-xalign "The horizontal alignment of the label text (0.0 to 1.0)."
        label,-yalign "The vertical alignment of the label text (0.0 to 1.0)."
        label,-markup "Sets the label text from a Pango markup string."
        
        entry "A single-line text entry widget."
        entry,-visibility "Whether the entry displays characters or masking symbols (e.g. for passwords)."
        entry,-maxLength "The maximum number of characters allowed in the entry."
        entry,-activatesDefault "Whether pressing Enter activates the window's default button."
        entry,-inputPurpose "The purpose of the input (email, url, password, etc.)."
        entry,-inputHints "Hints for IMEs (no-spellcheck, word-completion, etc.)."
        entry,-primaryIcon "The name of the themed icon to display at the start of the entry."
        entry,-secondaryIcon "The name of the themed icon to display at the end of the entry."
        entry,-primaryIconActivatable "Whether the primary icon responds to clicks."
        entry,-secondaryIconActivatable "Whether the secondary icon responds to clicks."
        entry,-primaryIconTooltip "The tooltip text for the primary icon."
        entry,-secondaryIconTooltip "The tooltip text for the secondary icon."
        entry,-onIconPress "Callback executed when an entry icon is pressed.\nSubstitutions: %W (widget), %w (window), %0 (position: 0=primary, 1=secondary), %1 (event), %d (data)."
        entry,-onIconRelease "Callback executed when an entry icon is released.\nSubstitutions: %W (widget), %w (window), %0 (position: 0=primary, 1=secondary), %1 (event), %d (data)."
        label,get_layout "Returns the PangoLayout used by the label."
        label,-naturalWrapMode "The natural wrap mode for the label (none, inherit, word, character)."
        label,-extraMenu "A GMenuModel to display as a context menu."
        
        editableLabel "A widget that displays a label but can be switched to an entry for in-place editing."
        editableLabel,-editing "Whether the label is currently in editing mode."
        editableLabel,-text "The text currently displayed or being edited."
        entry,clear "Deletes all text in the entry."
        entry,insert "Inserts text at the current cursor position."
        
        box "A container widget that arranges its children in a single row or column."
        box,-orientation "The direction of the box (horizontal or vertical)."
        box,-spacing "The amount of space between children in pixels."
        box,-homogeneous "Whether all children should be given the same size."
        
        comboBox "A widget that allows selecting an item from a list."
        comboBox,-active "The index of the currently active item."
        dropDown "A modern selection widget that displays a list of items in a popover (GTK4 replacement for ComboBox)."
        dropDown,-selected "The index of the currently selected item."
        dropDown,-enableSearch "Whether to show a search entry in the popover."
        dropDown,-onChanged "Callback executed when the selection changes."
        
        spinButton "A widget for entering numeric values with increment/decrement buttons."
        spinButton,-from "The minimum value for the spin button (alias for -lower)."
        spinButton,-to "The maximum value for the spin button (alias for -upper)."
        spinButton,-lower "The minimum value for the spin button."
        spinButton,-upper "The maximum value for the spin button."
        spinButton,-value "The current numeric value."
        spinButton,-climbRate "The acceleration rate when holding increment/decrement buttons."
        spinButton,-snapToTicks "Whether values are rounded to the nearest step."
        spinButton,-numeric "Whether only numeric input is allowed."
        spinButton,-digits "The number of decimal places to display."
        spinButton,-onChanged "Callback executed when the value changes.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        
        scale "A slider widget for selecting a numeric value from a range."
        scale,-roundDigits "The number of decimal places to round values to."
        scale,-digits "The number of decimal places to display in the value label."
        scale,-hasOrigin "Whether to display a fill from the zero point."
        scale,-valuePos "The position of the value label (left, right, top, bottom)."
        scale,-orientation "The orientation of the slider (horizontal or vertical)."
        scale,-onSeek "Callback executed during user interaction (scrubbing).\nSubstitutions: %0 (pointer), %1 (scroll enum), %2 (value)."
        scale,-drawValue "Whether to display the current value next to the slider."
        scale,-value "The current value of the slider."
        scale,-from "The minimum value of the slider."
        scale,-to "The maximum value of the slider."
        scale,-lower "Alias for -from."
        scale,-upper "Alias for -to."
        scale,-variable "Tcl variable to synchronize with the slider value."
        scale,-onChanged "Callback executed when the slider value changes.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        
        progressBar "A widget that visually indicates progress towards completion."
        progressBar,-fraction "The current progress as a fraction (0.0 to 1.0)."
        progressBar,-text "Text to be displayed over the progress bar."
        progressBar,-showText "Whether to display the progress text."
        progressBar,-inverted "Whether progress grows in the opposite direction."
        progressBar,-pulseStep "The fraction of the total width to move the block per pulse."
        progressBar,-orientation "The orientation of the progress bar (horizontal or vertical)."
        
        image "A widget that displays an image or icon."
        image,-file "The path to the image file to load."
        image,-iconName "The name of the themed icon to display."
        image,-resource "The path to the GResource image to load."
        image,-useFallback "Whether to use a fallback icon if the primary source is unavailable."
        image,-alternativeText "The accessible label for the image (used by screen readers)."
        image,-pixelSize "The size of the icon in pixels."
        image,set "Changes the image source (file or icon)."
        
        aboutDialog "A standard dialog for displaying information about an application."
        aboutDialog,-handleMenubarAccel "Whether the about dialog should handle menubar accelerators."
        aboutDialog,-focusVisible "Whether the focus is visible."
        aboutDialog,-programName "The name of the program."
        aboutDialog,-version "The version string."
        aboutDialog,-copyright "The copyright notice."
        aboutDialog,-website "The URL of the application website."
        aboutDialog,-websiteLabel "The label for the website link."
        aboutDialog,-comments "A short description of the application."
        aboutDialog,-license "The text of the application license."
        aboutDialog,-translatorCredits "Credits for the translators."
        aboutDialog,-authors "A list of authors."
        aboutDialog,-artists "A list of artists."
        aboutDialog,-documenters "A list of documenters."
        aboutDialog,-logo "The image to use as the logo."
        aboutDialog,-information "System information or debug data."
        text "A powerful multi-line text editor widget supporting rich formatting."
        text,-editable "Whether the text can be edited by the user."
        text,-wrapMode "How lines are wrapped (none, char, word, wordChar)."
        text,-justification "Text alignment (left, right, center, fill)."
        text,-leftMargin "Space between the left border and the text."
        text,-rightMargin "Space between the right border and the text."
        text,-topMargin "Space between the top border and the text."
        text,-bottomMargin "Space between the bottom border and the text."
        text,-indent "The amount to indent paragraphs."
        text,-cursorVisible "Whether the insertion cursor is visible."
        text,-acceptsTab "Whether pressing Tab inserts a tab character or moves focus."
        text,-overwrite "Whether the editor is in overwrite mode."
        text,-inputPurpose "The purpose of the input (email, terminal, etc.)."
        text,-inputHints "Hints for IMEs (no-emoji, spellcheck, etc.)."
        text,-onInsertAtCursor "Callback executed when text is inserted at the cursor.\nSubstitutions: %W (widget), %w (window), %v (text string), %d (data)."
        text,-onDeleteFromCursor "Callback executed when text is deleted from the cursor.\nSubstitutions: %W (widget), %w (window), %0 (delete_type), %1 (count), %d (data)."
        text,-onMoveCursor "Callback executed when the cursor moves.\nSubstitutions: %W (widget), %w (window), %0 (step), %1 (count), %2 (extend_selection), %d (data)."
        text,-onExtendSelection "Callback executed when the selection is extended.\nSubstitutions: %W (widget), %w (window), %0 (granularity), %1 (location_iter), %d (data)."
        text,-onInsertEmoji "Callback executed when the emoji chooser is invoked.\nSubstitutions: %W (widget), %w (window), %d (data)."
        text,spell "Accesses the spellchecking functionality for the text buffer."
        text,spell,check "Enables or disables automatic spellchecking (1 to enable, 0 to disable)."
        text,spell,init "Initializes the spellchecker with a specific language code (e.g., 'en_GB')."
        text,spell,suggest "Returns a list of spelling suggestions for the word under the cursor."
        text,spell,lang "Returns the currently active spellchecking language."
        text,spell,underline "Sets the underline style for misspellings (wavy, single, double, none)."
        sourceView,-topMargin "The margin at the top of the text area."
        sourceView,-bottomMargin "The margin at the bottom of the text area."
        sourceView,-overwrite "Whether the source view is in overwrite mode."
        sourceView,-inputPurpose "The purpose of the text input (affects OSK behavior)."
        sourceView,-inputHints "Hints for the text input (affects spellcheck, completion, etc.)."
        sourceView,-onInsertAtCursor "Emitted when text is inserted at the cursor."
        sourceView,-onDeleteFromCursor "Emitted when text is deleted from the cursor."
        sourceView,-onMoveCursor "Emitted when the cursor is moved."
        sourceView,-onExtendSelection "Emitted when the selection is extended."
        sourceView,-onInsertEmoji "Emitted when an emoji is inserted."
        sourceView,spell "Accesses the spellchecking functionality (same as text)."
        sourceView,spell,check "Enables or disables automatic spellchecking (1 to enable, 0 to disable)."
        sourceView,spell,init "Initializes the spellchecker with a specific language code (e.g., 'en_GB')."
        sourceView,spell,suggest "Returns a list of spelling suggestions for the word under the cursor."
        sourceView,spell,lang "Returns the currently active spellchecking language."
        sourceView,spell,underline "Sets the underline style for misspellings (wavy, single, double, none)."
        
        printOperation "An object representing a native print operation."
        printOperation,-nPages "The total number of pages to print."
        printOperation,-pages "The total number of pages to print. Alias for -nPages."
        printOperation,-jobName "The name of the print job (appears in print queues)."
        printOperation,-onBeginPrint "Callback executed when printing starts.\nSubstitutions: %W (widget), %w (window), %0 (operation), %1 (context)."
        printOperation,-onDrawPage "Callback executed for each page.\nSubstitutions: %W (widget), %w (window), %0 (operation), %1 (context), %2 (cairo context), %p (page number)."
        printOperation,-onEndPrint "Callback executed when printing finishes.\nSubstitutions: %W (widget), %w (window), %0 (operation)."
        printOperation,run "Starts the print operation. Arguments: action (print_dialog, preview, print, export), ?parent_window?."
        text,get "Returns the text within a specific range or the entire buffer."
        text,set "Replaces the entire buffer content with the given text."
        text,insert "Inserts text at a specific index or 'insert' mark."
        text,clear "Deletes all text from the buffer."
        text,copy "Copies the selected text to the clipboard."
        text,cut "Cuts the selected text to the clipboard."
        text,paste "Pastes text from the clipboard at the cursor position."
        text,index "Returns the normalized 'line.char' index for a given position keyword or mark name."
        text,lorem "Inserts the standard 'Lorem Ipsum' test paragraph at the current cursor position."
        text,verse "Inserts one of five canonical poems (index 1-5) at the current cursor position. Defaults to index 1."
        text,tag "Manages text tags for rich formatting (colors, fonts, etc.)."
        text,tag,add "tagName startIndex endIndex - Applies a single tag to a text range."
        text,tag,apply "startIndex endIndex tagList - Applies a list of tags to a specified text range."
        text,tag,cget "tagName -option - Returns the value of a tag option."
        text,tag,clear "Resets the tag table, removing all tags from the buffer and purged from table."
        text,tag,configure "tagName -option value ... - Configures tag properties."
        text,tag,create "tagName ?options? - Creates a new tag with the given properties."
        text,tag,delete "tagName - Deletes the tag definition and removes it from the buffer."
        text,tag,get "index - Returns a list of tags applied at the specified buffer location."
        text,tag,names "Returns a list of all defined tag names."
        text,tag,remove "startIndex endIndex tagList - Removes one or more tags from a specified text range."
        
        universal,-style "Raw CSS data to apply directly to the widget, allowing for advanced styling like gradients and pseudo-classes."
        universal,-cssFile "Path to an external CSS file to load and apply to the widget."
        
        actionBar "A toolbar displayed at the bottom of a window, usually containing contextual actions."
        
        aspectFrame "A container that enforces a specific aspect ratio on its child."
        aspectFrame,-ratio "The aspect ratio to enforce (width / height)."
        aspectFrame,-obeyChild "Whether the aspect ratio is determined by the child's request."
        aspectFrame,-xalign "Horizontal alignment of the child within the frame (0.0 to 1.0)."
        aspectFrame,-yalign "Vertical alignment of the child within the frame (0.0 to 1.0)."
        aspectFrame,-child "The widget to be contained within the aspect frame."
        
        columnView "A multi-column list view widget."
        
        calendar "A widget for displaying and selecting dates."
        calendar,-year "The currently displayed year."
        calendar,-month "The currently displayed month (0-11)."
        calendar,-day "The currently selected day (1-31)."
        calendar,-showHeading "Whether to show the year and month heading."
        calendar,-showDayNames "Whether to show the names of the days of the week."
        calendar,-showWeekNumbers "Whether to show week numbers."
        calendar,-onDaySelected "Callback executed when a day is selected.\nSubstitutions: %W (widget), %w (window), %d (data)."
        calendar,-onNextMonth "Callback executed when moving to the next month.\nSubstitutions: %W (widget), %w (window), %d (data)."
        calendar,-onPrevMonth "Callback executed when moving to the previous month.\nSubstitutions: %W (widget), %w (window), %d (data)."
        calendar,-onNextYear "Callback executed when moving to the next year.\nSubstitutions: %W (widget), %w (window), %d (data)."
        calendar,-onPrevYear "Callback executed when moving to the previous year.\nSubstitutions: %W (widget), %w (window), %d (data)."
        
        textMark,create "Creates a new mark at a specific position in the buffer."
        textMark,delete "Deletes the specified mark from the buffer."
        textMark,getIndex "Returns the current index (line.char) of the mark."
        textMark,move "Moves the mark to a new position in the buffer."
        
                colorButton "A button that launches a color selection dialog."
        colorButton,-title "The title of the color selection dialog."
        colorButton,-rgba "The current color selected in the button (RGBA hex or string)."
        
        dialog "A transient window for interacting with the user, usually containing a header bar and a content area."
        dialog,-title "The title of the dialog window."
        
        expander "A container that can hide or show its child by clicking a disclosure arrow."
        expander,-label "The text displayed next to the expander arrow."
        expander,-useUnderline "Whether to use underlines in the expander label for mnemonics."
        expander,-expanded "Whether the expander is currently open."
        
        fileChooser "A standard dialog for selecting files or folders."
        fileChooser,-title "The title of the file chooser dialog."
        fileChooser,-currentName "The filename to suggest in 'Save' mode."
        fileChooser,-filename "The absolute path of the selected file (W: sets selection, R: gets selection)."
        fileChooser,-currentFolder "The folder currently displayed in the chooser."
        fileChooser,-selectMultiple "Whether multiple files can be selected."
        fileChooser,-showHidden "Whether hidden files and folders are shown."
        fileChooser,-fileFilters "A list of glob patterns or mime-types to filter the file list."
        fileChooser,-onResponse "Callback executed when a dialog button is clicked.\nSubstitutions: %r (response ID)."
        
        flowBox "A container that arranges its children in a reflowing grid (like words in a paragraph)."
        flowBox,-spacing "The space between children in pixels."
        flowBox,-columnSpacing "Alias for -spacing. The horizontal space between children."
        flowBox,-rowSpacing "The vertical space between rows."
        flowBox,-homogeneous "Whether all children are forced to the same size."
        flowBox,-model "The data model (GListModel) to bind to the flow box."
        flowBox,-bind "Tcl script to create and return a widget for each item in the model. Receives item pointer as %0."
        flowBox,-minChildrenPerLine "The minimum number of children to keep in each row."
        flowBox,-maxChildrenPerLine "The maximum number of children to keep in each row."
        flowBox,-selectionMode "The selection mode (none, single, browse, multiple)."
        flowBox,-activateOnSingleClick "Whether to activate items on a single click."
        
        fontButton "A button that launches a font selection dialog."
        fontButton,-title "The title of the font selection dialog."
        
        frame "A bin container with a decorative border and optional label."
        frame,-label "The text displayed in the frame's title area."
        
        grid "A powerful container that arranges children in a flexible 2D grid."
        grid,-rowSpacing "The amount of space between rows in pixels."
        grid,-columnSpacing "The amount of space between columns in pixels."
        grid,-rowHomogeneous "Whether all rows should have the same height."
        grid,-columnHomogeneous "Whether all columns should have the same width."
        grid,-homogeneous "Whether all rows and columns should have the same size."
        grid,-spacing "Sets both row and column spacing of the grid at the same time."
        
        drawingArea "A canvas widget for custom 2D drawing."
        drawingArea,-onDraw "Callback executed when the widget needs to be drawn using Cairo.\nSubstitutions: %W (widget), %w (window), %0 (cairo_t ptr), %1 (width), %2 (height)."
        
        headerBar "A modern title bar replacement that can contain widgets like buttons and search bars."
        headerBar,-showTitleButtons "Whether to show the standard window control buttons (Close, Maximize, Minimize)."
        headerBar,-buttons "Whether to show the standard window control buttons (Close, Maximize, Minimize). Alias for -showTitleButtons."
        headerBar,-title "The title to display in the header bar."
        headerBar,-titleWidget "A custom widget to use for the title area."
        
        infoBar "An inline message area for displaying important information or alerts."
        infoBar,-messageType "The type of message (info, warning, question, error, other), affecting the background color."
        infoBar,-type "The type of message (info, warning, question, error, other), affecting the background color. Alias for -messageType."
        infoBar,-showCloseButton "Whether to show a close button on the info bar."
        
        linkButton "A button that looks like a hyperlink and opens a URL."
        linkButton,-uri "The URL to open when the button is clicked."
        listBox "A container that manages a list of rows."
        listBox,-selectionMode "Selection mode (none, single, browse, multiple)."
        listBox,-activateOnSingleClick "Whether to activate rows on a single click."
        listBox,-showSeparators "Whether to draw separators between rows."
        paned "A container with two panes separated by a movable divider."
        
        calendar "A calendar widget for date selection."
        canvas "A high-level, retained-mode drawing surface similar to the Tk canvas."
        canvas,create "Creates a new item on the canvas. Types: line, rect, oval, polygon, text, image, arc, curve, rounded_rect, path."
        canvas,delete "Removes one or more items from the canvas by ID or tag."
        canvas,coords "Queries or modifies the coordinates of a canvas item."
        canvas,itemconfigure "Modifies the options (fill, outline, width, etc.) of a specific canvas item."
        canvas,itemConfigure "Modifies the options (fill, outline, width, etc.) of a specific canvas item. Alias for itemconfigure."
        canvas,itemcget "Returns the current value of an item option."
        canvas,itemCget "Returns the current value of an item option. Alias for itemcget."
        canvas,move "Moves one or more items by a relative offset {dx dy}."
        canvas,bind "Associates a Tcl script with a mouse event on a canvas item. Events: motion, enter, leave, click."
        canvas,print "Configures a GtkPrintOperation to render the canvas content onto a printer or PDF surface."
        canvas,dtag "Removes a specific tag from one or more canvas items."
        canvas,dTag "Removes a specific tag from one or more canvas items. Alias for dtag."
        canvas,addtag "Adds a tag to items matching a specific criteria or ID."
        canvas,addTag "Adds a tag to items matching a specific criteria or ID. Alias for addtag."
        canvas,find "Returns a list of item IDs matching a specific tag or 'all'."
        canvas,gettags "Returns the list of tags associated with a specific item ID."
        canvas,getTags "Returns the list of tags associated with a specific item ID. Alias for gettags."
        canvas,scale "Scales coordinates of matching items relative to an origin (scale query xOrigin yOrigin xScale ?yScale?)."
        canvas,group "Manages hierarchical item groupings (group add|remove|children group_id ?query?)."
        canvas,dndTarget "Registers the canvas as a Drag-and-Drop drop target."
        canvas,dndSource "Registers the canvas as a Drag-and-Drop drag source."
        canvas,gradient "Creates and manages Cairo gradient patterns (linear or radial)."
        canvas,image "Creates and manages Cairo image surfaces (file, png, or empty)."
        canvas,save "Exports the canvas content to a file. Formats: image (PNG), svg (SVG), pdf (PDF)."
        canvas,dump "Returns a serialized Tcl list representing the current canvas state."
        canvas,load "Restores the canvas state from a serialized Tcl list produced by dump."
        canvas,pattern "Creates and manages Cairo surface patterns (e.g. for tiling images)."
        canvas,raise "Moves one or more items to the top of the display stack (z-order)."
        canvas,lower "Moves one or more items to the bottom of the display stack (z-order)."
        canvas,-cap "The line cap style: butt, round, square."
        canvas,-join "The line join style: miter, round, bevel."
        canvas,-dash "A list of numbers defining the dash pattern."
        canvas,-miterlimit "The miter limit for line joins."
        canvas,-operator "The Cairo compositing operator (over, source, multiply, etc.)."
        canvas,-fillrule "The Cairo fill rule (winding, even_odd)."
        canvas,-start "The starting angle for arcs in degrees."
        canvas,-extent "The angular extent for arcs in degrees."
        canvas,-radius "The corner radius for rounded rectangles."
        canvas,-clip "A clipping path definition {type coords} to mask the item."
        canvas,-shadow "A drop shadow definition {dx dy color alpha}."
        canvas,-grid "The size of the background grid in pixels."
        canvas,-gridcolor "The color of the background grid."
        canvas,-snap "The snapping interval for coordinates."
        canvas,-request "Sets both the width and height request of the canvas widget."
        canvas,-background "The background color of the canvas."
        canvas,-bg "Alias for -background."
        canvas,-rotate "The rotation angle in degrees relative to the origin."
        canvas,-scale "The scaling factor (number or {sx sy})."
        canvas,-translate "The translation offset {tx ty} to move the item origin."
        canvas,pattern,create "Creates a new tiling surface pattern from an image or surface."
        canvas,gradient,create "Creates a linear or radial color gradient pattern."
        canvas,image,create "Creates a new image surface from a file or as an empty buffer."
        
        dragSource "An object that allows a widget to be a source for drag-and-drop operations."
        dragSource,-actions "The allowed drag actions (copy, move, link)."
        dragSource,-content "The GdkContentProvider containing the data to be dragged."
        dragSource,-onDragBegin "Callback executed when a drag operation starts."
        dragSource,-onDragEnd "Callback executed when a drag operation finishes."
        dragSource,-onPrepare "Callback executed to provide data just before the drag starts."
        dragSource,attach "Attaches the drag source to a specific widget."

        dropTarget "An object that allows a widget to receive drop operations."
        dropTarget,-actions "The allowed drop actions (copy, move, link)."
        dropTarget,-formats "The GdkContentFormats describing the data types accepted."
        dropTarget,-preload "Whether to preload the data before the 'drop' signal."
        dropTarget,-onDrop "Callback executed when a drop occurs."
        dropTarget,-onAccept "Callback executed to determine if a drop is acceptable."
        dropTarget,-onEnter "Callback executed when a drag enters the widget."
        dropTarget,-onMotion "Callback executed when a drag moves over the widget."
        dropTarget,-onLeave "Callback executed when a drag leaves the widget."
        dropTarget,attach "Attaches the drop target to a specific widget."

        dropTargetAsync "An asynchronous drop target for handling complex data transfers."
        dropTargetAsync,-actions "Supported drag actions (copy, move, link)."
        dropTargetAsync,-formats "Supported MIME types for the drop."
        dropTargetAsync,-onDrop "Emitted when a drop operation is performed."
        dropTargetAsync,-onAccept "Emitted to check if a drop is acceptable."
        dropTargetAsync,-onDragEnter "Emitted when the drag enters the widget."
        dropTargetAsync,-onDragMotion "Emitted when the drag moves within the widget."
        dropTargetAsync,-onDragLeave "Emitted when the drag leaves the widget."
        dropTargetAsync,attach "Attaches the asynchronous drop target to a specific widget."

        selectionModel "An object that manages the selection state of a list or grid model."
        selectionModel,getSelection "Returns a bitset or list representing the current selection."
        selectionModel,getSelectedData "Returns the data associated with the selected items."
        selectionModel,setSelection "Programmatically modifies the selection state."

        treeExpander "A widget that provides an expand/collapse arrow for tree-structured lists."
        treeExpander,setRow "Sets the GtkTreeListRow to be expanded or collapsed."

        listItem "A widget used by list and grid views to represent a single data item."
        listItem,add "Adds a child widget to the list item container."

        separator "A visual separator line."
        menu "A container for menu items."
        menuBar "A container for top-level menus in a window."
        menuItem "An item within a menu or menu bar."
        menuItem,-action "The name of the GAction to trigger when the item is activated."
        
        notebook "A tabbed container for organizing content into multiple pages."
        notebook,-scrollable "Whether tabs can be scrolled if they exceed the width."
        notebook,-showTabs "Whether the tab bar is visible."
        notebook,-tabPos "The position of the tabs (top, bottom, left, right)."
        notebook,-showBorder "Whether to draw a border around the notebook."
        notebook,-enablePopup "Whether right-clicking on tabs shows a menu for page selection."
        notebook,-groupName "The name of the group for tab dragging between notebooks."
        notebook,add "Adds a child widget as a new tab. Arguments: childWidget ?tabLabel?."
        notebook,addPage "Adds a child widget as a new page with a tab label."
        notebook,removePage "Removes a page from the notebook."
        notebook,set_current_page "Switches to the specified page index."
        notebook,get_current_page "Returns the current page index."
        
        paned "A container with two panes separated by a user-adjustable divider."
        paned,-orientation "The orientation of the panes (horizontal or vertical)."
        paned,-position "The position of the divider in pixels."
        paned,-wideHandle "Whether the divider handle should be wider for easier grabbing."
        paned,add "Adds a child widget to the pane. The first call adds to the start, the second to the end."
        paned,set_start_child "Sets the widget to be displayed in the first/top pane."
        paned,set_end_child "Sets the widget to be displayed in the second/bottom pane."
        paned,get_start_child "Returns the widget in the first pane."
        paned,get_end_child "Returns the widget in the second pane."
        paned,set_resize_start_child "Whether the first pane should resize with the container."
        paned,set_resize_end_child "Whether the second pane should resize with the container."
        
        revealer "A container that animates the visibility of its child."
        revealer,-revealChild "Whether the child is currently revealed."
        revealer,-transitionType "The animation type (none, crossfade, slide_up, etc.)."
        revealer,-transitionDuration "The duration of the transition animation in milliseconds."
        
        scrolledWindow "A container that adds scrollbars to its child if it exceeds the available space."
        scrolledWindow,-hPolicy "Horizontal scrollbar policy (always, automatic, never)."
        scrolledWindow,-vPolicy "Vertical scrollbar policy (always, automatic, never)."
        scrolledWindow,-minContentWidth "Minimum width of the scrollable area."
        scrolledWindow,-minContentHeight "Minimum height of the scrollable area."
        scrolledWindow,-maxContentWidth "Maximum width before scrolling begins."
        scrolledWindow,-maxContentHeight "Maximum height before scrolling begins."
        scrolledWindow,-propagateNaturalWidth "Whether to grow horizontally with content."
        scrolledWindow,-propagateNaturalHeight "Whether to grow vertically with content."
        scrolledWindow,-hasFrame "Whether to draw a frame around the contents."
        scrolledWindow,-scrollbar "Alias to configure scrollbar policies (e.g., 'always', 'automatic', 'never')."
        
        searchBar "A container usually placed above a list or grid to provide search functionality."
        searchBar,-searchModeEnabled "Whether the search bar is currently visible and active."
        searchBar,-mode "Whether the search bar is currently visible and active. Alias for -searchModeEnabled."
        searchBar,-enabled "Whether the search bar is currently visible and active. Alias for -searchModeEnabled."
        
        centerBox "A container that arranges three children (start, center, end) in a strictly centered layout."
        centerBox,-baselinePosition "The alignment of children relative to their baseline (top, center, bottom)."
        centerBox,-position "The alignment of children relative to their baseline (top, center, bottom). Alias for -baselinePosition."
        grid,-baselineRow "The row that determines the baseline for the entire grid."
        centerBox,set_start_widget "Sets the widget to be at the start of the center box."
        centerBox,set_center_widget "Sets the widget to be in the center of the center box."
        centerBox,set_end_widget "Sets the widget to be at the end of the center box."
        centerBox,get_start_widget "Returns the widget at the start of the center box."
        centerBox,get_center_widget "Returns the widget in the center of the center box."
        centerBox,get_end_widget "Returns the widget at the end of the center box."

        separator "A simple horizontal or vertical line for visually separating widgets."
        separator,-orientation "The orientation of the line (horizontal or vertical)."
        
        spinner "An animated throbber widget used to indicate activity."
        spinner,-active "Whether the spinner is currently animating."
        spinner,start "Starts the spinner animation."
        spinner,stop "Stops the spinner animation."
        
        stack "A container that shows only one of its children at a time, with optional transitions."
        stack,-transitionType "The animation type for switching between children."
        stack,-visibleChild "The name of the child widget currently displayed."
        
        switch "A toggle switch widget for boolean settings."
        switch,-active "Whether the switch is in the 'ON' position."
        switch,-onStateSet "Callback executed when the switch is toggled.\nSubstitutions: %W (widget), %w (window), %v (state)."
        switch,get "Returns the current state of the switch (1 for ON, 0 for OFF)."
        switch,set "Sets the state of the switch (1 for ON, 0 for OFF)."
        
        textMark "An invisible marker within a text buffer."
        textMark,-name "The name of the mark."
        textMark,-leftGravity "Whether the mark stays with the character to its left when text is inserted."
        
        textTag "A set of formatting attributes that can be applied to a range of text in a buffer."
        textTag,-name "The name of the tag."
        textTag,-background "The background color of the tagged text."
        textTag,-foreground "The foreground (text) color of the tagged text."
        textTag,-font "The font description string."
        textTag,-weight "The font weight (numeric or named, e.g. bold)."
        textTag,-style "The font style (normal, italic, oblique)."
        textTag,-underline "The underline style (none, single, double, low, error)."
        textTag,-strikethrough "Whether to draw a line through the text."
        textTag,-scale "The font scaling factor."
        textTag,-editable "Whether text within this tag can be edited."
        textTag,-invisible "Whether text within this tag is hidden."
        textTag,-justification "Text alignment (left, right, center, fill)."
        textTag,-leftMargin "The left margin in pixels."
        textTag,-rightMargin "The right margin in pixels."
        textTag,-indent "The indentation of the first line in pixels."
        textTag,-rise "The vertical offset from the baseline (for sub/superscript)."
        textTag,-underlineColor "The color of the underline."
        textTag,-strikethroughColor "The color of the strikethrough line."
        textTag,-pixelsAboveLines "Spacing above each line in pixels."
        textTag,-pixelsBelowLines "Spacing below each line in pixels."
        textTag,-pixelsInsideWrap "Spacing between wrapped lines in pixels."
        textTag,-wrapMode "The wrap mode for this tag."
        textTag,-paragraphBackground "Background color for the entire paragraph."
        textTag,-letterSpacing "Tracking between characters in Pango units."
        textTag,-fontFeatures "OpenType font feature string (e.g. 'smcp')."
        textTag,-overline "Style of overline (none, single)."
        textTag,-overlineColor "Color of the overline."
        textTag,-backgroundFullHeight "Whether background spans full line height."
        
        glArea "A widget for hardware-accelerated 3D rendering using OpenGL."
        glArea,-onRender "Callback executed when the widget needs to be redrawn.\nSubstitutions: %W (widget), %w (window), %0 (GdkGLContext ptr).\nReturn 1 if handled."
        glArea,-onResize "Callback executed when the widget is resized.\nSubstitutions: %W (widget), %w (window), %0 (width), %1 (height)."
        glArea,-hasDepthBuffer "Whether to allocate a depth buffer."
        glArea,-hasStencilBuffer "Whether to allocate a stencil buffer."
        glArea,-autoRender "Whether to automatically redraw when the widget is invalidated."
        glArea,queue_render "Schedules a redraw of the widget."
        glArea,make_current "Makes the OpenGL context current for the calling thread."
        glArea,get_error "Returns any error occurred during context creation or rendering."
        
        emojiChooser "A specialized popover for selecting emojis."
        emojiChooser,-onEmojiPicked "Callback executed when an emoji is selected.\nSubstitutions: %v (emoji string)."
        emojiChooser,-picked "Callback executed when an emoji is selected. Alias for -onEmojiPicked. Substitutions: %v (emoji string)."
        
        shortcutsWindow "A window that displays a searchable list of keyboard shortcuts."
        shortcutsWindow,-sectionName "The name of the section to display initially."
        shortcutsWindow,-viewName "The name of the view to display initially."
        
        columnView "A powerful multi-column list widget that displays data from a GListModel using cell factories. Optimized for huge datasets (100k+ rows)."
        columnView,-model "The selection model (gcl::selectionModel) that provides data to the view."
        columnView,addColumn "Adds a new column to the view. Options: -setup, -bind, -resizable, -fixedWidth, -expand, -sorter, -sort (string|numeric), -dataIndex. Returns a column command."
        columnView,enableSorting "Automates the binding of a SortListModel to the view's multi-sorter for header-click sorting."
        columnView,setFactory "Sets a GtkListItemFactory for row creation. Usually used with -setup and -bind scripts."
        columnView,scrollTo "Scrolls the view to a specific row index."
        columnView,getSorter "Returns a sorter object representing the current column-based sorting state."
        listView "A modern single-column list widget for displaying GListModel data."
        listView,setFactory "Sets a GtkListItemFactory for row creation. Use -setup and -bind scripts to define row UI and data binding."
        listView,scrollTo "Scrolls the view to a specific row index."
        listStore "A high-performance data store for holding Tcl records. Virtualized to avoid Tcl object bloat."
        listStore,append "Adds one or more items to the end of the list store."
        listStore,get "Retrieves data from a specific row in the list store."
        listStore,count "Returns the number of items in the list store."
        listStore,clear "Removes all items from the list store."
        button,clicked "Programmatically emits the 'clicked' signal on the button."
        comboBox,append "Adds a text item to the end of the combo box list."
        dropDown,get_selected_string "Returns the string value of the currently selected item."
        dropDown,get "Returns the string value of the currently selected item. Alias for get_selected_string."
        emojiChooser,popup "Displays the emoji chooser popover."
        emojiChooser,popdown "Hides the emoji chooser popover."
        entry,get "Returns the current text content of the entry."
        fileChooser,get "Returns the currently selected filename."
        glArea,set_error "Sets an error state on the GL area (used in render callbacks)."
        grid,attach "Adds a child widget to the grid. Arguments: widget column row ?width? ?height?"
        gridView,scrollTo "Scrolls the view to a specific item index."
        progressBar,pulse "Indicates that some progress is being made, but the length of the task is unknown."
        scale,get "Returns the current numeric value of the scale."
        scale,set "Sets the numeric value of the scale."
        shortcutsWindow,present "Presents the shortcuts window to the user."
        webView,addMessageHandler "Registers a Tcl callback for a WebKit user message handler (Javascript to Tcl)."
        webView,evaluate "Executes Javascript code in the context of the webView."
        selectionModel,getSelection "Returns a list of currently selected indices."
        selectionModel,getSelectedData "Returns the data associated with the currently selected items."
        selectionModel,setSelection "Sets the current selection to a list of indices."
        selectionModel,-changed "Callback executed when the selection changes. Alias for -onSelectionChanged. Substitutions: %W (widget), %w (window), %0 (position), %1 (n_items)."
        columnView,-showColumnSeparators "Whether to draw vertical lines between columns."
        columnView,-showRowSeparators "Whether to draw horizontal lines between rows."
        columnView,-reorderable "Whether the user can reorder columns by dragging."
        columnView,-enableRubberband "Whether the user can select multiple items by dragging."
        
        listView "A modern single-column list widget for displaying GListModel data."
        listView,-model "The selection model (gcl::selectionModel) that provides data to the view."
        
        gridView "A container that displays data from a GListModel in a virtualized 2D grid."
        gridView,-model "The selection model (gcl::selectionModel) that provides data to the view."
        gridView,-maxColumns "The maximum number of columns to show."
        gridView,-minColumns "The minimum number of columns to show."
        gridView,-enableRubberband "Whether to enable rubberband selection (allows selecting items by dragging a box)."
        gridView,setFactory "Sets the cell factory for creating grid items."
        
        global,addWrappedColumn "Adds a column with line-wrapping support and Pango markup to a ColumnView. Returns a column command."
        global,selectionModel "Wraps a data model (listStore or treeListModel) to manage single or multi-selection state."
        global,treeListModel "Converts a flat list model into a hierarchical tree by calling a Tcl script for node expansion."
        global,stringSorter "A native C-level sorter for efficiently ordering large lists by string properties."
        text,dump "Returns a serialized Tcl list representing the full state of the text buffer (segments and tags)."
        text,load "Restores the text buffer state from a serialized list produced by dump."
        text,save "Saves the text content to a file. Options: -format (text|markup|tcl)."
        text,lorem "Inserts a block of 'Lorem Ipsum' placeholder text."
        text,verse "Inserts a sample verse (Tcl poem)."
        text,spell "Provides access to spellchecking subcommands (check, init, suggest, lang)."
        text,tag "Provides access to text tag subcommands (add, apply, configure, etc.)."
        text,mark "Provides access to text mark subcommands (create, delete, move, etc.)."
        text,insertMarkup "Inserts text containing Pango markup into the buffer."
        text,getCursor "Returns the index of the insertion cursor."
        text,getLength "Returns the total number of characters in the buffer."
        text,getLineCount "Returns the total number of lines in the buffer."
        text,getMarkup "Returns the buffer content as Pango markup strings."
        text,replace "Replaces a range of text with new content."
        text,scrollToMark "Scrolls the view to make a specific mark visible."
        text,search "Searches for a string or regex in the buffer."
        text,select "Selects a range of text."
        text,selection "Returns the currently selected text."
        text,setCursor "Moves the insertion cursor to a specific index."
        text,undo "Reverses the last text operation."
        text,redo "Re-applies the last undone text operation."
        treeExpander,-listRow "The GtkTreeListRow object associated with this expander."
        listItem,-child "The widget displayed in the list item."
        listItem,-selectable "Whether the list item can be selected."
        listItem,-activatable "Whether the list item can be activated (e.g. by double-clicking)."
        selectionModel,-onSelectionChanged "Callback executed when the selection changes.\nSubstitutions: %W (widget), %w (window), %0 (position), %1 (n_items)."

        columnViewColumn "A column within a GtkColumnView."
        columnViewColumn,-title "The header text for the column."
        columnViewColumn,-fixedWidth "The fixed width of the column in pixels. Can be updated at runtime for pairwise resizing."
        columnViewColumn,-resizable "Whether the user can drag the column separator to resize."
        columnViewColumn,-expand "Whether the column should expand to fill available space in the view."

        terminal "A terminal emulator widget based on VTE."
        terminal,-font "The Pango font description for the terminal text."
        terminal,-scrollback "The number of lines to keep in the scrollback buffer."
        terminal,-inputEnabled "Whether the terminal accepts keyboard input."
        terminal,-cursorBlink "The cursor blink mode (0=system, 1=on, 2=off)."
        terminal,-cursorShape "The shape of the cursor (0=block, 1=ibeam, 2=underline)."
        terminal,-onChildExited "Callback executed when the shell process or spawned child process exits.\nSubstitutions: %W (widget), %w (window), %v (exit status), %d (data)."
        terminal,-onWindowTitleChanged "Callback executed when the title changes (e.g. via escape sequence).\nSubstitutions: %W (widget), %w (window), %v (new title), %d (data)."
        terminal,-onBell "Callback executed when the terminal process triggers a bell signal.\nSubstitutions: %W (widget), %w (window), %d (data)."
        terminal,spawn "Starts a new process in the terminal. Arguments: ?workingDir? ?argvList?."
        terminal,feed "Feeds a string of characters to the terminal as if they were typed."
        terminal,copy "Copies the current selection to the clipboard."
        terminal,paste "Pastes the current clipboard content into the terminal."
        terminal,selectAll "Selects all text in the terminal buffer."
    }
// --- Property Mappings ---
    variable options
    set options(window) { 
        -title {special window_title string} 
        -x {special window_pos int}
        -y {special window_pos int}
        -width {property default-width int} 
        -height {property default-height int} 
        -defaultSize {special window_size list}
        -resizable {property resizable bool} 
        -modal {property modal bool} 
        -decorated {property decorated bool} 
        -deletable {property deletable bool}
        -iconName {property icon-name string}
        -maximized {property maximized bool}
        -fullscreen {special window_fullscreen bool}
        -transient {special window_transient widget}
        -destroyWithParent {property destroy-with-parent bool}
        -hideOnClose {property hide-on-close bool}
        -handleMenubarAccel {property handle-menubar-accel bool}
        -focusVisible {property focus-visible bool}
        -onDestroy {signal close-request {pointer} bool} 
        -onClose {signal close-request {pointer} bool} 
        -onRealize {signal realize {pointer}}
        -onMap {signal map {pointer}}
        -onUnmap {signal unmap {pointer}}
        -child {special child widget}
        -geometry {special window_geometry list}
        -onDelete {signal close-request {pointer} bool}
        -onShow {signal map {pointer}}
        -hasToplevelFocus {property is-active bool}
        -screen {property display object}
        -setSize {special window_set_size float}
        -monitor {special window_monitor int}
        -headerBar {special window_headerbar widget}
        -titlebar {special window_headerbar widget}
        -useHeaderBar {special window_use_header bool}
    }
    set options(button) { 
        -text           {property label string} 
        -label          {property label string} 
        -iconName       {special button_icon string} 
        -sensitive      {property sensitive bool} 
        -onClicked      {signal clicked {}} 
        -tooltip        {property tooltip-text string}
        -useUnderline   {property use-underline bool}
        -align          {special align enum}
        -hasFrame       {property has-frame bool}
        -canShrink      {property can-shrink bool}
    }
    set options(checkButton) {
        -active         {property active bool}
        -text           {property label string}
        -label          {property label string}
        -useUnderline   {property use-underline bool}
        -inconsistent   {property inconsistent bool}
        -group          {special check_button_group widget}
        -sensitive      {property sensitive bool}
        -visible        {property visible bool}
        -name           {property name string}
        -tooltip        {property tooltip-markup string}
        -widthRequest   {property width-request int}
        -heightRequest  {property height-request int}
        -widthGroup     {special size_group string}
        -heightGroup    {special size_group string}
        -activeBackgroundColor {special css_bg color}
        -normalBackgroundColor {special css_bg color}
        -prelightBackgroundColor {special css_bg color}
        -baseFont       {special css_font string}
        -variable       {special variable_sync string}
        -onValue        {special variable_sync string}
        -offValue       {special variable_sync string}
        -value          {special variable_sync string}
        -data           {special data string}
        -onToggled      {signal toggled {}}
        -onButtonPress  {signal button-press-event {}}
        -onButtonRelease {signal button-release-event {}}
        -onPopupMenu {signal popup-menu {}}
    }
    set options(label) { 
        -text {property label string} 
        -label {property label string} 
        -variable {special variable_sync string}
        -wrap {property wrap bool} 
        -wrapMode {property wrap-mode enum}
        -align {special align enum}
        -useMarkup {property use-markup bool}
        -useUnderline {property use-underline bool}
        -mnemonicWidget {property mnemonic-widget object}
        -selectable {property selectable bool}
        -justify {property justify enum}
        -naturalWrapMode {property natural-wrap-mode enum}
        -extraMenu {property extra-menu object}
        -ellipsize {property ellipsize int}
        -maxWidthChars {property max-width-chars int}
        -lines {property lines int}
        -xalign {property xalign float}
        -yalign {property yalign float}
        -markup {special label_markup string}
    }
    set options(entry) { 
        -text           {property text string} 
        -placeholder    {property placeholder-text string} 
        -onActivate     {signal activate {pointer}} 
        -editable       {property editable bool}
        -visibility     {property visibility bool}
        -variable       {special entry_variable string}
        -onChanged      {signal changed {}}
        -maxLength      {property max-length int}
        -activatesDefault {property activates-default bool}
        -inputPurpose   {property input-purpose enum}
        -inputHints     {property input-hints enum}
        -primaryIcon    {property primary-icon-name string}
        -secondaryIcon  {property secondary-icon-name string}
        -primaryIconActivatable {property primary-icon-activatable bool}
        -secondaryIconActivatable {property secondary-icon-activatable bool}
        -primaryIconTooltip {property primary-icon-tooltip-text string}
        -secondaryIconTooltip {property secondary-icon-tooltip-text string}
        -onIconPress    {signal icon-press {int pointer}}
        -onIconRelease  {signal icon-release {int pointer}}
    }
    set options(text) { 
        -editable           {property editable bool} 
        -cursorVisible      {property cursor-visible bool} 
        -wrapMode           {special wrap_mode}
        -justification      {property justification int}
        -leftMargin         {property left-margin int}
        -rightMargin        {property right-margin int}
        -topMargin          {property top-margin int}
        -bottomMargin       {property bottom-margin int}
        -indent             {property indent int}
        -pixelsAboveLines   {property pixels-above-lines int}
        -pixelsBelowLines   {property pixels-below-lines int}
        -pixelsInsideWrap   {property pixels-inside-wrap int}
        -monospace          {property monospace bool}
        -acceptsTab         {property accepts-tab bool}
        -overwrite          {property overwrite bool}
        -inputPurpose       {property input-purpose enum}
        -inputHints         {property input-hints enum}
        -onChanged          {signal changed {}}
        -onInsertAtCursor   {signal insert-at-cursor {string}}
        -onDeleteFromCursor {signal delete-from-cursor {int int}}
        -onMoveCursor       {signal move-cursor {int int bool}}
        -onExtendSelection  {signal extend-selection {int pointer pointer pointer}}
        -onInsertEmoji      {signal insert-emoji {}}
        -useMarkup          {special use_markup bool}
        -text               {special text string}
    }
    set options(fileChooser) { 
        -title {property title string} 
        -onResponse {signal response {pointer int}} 
        -currentName {special fc_name string}
        -filename {special fc_name string}
        -currentFolder {special fc_folder string}
        -selectMultiple {property select-multiple bool}
        -showHidden {special showHidden bool}
        -fileFilters {special fc_filters list}
    }
    set options(box) { -orientation {special orientation enum} -spacing {property spacing int} -homogeneous {property homogeneous bool} -baselinePosition {property baseline-position enum} }
    set options(comboBox) { -active {property active int} -onChanged {signal changed {}} -variable {special variable string} }
    set options(spinButton) { 
        -value {property value double} 
        -climbRate {property climb-rate double}
        -snapToTicks {property snap-to-ticks bool}
        -numeric {property numeric bool}
        -digits {property digits int}
        -onChanged {signal value-changed {pointer}} 
        -from {special range_lower double}
        -to {special range_upper double}
        -lower {special range_lower double}
        -upper {special range_upper double}
    }
    set options(scale) { 
        -value {special range_value double} 
        -from {special range_lower double}
        -to {special range_upper double}
        -lower {special range_lower double}
        -upper {special range_upper double}
        -variable {special variable_sync string}
        -orientation {special orientation enum} 
        -onChanged {signal value-changed {pointer}} 
        -onSeek {signal change-value {pointer int double}}
        -drawValue {property draw-value bool}
        -roundDigits {special range_round int}
        -digits {property digits int}
        -hasOrigin {property has-origin bool}
        -valuePos {property value-pos enum}
    }
    set options(progressBar) { 
        -fraction {property fraction double} 
        -text {property text string} 
        -showText {property show-text bool} 
        -orientation {special orientation enum} 
        -inverted {property inverted bool}
        -pulseStep {property pulse-step double}
    }
    set options(image) { 
        -file           {special image_file string} 
        -iconName       {special image_icon string} 
        -resource       {property resource string}
        -useFallback    {property use-fallback bool}
        -alternativeText {special accessible_label string}
        -pixelSize      {property pixel-size int} 
    }
    set options(frame) { -label {property label string} -child {special child widget} }
    set options(scrolledWindow) { 
        -hPolicy {special hPolicy enum} 
        -vPolicy {special vPolicy enum} 
        -scrollbar {special scrollbar list} 
        -child {special child widget} 
        -minContentWidth {property min-content-width int}
        -minContentHeight {property min-content-height int}
        -maxContentWidth {property max-content-width int}
        -maxContentHeight {property max-content-height int}
        -propagateNaturalWidth {property propagate-natural-width bool}
        -propagateNaturalHeight {property propagate-natural-height bool}
        -hasFrame {property has-frame bool}
    }
    set options(notebook) { 
        -scrollable {property scrollable bool} 
        -showTabs {property show-tabs bool} 
        -tabPos {property tab-pos int} 
        -showBorder {property show-border bool}
        -enablePopup {property enable-popup bool}
        -groupName {property group-name string}
    }
    
    set options(aboutDialog) [dict merge $options(window) { 
        -programName {property program-name string} 
        -version {property version string} 
        -copyright {property copyright string} 
        -website {property website string} 
        -websiteLabel {property website-label string}
        -comments {property comments string}
        -license {property license string}
        -translatorCredits {property translator-credits string}
        -authors {property authors strv}
        -artists {property artists strv}
        -documenters {property documenters strv}
        -logo {special logo string}
        -information {property system-information string}
    }]
    set options(actionBar) {}
    set options(aspectFrame) { 
        -ratio      {property ratio float} 
        -obeyChild  {property obey-child bool} 
        -xalign     {property xalign float}
        -yalign     {property yalign float}
        -child      {special child widget} 
    }
    set options(calendar) { 
        -year {property year int} 
        -month {property month int} 
        -day {property day int} 
        -showHeading {property show-heading bool} 
        -showDayNames {property show-day-names bool} 
        -showWeekNumbers {property show-week-numbers bool} 
        -onDaySelected {signal day-selected {}}
        -onNextMonth {signal next-month {}}
        -onPrevMonth {signal prev-month {}}
        -onNextYear {signal next-year {}}
        -onPrevYear {signal prev-year {}}
    }
    set options(colorButton) { -title {property title string} -rgba {property rgba pointer} }
    set options(colorDialog) { -title {property title string} -withAlpha {property with-alpha bool} -modal {property modal bool} }
    set options(colorDialogButton) { -dialog {property dialog object} -rgba {property rgba pointer} }
    set options(dialog) { -title {property title string} }
    set options(expander) { 
        -label          {property label string} 
        -expanded       {property expanded bool} 
        -useUnderline   {property use-underline bool}
        -child          {special child widget} 
    }
    set options(flowBox) { 
        -spacing {property column-spacing int} 
        -columnSpacing {property column-spacing int}
        -rowSpacing {property row-spacing int}
        -homogeneous {property homogeneous bool} 
        -minChildrenPerLine {property min-children-per-line int}
        -maxChildrenPerLine {property max-children-per-line int}
        -selectionMode {special selection_mode enum}
        -activateOnSingleClick {property activate-on-single-click bool}
        -model {special flow_model object}
        -bind {special flow_bind string}
    }
    set options(fontButton) { -title {property title string} }
    set options(headerBar) { 
        -showTitleButtons {property show-title-buttons bool} 
        -buttons {property show-title-buttons bool} 
        -titleWidget {property title-widget object} 
        -title {special headerbar_title string}
    }
    set options(infoBar) { 
        -messageType {property message-type enum} 
        -type {property message-type enum} 
        -showCloseButton {property show-close-button bool} 
        -child {special child widget}
    }
    set options(linkButton) { -uri {property uri string} }
    set options(listBox) { 
        -selectionMode {special selection_mode enum} 
        -activateOnSingleClick {property activate-on-single-click bool}
        -showSeparators {property show-separators bool}
    }
    set options(paned) { 
        -orientation {special orientation enum} 
        -position {property position int} 
        -wideHandle {property wide-handle bool}
    }
    
    set options(textTag) {
        -name           {property name string}
        -background     {property background-rgba rgba}
        -foreground     {property foreground-rgba rgba}
        -font           {property font string}
        -weight         {special weight int}
        -style          {special style int}
        -underline      {property underline int}
        -strikethrough  {property strikethrough bool}
        -scale          {property scale double}
        -editable       {property editable bool}
        -invisible      {property invisible bool}
        -justification  {property justification enum}
        -leftMargin     {property left-margin int}
        -rightMargin    {property right-margin int}
        -indent         {property indent int}
        -rise           {property rise int}
        -underlineColor {property underline-rgba rgba}
        -strikethroughColor {property strikethrough-rgba rgba}
        -pixelsAboveLines {property pixels-above-lines int}
        -pixelsBelowLines {property pixels-below-lines int}
        -pixelsInsideWrap {property pixels-inside-wrap int}
        -wrapMode       {special wrap_mode enum}
        -paragraphBackground {property paragraph-background-rgba rgba}
        -letterSpacing  {property letter-spacing int}
        -fontFeatures   {property font-features string}
        -overline       {property overline enum}
        -overlineColor  {property overline-rgba rgba}
        -backgroundFullHeight {property background-full-height bool}
    }
    set options(textMark) {
        -name           {property name string}
        -leftGravity    {property left-gravity bool}
    }
    set options(revealer) { -revealChild {property reveal-child bool} -transitionType {special transitionType enum} -transitionDuration {property transition-duration uint} -child {special child widget} }
    set options(searchBar) { 
        -searchModeEnabled {property search-mode-enabled bool} 
        -mode {property search-mode-enabled bool} 
        -enabled {property search-mode-enabled bool} 
        -child {special child widget} 
    }
    set options(separator) { -orientation {special orientation enum} }
    set options(spinner) { -active {property spinning bool} }
    set options(stack) { 
        -transitionType {special transitionType enum} 
        -visibleChild {property visible-child-name string} 
        -hhomogeneous {property hhomogeneous bool}
        -vhomogeneous {property vhomogeneous bool}
        -transitionDuration {property transition-duration uint}
        -interpolateSize {property interpolate-size bool}
    }
    set options(switch) { -active {property active bool} -onStateSet {signal state-set {pointer bool}} }
    set options(toggleButton) {
        -active {property active bool}
        -text {property label string}
        -iconName {property icon-name string}
        -onToggled {signal toggled {}}
        -variable {special variable_sync string}
        -onValue {special variable_sync string}
        -offValue {special variable_sync string}
        -value {special variable_sync string}
    }
    set options(menuButton) {
        -label {special menu_button_label string}
        -iconName {special menu_button_icon string}
        -popover {special menu_button_popover object}
        -direction {property direction int}
    }
    set options(menu) {}
    set options(menuBar) {}
    set options(canvas) { 
        -width {property width-request int} 
        -height {property height-request int} 
        -widthRequest {property width-request int} 
        -heightRequest {property height-request int} 
        -request {special canvas_request string}
        -grid {special grid int}
        -gridcolor {special gridcolor string}
        -snap {special snap int}
        -background {special canvas_background string}
        -bg {special canvas_background string}
    }
    set commands(canvas) { create move delete bind itemconfigure itemConfigure itemcget itemCget addtag addTag dtag dTag gettags getTags find raise lower scale group coords gradient pattern save image dump load print dndTarget dndSource }
    set options(drawingArea) { -onDraw {special onDraw script} }
    set options(grid) { 
        -rowSpacing {property row-spacing int} 
        -columnSpacing {property column-spacing int} 
        -rowHomogeneous {property row-homogeneous bool} 
        -columnHomogeneous {property column-homogeneous bool} 
        -homogeneous {special grid_homogeneous bool} 
        -spacing {special grid_spacing int}
        -baselineRow {property baseline-row int}
    }
    set options(searchEntry) { 
        -placeholder {property placeholder-text string} 
        -onChanged {signal search-changed {}}
        -onActivate {signal activate {}}
        -variable {special entry_variable string}
    }

    set options(menu) { -label {special menu_label string} }
    set options(menuBar) { -model {property model object} }
    set options(menuItem) { -label {property label string} -action {property action string} }
    set options(video) {
        -file {special file string}
        -filename {special file string}
        -autoplay {property autoplay bool}
        -loop {property loop bool}
        -graphicsOffload {property graphics-offload int}
    }
    set options(audio) {
        -file {special file string}
        -filename {special file string}
        -autoplay {property autoplay bool}
        -loop {property loop bool}
    }
    set options(webView) {
        -uri {property uri string}
        -zoomLevel {property zoom-level double}
        -onLoadChanged {signal load-changed {int}}
        -onContextMenu {signal context-menu {pointer pointer pointer}}
    }
    set options(picture) {
        -file {special file string}
        -keepAspectRatio {property keep-aspect-ratio bool}
        -canShrink {property can-shrink bool}
        -contentFit {property content-fit int}
    }
    set options(passwordEntry) {
        -showPeekIcon {property show-peek-icon bool}
        -peek {property show-peek-icon bool}
        -icon {property show-peek-icon bool}
        -onActivate {signal activate {}}
        -onChanged {signal changed {}}
    }
    set options(levelBar) {
        -value {property value double}
        -minValue {property min-value double}
        -maxValue {property max-value double}
        -mode {property mode int}
    }
    set options(terminal) {
        -cursorBlink {property cursor-blink-mode int}
        -cursorShape {property cursor-shape int}
        -scrollback {property scrollback-lines uint}
        -font {special font string}
        -inputEnabled {property input-enabled bool}
        -onChildExited {signal child-exited {int}}
        -onWindowTitleChanged {signal window-title-changed {}}
        -onBell {signal bell {}}
    }
    set options(dragSource) {
        -actions {property actions int}
        -content {property content pointer}
        -onDragBegin {signal drag-begin {pointer}}
        -onDragEnd {signal drag-end {pointer bool}}
        -onPrepare {signal prepare {double double} pointer}
    }

    set options(dropTarget) {
        -actions {property actions int}
        -formats {property formats pointer}
        -preload {property preload bool}
        -onDrop {signal drop {gvalue double double} bool}
        -onAccept {signal accept {pointer double double}}
        -onEnter {signal enter {double double}}
        -onMotion {signal motion {double double}}
        -onLeave {signal leave {}}
    }
    set options(dropTargetAsync) {
        -actions {property actions int}
        -formats {property formats pointer}
        -onDrop {signal drop {pointer double double}}
        -onAccept {signal accept {pointer double double}}
        -onDragEnter {signal drag-enter {pointer double double}}
        -onDragMotion {signal drag-motion {pointer double double}}
        -onDragLeave {signal drag-leave {pointer}}
    }
    set commands(dragSource) {configure cget attach}
    set commands(dropTarget) {configure cget attach}
    set commands(dropTargetAsync) {configure cget attach}

    set options(common) {
        -onRightClick {special on_right_click script}
        -data {special data string}
        -opacity {property opacity double}
        -visible {property visible bool}
        -sensitive {property sensitive bool}
        -canFocus {property can-focus bool}
        -focusable {property focusable bool}
        -focusOnClick {property focus-on-click bool}
        -receivesDefault {property receives-default bool}
        -canTarget {property can-target bool}
        -tooltipMarkup {property tooltip-markup string}
        -tooltipText {property tooltip-text string}
        -name {property name string}
        -widthRequest {property width-request int}
        -heightRequest {property height-request int}
        -halign {special halign enum}
        -valign {special valign enum}
        -hexpand {property hexpand bool}
        -vexpand {property vexpand bool}
        -margin {special margin int}
        -marginTop {property margin-top int}
        -marginBottom {property margin-bottom int}
        -marginStart {property margin-start int}
        -marginEnd {property margin-end int}
        -cssClasses {special cssClasses list}
        -styleClass {special styleClass string}
    }
    set options(popover) {
        -child {special child widget}
        -relativeTo {special relative_to widget}
        -autohide {property autohide bool}
        -hasArrow {property has-arrow bool}
    }
    set options(fileDialog) {
        -title {property title string}
        -acceptLabel {property accept-label string}
        -fileFilters {special fileFilters list}
        -modal {property modal bool}
        -initialName {property initial-name string}
        -initialFolder {special initialFolder string}
        -initialFile {special initialFile string}
    }
    set options(stackSwitcher) {
        -stack {property stack object}
    }
    set options(overlay) { -child {special child widget} }
    set options(columnView) { 
        -model {special model widget} 
        -showColumnSeparators {property show-column-separators bool}
        -showRowSeparators {property show-row-separators bool}
        -reorderable {property reorderable bool}
        -enableRubberband {property enable-rubberband bool}
    }
    set options(columnViewColumn) {
        -title {property title string}
        -fixedWidth {property fixed-width int}
        -resizable {property resizable bool}
        -expand {property expand bool}
    }
    set options(listView) { -model {special model widget} }
    set options(gridView) { -model {special model widget} -maxColumns {property max-columns uint} -minColumns {property min-columns uint} -enableRubberband {property enable-rubberband bool} }
    set options(centerBox) { 
        -baselinePosition {property baseline-position enum} 
        -position {property baseline-position enum} 
    }
    set options(dropDown) { -model {special model object} -selected {property selected uint} -enableSearch {property enable-search bool} -onChanged {signal notify::selected {}} }
    set options(glArea) { -onRender {signal render {pointer}} -onResize {signal resize {int int}} -onRealize {signal realize {pointer}} -onUnrealize {signal unrealize {pointer}} -hasDepthBuffer {property has-depth-buffer bool} -hasStencilBuffer {property has-stencil-buffer bool} -autoRender {property auto-render bool} }
    set options(editableLabel) { -editing {property editing bool} -text {property text string} }
    set options(emojiChooser) { 
        -onEmojiPicked {signal emoji-picked {string}} 
        -picked {signal emoji-picked {string}} 
    }
    set options(shortcutsWindow) { -sectionName {property section-name string} -viewName {property view-name string} }
    set options(sourceView) [dict merge $options(text) {
        -showLineNumbers {property show-line-numbers bool}
        -highlightCurrentLine {property highlight-current-line bool}
        -autoIndent {property auto-indent bool}
        -indentWidth {property indent-width int}
        -tabWidth {property tab-width int}
        -insertSpaces {property insert-spaces-instead-of-tabs bool}
        -highlightBrackets {property highlight-matching-brackets bool}
        -showRightMargin {property show-right-margin bool}
        -rightMarginPosition {property right-margin-position uint}
        -smartHomeEnd {property smart-home-end enum}
        -scheme {special scheme string}
        -language {special language string}
    }]

    set options(printOperation) {
        -nPages {property n-pages int}
        -pages {property n-pages int}
        -jobName {property job-name string}
        -onBeginPrint {signal begin-print {pointer}}
        -onDrawPage {signal draw-page {pointer int}}
        -onEndPrint {signal end-print {pointer}}
    }
// --- Command Definitions ---
    variable commands
    set commands(universal) {configure cget show hide destroy pointer type class parent add child clear commands options description signal_connect getItem export add_css_class remove_css_class tick}
    set commands(columnViewColumn) $commands(universal)
    set commands(text) {add clear copy cut dump get getCursor getLength getLineCount getMarkup index insert insertMarkup load lorem mark options paste redo replace save scrollToMark search select selection set setCursor spell tag type undo verse}
    set commands(entry) {insert clear get set}
    set commands(fileChooser) {show get}
    set commands(comboBox) {append}
    set commands(image) {set}
    set commands(box) {prepend baseline}
    set commands(window) {close maximize unmaximize fullscreen unfullscreen minimize iconify present beep center centre defaultSize remove moveToMonitor setFocus}
    set commands(paned) {add set_start_child set_end_child get_start_child get_end_child set_resize_start_child set_resize_end_child}
    set commands(menu) {add}
    set commands(menuItem) {configure cget}
    set commands(menuBar) {configure cget}
    set commands(spinner) {start stop}
    set commands(sourceView) [concat $commands(text) {loadLanguage loadScheme}]
    set commands(progressBar) {pulse}
    set commands(scale) {get set}
    set commands(switch) {get set}
    set commands(button) {clicked}
    set commands(video) {play pause stop seek getDuration getPosition getPlaying}
    set commands(audio) {play pause stop seek getDuration getPosition getPlaying}
    set commands(webView) {loadUri loadHtml reload stop goBack goForward addMessageHandler evaluate}
    set commands(notebook) {add addPage removePage set_current_page get_current_page}
    set commands(actionBar) {add addCenter addEnd}
    set commands(grid) {attach}
    set commands(terminal) {spawn feed copy paste selectAll}

    set commands(overlay) {addOverlay}
    set commands(popover) {popup popdown}
    set commands(fileDialog) {open save}
    set commands(columnView) {addColumn setFactory scrollTo getSorter enableSorting}
    set commands(canvas) {create find move itemconfigure itemcget bind delete addtag dtag gettags coords raise lower print gradient image pattern save dump load group}
    set commands(treeExpander) {setRow}
    set commands(listView) {setFactory scrollTo}
    set commands(scale) {get set addMark}
    set commands(progressBar) {}
    set commands(gridView) {setFactory scrollTo}
    set commands(centerBox) {set_start_widget set_center_widget set_end_widget get_start_widget get_center_widget get_end_widget}
    set commands(dropDown) {configure cget get_selected_string get}
    set commands(glArea) {queue_render make_current get_error set_error}
    set commands(editableLabel) {configure cget}
    set commands(emojiChooser) {popup popdown}
    set commands(shortcutsWindow) $commands(window)
    set commands(aboutDialog) $commands(window)

    set commands(listStore) {get append clear count destroy}
    set commands(selectionModel) {getSelection getSelectedData setSelection destroy}
    set commands(printOperation) {run configure cget pointer destroy}


    variable subCommands
    set subCommands(text,tag) {add apply clear cget configure create delete get names remove cmds options}
    set subCommands(text,mark) {create delete getIndex move cmds options}
    set subCommands(text,spell) {check init suggest lang underline}
    set subCommands(sourceView,spell) {check init suggest lang underline}
    set subCommands(canvas,gradient) {create}
    set subCommands(canvas,image) {create}
    set subCommands(canvas,pattern) {create}
    set options(treeExpander) { -child {special child widget} -listRow {property list-row object} }
    set options(selectionModel) { 
        -onSelectionChanged {signal selection-changed {uint uint}} 
        -changed {signal selection-changed {uint uint}} 
    }
    set options(listItem) { -child {property child object} -selectable {property selectable bool} -activatable {property activatable bool} }
    set commands(listItem) {add}
}
// --- End of Module ---

