#REF: Gtk4Tcl_Config.tcl
namespace eval gcl {
    # --- Metadata ---
    variable LIBRARY_VERSION "0.9.0-beta"
    variable assetsPath
    dict set assetsPath pictures [file join [file dirname [info script]] .. demos assets]

    # --- Constants & Maps ---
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
        
        common,-data "User-defined string or list associated with the widget. Useful for storing context."
        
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
        getPosition "Returns the current playback position in microseconds."
        getPlaying "Returns 1 if media is currently playing, 0 otherwise."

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
        webView,-onLoadChanged "Callback executed when the page load status changes (0: started, 1: redirected, 2: committed, 3: finished)."
        webView,-onContextMenu "Callback executed when a context menu is about to be shown."

        picture "A widget that displays a single image."
        picture,-file "Path to the image file to load."
        picture,-keepAspectRatio "Whether to preserve the image aspect ratio when resizing."
        picture,-canShrink "Whether the picture can be made smaller than its natural size."
        picture,-contentFit "Sets how the content is fit to the widget (0: fill, 1: contain, 2: cover, 3: scale-down, 4: none)."
        
        searchEntry "A text entry widget designed for searching."
        searchEntry,-onSearchChanged "Callback executed when the search text changes."
        searchEntry,-onActivate "Callback executed when the Enter key is pressed."
        
        passwordEntry "A text entry widget designed for password input."
        passwordEntry,-showPeekIcon "Whether to show an icon that toggles password visibility."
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
        popover,popup "Displays the popover."
        popover,popdown "Hides the popover."
        
        stackSwitcher "A controller for a GtkStack."
        stackSwitcher,-stack "The gcl::stack widget to control."
        
        overlay "A container that allows placing widgets on top of others."
        overlay,-child "The main widget in the overlay."
        overlay,addOverlay "Adds a widget to be overlaid on the main child."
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
        common,-onChanged "Callback executed when the widget content or state changes."
        common,-placeholder "The text to display when the widget is empty."
        common,-onActivate "Callback executed when the Enter key is pressed or the widget is activated."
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
        common,-onRealize "Callback executed when the widget is realized (associated with a windowing system resource)."
        common,-onUnrealize "Callback executed when the widget is unrealized."
        common,-onMap "Callback executed when the widget is mapped to the screen."
        common,-onUnmap "Callback executed when the widget is unmapped from the screen."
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
        common,-onDestroy "Callback executed when the widget is destroyed."
        common,-onClose "Callback executed when a close request is issued."
        common,-geometry "Sets the position and size as a list {x y width height}."
        common,-onDelete "Alias for -onClose."
        common,-onShow "Alias for -onMap."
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
        window,minimize "Minimizes the window to the taskbar/dock."
        window,present "Presents the window to the user (brings it to front)."
        window,-headerBar "A gcl::headerBar object to be used as the window's custom title bar (Client-Side Decorations)."
        window,-onDestroy "Callback executed when the window is destroyed."
        window,-onClose "Callback executed when the window close request is issued."
        window,-onDelete "Alias for -onClose."
        window,-onShow "Alias for -onMap."
        window,-hasToplevelFocus "Read-only. Whether the window currently has the keyboard focus."
        window,-screen "The GdkDisplay object associated with the window."
        
        button "A simple push-button widget that emits a signal when clicked."
        button,-onClicked "The Tcl script to execute when the button is pressed.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        button,-iconName "The name of a themed icon to display on the button."
        button,-align "Horizontal alignment of the button content (0: start, 1: end, 2: center, 3: fill)."
        button,-useUnderline "Whether to use an underscore in the text as a mnemonic."
        
        checkButton "A check button widget (toggle)."
        checkButton,-active "Whether the button is checked (1 or 0)."
        checkButton,-useMarkup "Whether the label text contains Pango markup."
        checkButton,-inconsistent "Whether the check button is in an inconsistent (tri-state) mode."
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
        checkButton,-onButtonPress "Callback executed when a mouse button is pressed over the check button."
        checkButton,-onButtonRelease "Callback executed when a mouse button is released over the check button."
        checkButton,-onPopupMenu "Callback executed when the popup menu is requested (usually via right click or Menu key)."
        checkButton,-data "User-defined data associated with the widget."
        
