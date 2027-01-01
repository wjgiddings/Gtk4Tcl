# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

#REF: Gtk4Tcl_Config.tcl
namespace eval gcl {
    # --- Metadata ---
    variable LIBRARY_VERSION "1.2.4"
    variable assetsPath
    dict set assetsPath pictures [file join [file dirname [info script]] .. demos assets]

    # --- Constants & Maps ---
    variable policy_map
    dict set policy_map always 0; dict set policy_map automatic 1; dict set policy_map never 2; dict set policy_map external 3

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

    # --- Documentation Descriptions ---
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
        global,registerAction "Registers a named GAction on a window and binds a Tcl callback script to it. The action is addressable as win.<name> in menus and keyboard shortcuts."
        global,bindShortcut "Binds a keyboard shortcut (e.g. <Control>s) to a registered GAction."
        global,showShortcutsDialog "Shows an auto-generated keyboard shortcuts dialog."
        global,log "Configures or queries global logging and message suppression options."
        global,screenshot "Captures a widget screenshot and returns a file path, base64 data, or GdkTexture pointer."
        global,unref "Explicitly decrements the reference count of a GObject (e.g. GdkTexture) to free its memory."
        global,register_uri_scheme "Registers an in-process custom URI scheme handler (e.g. 'app://') with WebKit, allowing Tcl to serve local assets without CORS restrictions. The callback receives the request pointer and returns a two-element list: [list mime_type payload]."
        global,uri_scheme_request_get_uri "Returns the full URI of a WebKitURISchemeRequest."
        global,uri_scheme_request_get_path "Returns the path component of a WebKitURISchemeRequest."
        global,uri_scheme_request_get_scheme "Returns the scheme name of a WebKitURISchemeRequest."
        global,uri_scheme_request_get_web_view "Returns the webView pointer associated with a WebKitURISchemeRequest."
        global,uri_scheme_request_finish "Finishes a WebKitURISchemeRequest with a mime-type string and data payload."
        
        colorDialog "A high-level dialog for picking colors, supporting various color spaces and alpha transparency."
        colorDialog,-withAlpha "Whether the color dialog supports alpha (transparency) selection."
        colorDialog,-title "The title of the color selection dialog."
        colorDialog,-modal "Whether the color selection dialog is modal."
        colorDialogButton "A button that displays the current color and opens a GtkColorDialog when clicked."
        colorDialogButton,-dialog "The GtkColorDialog object associated with this button."
        colorDialogButton,-rgba "The current color in RGBA format."
        
        fixed "A layout container widget that allows placing and moving child widgets at absolute coordinates."
        fixed,put "Places a child widget at the specified absolute x and y coordinates."
        fixed,move "Moves an existing child widget to new absolute x and y coordinates."
        fixed,remove "Removes a child widget from the layout container."
        stackSidebar "A widget that displays a sidebar with buttons to select active pages of a associated GtkStack."
        stackSidebar,-stack "The GtkStack widget associated with this sidebar."
        scrollbar "A scrollbar widget that can be used to control scrollable viewports or adjust values."
        scrollbar,-orientation "The orientation of the scrollbar (horizontal or vertical)."
        scrollbar,-adjustment "The adjustment object mapping the scrollbar range."
        viewport "A viewport container widget that provides a scrollable view window for widgets without native scrolling."
        viewport,-child "The child widget contained within the viewport."
        viewport,-hadjustment "The horizontal adjustment object."
        viewport,-vadjustment "The vertical adjustment object."
        viewport,-scroll-to-focus "Whether the viewport should automatically scroll to focused child widgets."
        shortcutLabel "A display widget that formats and displays keyboard accelerators."
        shortcutLabel,-accelerator "The accelerator keys sequence string (e.g. '<Control><Alt>t')."
        shortcutLabel,-disabledText "The text displayed when the shortcut is disabled."
        windowControls "A widget that displays the standard window decoration close/minimize/maximize buttons."
        windowControls,-decoration "The CSD button decoration layout string."
        windowControls,-empty "Whether the controls are hidden/empty."
        windowHandle "A drag-handle container widget that allows users to move top-level windows."
        windowHandle,-child "The child widget inside the drag window handle."
        fontDialog "A modern dialog object for selecting system fonts."
        fontDialog,-title "The title of the font selection dialog."
        fontDialog,-modal "Whether the font dialog is modal."
        fontDialog,-language "The language tag for font filtering and preview."
        fontDialog,-filter "Custom font filter object."
        fontDialogButton "A button that displays the selected font and opens a GtkFontDialog when clicked."
        fontDialogButton,-dialog "The GtkFontDialog object associated with this button."
        fontDialogButton,-font "The current selected font description string."
        fontDialogButton,-fontDesc "The current selected font description string or pointer."
        fontDialogButton,-features "The OpenType layout features specification string."
        fontDialogButton,-fontFeatures "The OpenType layout features specification string."
        fontDialogButton,-language "The language tag for font filtering and preview."
        fontDialogButton,-useFont "Whether to style the button text with the selected font."
        fontDialogButton,-useSize "Whether to scale the button text with the selected font size."
        fontDialogButton,-onChanged "Callback script executed when the font is changed."
        mediaControls "A playback control overlay panel for controlling media streams."
        mediaControls,-mediaStream "The GtkMediaStream object associated with the controls."
        lockButton "A button that handles policy locks and permission states."
        lockButton,-permission "The GPermission object associated with the lock button."
        graphicsOffload "A performance container widget that offloads rendering of its child to a hardware compositor overlay."
        graphicsOffload,-child "The child widget to offload."
        graphicsOffload,-enabled "Whether hardware offloading is enabled."

        universal,add "Adds a child widget to this container."
        menu,add "Adds an item or submenu to the menu. Use -type section to group items and automatically render separator lines."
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
        universal,addCssClass "Adds a CSS class to the widget. Alias for add_css_class."
        universal,remove_css_class "Removes a CSS class from the widget."
        universal,removeCssClass "Removes a CSS class from the widget. Alias for remove_css_class."
        universal,signalConnect "Connects a GTK signal to a Tcl callback. Alias for signal_connect."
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
        common,-tooltip "Tooltip text (Pango markup supported)."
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
        common,-width "The preferred or default width of the widget in pixels."
        common,-height "The preferred or default height of the widget in pixels."
        common,-defaultWidth "The default or requested width of the widget in pixels. Synonym for -width."
        common,-defaultHeight "The default or requested height of the widget in pixels. Synonym for -height."
        common,-widthGroup "Name of the horizontal size group for width synchronization across widgets."
        common,-heightGroup "Name of the vertical size group for height synchronization across widgets."
        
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
        webView,-backgroundColor "The background color of the webView, supporting hex, rgb/rgba strings (e.g. 'rgba(0,0,0,0)' for transparency or '#0d1117' for dark mode to eliminate white flash on navigation). Uses a reusable GdkRGBA buffer internally."
        webView,-developerExtras "Whether developer extras and web inspector tools are enabled (bool)."
        webView,-onConsoleMessage "Callback invoked when a JavaScript console message or runtime error occurs.\nArguments received: level (log|warn|error|info|debug), message, line, source."
        webView,loadUri "Loads a specific URI into the webView."
        webView,loadHtml "Loads HTML content into the webView."
        webView,reload "Reloads the current page."
        webView,stop "Stops loading the current page."
        webView,goBack "Navigates back in the history."
        webView,goForward "Navigates forward in the history."
        webView,addMessageHandler "Registers a Tcl callback for a WebKit user message handler (Javascript to Tcl)."
        webView,evaluate "Executes Javascript code in the context of the webView (fire-and-forget)."
        webView,evaluateWithResult "Evaluates JavaScript code in the webView and retrieves the result string. When invoked without a callback, evaluates synchronously and returns the string result. When invoked with a callback script, evaluates asynchronously and dispatches the result to the callback."
        webView,inspect "Opens and presents the WebKit Web Inspector developer tools for the webView."
        webView,showInspector "Alias for inspect. Displays the WebKit Web Inspector."
        webView,closeInspector "Closes the WebKit Web Inspector."
        webView,setBackgroundColor "Sets the background color of the webView using a CSS/GdkRGBA color string (reuses an internal GdkRGBA buffer to avoid per-call malloc/free)."
        webView,getBackgroundColor "Returns the current background color of the webView as an rgba string."
        webView,-onLoadChanged "Callback executed when the page load status changes.\nSubstitutions: %W (widget), %w (window), %v (status: 0:started, 1:redirected, 2:committed, 3:finished).\nFast-path: callbacks without % tokens connect directly to load-changed via gtk_ffi::signal_connect."
        webView,-onContextMenu "Callback executed when a context menu is about to be shown.\nSubstitutions: %W (widget), %0 (menu), %1 (event), %2 (hit_test)."

        picture "A widget that displays a single image."
        picture,-file "Path to the image file to load."
        picture,-keepAspectRatio "Whether to preserve the image aspect ratio when resizing."
        picture,-canShrink "Whether the picture can be made smaller than its natural size."
        picture,-contentFit "Sets how the content is fit to the widget (0: fill, 1: contain, 2: cover, 3: scale-down, 4: none)."
        picture,-paintable "The GdkPaintable object (e.g. GdkTexture pointer) to display."
        
        searchEntry "A text entry widget designed for searching."
        searchEntry,-onSearchChanged "Callback executed when the search text changes.\nSubstitutions: %W (widget), %w (window), %v (text), %d (data)."
        searchEntry,-onActivate "Callback executed when the Enter key is pressed.\nSubstitutions: %W (widget), %w (window), %d (data)."
        searchEntry,-placeholder "Placeholder text to display when the search entry is empty."
        searchEntry,-onChanged "Callback script executed when the search text changes.\nSubstitutions: %W (widget), %w (window), %v (text), %d (data)."
        searchEntry,-variable "Tcl variable to bind to the search entry's text content."
        
        passwordEntry "A text entry widget designed for password input."
        passwordEntry,-showPeekIcon "Whether to show an icon that toggles password visibility."
        passwordEntry,-peek "Whether to show an icon that toggles password visibility. Alias for -showPeekIcon."
        passwordEntry,-icon "Whether to show an icon that toggles password visibility. Alias for -showPeekIcon."
        passwordEntry,-onActivate "Callback executed when the Enter key is pressed.\nSubstitutions: %W (widget), %w (window), %d (data)."
        passwordEntry,-onChanged "Callback script executed when the password text changes.\nSubstitutions: %W (widget), %w (window), %v (text), %d (data)."
        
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
        fileDialog,-action "The action to perform (open|save|selectFolder)."
        fileDialog,-parent "The parent window for the file dialog."
        