        toggleButton "A button that maintains an 'ON' or 'OFF' state (checked/unchecked)."
        toggleButton,-active "Whether the button is currently in the 'ON' state."
        toggleButton,-iconName "The name of a themed icon to display on the button."
        toggleButton,-onValue "The value assigned to the variable when active (default: 1)."
        toggleButton,-offValue "The value assigned to the variable when inactive (default: 0)."
        toggleButton,-onToggled "Callback executed when the toggle state changes."
        
        menuButton "A button that displays a popover or menu when clicked."
        menuButton,-label "The text to display on the button."
        menuButton,-iconName "The icon to display on the button."
        menuButton,-popover "The gcl::popover or widget to display when the button is clicked."
        menuButton,-direction "The direction in which the popover should be opened."
        
        label "A widget that displays a limited amount of read-only text."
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
        label,get_layout "Returns the PangoLayout used by the label."
        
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
        spinButton,-value "The current numeric value."
        spinButton,-onChanged "Callback executed when the value changes.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        
        scale,-orientation "The orientation of the slider (horizontal or vertical)."
        scale,-onSeek "Callback executed during user interaction (scrubbing).\nSubstitutions: %0 (pointer), %1 (scroll enum), %2 (value)."
        scale,-drawValue "Whether to display the current value next to the slider."
        scale,-value "The current value of the slider."
        scale,-from "The minimum value of the slider."
        scale,-to "The maximum value of the slider."
        scale,-lower "Alias for -from."
        scale,-upper "Alias for -to."
        scale,-variable "Tcl variable to synchronize with the slider value."
        scale,-onChanged "Callback executed when the slider value changes."
        scale,-roundDigits "The number of decimal places to round the value to."
        
        progressBar "A widget that indicates the progress of a long-running operation."
        progressBar,-fraction "The progress fraction (0.0 to 1.0)."
        progressBar,-text "Text to be displayed over the progress bar."
        progressBar,-showText "Whether to show the progress text."
        progressBar,-orientation "The orientation of the progress bar (horizontal or vertical)."
        
        image "A widget that displays an image."
        image,-file "The path to the image file to load."
        image,-iconName "The name of a themed icon to display."
        image,-stock "Alias for -iconName (deprecated in GTK4 but supported for Gcl compatibility)."
        image,-pixelSize "The fixed size of the image in pixels."
        image,set "Changes the image source (file or icon)."
        
        aboutDialog "A standard dialog for displaying information about an application."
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
        text "A powerful multi-line text editor widget supporting rich formatting via Pango markup and custom CSS styling."
        text,lorem "Inserts the standard 'Lorem Ipsum' test paragraph at the current cursor position."
        text,verse "Inserts one of five canonical poems (index 1-5) at the current cursor position. Defaults to index 1."
        
        universal,-style "Raw CSS data to apply directly to the widget, allowing for advanced styling like gradients and pseudo-classes."
        universal,-cssFile "Path to an external CSS file to load and apply to the widget."
        
        actionBar "A toolbar displayed at the bottom of a window, usually containing contextual actions."
        
        aspectFrame "A frame that constrains its child to a specific aspect ratio."
        aspectFrame,-ratio "The desired aspect ratio (width / height)."
        aspectFrame,-obeyChild "Whether to ignore the ratio and use the child's natural aspect ratio."
        
        calendar "A widget for displaying and selecting dates."
        calendar,-year "The currently displayed year."
        calendar,-month "The currently displayed month (0-11)."
        calendar,-day "The currently selected day (1-31)."
        calendar,-showHeading "Whether to show the year and month heading."
        calendar,-showDayNames "Whether to show the names of the days of the week."
        calendar,-showWeekNumbers "Whether to show week numbers."
        
                colorButton "A button that launches a color selection dialog."
        colorButton,-title "The title of the color selection dialog."
        colorButton,-rgba "The current color selected in the button (RGBA hex or string)."
        
        dialog "A transient window for interacting with the user, usually containing a header bar and a content area."
        dialog,-title "The title of the dialog window."
        
        expander "A container that can hide or show its child by clicking a disclosure arrow."
        expander,-label "The text displayed next to the expander arrow."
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
        flowBox,-homogeneous "Whether all children are forced to the same size."
        flowBox,-model "The data model (GListModel) to bind to the flow box."
        flowBox,-bind "Tcl script to create and return a widget for each item in the model. Receives item pointer as %0."
        flowBox,-minChildrenPerLine "The minimum number of children to keep in each row."
        flowBox,-maxChildrenPerLine "The maximum number of children to keep in each row."
        flowBox,-selectionMode "The selection mode (0: none, 1: single, 2: browse, 3: multiple)."
        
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
        
        drawingArea "A canvas widget for custom 2D drawing."
        drawingArea,-onDraw "Callback executed when the widget needs to be drawn using Cairo. Substitutions: %0 (cairo_t ptr), %1 (width), %2 (height)."
        
        headerBar "A modern title bar replacement that can contain widgets like buttons and search bars."
        headerBar,-showTitleButtons "Whether to show the standard window control buttons (Close, Maximize, Minimize)."
        headerBar,-title "The title to display in the header bar."
        headerBar,-titleWidget "A custom widget to use for the title area."
        
        infoBar "An inline message area for displaying important information or alerts."
        infoBar,-messageType "The type of message (info, warning, question, error, other), affecting the background color."
        infoBar,-showCloseButton "Whether to show a close button on the info bar."
        
        linkButton "A button that looks like a hyperlink and opens a URL."
        linkButton,-uri "The URL to open when the button is clicked."
        
        listBox "A container that manages a list of rows, supporting selection and filtering."
        listBox,-selectionMode "The selection mode (none, single, browse, multiple)."
        
        menu "A container for menu items."
        menuBar "A container for top-level menus in a window."
        menuItem "An item within a menu or menu bar."
        menuItem,-action "The name of the GAction to trigger when the item is activated."
        
        notebook "A tabbed container for organizing content into multiple pages."
        notebook,-scrollable "Whether tabs can be scrolled if they exceed the width."
        notebook,-showTabs "Whether the tab bar is visible."
        notebook,-tabPos "The position of the tabs (top, bottom, left, right)."
        notebook,addPage "Adds a child widget as a new page with a tab label."
        notebook,removePage "Removes a page from the notebook."
        notebook,set_current_page "Switches to the specified page index."
        notebook,get_current_page "Returns the current page index."
        
        paned "A container with two panes separated by a user-adjustable divider."
        paned,-orientation "The orientation of the panes (horizontal or vertical)."
        paned,-position "The position of the divider in pixels."
        paned,add "Adds a child to the paned container. Automatically assigns to start or end child based on current state."
        paned,set_start_child "Sets the widget to be displayed in the first/top pane."
        paned,set_end_child "Sets the widget to be displayed in the second/bottom pane."
        paned,get_start_child "Returns the widget in the first pane."
        paned,get_end_child "Returns the widget in the second pane."
        paned,set_resize_start_child "Whether the first pane should resize with the container."
        paned,set_resize_end_child "Whether the second pane should resize with the container."
        
        revealer "A container that animates the visibility of its child."
        revealer,-revealChild "Whether the child is currently revealed."
        revealer,-transitionType "The animation type (none, crossfade, slide_up, etc.)."
        
        scrolledWindow "A container that adds scrollbars to its child if it exceeds the available space."
        scrolledWindow,-hPolicy "Horizontal scrollbar policy (always, automatic, never)."
        scrolledWindow,-vPolicy "Vertical scrollbar policy (always, automatic, never)."
        scrolledWindow,-scrollbar "A list {hPolicy vPolicy} to set both scrollbar policies at once."
        scrolledWindow,-child "The widget to be scrolled."
        scrolledWindow,-hasFrame "Whether the scrolled window has a decorative frame around it."
        scrolledWindow,-minContentWidth "The minimum content width that should be visible."
        scrolledWindow,-minContentHeight "The minimum content height that should be visible."
        scrolledWindow,-maxContentWidth "The maximum content width that should be visible."
        scrolledWindow,-maxContentHeight "The maximum content height that should be visible."
        scrolledWindow,-propagateNaturalWidth "Whether to propagate the natural width of the child."
        scrolledWindow,-propagateNaturalHeight "Whether to propagate the natural height of the child."
        
        searchBar "A container usually placed above a list or grid to provide search functionality."
        searchBar,-searchModeEnabled "Whether the search bar is currently visible and active."
        
        centerBox "A container that arranges three children (start, center, end) in a strictly centered layout."
        centerBox,-baselinePosition "The alignment of children relative to their baseline (0: top, 1: center, 2: bottom)."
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
        
        stack "A container that shows only one of its children at a time, with optional transitions."
        stack,-transitionType "The animation type for switching between children."
        stack,-visibleChild "The name of the child widget currently displayed."
        