        sourceView "A code editor widget with syntax highlighting."
        sourceView,-showLineNumbers "Whether to display line numbers."
        sourceView,-showLineMarks "Whether to display line marks (folding, bookmarks)."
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
        sourceView,-spaceDraw "Whether to enable visual drawing/rendering of whitespace characters."
        sourceView,spaceDrawer "Controls visual rendering of whitespace characters (e.g., spaces, tabs, newlines)."
        sourceView,spaceDrawer,enable "Enables (1) or disables (0) the space drawer matrix."
        sourceView,spaceDrawer,set "Sets which whitespace types to draw at specific locations. Args: locations types"
        
        sourceMap "A visual overview map widget for a GtkSourceView."
        sourceMap,-view "The GtkSourceView widget that this map displays an overview of."
        
        sourceView,gutter "Access or manage gutter renderers for the left or right side gutter. Args: ?left|right? ?get|insert|remove|reorder? ..."
        sourceView,gutter,insert "Insert a gutter renderer. Supports creating renderers inline or inserting pre-created ones.<br/>Syntax:<br/>1. Create inline: <code>$view gutter [left|right] insert [text|pixbuf] ?priority? ?options?</code> (returns the created renderer command name)<br/>2. Insert pre-created: <code>$view gutter [left|right] insert $renderer_cmd ?priority?</code>"
        sourceView,gutter,remove "Remove a gutter renderer. Args: renderer"
        sourceView,gutter,reorder "Reorder a gutter renderer to a new priority. Args: renderer priority"
        sourceView,gutter,get "Retrieves the GtkSourceGutter object for the specified side (left or right). Args: ?side?"
        sourceView,search,settings "Returns the GtkSourceSearchSettings object associated with the view."
        sourceView,search,context "Returns the GtkSourceSearchContext object associated with the view."
        sourceView,search,configure "Configures option values on the search settings object."
        sourceView,search,cget "Queries option values from the search settings object."
        sourceView,search,forward "Performs a forward search from the specified start index. Args: start ?matchStartVar? ?matchEndVar? ?hasWrappedVar?"
        sourceView,search,backward "Performs a backward search from the specified start index. Args: start ?matchStartVar? ?matchEndVar? ?hasWrappedVar?"
        sourceView,search,replace "Replaces the currently matched text in the search context. Args: replacementText"
        sourceView,search,replace_all "Replaces all matched occurrences of the search query in the view. Args: replacementText"
        sourceView,search,count "Returns the total number of search matches found in the document."
        sourceView,search,position "Returns the 1-based index position of the current search match."
        sourceView,erase "Deletes a range of text from the buffer (alias for text,erase). Args: start end"

        gutterRendererPixbuf "A gutter renderer that displays an icon or pixbuf per line."
        gutterRendererPixbuf,-iconName "The named icon to display in the gutter (e.g. 'bookmark-new-symbolic')."
        gutterRendererPixbuf,-xpad "Horizontal padding around the icon."
        gutterRendererPixbuf,-ypad "Vertical padding around the icon."
        gutterRendererPixbuf,-xalign "Horizontal alignment of the icon within the cell (0.0-1.0)."
        gutterRendererPixbuf,-yalign "Vertical alignment of the icon within the cell (0.0-1.0)."
        gutterRendererPixbuf,-alignmentMode "Alignment mode: cell, first, or last."
        gutterRendererPixbuf,-onQueryData "Script called per visible line to update the icon. Substitutions: %R=renderer %L=line_number."

        gutterRendererText "A gutter renderer that displays text or Pango markup per line."
        gutterRendererText,-text "Plain text string to display in the gutter."
        gutterRendererText,-markup "Pango markup string to display in the gutter."
        gutterRendererText,-xpad "Horizontal padding around the text."
        gutterRendererText,-ypad "Vertical padding around the text."
        gutterRendererText,-xalign "Horizontal alignment of the text within the cell (0.0-1.0)."
        gutterRendererText,-yalign "Vertical alignment of the text within the cell (0.0-1.0)."
        gutterRendererText,-alignmentMode "Alignment mode: cell, first, or last."
        gutterRendererText,-onQueryData "Script called per visible line to update the text. Substitutions: %R=renderer %L=line_number."
        
        sourceSearchSettings "Search settings for GtkSourceView."
        sourceSearchSettings,-searchText "The text to search for."
        sourceSearchSettings,-caseSensitive "Whether search is case-sensitive."
        sourceSearchSettings,-atWordBoundaries "Whether search matches only whole words."
        sourceSearchSettings,-wrapAround "Whether search wraps around the buffer."
        sourceSearchSettings,-regexEnabled "Whether search pattern is interpreted as a regular expression."
        
        sourceSearchContext "Search context linking a GtkSourceBuffer and GtkSourceSearchSettings."
        sourceSearchContext,-buffer "The GtkSourceBuffer to search in."
        sourceSearchContext,-settings "The GtkSourceSearchSettings to use."
        sourceSearchContext,-highlight "Whether to highlight search occurrences in the view."
        sourceSearchContext,forward "Performs a forward search on the context. Args: start ?matchStartVar? ?matchEndVar? ?hasWrappedVar?"
        sourceSearchContext,backward "Performs a backward search on the context. Args: start ?matchStartVar? ?matchEndVar? ?hasWrappedVar?"
        sourceSearchContext,replace "Replaces the current search match in the context. Args: replacementText"
        sourceSearchContext,replace_all "Replaces all occurrences in the search context. Args: replacementText"
        sourceSearchContext,getOccurrencesCount "Returns the number of occurrences found in the search context."
        sourceSearchContext,getOccurrencePosition "Returns the position of the occurrence."

        sourceFile "Represents a file loaded into a GtkSourceBuffer."
        sourceFile,-path "The path to the file on disk."
        sourceFile,encoding "Returns the detected character encoding of the loaded file."
        sourceFile,newline "Returns the detected newline type of the loaded file (lf, cr, or crlf)."

        sourceFileLoader "Asynchronously loads a GtkSourceFile into a GtkSourceBuffer."
        sourceFileLoader,-buffer "The GtkSourceView/Buffer command to load into."
        sourceFileLoader,-file "The GtkSourceFile command object containing the file details."
        sourceFileLoader,load "Triggers the async load operation. Args: -onCompleted script"

        sourceFileSaver "Asynchronously saves a GtkSourceBuffer to a GtkSourceFile."
        sourceFileSaver,-buffer "The GtkSourceView/Buffer command to save."
        sourceFileSaver,-file "The GtkSourceFile command object to save to."
        sourceFileSaver,-encoding "Pointer to GtkSourceEncoding to use (or empty/0 for default)."
        sourceFileSaver,-newlineType "Newline type: 0 (LF), 1 (CR), 2 (CRLF)."
        sourceFileSaver,-flags "Save flags."
        sourceFileSaver,save "Triggers the async save operation. Args: -onCompleted script"
        
        global,builder "Loads UI definitions from GtkBuilder XML strings or files."
        builder,-xml "A string containing the GtkBuilder XML definition."
        builder,-file "Path to a .ui file containing the GtkBuilder definition."
        builder,-expose "If set, IDs in the XML are automatically exposed as Tcl commands in the global namespace."
        builder,-connectSignals "If set, signal handlers in the XML are automatically connected to Tcl procedures of the same name."
        fileDialog,open "Opens the file selection dialog. Options: -parent, -callback."
        fileDialog,save "Opens the file save dialog. Options: -parent, -callback."
        fileDialog,selectFolder "Opens the folder selection dialog. Options: -parent, -callback."
        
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
        common,-widthGroup "Name of the horizontal size group for width synchronization across widgets."
        common,-heightGroup "Name of the vertical size group for height synchronization across widgets."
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
        common,-useMarkdown "Whether the widget interprets Markdown syntax for rich text display."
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
        common,-onButtonPress "Callback executed when a mouse button is pressed on the widget.\nSubstitutions: %W (widget), %x (x position), %y (y position), %w (width), %H (height), %b (button), %d (data)."
        common,-onButtonRelease "Callback executed when a mouse button is released on the widget.\nSubstitutions: %W (widget), %x (x position), %y (y position), %w (width), %H (height), %b (button), %d (data)."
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
        window,-title "The title of the window."
        window,-x "The default horizontal position of the window."
        window,-y "The default vertical position of the window."
        window,-width "The default/initial width of the window."
        window,-height "The default/initial height of the window."
        window,-defaultWidth "The default/initial width of the window. Synonym for -width."
        window,-defaultHeight "The default/initial height of the window. Synonym for -height."
        window,-defaultSize "Initial size of the window as a list {width height}."
        window,-resizable "Whether the window is resizable by the user (0 or 1)."
        window,-modal "Whether the window is modal (0 or 1)."
        window,-decorated "Whether the window has standard window decorations (border, titlebar) (0 or 1)."
        window,-maximized "Whether the window is maximized initially (0 or 1)."
        window,-fullscreen "Whether the window is fullscreen initially (0 or 1)."
        window,-transient "The transient parent window for this window."
        window,-destroyWithParent "Whether to destroy this window when its parent is destroyed."
        window,-onRealize "Callback script executed when the window is realized.\nSubstitutions: %W (widget), %w (window)."
        window,-onMap "Callback script executed when the window is mapped/shown.\nSubstitutions: %W (widget), %w (window)."
        window,-onUnmap "Callback script executed when the window is unmapped/hidden.\nSubstitutions: %W (widget), %w (window)."
        window,-child "The child widget contained in the window."
        window,-geometry "The initial geometry of the window in standard format."
        window,-setSize "Sets the size of the window. Args: {width height}."
        window,-monitor "The monitor number on which to place the window."
        window,-titlebar "The custom widget to use as the window title bar."
        window,-useHeaderBar "Whether to use a custom header bar instead of default window title bar."
        window,-headerBar "A gcl::headerBar object to be used as the window's custom title bar (Client-Side Decorations)."
        window,-onDestroy "Callback executed when the window is destroyed.\nSubstitutions: %W (widget), %w (window)."
        window,-onClose "Callback executed when the window close request is issued.\nSubstitutions: %W (widget), %w (window)."
        window,-onDelete "Alias for -onClose.\nSubstitutions: %W (widget), %w (window)."
        window,-onShow "Alias for -onMap.\nSubstitutions: %W (widget), %w (window)."
        window,-hasToplevelFocus "Read-only. Whether the window currently has the keyboard focus."
        window,-screen "The GdkDisplay object associated with the window."
        window,-deletable "Whether the window can be closed by the user."
        window,-iconName "The name of the themed icon to use for the window."
        window,-hideOnClose "Whether to hide the window instead of destroying it when closed."
        window,-handleMenubarAccel "Whether the window handles F10 to activate the menubar."
        window,-focusVisible "Whether the focus rectangle is currently visible."
        