        switch "A toggle switch widget for boolean settings."
        switch,-active "Whether the switch is in the 'ON' position."
        switch,-onStateSet "Callback executed when the switch is toggled.\nSubstitutions: %v (state)."
        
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
        
        glArea "A widget for hardware-accelerated 3D rendering using OpenGL."
        glArea,-onRender "Callback executed when the widget needs to be redrawn.\nSubstitutions: %0 (GdkGLContext ptr).\nReturn 1 if handled."
        glArea,-onResize "Callback executed when the widget is resized.\nSubstitutions: %0 (width), %1 (height)."
        glArea,-hasDepthBuffer "Whether to allocate a depth buffer."
        glArea,-hasStencilBuffer "Whether to allocate a stencil buffer."
        glArea,-autoRender "Whether to automatically redraw when the widget is invalidated."
        glArea,queue_render "Schedules a redraw of the widget."
        glArea,make_current "Makes the OpenGL context current for the calling thread."
        glArea,get_error "Returns any error occurred during context creation or rendering."
        
        emojiChooser "A specialized popover for selecting emojis."
        emojiChooser,-onEmojiPicked "Callback executed when an emoji is selected.\nSubstitutions: %v (emoji string)."
        
        shortcutsWindow "A window that displays a searchable list of keyboard shortcuts."
        shortcutsWindow,-sectionName "The name of the section to display initially."
        shortcutsWindow,-viewName "The name of the view to display initially."
        
        columnView "A powerful multi-column list widget that displays data from a GListModel using cell factories. Optimized for huge datasets (100k+ rows)."
        columnView,-model "The selection model (gcl::selectionModel) that provides data to the view."
        columnView,addColumn "Adds a new column to the view. Options: -setup, -bind, -resizable, -fixedWidth, -expand, -sorter. Returns a column command."
        columnView,setFactory "Sets a GtkListItemFactory for row creation. Usually used with -setup and -bind scripts."
        columnView,scrollTo "Scrolls the view to a specific row index."
        columnView,getSorter "Returns a sorter object representing the current column-based sorting state."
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
        gridView,setFactory "Sets the cell factory for creating grid items."
        
        global,listStore "Creates a high-performance data store for holding Tcl records. Virtualized to avoid Tcl object bloat."
        global,selectionModel "Wraps a data model (listStore or treeListModel) to manage single or multi-selection state."
        global,treeListModel "Converts a flat list model into a hierarchical tree by calling a Tcl script for node expansion."
        global,stringSorter "A native C-level sorter for efficiently ordering large lists by string properties."
        global,addWrappedColumn "Adds a column with line-wrapping support and Pango markup to a ColumnView. Returns a column command."
        treeExpander,-listRow "The GtkTreeListRow object associated with this expander."
        listItem,-child "The widget displayed in the list item."
        listItem,-selectable "Whether the list item can be selected."
        listItem,-activatable "Whether the list item can be activated (e.g. by double-clicking)."
        selectionModel,-onSelectionChanged "Callback executed when the selection changes. Substitutions: %0 (position), %1 (n_items)."

        columnViewColumn "A column within a GtkColumnView."
        columnViewColumn,-title "The header text for the column."
        columnViewColumn,-fixedWidth "The fixed width of the column in pixels. Can be updated at runtime for pairwise resizing."
        columnViewColumn,-resizable "Whether the user can drag the column separator to resize."
        columnViewColumn,-expand "Whether the column should expand to fill available space in the view."

        window "A top-level application window."
    }

    # --- Property Mappings ---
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
        -onDestroy {signal close-request {pointer}} 
        -onClose {signal close-request {pointer}} 
        -onRealize {signal realize {pointer}}
        -onMap {signal map {pointer}}
        -onUnmap {signal unmap {pointer}}
        -child {special child widget}
        -geometry {special window_geometry list}
        -onDelete {signal close-request {pointer}}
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
        -text {property label string} 
        -label {property label string} 
        -iconName {special button_icon string} 
        -sensitive {property sensitive bool} 
        -onClicked {signal clicked {}} 
        -tooltip {property tooltip-text string}
        -useUnderline {property use-underline bool}
        -align {special align enum}
    }
    set options(checkButton) {
        -active {property active bool}
        -text {property label string}
        -useMarkup {property use-underline bool}
        -inconsistent {property inconsistent bool}
        -sensitive {property sensitive bool}
        -visible {property visible bool}
        -name {property name string}
        -tooltip {property tooltip-markup string}
        -widthRequest {property width-request int}
        -heightRequest {property height-request int}
        -widthGroup {special size_group string}
        -heightGroup {special size_group string}
        -activeBackgroundColor {special css_bg color}
        -normalBackgroundColor {special css_bg color}
        -prelightBackgroundColor {special css_bg color}
        -baseFont {special css_font string}
        -variable {special variable_sync string}
        -onValue {special variable_sync string}
        -offValue {special variable_sync string}
        -value {special variable_sync string}
        -data {special data string}
        -onToggled {signal toggled {}}
        -onButtonPress {signal button-press-event {}}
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
        -selectable {property selectable bool}
        -justify {property justify enum}
        -ellipsize {property ellipsize int}
        -maxWidthChars {property max-width-chars int}
        -lines {property lines int}
        -xalign {property xalign float}
        -yalign {property yalign float}
        -markup {special label_markup string}
    }
    set options(entry) { 
        -text {property text string} 
        -placeholder {property placeholder-text string} 
        -onActivate {signal activate {pointer}} 
        -editable {property editable bool}
        -visibility {property visibility bool}
        -variable {special entry_variable string}
        -onChanged {signal changed {}}
    }
    set options(text) { 
        -editable {property editable bool} 
        -cursorVisible {property cursor-visible bool} 
        -wrapMode {special wrap_mode}
        -justification {property justification int}
        -leftMargin {property left-margin int}
        -rightMargin {property right-margin int}
        -indent {property indent int}
        -pixelsAboveLines {property pixels-above-lines int}
        -pixelsBelowLines {property pixels-below-lines int}
        -pixelsInsideWrap {property pixels-inside-wrap int}
        -monospace {property monospace bool}
        -acceptsTab {property accepts-tab bool}
        -onChanged {signal changed {}}
        -useMarkup {special use_markup bool}
        -text {special text string}
    }
    set options(fileChooser) { 
        -title {property title string} 
        -onResponse {signal response {pointer int}} 
        -currentName {special fc_name string}
        -filename {special fc_name string}
        -currentFolder {special fc_folder string}
        -selectMultiple {property select-multiple bool}
        -showHidden {property show-hidden bool}
        -fileFilters {special fc_filters list}
    }
    set options(box) { -orientation {special orientation enum} -spacing {property spacing int} -homogeneous {property homogeneous bool} }
    set options(comboBox) { -active {property active int} -onChanged {signal changed {}} -variable {special variable string} }
    set options(spinButton) { -value {property value double} -onChanged {signal value-changed {pointer}} }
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
    }
    set options(progressBar) { -fraction {property fraction double} -text {property text string} -showText {property show-text bool} -orientation {special orientation enum} }
    set options(image) { 
        -file           {special image_file string} 
        -iconName       {special image_icon string} 
        -stock          {special image_icon string} 
        -pixelSize      {property pixel-size int} 
    }
    set options(frame) { -label {property label string} -child {special child widget} }
    set options(scrolledWindow) { -hPolicy {special hPolicy enum} -vPolicy {special vPolicy enum} -scrollbar {special scrollbar list} -child {special child widget} }
    set options(notebook) { -scrollable {property scrollable bool} -showTabs {property show-tabs bool} -tabPos {property tab-pos int} }
    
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
    set options(aspectFrame) { -ratio {property ratio float} -obeyChild {property obey-child bool} }
    set options(calendar) { -year {property year int} -month {property month int} -day {property day int} -showHeading {property show-heading bool} -showDayNames {property show-day-names bool} -showWeekNumbers {property show-week-numbers bool} }
    set options(colorButton) { 
        -title {property title string} 
        -rgba {property rgba rgba}
    }
    set options(dialog) { -title {property title string} }
    set options(expander) { -label {property label string} -expanded {property expanded bool} -child {special child widget} }
    set options(flowBox) { 
        -spacing {property column-spacing int} 
        -homogeneous {property homogeneous bool} 
        -minChildrenPerLine {property min-children-per-line int}
        -maxChildrenPerLine {property max-children-per-line int}
        -selectionMode {special selection_mode enum}
        -model {special flow_model object}
        -bind {special flow_bind string}
    }
    set options(fontButton) { -title {property title string} }
    set options(headerBar) { 
        -showTitleButtons {property show-title-buttons bool} 
        -titleWidget {property title-widget object} 
        -title {special headerbar_title string}
    }
    set options(infoBar) { -messageType {property message-type int} -showCloseButton {property show-close-button bool} }
    set options(linkButton) { -uri {property uri string} }
    set options(listBox) { -selectionMode {special selection_mode enum} }
    set options(paned) { -orientation {special orientation enum} -position {property position int} }
    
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
    }
    set options(textMark) {
        -name           {property name string}
        -leftGravity    {property left-gravity bool}
    }
    set options(revealer) { -revealChild {property reveal-child bool} -transitionType {special transitionType enum} -child {special child widget} }
    set options(searchBar) { -searchModeEnabled {property search-mode-enabled bool} -child {special child widget} }
    set options(separator) { -orientation {special orientation enum} }
    set options(spinner) { -active {property spinning bool} }
    set options(stack) { -transitionType {special transitionType enum} -visibleChild {property visible-child-name string} }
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
    set options(drawingArea) { -onDraw {special onDraw script} }
    set options(grid) { -rowSpacing {property row-spacing int} -columnSpacing {property column-spacing int} -rowHomogeneous {property row-homogeneous bool} -columnHomogeneous {property column-homogeneous bool} -homogeneous {special grid_homogeneous bool} }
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
        -onActivate {signal activate {}}
        -onChanged {signal changed {}}
    }
    set options(levelBar) {
        -value {property value double}
        -minValue {property min-value double}
        -maxValue {property max-value double}
        -mode {property mode int}
    }
    set options(popover) {
        -child {special child widget}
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
    set options(gridView) { -model {special model widget} -maxColumns {property max-columns uint} -minColumns {property min-columns uint} }
    set options(centerBox) { -baselinePosition {property baseline-position enum} }
    set options(dropDown) { -model {special model object} -selected {property selected uint} -enableSearch {property enable-search bool} -onChanged {signal notify::selected {}} }
    set options(glArea) { -onRender {signal render {pointer}} -onResize {signal resize {int int}} -onRealize {signal realize {pointer}} -onUnrealize {signal unrealize {pointer}} -hasDepthBuffer {property has-depth-buffer bool} -hasStencilBuffer {property has-stencil-buffer bool} -autoRender {property auto-render bool} }
    set options(editableLabel) { -editing {property editing bool} -text {property text string} }
    set options(emojiChooser) { -onEmojiPicked {signal emoji-picked {string}} }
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

    # --- Command Definitions ---
    variable commands
    set commands(universal) {configure cget show hide destroy pointer type class parent add child clear commands options description signal_connect getItem export add_css_class remove_css_class tick}
    set commands(columnViewColumn) $commands(universal)
    set commands(text) {add clear copy cut dump get getCursor getLength getLineCount getMarkup insert insertMarkup load lorem mark options paste redo replace save scrollToMark search select selection set setCursor tag type undo verse}
    set commands(entry) {insert clear get}
    set commands(fileChooser) {show get}
    set commands(comboBox) {append}
    set commands(image) {set}
    set commands(window) {close maximize unmaximize fullscreen unfullscreen minimize iconify present beep center centre defaultSize remove moveToMonitor}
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

    set commands(overlay) {addOverlay}
    set commands(popover) {popup popdown}
    set commands(fileDialog) {open save}
    set commands(columnView) {addColumn setFactory scrollTo getSorter}
    set commands(treeExpander) {setRow}
    set commands(listView) {setFactory scrollTo}
    set commands(gridView) {setFactory scrollTo}
    set commands(centerBox) {set_start_widget set_center_widget set_end_widget get_start_widget get_center_widget get_end_widget}
    set commands(dropDown) {configure cget get_selected_string}
    set commands(glArea) {queue_render make_current get_error set_error}
    set commands(editableLabel) {configure cget}
    set commands(emojiChooser) {popup popdown}
    set commands(shortcutsWindow) {show hide destroy present}

    set commands(listStore) {get append clear count destroy}
    set commands(selectionModel) {getSelection getSelectedData setSelection destroy}


    variable subCommands
    set subCommands(text,tag) {add cget configure create delete names remove cmds options}
    set subCommands(text,mark) {create delete getIndex move cmds options}
    set options(treeExpander) { -child {special child widget} -listRow {property list-row object} }
    set options(selectionModel) { -onSelectionChanged {signal selection-changed {uint uint}} }
    set options(listItem) { -child {property child object} -selectable {property selectable bool} -activatable {property activatable bool} }
    set commands(listItem) {add}
}
# --- End of Module ---