        button "A simple push-button widget that emits a signal when clicked."
        button,-text "The text label to display on the button. Alias for -label."
        button,-label "The text label to display on the button."
        button,-onClicked "The Tcl script to execute when the button is pressed.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        button,-iconName "The name of a themed icon to display on the button."
        button,-align "Horizontal alignment of the button content (0: start, 1: end, 2: center, 3: fill)."
        button,-useUnderline "Whether to use an underscore in the text as a mnemonic."
        button,-hasFrame "Whether the button has a visible border or frame (0 or 1)."
        button,-canShrink "Whether the button can be shrunk smaller than its natural size."
        button,-child "The widget to display inside the button."
        
        checkButton "A check button widget (toggle)."
        checkButton,-text "The text label to display next to the check button. Alias for -label."
        checkButton,-label "The text label to display next to the check button."
        checkButton,-variable "Tcl variable to bind to the check button's checked state."
        checkButton,-onValue "The value to set the bind variable to when the button is checked. Defaults to 1."
        checkButton,-active "Whether the button is checked (1 or 0)."
        checkButton,-useMarkup "Whether the label text contains Pango markup."
        checkButton,-useUnderline "Whether to use an underscore in the label as a mnemonic."
        checkButton,-inconsistent "Whether the check button is in an inconsistent (tri-state) mode."
        checkButton,-drawIndicator "Whether to display the check box or radio indicator icon."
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
        checkButton,-onButtonPress "Callback executed when a mouse button is pressed.\nSubstitutions: %W (widget), %x (x position), %y (y position), %w (width), %H (height), %b (button), %d (data)."
        checkButton,-onButtonRelease "Callback executed when a mouse button is released.\nSubstitutions: %W (widget), %x (x position), %y (y position), %w (width), %H (height), %b (button), %d (data)."
        checkButton,-onPopupMenu "Callback executed when the context menu is requested.\nSubstitutions: %W (widget), %w (window), %d (data)."
        checkButton,-data "User-defined data associated with the widget."
        
        toggleButton "A button that maintains an 'ON' or 'OFF' state (checked/unchecked)."
        toggleButton,-text "The text label to display on the toggle button. Alias for -label."
        toggleButton,-variable "Tcl variable to bind to the toggle button's toggled state."
        toggleButton,-value "The current state value (0 or 1) of the toggle button."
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
        menuButton,-model "The menu model (gcl::menu) containing the options for the menu button."
        menuButton,-hasFrame "Whether the button has a visible border or frame (0 or 1)."
        
        label "A widget that displays a limited amount of read-only text."
        label,-text "The text of the label. Alias for -label."
        label,-label "The text of the label."
        label,-variable "Tcl variable to bind to the label's text."
        label,-wrapMode "The wrap mode (none, char, word, word-char) if line wrapping is enabled."
        label,-useUnderline "Whether to use underlines in the label for mnemonics."
        label,-mnemonicWidget "The widget that should be focused when the mnemonic is activated."
        label,-justify "The alignment of the lines in the text of the label (left, right, center)."
        label,-wrap "Whether the text in the label should wrap if it exceeds the widget width."
        label,-align "The horizontal alignment of the text (left, right, center)."
        label,-useMarkup "Whether the label should interpret Pango markup tags."
        label,-useMarkdown "Whether the label interprets and renders Markdown syntax (headings, bold, italic, inline code, and tables). When enabled, markdown tables are rendered using Unicode box-drawing characters in a monospace font. Use with the 'set' subcommand or -text option. (0 or 1)"
        label,-selectable "Whether the user can select and copy the label text."
        label,-ellipsize "Where to ellipsize the text if it is too long (0: none, 1: start, 2: middle, 3: end)."
        label,-maxWidthChars "The desired maximum width of the label, in characters."
        label,-lines "The number of lines to which an ellipsized, wrapping label should be limited."
        label,-xalign "The horizontal alignment of the label text (0.0 to 1.0)."
        label,-yalign "The vertical alignment of the label text (0.0 to 1.0)."
        label,-markup "Sets the label text from a Pango markup string."
        label,-angle "Specifies the clockwise rotation angle of the label in degrees."
        
        entry "A single-line text entry widget."
        entry,-text "The text value contained in the entry. Alias for -value."
        entry,-placeholder "Placeholder text to display when the entry is empty."
        entry,-onActivate "Callback script executed when the user presses Enter in the entry.\nSubstitutions: %W (widget), %w (window), %d (data)."
        entry,-editable "Whether the entry content can be edited by the user."
        entry,-variable "Tcl variable to bind to the entry's text content."
        entry,-onChanged "Callback script executed when the text inside the entry changes.\nSubstitutions: %W (widget), %w (window), %v (text), %d (data)."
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
        comboBox,-onChanged "Callback script executed when the active item in the combo box changes.\nSubstitutions: %W (widget), %w (window), %d (data)."
        comboBox,-variable "Tcl variable to bind to the combo box's active item index."
        dropDown "A modern selection widget that displays a list of items in a popover (GTK4 replacement for ComboBox)."
        dropDown,-selected "The index of the currently selected item."
        dropDown,-enableSearch "Whether to show a search entry in the popover."
        dropDown,-onChanged "Callback executed when the selection changes.\nSubstitutions: %W (widget), %w (window), %v (selected index), %s (selected item string), %d (data)."
        dropDown,-model "The list model containing the options for the drop-down."
        dropDown,-variable "Tcl variable to bind to the drop-down's selected item index."
        
        actionButton "A split-action button linked to a popover dropdown action selector."
        actionButton,-actionMap "Tcl dictionary mapping action keys to label, icon, tooltip, and action script."
        actionButton,-selected "The key of the currently selected active action."
        actionButton,-styleClass "CSS class(es) added to the root container box."
        actionButton,-cssClasses "CSS classes applied to the root container box."
        actionButton,-buttonStyleClass "CSS class(es) applied to the primary action button."
        actionButton,-dropdownStyleClass "CSS class(es) applied to the dropdown menu button."
        actionButton,-dropdownHasFrame "Whether the dropdown menu button has a visible border or frame (0 or 1, default: 0)."
        actionButton,-spacing "Horizontal spacing in pixels between the action button and dropdown button (default: 1)."
        actionButton,-popoverStyleClass "CSS class(es) applied to the popover contents container."
        actionButton,-flat "Convenience flag to automatically apply flat styling to both buttons (0 or 1, default: 0)."
        
        card "A modern card container widget featuring an icon, title, description, and action button."
        card,-title "The title text displayed on the card."
        card,-description "The description text displayed on the card."
        card,-iconName "The named icon displayed at the top of the card."
        card,-iconSize "The pixel size of the card icon."
        card,-iconColor "The CSS color of the card icon."
        card,-buttonLabel "The label text on the card action button."
        card,-buttonBackground "The CSS background color of the card action button."
        card,-buttonColor "The CSS text color of the card action button."
        card,-cardBackground "The CSS background color of the card container."
        card,-cardBorderColor "The CSS border color of the card container."
        card,-titleColor "The CSS text color of the card title."
        card,-descriptionColor "The CSS text color of the card description."
        card,-onClicked "Callback script executed when the card action button is clicked."
        
        preferencesDialog "A standardized, crash-resistant master-detail preferences dialog megawidget implementing Section 10 of the Conze Suite UI Styleguide. Supports declarative schema pages (addPage), custom pages (addCustomPage), automatic dirty/valid button gating, Apply-to-Cancel checkpointing, Restore Defaults, and safe deferred teardown."
        preferencesDialog,-title "The window title of the preferences dialog (default: \"Preferences\")."
        preferencesDialog,-parent "Parent gcl::window handle for transient_for attachment (validated before attaching)."
        preferencesDialog,-transient "Alias for -parent."
        preferencesDialog,-prefs "Initial preferences dictionary snapshot. Missing keys fall back to row defaults."
        preferencesDialog,-defaultWidth "Initial dialog width in pixels (default: 760)."
        preferencesDialog,-defaultHeight "Initial dialog height in pixels (default: 540)."
        preferencesDialog,-onApply "Command prefix invoked as {*}$cmd $workingPrefs when Apply or Save & Close succeeds."
        preferencesDialog,-onCancel "Command prefix invoked as {*}$cmd $originalPrefs when Cancel or Escape is triggered."
        preferencesDialog,-onHelp "Command prefix invoked as {*}$cmd $dlg when Help or F1 is triggered. Hides the Help button if omitted."
        preferencesDialog,-onClose "Command prefix invoked whenever the dialog closes."
        preferencesDialog,-onValidate "Cross-field validator invoked as {*}$cmd $workingPrefs. Return empty, 1, or ok when valid, or an error string."
        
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
        spinButton,-step "The step increment size."
        spinButton,-variable "Tcl variable to synchronize with the spin button value."
        
        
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
        scale,-onValueChanged "Alias for -onChanged."
        scale,-step "The step increment size of the slider."
        
        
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
        aboutDialog,-systemInformation "System information or debug data."
        aboutDialog,-wrapLicense "Whether to wrap the text of the license."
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
        text,-pixelsAboveLines "Number of pixels of blank space to put above paragraphs."
        text,-pixelsBelowLines "Number of pixels of blank space to put below paragraphs."
        text,-pixelsInsideWrap "Number of pixels of blank space to put between wrapped lines."
        text,-monospace "Whether to use a monospace font by default (0 or 1)."
        text,-onChanged "Callback script executed when the text content changes.\nSubstitutions: %W (widget), %w (window), %d (data)."
        text,-useMarkup "Whether to interpret text markup (0 or 1)."
        text,-useMarkdown "Whether to interpret Markdown syntax, automatically formatting headers, bold/italic markup, inline code, and rendering tables using native ColumnView widgets (0 or 1)."
        text,-tabs "A list of custom tab stop coordinates in pixels (e.g. {120 240})."
        text,-extraMenu "A GMenuModel to display as a context menu."
        text,-imModule "The input method (IM) module name to use."
        text,-dynamicMDTable "Toggles table rendering modes: 1 for interactive ColumnView widgets, 0 for lightweight text tables with custom tags (default)."
        text,-text "The raw text content in the text widget. Alias for -value."
        text,-smartQuotes "Enables or disables automatic substitution of straight quotes with typographic quotes."
        text,-smartQuoteStyle "Specifies the quotation mark style (english, german, french, cjk, or custom list)."
        text,-smartQuotesWrapSelection "When 1, typing a quote key wraps highlighted text in quotes."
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
        sourceView,-smartQuotes "Enables or disables automatic substitution of straight quotes with typographic quotes."
        sourceView,-smartQuoteStyle "Specifies the quotation mark style (english, german, french, cjk, or custom list)."
        sourceView,-smartQuotesWrapSelection "When 1, typing a quote key wraps highlighted text in quotes."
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
        text,tag,add "tagName startIndex endIndex - Applies a single tag to a text range. Tracked in undo/redo history."
        text,tag,apply "startIndex endIndex tagList - Applies a list of tags to a specified text range. Tracked in undo/redo history."
        text,tag,cget "tagName -option - Returns the value of a tag option."
        text,tag,clear "Resets the tag table, removing all tags from the buffer and purged from table."
        text,tag,configure "tagName -option value ... - Configures tag properties."
        text,tag,create "tagName ?options? - Creates a new tag with the given properties."
        text,tag,delete "tagName - Deletes the tag definition and removes it from the buffer."
        text,tag,get "index - Returns a list of tags applied at the specified buffer location."
        text,tag,names "Returns a list of all defined tag names."
        text,tag,remove "tagName startIndex endIndex (or startIndex endIndex tagList) - Removes tags from a specified range. Tracked in undo/redo history."
        text,tag,pointer "Returns the pointer for the specified tag name. Args: name"
        text,mark,create "Creates a named mark at the specified position. Args: name position ?gravity (left|right)?"
        text,mark,delete "Deletes a named mark from the buffer. Args: name"
        text,mark,getIndex "Returns the index position of a named mark. Args: name"
        text,mark,move "Moves a named mark to a new index position. Args: name position"
        text,erase "Deletes a range of text from the buffer. Args: start end"
        text,bufferToWindowCoords "Converts buffer coordinates to window coordinates. Args: location_x location_y"
        text,windowToBufferCoords "Converts window coordinates to buffer coordinates. Args: window_type window_x window_y"
        text,addChild "Embeds a child widget directly into the text stream at the specified index. Args: child_widget index"
        text,addOverlay "Adds a floating overlay widget at the specified coordinates. Args: child_widget x y ?-passThrough 1|0?"
        text,moveOverlay "Moves an existing overlay widget to new coordinates. Args: child_widget x y"
        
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
        dialog,-text "A text message to display in the dialog body."
        dialog,-child "A custom child widget to place in the dialog body (overrides -text)."
        dialog,-buttons "A flat list of {label responseId} pairs defining the dialog buttons. Defaults to a single OK (-5) button. Buttons appear left-to-right."
        dialog,-onResponse "Callback script invoked when any button is clicked or the window is closed. Substitutions: %r (response ID), %W (window), %l (button label)."
        dialog,-defaultResponse "The response ID of the button that should be the default (activated by the Enter key). Defaults to -5 (OK)."
        dialog,-modal "If 1 (default), the call blocks until the dialog is dismissed and returns the integer response ID. If 0, returns the window command immediately."
        
        expander "A container that can hide or show its child by clicking a disclosure arrow."
        expander,-label "The text displayed next to the expander arrow."
        expander,-useUnderline "Whether to use underlines in the expander label for mnemonics."
        expander,-useMarkup "Whether the label text contains Pango XML markup."
        expander,-resizeToplevel "Whether the expander will resize the toplevel widget upon expanding and collapsing."
        expander,-onActivate "Callback executed when the expander is activated.\nSubstitutions: %W (widget), %w (window)."
        expander,-expanded "Whether the expander is currently open."
        expander,-child "The child widget contained within the expander."
        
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
        
        folderChooserButton "A convenience button that launches a selectFolder dialog."
        folderChooserButton,-title "The title of the folder selection dialog."
        folderChooserButton,-label "The text displayed on the button. Automatically updates when a folder is chosen."
        folderChooserButton,-onChanged "Tcl script to evaluate when a new folder is selected. The chosen path is appended as an argument."
        
        fontButton "A button that launches a font selection dialog."
        fontButton,-title "The title of the font selection dialog."
        fontButton,-font "The selected font description string."
        fontButton,-fontName "The selected font description string."
        fontButton,-language "The language tag for font selection and preview."
        fontButton,-features "The OpenType layout features string."
        fontButton,-fontFeatures "The OpenType layout features string."
        fontButton,-previewText "The text displayed in the preview area of the font selection dialog."
        fontButton,-showPreviewEntry "Whether the editable preview text entry is visible."
        fontButton,-useFont "Whether to render button label using the selected font."
        fontButton,-useSize "Whether to render button label using the selected font size."
        fontButton,-modal "Whether the font dialog is modal."
        fontButton,-onFontSet "Callback evaluated when the font is set."
        
        frame "A bin container with a decorative border and optional label."
        frame,-label "The text displayed in the frame's title area."
        frame,-child "The child widget contained within the frame."
        
        grid "A powerful container that arranges children in a flexible 2D grid."
        grid,-rowSpacing "The amount of space between rows in pixels."
        grid,-columnSpacing "The amount of space between columns in pixels."
        grid,-rowHomogeneous "Whether all rows should have the same height."
        grid,-columnHomogeneous "Whether all columns should have the same width."
        grid,-homogeneous "Whether all rows and columns should have the same size."
        grid,-spacing "Sets both row and column spacing of the grid at the same time."
        
        drawingArea "A canvas widget for custom 2D drawing."
        drawingArea,-onDraw "Callback executed when the widget needs to be drawn using Cairo.\nSubstitutions: %W (widget), %w (window), %0 (cairo_t ptr), %1 (width), %2 (height)."
        drawingArea,-actions "Vector drawing actions (Cairo DSL script) evaluated on redraw."
        
        headerBar "A modern title bar replacement that can contain widgets like buttons and search bars."
        headerBar,-showTitleButtons "Whether to show the standard window control buttons (Close, Maximize, Minimize)."
        headerBar,-buttons "Whether to show the standard window control buttons (Close, Maximize, Minimize). Alias for -showTitleButtons."
        headerBar,-title "The title to display in the header bar."
        headerBar,-titleWidget "A custom widget to use for the title area."
        headerBar,-child "A custom widget to use for the title area. Alias for -titleWidget."
        
        infoBar "An inline message area for displaying important information or alerts."
        infoBar,-messageType "The type of message (info, warning, question, error, other), affecting the background color."
        infoBar,-type "The type of message (info, warning, question, error, other), affecting the background color. Alias for -messageType."
        infoBar,-showCloseButton "Whether to show a close button on the info bar."
        infoBar,-child "The child widget contained within the info bar."
        
        linkButton "A button that looks like a hyperlink and opens a URL."
        linkButton,-uri "The URL to open when the button is clicked."
        linkButton,-label "The text label to display on the link button."
        linkButton,-text "The text label to display on the link button."
        listBox "A container that manages a list of rows."
        listBox,-selectionMode "Selection mode (none, single, browse, multiple)."
        listBox,-activateOnSingleClick "Whether to activate rows on a single click."
        listBox,-showSeparators "Whether to draw separators between rows."
        listBox,-onRowActivated "Callback executed when a row is activated.\nSubstitutions: %W (widget), %0 (row pointer)."
        paned "A container with two panes separated by a movable divider."
        
        calendar "A calendar widget for date selection."
        canvas "A high-level, retained-mode drawing surface similar to the Tk canvas."
        canvas,create "Creates a new item on the canvas. Types: line, rect, oval, polygon, text, image, svg, arc, curve, rounded_rect, path."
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
        canvas,-width "The default width of the canvas."
        canvas,-height "The default/initial height of the canvas."
        canvas,-rotate "The rotation angle in degrees relative to the origin."
        canvas,-scale "The scaling factor (number or {sx sy})."
        canvas,-data "The raw SVG string data for 'svg' items."
        canvas,-translate "The translation offset {tx ty} to move the item origin."
        canvas,pattern,create "Creates a new tiling surface pattern from an image or surface."
        canvas,gradient,create "Creates a linear or radial color gradient pattern."
        canvas,image,create "Creates a new image surface from a file or as an empty buffer."
        
        dragSource "An object that allows a widget to be a source for drag-and-drop operations."
        dragSource,-actions "The allowed drag actions (copy, move, link)."
        dragSource,-content "The GdkContentProvider containing the data to be dragged."
        dragSource,-onDragBegin "Callback executed when a drag operation starts.\nSubstitutions: %W (widget), %w (window), %0 (drag object pointer)."
        dragSource,-onDragEnd "Callback executed when a drag operation finishes.\nSubstitutions: %W (widget), %w (window), %0 (drag object pointer), %1 (delete_data boolean)."
        dragSource,-onPrepare "Callback executed to provide data just before the drag starts.\nSubstitutions: %W (widget), %w (window), %0 (x position), %1 (y position)."
        dragSource,attach "Attaches the drag source to a specific widget."

        dropTarget "An object that allows a widget to receive drop operations."
        dropTarget,-actions "The allowed drop actions (copy, move, link)."
        dropTarget,-formats "The GdkContentFormats describing the data types accepted."
        dropTarget,-preload "Whether to preload the data before the 'drop' signal."
        dropTarget,-onDrop "Callback executed when a drop occurs.\nSubstitutions: %W (widget), %w (window), %0 (value pointer), %1 (x position), %2 (y position)."
        dropTarget,-onAccept "Callback executed to determine if a drop is acceptable.\nSubstitutions: %W (widget), %w (window), %0 (drop object pointer)."
        dropTarget,-onEnter "Callback executed when a drag enters the widget.\nSubstitutions: %W (widget), %w (window), %0 (x position), %1 (y position)."
        dropTarget,-onMotion "Callback executed when a drag moves over the widget.\nSubstitutions: %W (widget), %w (window), %0 (x position), %1 (y position)."
        dropTarget,-onLeave "Callback executed when a drag leaves the widget.\nSubstitutions: %W (widget), %w (window)."
        dropTarget,attach "Attaches the drop target to a specific widget."

        dropTargetAsync "An asynchronous drop target for handling complex data transfers."
        dropTargetAsync,-actions "Supported drag actions (copy, move, link)."
        dropTargetAsync,-formats "Supported MIME types for the drop."
        dropTargetAsync,-onDrop "Emitted when a drop operation is performed.\nSubstitutions: %W (widget), %w (window), %0 (drop object pointer), %1 (x position), %2 (y position)."
        dropTargetAsync,-onAccept "Emitted to check if a drop is acceptable.\nSubstitutions: %W (widget), %w (window), %0 (drop object pointer)."
        dropTargetAsync,-onDragEnter "Emitted when the drag enters the widget.\nSubstitutions: %W (widget), %w (window), %0 (drop object pointer), %1 (x position), %2 (y position)."
        dropTargetAsync,-onDragMotion "Emitted when the drag moves within the widget.\nSubstitutions: %W (widget), %w (window), %0 (drop object pointer), %1 (x position), %2 (y position)."
        dropTargetAsync,-onDragLeave "Emitted when the drag leaves the widget.\nSubstitutions: %W (widget), %w (window), %0 (drop object pointer)."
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
        menu,-label "The label for the menu."
        menuBar "A container for top-level menus in a window."
        menuBar,-model "The menu model to populate the menu bar."
        menuItem "An item within a menu or menu bar."
        menuItem,-label "The label for the menu item."
        menuItem,-accel "Keyboard accelerator shortcut (e.g. <Control>q) for the menu item."
        menuItem,-action "The name of the GAction to trigger when the item is activated."
        menuItem,-onRightClick "Callback executed when the menu item is right-clicked.\nSubstitutions: %W (widget), %w (window)."
        menuItem,-tooltip "Sets a custom tooltip attribute. Note: Standard GTK4 menu items do not natively support tooltips; use GtkPopover for menus requiring complex tooltips."
        
        notebook "A tabbed container for organizing content into multiple pages."
        notebook,-scrollable "Whether tabs can be scrolled if they exceed the width."
        notebook,-showTabs "Whether the tab bar is visible."
        notebook,-tabPos "The position of the tabs (top, bottom, left, right)."
        notebook,-showBorder "Whether to draw a border around the notebook."
        notebook,-enablePopup "Whether right-clicking on tabs shows a menu for page selection."
        notebook,-groupName "The name of the group for tab dragging between notebooks."
        notebook,-detachable "Whether dragging tabs outside the notebook will detach them into new windows."
        notebook,-onSwitchPage "Callback script invoked when the active tab changes. Receives the new page index as its argument."
        notebook,add "Adds a child widget as a new tab. Arguments: childWidget ?tabLabel?."
        notebook,addPage "Adds a child widget as a new page with a tab label. Supports optional -markup flag."
        notebook,setTabLabel "Sets the tab label for a page child widget using either a widget command or text (with optional -markup)."
        notebook,removePage "Removes a page from the notebook."
        notebook,set_current_page "Switches to the specified page index."
        notebook,setCurrentPage "Switches to the specified page index. Alias for set_current_page."
        notebook,get_current_page "Returns the current page index."
        notebook,getCurrentPage "Returns the current page index. Alias for get_current_page."
        notebook,get_n_pages "Returns the total number of pages in the notebook."
        notebook,getNPages "Returns the total number of pages in the notebook. Alias for get_n_pages."
        notebook,set_action_widget "Sets a custom action widget to display in the notebook's tab area. Args: ?action_widget? ?location (start|end)?"
        notebook,setActionWidget "Sets a custom action widget to display in the notebook's tab area. Args: ?action_widget? ?location (start|end)? Alias for set_action_widget."
        notebook,get_nth_page "Returns the child widget at the specified index. Args: index"
        notebook,getNthPage "Returns the child widget at the specified index. Args: index. Alias for get_nth_page."
        notebook,tab "Manages notebook tab properties and drag-and-drop operations."
        notebook,tab,detach "Configures whether a specific notebook tab can be detached (dragged out of the notebook). Args: childWidget bool. When set to 1, the page becomes detachable, allowing the user to tear off the tab into a new window or move it between notebooks in the same group."

        
        paned "A container with two panes separated by a user-adjustable divider."
        paned,-orientation "The orientation of the panes (horizontal or vertical)."
        paned,-position "The position of the divider in pixels."
        paned,-proportion "The proportion of the divider position as a fraction of available space (0.0 to 1.0)."
        paned,-wideHandle "Whether the divider handle should be wider for easier grabbing."
        paned,add "Adds a child widget to the pane. The first call adds to the start, the second to the end."
        paned,set_start_child "Sets the widget to be displayed in the first/top pane."
        paned,setStartChild "Sets the widget to be displayed in the first/top pane. Alias for set_start_child."
        paned,set_end_child "Sets the widget to be displayed in the second/bottom pane."
        paned,setEndChild "Sets the widget to be displayed in the second/bottom pane. Alias for set_end_child."
        paned,get_start_child "Returns the widget in the first pane."
        paned,getStartChild "Returns the widget in the first pane. Alias for get_start_child."
        paned,get_end_child "Returns the widget in the second pane."
        paned,getEndChild "Returns the widget in the second pane. Alias for get_end_child."
        paned,set_resize_start_child "Whether the first pane should resize with the container."
        paned,setResizeStartChild "Whether the first pane should resize with the container. Alias for set_resize_start_child."
        paned,set_resize_end_child "Whether the second pane should resize with the container."
        paned,setResizeEndChild "Whether the second pane should resize with the container. Alias for set_resize_end_child."
        
        revealer "A container that animates the visibility of its child."
        revealer,-revealChild "Whether the child is currently revealed."
        revealer,-transitionType "The animation type (none, crossfade, slide_up, etc.)."
        revealer,-transitionDuration "The duration of the transition animation in milliseconds."
        revealer,-child "The child widget contained within the revealer."
        
        scrolledWindow "A container that adds scrollbars to its child if it exceeds the available space."
        scrolledWindow,-hPolicy "Horizontal scrollbar policy (always, automatic, never)."
        scrolledWindow,-vPolicy "Vertical scrollbar policy (always, automatic, never)."
        scrolledWindow,-hscrollbarPolicy "Horizontal scrollbar policy (always, automatic, never). Alias for -hPolicy."
        scrolledWindow,-vscrollbarPolicy "Vertical scrollbar policy (always, automatic, never). Alias for -vPolicy."
        scrolledWindow,-minContentWidth "Minimum width of the scrollable area."
        scrolledWindow,-minContentHeight "Minimum height of the scrollable area."
        scrolledWindow,-maxContentWidth "Maximum width before scrolling begins."
        scrolledWindow,-maxContentHeight "Maximum height before scrolling begins."
        scrolledWindow,-propagateNaturalWidth "Whether to grow horizontally with content."
        scrolledWindow,-propagateNaturalHeight "Whether to grow vertically with content."
        scrolledWindow,-hasFrame "Whether to draw a frame around the contents."
        scrolledWindow,-child "The child widget contained within the scrolled window."
        scrolledWindow,-scrollbar "Alias to configure scrollbar policies (e.g., 'always', 'automatic', 'never')."
        
        searchBar "A container usually placed above a list or grid to provide search functionality."
        searchBar,-searchModeEnabled "Whether the search bar is currently visible and active."
        searchBar,-mode "Whether the search bar is currently visible and active. Alias for -searchModeEnabled."
        searchBar,-enabled "Whether the search bar is currently visible and active. Alias for -searchModeEnabled."
        searchBar,-child "The child widget contained within the search bar."
        
        centerBox "A container that arranges three children (start, center, end) in a strictly centered layout."
        centerBox,-baselinePosition "The alignment of children relative to their baseline (top, center, bottom)."
        centerBox,-position "The alignment of children relative to their baseline (top, center, bottom). Alias for -baselinePosition."
        grid,-baselineRow "The row that determines the baseline for the entire grid."
        centerBox,set_start_widget "Sets the widget to be at the start of the center box."
        centerBox,setStartWidget "Sets the widget to be at the start of the center box. Alias for set_start_widget."
        centerBox,set_center_widget "Sets the widget to be in the center of the center box."
        centerBox,setCenterWidget "Sets the widget to be in the center of the center box. Alias for set_center_widget."
        centerBox,set_end_widget "Sets the widget to be at the end of the center box."
        centerBox,setEndWidget "Sets the widget to be at the end of the center box. Alias for set_end_widget."
        centerBox,get_start_widget "Returns the widget at the start of the center box."
        centerBox,getStartWidget "Returns the widget at the start of the center box. Alias for get_start_widget."
        centerBox,get_center_widget "Returns the widget in the center of the center box."
        centerBox,getCenterWidget "Returns the widget in the center of the center box. Alias for get_center_widget."
        centerBox,get_end_widget "Returns the widget at the end of the center box."
        centerBox,getEndWidget "Returns the widget at the end of the center box. Alias for get_end_widget."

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
        textTag,-tabs "Custom tab stops for text using this tag (e.g. {120 240} list of pixel values)."
        
        glArea "A widget for hardware-accelerated 3D rendering using OpenGL."
        glArea,-onRender "Callback executed when the widget needs to be redrawn.\nSubstitutions: %W (widget), %w (window), %0 (GdkGLContext ptr).\nReturn 1 if handled."
        glArea,-onResize "Callback executed when the widget is resized.\nSubstitutions: %W (widget), %w (window), %0 (width), %1 (height)."
        glArea,-onRealize "Callback script executed when the GL area is realized.\nSubstitutions: %W (widget), %w (window)."
        glArea,-onUnrealize "Callback script executed when the GL area is unrealized.\nSubstitutions: %W (widget), %w (window)."
        glArea,-hasDepthBuffer "Whether to allocate a depth buffer."
        glArea,-hasStencilBuffer "Whether to allocate a stencil buffer."
        glArea,-autoRender "Whether to automatically redraw when the widget is invalidated."
        glArea,queue_render "Schedules a redraw of the widget."
        glArea,queueRender "Schedules a redraw of the widget. Alias for queue_render."
        glArea,make_current "Makes the OpenGL context current for the calling thread."
        glArea,makeCurrent "Makes the OpenGL context current for the calling thread. Alias for make_current."
        glArea,get_error "Returns any error occurred during context creation or rendering."
        glArea,getError "Returns any error occurred during context creation or rendering. Alias for get_error."
        
        emojiChooser "A specialized popover for selecting emojis."
        emojiChooser,-onEmojiPicked "Callback executed when an emoji is selected.\nSubstitutions: %v (emoji string)."
        emojiChooser,-picked "Callback executed when an emoji is selected. Alias for -onEmojiPicked. Substitutions: %v (emoji string)."
        
        shortcutsWindow "A window that displays a searchable list of keyboard shortcuts."
        shortcutsWindow,-sectionName "The name of the section to display initially."
        shortcutsWindow,-viewName "The name of the view to display initially."
        
        shortcutsSection "A section of a shortcuts window, representing a group of related shortcut groups."
        shortcutsSection,-title "The title of the section."
        shortcutsSection,-maxHeight "The maximum height of the section in pages."
        shortcutsSection,-sectionName "The name of the section."
        shortcutsSection,-viewName "The name of the view."
        
        shortcutsGroup "A group of shortcuts within a shortcuts section."
        shortcutsGroup,-title "The title of the group."
        shortcutsGroup,-viewName "The name of the view."
        
        shortcutsShortcut "A single keyboard shortcut entry within a shortcuts group."
        shortcutsShortcut,-accelerator "The keyboard shortcut accelerator specification (e.g. <Control>q)."
        shortcutsShortcut,-title "The human-readable description of the shortcut."
        shortcutsShortcut,-actionName "The GAction name triggered by the shortcut."
        shortcutsShortcut,-shortcutType "The type of shortcut (accelerator, gesture, etc.)."
        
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
        dropDown,getSelectedString "Returns the string value of the currently selected item. Alias for get_selected_string."
        dropDown,get "Returns the string value of the currently selected item. Alias for get_selected_string."
        actionButton,execute "Programmatically executes the currently selected action script."
        actionButton,component "Access internal child component widgets: root, actionBtn, dropdownBtn, popover, popoverBox."
        emojiChooser,popup "Displays the emoji chooser popover."
        emojiChooser,popdown "Hides the emoji chooser popover."
        entry,get "Returns the current text content of the entry."
        entry,set "Sets or replaces the entry's text value."
        glArea,set_error "Sets an error state on the GL area (used in render callbacks)."
        glArea,setError "Sets an error state on the GL area (used in render callbacks). Alias for set_error."
        grid,attach "Adds a child widget to the grid. Arguments: widget column row ?width? ?height?"
        gridView,scrollTo "Scrolls the view to a specific item index."
        progressBar,pulse "Indicates that some progress is being made, but the length of the task is unknown."
        scale,get "Returns the current numeric value of the scale."
        scale,set "Sets the numeric value of the scale."
        scale,addMark "Adds a markup/tick mark to the scale widget at the specified value. Args: value ?position (top|bottom|left|right)? ?markup?"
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
        global,selectionModel "Wraps a data model (like a listStore or tree) to manage single or multi-selection state."
        global,stringSorter "A native C-level sorter for efficiently ordering large lists by string properties."
        global,apply_global_css "Applies CSS styling globally to the entire GTK display."
        global,buildMenuModel "Constructs a GMenu model hierarchically from a Tcl dictionary."
        global,alert "Displays a modern modal alert dialog (Gtk4.10+)."
        global,message_dialog "Displays a modal GTK message dialog."
        global,customFilter "Creates a custom filter using a Tcl callback."
        global,customSorter "Creates a custom sorter using a Tcl callback."
        global,multiSorter "Creates a multi sorter that combines multiple sorters."
        global,numericSorter "Creates a numeric sorter for a specific column index."
        global,singleSelection "Wraps a list model to manage single selection state."
        global,multiSelection "Wraps a list model to manage multiple selection state."
        global,noSelection "Wraps a list model to disable selection."
        global,stringList "Creates a native string list from a Tcl list of strings."
        global,listStore "Creates a list store data model."
        global,sortListModel "Wraps a list model to sort items dynamically."
        global,filterListModel "Wraps a list model to filter items dynamically."
        global,nativeStringSorter "Creates a native string sorter using GtkStringObject properties."
        global,x11_move "Moves the native X11 window associated with a widget to screen coordinates."
        global,bind "Binds a Tcl list variable to a container widget for dynamic list-view updates."
        global,lint "Performs a pre-flight check of system libraries, project structure, and script syntax."
        global,defineCustomWidget "Defines a custom Cairo-based vector drawing widget class."
        global,defineOOWidget "Defines a custom object-oriented megawidget class utilizing TclOO."
        global,keyFile "Creates a GLib KeyFile object for reading/writing INI files."
        global,timer "Creates a GLib Timer object for measuring time intervals."
        global,print_operation "Creates a GtkPrintOperation object for printing and previewing."
        global,svg_fromLatex "Generates a raw SVG string from a LaTeX mathematical expression."
        global,svg_fromPdf "Generates a raw SVG string from a page of a PDF document."
        global,svg_fromEps "Generates a raw SVG string from an EPS vector graphics file."
        global,svg_fromDot "Generates a raw SVG string from a Graphviz DOT diagram."
        timer,start "Starts or resumes the monotonic timer."
        timer,stop "Pauses/stops the monotonic timer."
        timer,continue "Resumes the stopped monotonic timer."
        timer,elapsed "Returns the elapsed duration in seconds as a double."
        timer,destroy "Frees all native GLib GTimer resources and destroys the command."
        timer,class "Returns the class identifier 'timer'."
        timer,pointer "Returns the raw C pointer of the underlying GLib GTimer object."
        global,print_operation "Creates a GtkPrintOperation object for printing and previewing."
        text,-buffer "The GtkTextBuffer object to display."
        text,dump "Returns a serialized Tcl list representing the full state of the text buffer (segments and tags)."
        text,load "Restores the text buffer state from a serialized list produced by dump."
        text,save "Saves the text content to a file. Options: -format (text|markup|tcl)."
        text,lorem "Inserts a block of 'Lorem Ipsum' placeholder text."
        text,verse "Inserts a sample verse (Tcl poem)."
        text,spell "Provides access to spellchecking subcommands (check, init, suggest, lang)."
        text,tag "Provides access to text tag subcommands (add, apply, configure, etc.)."
        text,mark "Provides access to text mark subcommands (create, delete, move, etc.)."
        text,insertMarkup "Inserts Pango markup into the text buffer at the specified position."
        text,insertImage "Inserts an image into the text buffer at the specified position."
        text,insertLatex "Inserts a rendered LaTeX equation into the text buffer at the specified position."
        text,insertDot "Inserts a rendered Graphviz DOT graph into the text buffer at the specified position."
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
        text,undo "Reverses the last text operation or rich text formatting change (tag application/removal)."
        text,redo "Re-applies the last undone text operation or rich text formatting change."
        treeExpander,-child "The child widget display inside the tree expander."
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
        


        tree "A high-level megawidget for managing dynamic hierarchical/tree data models."
        tree,-onChanged "Callback script executed when the tree structure or node data changes.\nSubstitutions: %W (widget), %w (window), %d (data)."
        tree,-onSelected "Callback script executed when a node is selected.\nSubstitutions: %W (widget), %w (window), %v (selected data or path), %d (data)."
        tree,-autoexpand "Whether to automatically expand newly added parent/child nodes (0 or 1)."
        tree,add "Adds a root or child node to the tree. Options: <b>-under</b> path, <b>-before</b> index, <b>-after</b> index."
        tree,remove "Removes a node at the specified path, or the currently selected node if no path is given."
        tree,set "Updates the data of a node at the specified path in-place."
        tree,get "Retrieves the data dict/list of a node at the specified path."
        tree,load "Loads a nested Tcl list structure to populate the tree model."
        tree,move "Moves a node from a source path to a destination index under a target parent node."
        tree,dndRow "Initializes drag-and-drop row mappings for internal tree drag-and-drop actions."
        tree,model "Returns the underlying GtkSingleSelection pointer representing the selection model."
        tree,attach "Attaches this tree's model to a view widget command (e.g. columnView or listView)."
        tree,prompt "Prompts the user with a modal dialog to add or edit a tree node. Newly added columns automatically appear as input fields."
        tree,columns "Returns the list of column titles currently in the attached columnView."
    }

    # --- Property Mappings ---
    variable options
    set options(window) { 
        -title {special window_title string} 
        -x {special window_pos int}
        -y {special window_pos int}
        -width {property default-width int} 
        -height {property default-height int} 
        -defaultWidth {property default-width int}
        -defaultHeight {property default-height int} 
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
        -tooltip        {property tooltip-markup string}
        -useUnderline   {property use-underline bool}
        -align          {special align enum}
        -hasFrame       {property has-frame bool}
        -canShrink      {property can-shrink bool}
        -child          {property child object}
        -pixelSize      {special button_pixel_size int}
    }
    set options(checkButton) {
        -active         {property active bool}
        -text           {property label string}
        -label          {property label string}
        -useUnderline   {property use-underline bool}
        -inconsistent   {property inconsistent bool}
        -drawIndicator  {special check_button_draw_indicator bool}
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
        -useMarkdown {special useMarkdown bool}
        -useUnderline {property use-underline bool}
        -mnemonicWidget {property mnemonic-widget object}
        -selectable {property selectable bool}
        -justify {property justify enum}
        -naturalWrapMode {property natural-wrap-mode enum}
        -extraMenu {property extra-menu object}
        -ellipsize {property ellipsize int}
        -maxWidthChars {property max-width-chars int}
        -lines {property lines int}
        -singleLineMode {property single-line-mode bool}
        -xalign {property xalign float}
        -yalign {property yalign float}
        -markup {special label_markup string}
        -angle  {special label_angle float}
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
        -onMarkSet          {special text_on_mark_set script}
        -useMarkup          {special use_markup bool}
        -useMarkdown        {special use_markdown bool}
        -dynamicMDTable     {special dynamic_md_table bool}
        -text               {special text string}
        -buffer             {property buffer object}
        -tabs               {property tabs tabs}
        -extraMenu          {property extra-menu object}
        -imModule           {property im-module string}
        -smartQuotes              {special smart_quotes bool}
        -smartQuoteStyle          {special smart_quote_style string}
        -smartQuotesWrapSelection {special smart_quotes_wrap bool}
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
        -step {special range_step double}
        -variable {special variable_sync string}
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
        -onValueChanged {signal value-changed {pointer}} 
        -onSeek {signal change-value {pointer int double}}
        -drawValue {property draw-value bool}
        -roundDigits {special range_round int}
        -digits {property digits int}
        -hasOrigin {property has-origin bool}
        -valuePos {property value-pos enum}
        -step {special range_step double}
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
        -pixbuf         {special image_pixbuf widget} 
        -iconName       {special image_icon string} 
        -stock          {special image_icon string} 
        -resource       {property resource string}
        -useFallback    {property use-fallback bool}
        -alternativeText {special accessible_label string}
        -pixelSize      {property pixel-size int} 
    }
    set options(frame) { -label {property label string} -labelWidget {property label-widget object} -child {special child widget} }
    set options(scrolledWindow) { 
        -hPolicy {special hPolicy enum} 
        -vPolicy {special vPolicy enum} 
        -hscrollbarPolicy {special hPolicy enum}
        -vscrollbarPolicy {special vPolicy enum}
        -hscrollbar_policy {special hPolicy enum}
        -vscrollbar_policy {special vPolicy enum}
        -scrollbar {special scrollbar list} 
        -child {special child widget} 
        -minContentWidth {property min-content-width int}
        -minContentHeight {property min-content-height int}
        -maxContentWidth {property max-content-width int}
        -maxContentHeight {property max-content-height int}
        -propagateNaturalWidth {property propagate-natural-width bool}
        -propagateNaturalHeight {property propagate-natural-height bool}
        -hasFrame {property has-frame bool}
        -hasArrow {property has-arrow bool}
    }
    set options(notebook) { 
        -scrollable {property scrollable bool} 
        -showTabs {property show-tabs bool} 
        -tabPos {property tab-pos enum} 
        -showBorder {property show-border bool}
        -enablePopup {property enable-popup bool}
        -groupName {property group-name string}
        -detachable {custom detachable bool}
        -onSwitchPage {custom onSwitchPage script}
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
        -systemInformation {property system-information string}
        -wrapLicense {property wrap-license bool}
    }]
    set options(actionBar) {}
    set options(aspectFrame) { 
        -ratio      {property ratio float} 
        -obeyChild  {property obey-child bool} 
        -xalign     {property xalign float}
        -yalign     {property yalign float}
        -child      {special child widget} 
        -label      {special aspect_frame_label string}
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
    set options(colorButton) { -title {property title string} -rgba {property rgba rgba} }
    set options(colorDialog) { -title {property title string} -withAlpha {property with-alpha bool} -modal {property modal bool} }
    set options(colorDialogButton) { -dialog {property dialog object} -rgba {property rgba rgba} }
    set options(dialog) {
        -title           {property title string}
        -text            {special text string}
        -child           {special child widget}
        -buttons         {special buttons list}
        -onResponse      {special onResponse script}
        -defaultResponse {special defaultResponse int}
        -modal           {special modal bool}
    }
    set options(expander) { 
        -label          {property label string} 
        -expanded       {property expanded bool} 
        -useUnderline   {property use-underline bool}
        -useMarkup      {property use-markup bool}
        -resizeToplevel {property resize-toplevel bool}
        -onActivate     {signal activate {}}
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
    set options(folderChooserButton) { 
        -title {special title string}
        -label {property label string}
        -onChanged {script onChanged string}
    }
    set options(fontButton) {
        -title            {property title string}
        -font             {special font string}
        -fontName         {special font string}
        -language         {special language string}
        -features         {special features string}
        -fontFeatures     {special features string}
        -previewText      {property preview-text string}
        -showPreviewEntry {property show-preview-entry bool}
        -useFont          {property use-font bool}
        -useSize          {property use-size bool}
        -modal            {property modal bool}
        -onFontSet        {signal font-set {}}
    }
    set options(headerBar) { 
        -showTitleButtons {property show-title-buttons bool} 
        -buttons {property show-title-buttons bool} 
        -titleWidget {special title_widget widget} 
        -title {special headerbar_title string}
        -child {special child widget}
    }
    set options(infoBar) { 
        -messageType {property message-type enum} 
        -type {property message-type enum} 
        -showCloseButton {property show-close-button bool} 
        -child {special child widget}
    }
    set options(linkButton) { -uri {property uri string} -label {property label string} -text {property label string} }
    set options(listBox) { 
        -selectionMode {special selection_mode enum} 
        -activateOnSingleClick {property activate-on-single-click bool}
        -showSeparators {property show-separators bool}
        -onRowActivated {signal row-activated {pointer}}
    }
    set options(paned) { 
        -orientation {special orientation enum} 
        -position {special paned_position float} 
        -proportion {special paned_proportion float} 
        -wideHandle {property wide-handle bool}
        -shrinkStartChild {special shrink_start_child bool}
        -shrinkEndChild {special shrink_end_child bool}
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
        -tabs                 {property tabs tabs}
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
        -model {special menu_button_model object}
        -hasFrame {property has-frame bool}
        -hasArrow {property always-show-arrow bool}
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
    set options(table) {
        -border {special border int}
        -cellpadding {special cellpadding int}
        -onCellSelected {special onCellSelected script}
    }
    set commands(table) { addRow getHandle pointer bindCellEdited set set_text set_raw_text setMarkup setImage removeRow clear setHeaderRows }
    set options(drawingArea) { -onDraw {special onDraw script} -actions {special drawingArea_actions string} }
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
        -text {property text string}
        -placeholder {property placeholder-text string} 
        -onChanged {signal search-changed {}}
        -onSearchChanged {signal search-changed {}}
        -onActivate {signal activate {}}
        -variable {special entry_variable string}
    }

    set options(menu) { -label {special menu_label string} }
    set options(menuBar) { -model {property model object} }
    set options(menuItem) { -label {special menu_label string} -action {special menu_action string} -accel {special menu_accel string} -onRightClick {special menu_on_right_click script} -tooltip {special menu_tooltip string} }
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
        -uri {special uri string}
        -zoomLevel {property zoom-level double}
        -backgroundColor {special backgroundColor string}
        -developerExtras {special developerExtras bool}
        -onConsoleMessage {special onConsoleMessage script}
        -onLoadChanged {special onLoadChanged script}
        -onContextMenu {signal context-menu {pointer pointer pointer}}
    }
    set options(picture) {
        -file {special file string}
        -pixbuf {special image_pixbuf widget}
        -keepAspectRatio {property keep-aspect-ratio bool}
        -canShrink {property can-shrink bool}
        -contentFit {property content-fit int}
        -paintable {property paintable object}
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


    set options(tree) {
        -onChanged {special managedtree_onchanged script}
        -onSelected {special managedtree_onselected script}
        -autoexpand {special managedtree_autoexpand bool}
    }

    set options(common) {
        -onRightClick {special on_right_click script}
        -onButtonPress {special on_button_press script}
        -onButtonRelease {special on_button_release script}
        -data {special data string}
        -opacity {property opacity double}
        -visible {property visible bool}
        -sensitive {property sensitive bool}
        -canFocus {property can-focus bool}
        -focusable {property focusable bool}
        -focusOnClick {property focus-on-click bool}
        -receivesDefault {property receives-default bool}
        -canTarget {property can-target bool}
        -tooltip {property tooltip-markup string}
        -name {property name string}
        -widthRequest {property width-request int}
        -heightRequest {property height-request int}
        -halign {special halign enum}
        -valign {special valign enum}
        -hexpand {property hexpand bool}
        -vexpand {property vexpand bool}
        -expand {special expand bool}
        -margin {special margin int}
        -marginTop {property margin-top int}
        -marginBottom {property margin-bottom int}
        -marginStart {property margin-start int}
        -marginEnd {property margin-end int}
        -cssClasses {special cssClasses list}
        -styleClass {special styleClass string}
        -widthGroup {special widthGroup string}
        -heightGroup {special heightGroup string}
        -width {property width-request int}
        -height {property height-request int}
        -defaultWidth {property width-request int}
        -defaultHeight {property height-request int}
    }
    set options(popover) {
        -child {special child widget}
        -relativeTo {special relative_to widget}
        -autohide {property autohide bool}
        -hasArrow {property has-arrow bool}
        -position {property position enum}
    }
    set options(fileDialog) {
        -title {property title string}
        -acceptLabel {property accept-label string}
        -fileFilters {special fileFilters list}
        -modal {property modal bool}
        -initialName {property initial-name string}
        -initialFolder {special initialFolder string}
        -initialFile {special initialFile string}
        -action {special action string}
        -parent {special parent widget}
    }
    set options(stackSwitcher) {
        -stack {property stack object}
    }
    set options(overlay) { -child {special child widget} }
    set options(columnView) { 
        -model {special model widget} 
        -variable {special variable_sync string}
        -showColumnSeparators {property show-column-separators bool}
        -showRowSeparators {property show-row-separators bool}
        -reorderable {property reorderable bool}
        -enableRubberband {property enable-rubberband bool}
        -singleClickActivate {property single-click-activate bool}
        -onActivate {signal activate {int}}
    }
    set options(columnViewColumn) {
        -title {property title string}
        -fixedWidth {property fixed-width int}
        -resizable {property resizable bool}
        -expand {property expand bool}
    }
    set options(listView) { 
        -model {special model widget}
        -singleClickActivate {property single-click-activate bool}
        -onActivate {signal activate {int}}
    }
    set options(gridView) { -model {special model widget} -maxColumns {property max-columns uint} -minColumns {property min-columns uint} -enableRubberband {property enable-rubberband bool} }
    set options(centerBox) { 
        -baselinePosition {property baseline-position enum} 
        -position {property baseline-position enum} 
    }
    set options(dropDown) { -model {special model object} -selected {property selected uint} -enableSearch {property enable-search bool} -onChanged {signal notify::selected {}} -variable {special variable string} }
    set options(actionButton) {
        -actionMap {special actionMap dict}
        -selected {special selected string}
        -styleClass {special styleClass string}
        -cssClasses {special cssClasses list}
        -buttonStyleClass {special buttonStyleClass string}
        -dropdownStyleClass {special dropdownStyleClass string}
        -dropdownHasFrame {special dropdownHasFrame bool}
        -spacing {special spacing int}
        -popoverStyleClass {special popoverStyleClass string}
        -flat {special flat bool}
    }
    set options(card) {
        -title {special title string}
        -description {special description string}
        -iconName {special iconName string}
        -iconSize {special iconSize int}
        -iconColor {special iconColor string}
        -buttonLabel {special buttonLabel string}
        -buttonStyle {special buttonStyle string}
        -buttonBackground {special buttonBackground string}
        -buttonColor {special buttonColor string}
        -cardBackground {special cardBackground string}
        -cardBorderColor {special cardBorderColor string}
        -titleColor {special titleColor string}
        -descriptionColor {special descriptionColor string}
        -onClicked {special onClicked script}
    }
    set options(preferencesDialog) {
        -title {special title string}
        -parent {special parent string}
        -transient {special transient string}
        -prefs {special prefs string}
        -defaultWidth {special defaultWidth int}
        -defaultHeight {special defaultHeight int}
        -onApply {special onApply script}
        -onCancel {special onCancel script}
        -onHelp {special onHelp script}
        -onClose {special onClose script}
        -onValidate {special onValidate script}
    }
    set options(glArea) { -onRender {signal render {pointer}} -onResize {signal resize {int int}} -onRealize {signal realize {pointer}} -onUnrealize {signal unrealize {pointer}} -hasDepthBuffer {property has-depth-buffer bool} -hasStencilBuffer {property has-stencil-buffer bool} -autoRender {property auto-render bool} }
    set options(editableLabel) { -editing {property editing bool} -text {property text string} }
    set options(emojiChooser) { 
        -onEmojiPicked {signal emoji-picked {string}} 
        -picked {signal emoji-picked {string}} 
    }
    set options(fixed) {}
    set options(stackSidebar) {
        -stack {property stack object}
    }
    set options(scrollbar) {
        -orientation {special orientation enum}
        -adjustment {property adjustment object}
    }
    set options(viewport) {
        -child {special child widget}
        -hadjustment {property hadjustment object}
        -vadjustment {property vadjustment object}
        -scroll-to-focus {property scroll-to-focus bool}
    }
    set options(shortcutLabel) {
        -accelerator {property accelerator string}
        -disabledText {property disabled-text string}
    }
    set options(windowControls) {
        -decoration {property decoration-layout string}
        -empty {property empty bool}
    }
    set options(windowHandle) {
        -child {special child widget}
    }
    set options(fontDialog) {
        -title        {property title string}
        -modal        {property modal bool}
        -language     {special language string}
        -filter       {special filter object}
    }
    set options(fontDialogButton) {
        -dialog       {special dialog object}
        -font         {special font string}
        -fontDesc     {special font_desc pointer}
        -features     {property font-features string}
        -fontFeatures {property font-features string}
        -language     {special language string}
        -useFont      {property use-font bool}
        -useSize      {property use-size bool}
        -onChanged    {signal notify::font-desc {}}
    }
    set options(mediaControls) {
        -mediaStream {property media-stream object}
    }
    set options(lockButton) {
        -permission {property permission object}
    }
    set options(graphicsOffload) {
        -child {special child widget}
        -enabled {property enabled int}
    }
    set options(shortcutsWindow) [dict merge $options(window) { -sectionName {property section-name string} -viewName {property view-name string} }]
    set options(shortcutsSection) {
        -title {property title string}
        -maxHeight {property max-height-pages uint}
        -sectionName {property section-name string}
        -viewName {property view-name string}
    }
    set options(shortcutsGroup) {
        -title {property title string}
        -viewName {property view-name string}
    }
    set options(shortcutsShortcut) {
        -accelerator {property accelerator string}
        -title {property title string}
        -actionName {property action-name string}
        -shortcutType {property shortcut-type enum}
    }
    set options(sourceView) [dict merge $options(text) {
        -showLineNumbers {property show-line-numbers bool}
        -showLineMarks {property show-line-marks bool}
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
        -spaceDraw {special spaceDraw bool}
        -autoClosePairs {special autoClosePairs bool}
    }]
    set options(sourceMap) [dict merge $options(sourceView) {
        -view {property view object}
    }]

    set options(gutterRendererPixbuf) {
        -iconName {special iconName string}
        -xpad     {special xpad int}
        -ypad     {special ypad int}
        -xalign   {special xalign float}
        -yalign   {special yalign float}
        -alignmentMode {special alignmentMode string}
        -onQueryData   {special onQueryData script}
    }
    set options(gutterRendererText) {
        -text     {special text string}
        -markup   {special markup string}
        -xpad     {special xpad int}
        -ypad     {special ypad int}
        -xalign   {special xalign float}
        -yalign   {special yalign float}
        -alignmentMode {special alignmentMode string}
        -onQueryData   {special onQueryData script}
    }

    set options(sourceSearchSettings) {
        -searchText      {property search-text string}
        -caseSensitive   {property case-sensitive bool}
        -atWordBoundaries {property at-word-boundaries bool}
        -wrapAround      {property wrap-around bool}
        -regexEnabled    {property regex-enabled bool}
    }

    set options(sourceSearchContext) {
        -buffer          {property buffer object}
        -settings        {property settings object}
        -highlight       {property highlight bool}
    }

    set options(sourceFile) {
        -path            {special path string}
    }
    set options(sourceFileLoader) {
        -buffer          {property buffer object}
        -file            {property file object}
    }
    set options(sourceFileSaver) {
        -buffer          {property buffer object}
        -file            {property file object}
        -encoding        {property encoding pointer}
        -newlineType     {property newline-type int}
        -flags           {property flags int}
    }


    set options(printOperation) {
        -nPages {property n-pages int}
        -pages {property n-pages int}
        -jobName {property job-name string}
        -onBeginPrint {signal begin-print {pointer}}
        -onDrawPage {signal draw-page {pointer int}}
        -onEndPrint {signal end-print {pointer}}
    }

    # --- Command Definitions ---
    variable commands
    set commands(universal) {configure cget show hide destroy pointer type class parent add child clear commands options description signal_connect signalConnect getItem export add_css_class addCssClass remove_css_class removeCssClass tick width height focus has_focus grab_focus get_realized get_parent get_root get_native get_first_child addShortcut addScrollController}
    set commands(columnViewColumn) $commands(universal)
    set commands(text) {add clear copy cut dump get getCursor getLength getLineCount getMarkup index insert insertMarkup insertImage insertLatex insertDot load lorem mark options paste redo replace save scrollToMark search select selection set setCursor spell tag type undo verse erase bufferToWindowCoords windowToBufferCoords addChild addOverlay moveOverlay addContextMenuItem}
    set commands(entry) {insert clear get set}
    set commands(fileDialog) {open save selectFolder}
    set commands(comboBox) {append}
    set commands(image) {set}
    set commands(box) {prepend baseline}
    set commands(fixed) {put move remove}
    set commands(window) {close maximize unmaximize fullscreen unfullscreen minimize iconify present beep center centre defaultSize remove moveToMonitor setFocus set_transient_for}
    set commands(paned) {add set_start_child setStartChild set_end_child setEndChild get_start_child getStartChild get_end_child getEndChild set_resize_start_child setResizeStartChild set_resize_end_child setResizeEndChild set_shrink_start_child setShrinkStartChild set_shrink_end_child setShrinkEndChild get_shrink_start_child getShrinkStartChild get_shrink_end_child getShrinkEndChild}
    set commands(multiPaned) {add insert remove clear children count paneds setPosition getPosition setPositions getPositions setShrinkChild getShrinkChild setResizeChild getResizeChild}
    set options(multiPaned) {
        -orientation {enum {horizontal vertical}}
        -children {list}
        -positions {list}
        -proportions {list}
        -shrinkChildren {bool}
        -resizeMode {enum {last even middle}}
        -wideHandle {bool}
        -hexpand {bool}
        -vexpand {bool}
        -onPositionChanged {script}
    }
    set commands(menu) {add}
    set commands(menuItem) {configure cget}
     set commands(menuBar) {configure cget}
    set commands(spinner) {start stop}
    set commands(sourceView) [concat $commands(text) {loadLanguage loadScheme spaceDrawer gutter hover completion pushSnippet fold}]
    set commands(sourceMap) $commands(sourceView)
    set commands(gutterRendererPixbuf) {configure cget pointer type}
    set commands(gutterRendererText) {configure cget pointer type}
    set commands(sourceSearchSettings) {configure cget pointer type}
    set commands(sourceSearchContext) {configure cget pointer type forward backward replace replace_all replaceAll getOccurrencesCount getOccurrencePosition}
    set commands(sourceFile) {configure cget pointer type encoding newline}
    set commands(sourceFileLoader) {configure cget pointer type load}
    set commands(sourceFileSaver) {configure cget pointer type save}
    set commands(sourceSnippet) {configure cget pointer type}
    set commands(sourceHoverProvider) {configure cget pointer type}
    set commands(completionProposal) {configure cget pointer type}
    set commands(completionProvider) {configure cget pointer type}

    set commands(progressBar) {pulse}
    set commands(fontButton) {get set}
    set commands(fontDialogButton) {get set}
    set commands(scale) {get set}
    set commands(switch) {get set}
    set commands(button) {clicked}
    set commands(video) {play pause stop seek getDuration getPosition getPlaying}
    set commands(audio) {play pause stop seek getDuration getPosition getPlaying}
    set commands(webView) {loadUri loadHtml reload stop goBack goForward addMessageHandler evaluate evaluateWithResult evaluate_with_result inspect showInspector closeInspector setBackgroundColor getBackgroundColor}
    set commands(notebook) {add addPage removePage set_current_page setCurrentPage get_current_page getCurrentPage get_n_pages getNPages clear set_action_widget setActionWidget get_nth_page getNthPage nthPage tab tabLabel setTabLabel getTabLabel}
    set commands(scrolledWindow) {getVScroll getHScroll setVScroll setHScroll scrollToBottom scrollToTop}
    set commands(stack) {showChild setVisibleChild}
    set commands(actionBar) {add addCenter addEnd}
    set commands(grid) {attach}
    set commands(terminal) {spawn feed copy paste selectAll}

    set commands(overlay) {addOverlay}
    set commands(popover) {popup popdown setOffset set_offset setPointingTo set_pointing_to}
    set commands(columnView) {addColumn setFactory scrollTo getSorter enableSorting}
    set commands(canvas) {create find move itemconfigure itemcget bind delete addtag dtag gettags coords raise lower print gradient image pattern save dump load group}
    set commands(treeExpander) {setRow}
    set commands(listView) {setFactory scrollTo}
    set commands(scale) {get set addMark}
    set commands(progressBar) {pulse}
    set commands(label) {set get}
    set commands(gridView) {setFactory scrollTo}
    set commands(centerBox) {set_start_widget setStartWidget set_center_widget setCenterWidget set_end_widget setEndWidget get_start_widget getStartWidget get_center_widget getCenterWidget get_end_widget getEndWidget}
    set commands(dropDown) {configure cget get_selected_string getSelectedString get}
    set commands(actionButton) {configure cget execute component}
    set commands(card) {invoke component}
    set commands(glArea) {queue_render queueRender make_current makeCurrent get_error getError set_error setError}
    set commands(editableLabel) {configure cget}
    set commands(emojiChooser) {popup popdown}
    set commands(shortcutsWindow) $commands(window)
    set commands(shortcutsSection) $commands(universal)
    set commands(shortcutsGroup) $commands(universal)
    set commands(shortcutsShortcut) $commands(universal)
    set commands(aboutDialog) $commands(window)

    set commands(listStore) {get append clear count destroy}
    set commands(selectionModel) {getSelection getSelectedData setSelection destroy}
    set commands(printOperation) {run configure cget pointer destroy}
    set commands(timer) {start stop continue elapsed destroy class pointer}
    set options(timer) {}

    set commands(tree) {add remove set get load move prompt columns dndRow model attach destroy}


    variable subCommands
    set subCommands(text,tag) {add apply clear cget configure create delete get names pointer remove cmds options}
    set subCommands(text,mark) {create delete getIndex move cmds options}
    set subCommands(text,spell) {check init suggest lang underline}
    set subCommands(sourceView,spell) {check init suggest lang underline}
    set subCommands(sourceMap,spell) {check init suggest lang underline}
    set subCommands(sourceView,spaceDrawer) {enable set}
    set subCommands(sourceMap,spaceDrawer) {enable set}
    set subCommands(sourceView,gutter) {get insert remove reorder}
    set subCommands(sourceMap,gutter) {get insert remove reorder}
    set subCommands(sourceView,search) {settings context configure cget forward backward replace replace_all count position}
    set subCommands(sourceMap,search) {settings context configure cget forward backward replace replace_all count position}
    set subCommands(sourceView,hover) {addProvider removeProvider}
    set subCommands(sourceMap,hover) {addProvider removeProvider}
    set subCommands(sourceView,completion) {addProvider removeProvider show hide}
    set subCommands(sourceMap,completion) {addProvider removeProvider show hide}
    set subCommands(canvas,gradient) {create}
    set subCommands(canvas,image) {create}
    set subCommands(canvas,pattern) {create}
    set subCommands(notebook,tab) {detach}
    set options(sourceSnippet) {
        -trigger     {property trigger string}
        -languageId  {property language-id string}
        -name        {property name string}
        -description {property description string}
    }
    set options(treeExpander) { -child {special child widget} -listRow {property list-row object} }
    set options(selectionModel) { 
        -onSelectionChanged {signal selection-changed {uint uint}} 
        -changed {signal selection-changed {uint uint}} 
    }
    set options(listItem) { -child {property child object} -selectable {property selectable bool} -activatable {property activatable bool} }
    set commands(listItem) {add}

    # Dynamic aliases for deprecated managedTree matching tree
    set options(managedTree) $options(tree)
    set commands(managedTree) $commands(tree)
    foreach k [array names subCommands "tree,*"] {
        set suffix [string range $k 5 end]
        set subCommands(managedTree,$suffix) $subCommands($k)
    }
    foreach k [array names descriptions "tree,*"] {
        set suffix [string range $k 5 end]
        set descriptions(managedTree,$suffix) $descriptions($k)
    }
    set descriptions(managedTree) "A deprecated alias for gcl::tree. Use gcl::tree instead."
}
# --- End of Module ---
