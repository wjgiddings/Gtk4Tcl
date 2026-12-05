
package provide Gtk4Tcl 1.0.0
package require Tcl 8.6
package require gtk4tcl 1.0.0

namespace eval gcl {
    variable widget_count 0
    variable samples
    set samples(lorem) "Lorem ipsum dolor sit amet, ut mel viris alienum suscipit, mea enim recteque constituam te. Nec no vocibus suscipit, usu laudem regione ei. Eos dicit numquam repudiare no, ius ea dictas eloquentiam, tritani interesset duo no. Legere laoreet minimum eam ex. Ex mea magna augue.\nAd sensibus delicata pro. Pri sanctus detracto mandamus te, ne elit vocent mea, nostro adipisci liberavisse usu at. An vis veri incorrupte, mea quis graece timeam no, ex copiosae petentium ullamcorper eos. Dolorem hendrerit sed ad. Mea expetenda vituperata ne, nemore feugait sit ea.\nAd his legere virtute, docendi dissentiunt efficiantur mei at. Pro id legimus propriae torquatos. No usu legere alterum mandamus. At nominati intellegebat eos.\nPri in omittam intellegat quaerendum, mei detracto principes rationibus at. Summo possit semper eos an. Mei in menandri interesset, ad qui erant soleat debitis. Qui in exerci animal dolorum, cum summo choro deterruisset ea. Dicit phaedrum per et. Vivendo patrioque ad pri, commodo omnesque per te, legimus eligendi et sit.\nQuo ut animal aeterno prodesset. Usu eu delenit mediocritatem, habemus menandri sea in. Pro tation voluptaria ad. Ius ut delenit civibus recteque, recteque gubergren mei id.\n"
    set samples(verse,1) " <b><big>Remember</big></b>\n\nRemember me when I am gone away,\nGone far away into the silent land;\nWhen you can no more hold me by the hand,\nNor I half turn to go yet turning stay.\nRemember me when no more day by day\nYou tell me of our future that you plann'd:\nOnly remember me; you understand\nIt will be late to counsel then or pray.\nYet if you should forget me for a while\nAnd afterwards remember, do not grieve:\nFor if the darkness and corruption leave\nA vestige of the thoughts that once I had,\nBetter by far you should forget and smile\nThan that you should remember and be sad.\n\n<i>Christina Rossetti (1830–1894) </i>\n"
    set samples(verse,2) " <b><big>The Tyger</big></b>\nBy William Blake\n\nTyger Tyger, burning bright,\nIn the forests of the night;\nWhat immortal hand or eye,\nCould frame thy fearful symmetry?\n\nIn what distant deeps or skies. \nBurnt the fire of thine eyes?\nOn what wings dare he aspire?\nWhat the hand, dare seize the fire?\n\nAnd what shoulder, & what art,\nCould twist the sinews of thy heart?\nAnd when thy heart began to beat,\nWhat dread hand? & what dread feet?\n\nWhat the hammer? what the chain,\nIn what furnace was thy brain?\nWhat the anvil? what dread grasp,\nDare its deadly terrors clasp!\n\nWhen the stars threw down their spears\nAnd water'd heaven with their tears:\nDid he smile his work to see?\nDid he who made the Lamb make thee?\n\nTyger Tyger burning bright,\nIn the forests of the night:\nWhat immortal hand or eye,\nDare frame thy fearful symmetry?\n"
    set samples(verse,3) "<b><big>prajñāpāramita-hṛdayam sūtra</big></b>\n\noṃ namo bhagavatyai ārya prajñāpāramitāyai!\n\nārya-avalokiteśvaro bodhisattvo gambhīrāṃ prajñāpāramitā caryāṃ caramāṇo vyavalokayati sma:\npanca-skandhās tāṃś ca svābhava śūnyān paśyati sma.\niha śāriputra: rūpaṃ śūnyatā śūnyataiva rūpaṃ;\nrūpān na pṛthak śūnyatā śunyatāyā na pṛthag rūpaṃ; \nyad rūpaṃ sā śūnyatā; ya śūnyatā tad rūpaṃ.\nevam eva vedanā saṃjñā saṃskāra vijñānaṃ.\niha śāriputra: sarva-dharmāḥ śūnyatā-lakṣaṇā, anutpannā aniruddhā, amalā avimalā, anūnā aparipūrṇāḥ.\ntasmāc chāriputra śūnyatayāṃ na rūpaṃ na vedanā na saṃjñā na saṃskārāḥ na vijñānam.\nna cakṣuḥ-śrotra-ghrāna-jihvā-kāya-manāṃsi.\nna rūpa-śabda-gandha-rasa-spraṣṭavaya-dharmāh.\nNa cakṣūr-dhātur. yāvan na manovijñāna-dhātuḥ.\na-avidyā na-avidyā-kṣayo.\nyāvan na jarā-maraṇam na jarā-maraṇa-kṣayo.\nna duhkha-samudaya-nirodha-margā.\nNa jñānam, na prāptir na-aprāptiḥ.\ntasmāc chāriputra aprāptitvād bodhisattvasya prajñāpāramitām āśritya viharatyacittāvaraṇaḥ.\ncittāvaraṇa-nāstitvād atrastro viparyāsa-atikrānto niṣṭhā-nirvāṇa-prāptaḥ.\ntryadhva-vyavasthitāḥ sarva-buddhāḥ prajñāpāramitām āśrityā-anuttarāṃ samyaksambodhim abhisambuddhāḥ.\ntasmāj jñātavyam: prajñāpāramitā mahā-mantro mahā-vidyā mantro 'nuttara-mantro samasama-mantraḥ, sarva duḥkha praśamanaḥ,\nsatyam amithyatāt. prajñāpāramitāyām ukto mantraḥ.\n\ntadyathā: <b>gate gate pāragate pārasaṃgate bodhi svāhā.</b>\n\niti prajñāpāramitā-hṛdayam samāptam."
    set samples(verse,4) "道可道，非恆道；\n名可名，非恆名。\n無名天地之始；\n有名萬物之母。\n故，\n恆無欲也，以觀其妙；\n恆有欲也，以觀其徼。\n此兩者同出而異名，\n同謂之玄。\n玄之又玄，眾妙之門。\n\n天下皆知美之爲美，\n斯惡已；\n皆知善之爲善，\n斯不善已。\n故\n有無相生，\n難易相成，\n長短相形，\n高下相傾，\n音聲相和，\n前後相隨。\n是以\n聖人處無爲之事，\n行不言之敎，\n萬物作焉而不辭，\n生而不有，\n爲而不恃，\n功成而弗居。\n夫唯弗居，是以不去。\n"
    set samples(verse,5) "<b><big>My Mind to me a Kingdom is</big></b>\nMy mind to me a kingdom is;\n       Such perfect joy therein I find\n   That it excels all other bliss\n       Which God or nature hath assign'd.\n   Though much I want that most would have,\n   Yet still my mind forbids to crave.\n\n   No princely port, nor wealthy store,\n       No force to win a victory,\n   No wily wit to salve a sore,\n      No shape to win a loving eye;\n  To none of these I yield as thrall,—\n  For why? my mind despise them all.\n\n  I see that plenty surfeit oft,\n      And hasty climbers soonest fall;\n  I see that such as are aloft\n      Mishap doth threaten most of all.\n  These get with toil and keep with fear;\n  Such cares my mind can never bear.\n\n  I press to bear no haughty sway,\n      I wish no more than may suffice,\n  I do no more than well I may,\n      Look, what I want my mind supplies.\n  Lo ! thus I triumph like a king,\n  My mind content with anything.\n\n  I laugh not at another's loss,\n      Nor grudge not at another's gain;\n  No worldly waves my mind can toss;\n      I brook that is another's bane.\n  I fear no foe, nor fawn on friend,\n  I loathe not life, nor dread mine end.\n\n  My wealth is health and perfect ease,\n      And conscience clear my chief defence;\n  I never seek by bribes to please,\n      Nor by desert to give offence.\n  Thus do I live, thus will I die,—\n  Would all did so as well as I\n\n<i>Sir Edward Dyer (1543-1607)</i>\n"
    variable options
    variable commands
    variable subCommands
    variable descriptions
    variable action_count 0
    variable data_store
    variable signal_handlers
    variable ptr_to_cmd
    variable entry_vars; variable label_vars
    variable entry_updating; variable label_updating
    variable LIBRARY_VERSION "1.0.0-rc1"

    set HORIZONTAL 0; set VERTICAL 1
    set POLICY_ALWAYS 0; set POLICY_AUTOMATIC 1; set POLICY_NEVER 2

    variable policy_map
    dict set policy_map always 0; dict set policy_map automatic 1; dict set policy_map never 2

    variable orientation_map
    dict set orientation_map horizontal 0; dict set orientation_map vertical 1

    variable wrap_mode_map
    dict set wrap_mode_map none 0
    dict set wrap_mode_map char 1
    dict set wrap_mode_map word 2
    dict set wrap_mode_map wordChar 3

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

    array set descriptions {
        global,init "Initializes the GTK4 library and FFI bridge. Must be called before any other gcl command."
        global,mainLoop "Enters the GTK main event loop. This command blocks until all top-level windows are closed."
        global,widgets "Returns a list of all available widget constructor commands."
        global,commands "Returns a sorted list of all implemented gcl commands."
        global,signalEmit "Programmatically triggers a GTK signal on a specific widget."
        global,monitors "Returns the number of connected physical monitors."
        global,update "Processes all pending GTK events once without blocking."
        global,css "Applies CSS styles or queries CSS metadata for widgets."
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
        
        picture "A widget that displays a single image."
        picture,-file "Path to the image file to load."
        picture,-keepAspectRatio "Whether to preserve the image aspect ratio when resizing."
        picture,-canShrink "Whether the picture can be made smaller than its natural size."
        picture,-contentFit "Sets how the content is fit to the widget (0: fill, 1: contain, 2: cover, 3: scale-down, 4: none)."
        picture,-paintable "The GdkPaintable object (e.g. GdkTexture pointer) to display."
        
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
        fileDialog,-fileFilters "A list of filters to restrict file selection. Format: { { 'Name' {$.ext} } ... }"
        fileDialog,-initialName "The suggested filename to show."
        fileDialog,-initialFolder "The folder to open the dialog in."
        fileDialog,-initialFile "The specific file to pre-select."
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
        common,parent "Returns the Tcl command of the parent widget."
        common,pointer "Returns the internal C pointer to the GTK widget."
        common,type "Returns the widget type name (e.g., 'window', 'button')."
        
        window "A top-level application window."
        window,-title "The text displayed in the window's title bar."
        window,-x "The horizontal position of the window (X11 only)."
        window,-y "The vertical position of the window (X11 only)."
        window,-geometry "Sets the window position and size as a list {x y width height}."
        window,-monitor "The index of the monitor the window is currently on (R) or a target monitor for fullscreen (W)."
        window,moveToMonitor "Moves the window to a specific monitor (triggers fullscreen mode)."
        window,center "Positions the window at the center of the current monitor (uses X11 backdoor if available)."
        window,centre "Alias for center."
        window,close "Requests the window to be closed."
        window,setFocus "Moves keyboard focus to a specific child widget."
        window,-width "The default width of the window in pixels."
        window,-height "The default height of the window in pixels."
        window,-resizable "Whether the user can resize the window."
        window,-modal "Whether the window should be modal (block input to other windows)."
        window,-decorated "Whether the window should be decorated by the window manager."
        window,-deletable "Whether the window can be closed by the user."
        window,-hideOnClose "Whether the window should be hidden instead of destroyed when closed."
        window,-iconName "The name of the icon to display for this window."
        window,-maximized "Whether the window should be maximized."
        window,-fullscreen "Whether the window should be in fullscreen mode."
        window,-transient "The parent window for this transient window."
        window,-destroyWithParent "Whether the window should be destroyed when its transient parent is destroyed."
        window,-setSize "Resizes the window to a proportion of the monitor resolution (e.g., 0.5)."
        window,maximize "Maximizes the window to fill the available screen area."
        window,minimize "Minimizes the window to the taskbar/dock."
        window,present "Presents the window to the user (brings it to front)."
        window,-headerBar "A gcl::headerBar object to be used as the window's custom title bar (Client-Side Decorations)."
        window,-child "The main content widget for the window."
        window,-onDestroy "Callback executed when the window is destroyed."
        window,-onClose "Callback executed when the window close request is issued."
        window,-onRealize "Callback executed when the window is realized (allocated X11/Wayland resources)."
        window,-onMap "Callback executed when the window is mapped to the screen."
        window,-onUnmap "Callback executed when the window is unmapped from the screen."
        window,-onDelete "Alias for -onClose."
        window,-onShow "Alias for -onMap."
        window,-hasToplevelFocus "Read-only. Whether the window currently has the keyboard focus."
        window,-screen "The GdkDisplay object associated with the window."
        
        button "A simple push-button widget that emits a signal when clicked."
        button,-text "The label text displayed on the button."
        button,-onClicked "The Tcl script to execute when the button is pressed.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        button,-iconName "The name of a themed icon to display on the button."
        button,-align "Horizontal alignment of the button content (0: start, 1: end, 2: center, 3: fill)."
        button,-useUnderline "Whether to use an underscore in the text as a mnemonic."
        
        checkButton "A check button widget (toggle)."
        checkButton,-active "Whether the button is checked (1 or 0)."
        checkButton,-text "The label text to display next to the check button."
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
        checkButton,-variable "The name of the Tcl variable to synchronize with the button state."
        checkButton,-onValue "The value assigned to the variable when checked (default: 1)."
        checkButton,-offValue "The value assigned to the variable when unchecked (default: 0)."
        checkButton,-onToggled "The Tcl script to execute when the state changes.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        checkButton,-value "The current value of the widget (matches -onValue or -offValue)."
        checkButton,-onButtonPress "Callback executed when a mouse button is pressed over the check button."
        checkButton,-onButtonRelease "Callback executed when a mouse button is released over the check button."
        checkButton,-onPopupMenu "Callback executed when the popup menu is requested (usually via right click or Menu key)."
        checkButton,-data "User-defined data associated with the widget."
        
        toggleButton "A button that maintains an 'ON' or 'OFF' state (checked/unchecked)."
        toggleButton,-active "Whether the button is currently in the 'ON' state."
        toggleButton,-text "The label text displayed on the button."
        toggleButton,-iconName "The name of a themed icon to display on the button."
        toggleButton,-variable "The name of a Tcl variable to synchronize with the button state."
        toggleButton,-onValue "The value assigned to the variable when active (default: 1)."
        toggleButton,-offValue "The value assigned to the variable when inactive (default: 0)."
        toggleButton,-onToggled "Callback executed when the toggle state changes."
        
        menuButton "A button that displays a popover or menu when clicked."
        menuButton,-label "The text to display on the button."
        menuButton,-iconName "The icon to display on the button."
        menuButton,-popover "The gcl::popover or widget to display when the button is clicked."
        menuButton,-direction "The direction in which the popover should be opened."
        
        label "A widget that displays a limited amount of read-only text."
        label,-text "The text to display."
        label,-variable "Tcl variable linked to the label's text."
        label,-justify "The alignment of the lines in the text of the label (left, right, center)."
        label,-wrap "Whether the text in the label should wrap if it exceeds the widget width."
        label,-align "The horizontal alignment of the text (left, right, center)."
        label,-useMarkup "Whether the label should interpret Pango markup tags."
        label,-selectable "Whether the user can select and copy the label text."
        
        entry "A single-line text entry widget."
        entry,-text "The contents of the entry field."
        entry,-variable "Tcl variable to be linked to the entry's content."
        entry,-editable "Whether the user can edit the text in the entry."
        entry,-visibility "Whether the entry displays characters or masking symbols (e.g. for passwords)."
        entry,-onActivate "Callback executed when the Enter key is pressed in the entry.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        entry,get "Returns the current text of the entry."
        entry,clear "Deletes all text in the entry."
        entry,insert "Inserts text at the current cursor position."
        
        box "A container widget that arranges its children in a single row or column."
        box,-orientation "The direction of the box (horizontal or vertical)."
        box,-spacing "The amount of space between children in pixels."
        box,-homogeneous "Whether all children should be given the same size."
        
        comboBox "A widget that allows selecting an item from a list."
        comboBox,-active "The index of the currently active item."
        comboBox,-variable "The name of the Tcl variable to synchronize with the combo box index."
        comboBox,-onChanged "Callback executed when the selection changes.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        
        spinButton "A widget for entering numeric values with increment/decrement buttons."
        spinButton,-value "The current numeric value."
        spinButton,-onChanged "Callback executed when the value changes.\nSubstitutions: %W (widget), %w (window), %v (value), %d (data)."
        
        scale "A slider widget for selecting a value from a range."
        scale,-value "The current value of the slider."
        scale,-orientation "The orientation of the slider (horizontal or vertical)."
        
        progressBar "A widget that indicates the progress of a long-running operation."
        progressBar,-fraction "The progress fraction (0.0 to 1.0)."
        progressBar,-text "Text to be displayed over the progress bar."
        progressBar,-showText "Whether to show the progress text."
        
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
        aboutDialog,-systemInformation "System information or debug data."
        aboutDialog,-wrapLicense "Whether to wrap the text of the license."
        text "A powerful multi-line text editor widget supporting rich formatting via Pango markup and custom CSS styling."
        text,-text "The text content of the widget. When read, returns the entire buffer content."
        text,-useMarkup "Boolean. If true, the widget interprets Pango markup tags for rich text display."
        text,-wrapMode "The line wrapping mode: none (default), char, word, or wordChar."
        text,-editable "Whether the text can be edited by the user."
        text,-cursorVisible "Whether the insertion cursor is visible."
        text,-acceptsTab "Whether the widget accepts the Tab key for indentation (otherwise it moves focus)."
        text,-indent "The amount of indentation for paragraphs in pixels."
        text,-leftMargin "The left margin of the text area in pixels."
        text,-rightMargin "The right margin of the text area in pixels."
        text,-pixelsAboveLines "Number of pixels of blank space above each line."
        text,-pixelsBelowLines "Number of pixels of blank space below each line."
        text,-pixelsInsideWrap "Number of pixels of blank space between wrapped lines."
        text,lorem "Inserts the standard 'Lorem Ipsum' test paragraph at the current cursor position."
        text,verse "Inserts one of five canonical poems (index 1-5) at the current cursor position. Defaults to index 1."
        
        universal,-style "Raw CSS data to apply directly to the widget, allowing for advanced styling like gradients and pseudo-classes."
        universal,-cssFile "Path to an external CSS file to load and apply to the widget."
        universal,-onButtonPress "Callback executed when a mouse button is pressed on the widget.\nSubstitutions: %W (widget), %x (x position), %y (y position), %w (width), %H (height), %b (button), %d (data)."
        universal,-onButtonRelease "Callback executed when a mouse button is released on the widget.\nSubstitutions: %W (widget), %x (x position), %y (y position), %w (width), %H (height), %b (button), %d (data)."
        
        actionBar "A toolbar displayed at the bottom of a window, usually containing contextual actions."
        
        aspectFrame "A frame that constrains its child to a specific aspect ratio."
        aspectFrame,-ratio "The desired aspect ratio (width / height)."
        aspectFrame,-obeyChild "Whether to ignore the ratio and use the child's natural aspect ratio."
        
        calendar "A widget for displaying and selecting dates."
        calendar,-year "The currently displayed year."
        calendar,-month "The currently displayed month (0-11)."
        calendar,-day "The currently selected day (1-31)."
        
        colorButton "A button that launches a color selection dialog."
        colorButton,-title "The title of the color selection dialog."
        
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
        
        fontButton "A button that launches a font selection dialog."
        fontButton,-title "The title of the font selection dialog."
        
        frame "A bin container with a decorative border and optional label."
        frame,-label "The text displayed in the frame's title area."
        
        grid "A powerful container that arranges children in a flexible 2D grid."
        
        headerBar "A modern title bar replacement that can contain widgets like buttons and search bars."
        headerBar,-showTitleButtons "Whether to show the standard window control buttons (Close, Maximize, Minimize)."
        
        infoBar "An inline message area for displaying important information or alerts."
        infoBar,-messageType "The type of message (info, warning, question, error, other), affecting the background color."
        infoBar,-showCloseButton "Whether to show a close button on the info bar."
        
        linkButton "A button that looks like a hyperlink and opens a URL."
        linkButton,-uri "The URL to open when the button is clicked."
        
        listBox "A container that manages a list of rows, supporting selection and filtering."
        listBox,-selectionMode "The selection mode (none, single, browse, multiple)."
        
        menu "A container for menu items."
        menuBar "A container for top-level menus in a window."
        
        notebook "A tabbed container for organizing content into multiple pages."
        notebook,-scrollable "Whether tabs can be scrolled if they exceed the width."
        notebook,-showTabs "Whether the tab bar is visible."
        notebook,-tabPos "The position of the tabs (top, bottom, left, right)."
        
        paned "A container with two panes separated by a user-adjustable divider."
        paned,-orientation "The orientation of the panes (horizontal or vertical)."
        paned,-position "The position of the divider in pixels."
        paned,add "Adds a child to the paned container. Automatically assigns to start or end child based on current state."
        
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

        window "A top-level application window."
    }

    set options(window) { 
        -title {property title string} 
        -x {special window_pos int}
        -y {special window_pos int}
        -width {property default-width int} 
        -height {property default-height int} 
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
    }
    set options(button) { 
        -text {property label string} 
        -iconName {special button_icon string} 
        -sensitive {property sensitive bool} 
        -onClicked {signal clicked {pointer}} 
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
        -variable {special variable_sync string}
        -wrap {property wrap bool} 
        -align {special align enum}
        -useMarkup {property use-markup bool}
        -selectable {property selectable bool}
        -justify {property justify int}
        -ellipsize {property ellipsize int}
        -maxWidthChars {property max-width-chars int}
        -lines {property lines int}
        -xalign {property xalign float}
        -yalign {property yalign float}
    }
    set options(entry) { 
        -text {property text string} 
        -placeholder {property placeholder-text string} 
        -onActivate {signal activate {pointer}} 
        -editable {property editable bool}
        -visibility {property visibility bool}
        -variable {special entry_variable string}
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
        -onChanged {signal changed {pointer}}
        -useMarkup {special use_markup bool}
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
    set options(comboBox) { -active {property active int} -onChanged {signal changed {pointer}} -variable {special variable string} }
    set options(spinButton) { -value {property value double} -onChanged {signal value-changed {pointer}} }
    set options(scale) { -value {special range_value double} -orientation {property orientation int} -onChanged {signal value-changed {pointer}} }
    set options(progressBar) { -fraction {property fraction double} -text {property text string} -showText {property show-text bool} }
    set options(image) { 
        -file           {special image_file string} 
        -iconName       {special image_icon string} 
        -stock          {special image_icon string} 
        -pixelSize      {property pixel-size int} 
    }
    set options(frame) { -label {property label string} -child {special child widget} }
    set options(scrolledWindow) { -hPolicy {property hscrollbar-policy int} -vPolicy {property vscrollbar-policy int} -scrollbar {special scrollbar list} -child {special child widget} }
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
        -systemInformation {property system-information string}
        -wrapLicense {property wrap-license bool}
    }]
    set options(actionBar) {}
    set options(aspectFrame) { -ratio {property ratio float} -obeyChild {property obey-child bool} }
    set options(calendar) { -year {property year int} -month {property month int} -day {property day int} }
    set options(colorButton) { -title {property title string} }
    set options(dialog) { -title {property title string} }
    set options(expander) { -label {property label string} -expanded {property expanded bool} -child {special child widget} }
    set options(flowBox) { -spacing {property column-spacing int} -homogeneous {property homogeneous bool} }
    set options(fontButton) { -title {property title string} }
    set options(headerBar) { -showTitleButtons {property show-title-buttons bool} }
    set options(infoBar) { -messageType {property message-type int} -showCloseButton {property show-close-button bool} }
    set options(linkButton) { -uri {property uri string} }
    set options(listBox) { -selectionMode {property selection-mode int} }
    set options(paned) { -orientation {special orientation enum} -position {property position int} }
    
    set options(textTag) {
        -name           {property name string}
        -background     {property background-rgba rgba}
        -foreground     {property foreground-rgba rgba}
        -font           {property font string}
        -weight         {property weight int}
        -style          {property style int}
        -underline      {property underline int}
        -strikethrough  {property strikethrough bool}
        -scale          {property scale double}
        -editable       {property editable bool}
        -invisible      {property invisible bool}
        -justification  {property justification int}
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
    set options(revealer) { -revealChild {property reveal-child bool} -transitionType {property transition-type int} -child {special child widget} }
    set options(searchBar) { -searchModeEnabled {property search-mode-enabled bool} -child {special child widget} }
    set options(separator) { -orientation {special orientation enum} }
    set options(spinner) { -active {property spinning bool} }
    set options(stack) { -transitionType {property transition-type int} -visibleChild {property visible-child-name string} }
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
    set options(grid) {}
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
    set options(picture) {
        -file {special file string}
        -keepAspectRatio {property keep-aspect-ratio bool}
        -canShrink {property can-shrink bool}
        -contentFit {property content-fit int}
        -paintable {property paintable object}
    }
    set options(searchEntry) {
        -onSearchChanged {signal search-changed {}}
        -onActivate {signal activate {}}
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

    set commands(universal) {configure cget show hide destroy pointer type class parent add child commands options description}
    set commands(text) {add clear copy cut dump get getCursor getLength getLineCount getMarkup insert insertMarkup load lorem mark options paste redo replace save scrollToMark search select selection set setCursor tag type undo verse}
    set commands(entry) {insert clear get}
    set commands(fileChooser) {show get}
    set commands(comboBox) {append}
    set commands(image) {set}
    set commands(window) {maximize unmaximize fullscreen unfullscreen minimize iconify present beep center centre defaultSize remove moveToMonitor}
    set commands(paned) {add}
    set commands(menu) {add}
    set commands(menuItem) {configure cget}
    set commands(menuBar) {configure cget}

    set commands(overlay) {addOverlay}
    set commands(popover) {popup popdown}
    set commands(fileDialog) {open save}

    set subCommands(text,tag) {add apply clear cget configure create delete get names remove cmds options}
    set subCommands(text,mark) {create delete getIndex move cmds options}


    proc posToIter {buf_ptr pos iter_ptr} {
        ::switch -- $pos {
            "start" { gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf_ptr pointer $iter_ptr; return 1 }
            "end" { gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf_ptr pointer $iter_ptr; return 1 }
            "insert" - "cursor" {
                set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf_ptr]
                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
                return 1
            }
            "selection_bound" {
                set mark [gtk_ffi::call gtk_text_buffer_get_selection_bound pointer pointer $buf_ptr]
                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
                return 1
            }
            "selectionStart" - "selectionEnd" {
                set it1 [gtk_ffi::malloc 80]; set it2 [gtk_ffi::malloc 80]
                gtk_ffi::call gtk_text_buffer_get_selection_bounds bool pointer $buf_ptr pointer $it1 pointer $it2
                set it [expr {$pos eq "selectionStart" ? $it1 : $it2}]
                set offset [gtk_ffi::call gtk_text_iter_get_offset int pointer $it]
                gtk_ffi::call gtk_text_buffer_get_iter_at_offset void pointer $buf_ptr pointer $iter_ptr int $offset
                gtk_ffi::free $it1; gtk_ffi::free $it2
                return 1
            }
            "wordStart" - "wordEnd" - "sentenceStart" - "sentenceEnd" - "lineStart" - "lineEnd" - "paragraphStart" - "paragraphEnd" {
                set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf_ptr]
                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
                ::switch -- $pos {
                    "wordStart" { gtk_ffi::call gtk_text_iter_backward_word_start bool pointer $iter_ptr }
                    "wordEnd" { gtk_ffi::call gtk_text_iter_forward_word_end bool pointer $iter_ptr }
                    "sentenceStart" { gtk_ffi::call gtk_text_iter_backward_sentence_start bool pointer $iter_ptr }
                    "sentenceEnd" { gtk_ffi::call gtk_text_iter_forward_sentence_end bool pointer $iter_ptr }
                    "lineStart" - "paragraphStart" { gtk_ffi::call gtk_text_iter_set_line_offset void pointer $iter_ptr int 0 }
                    "lineEnd" - "paragraphEnd" { gtk_ffi::call gtk_text_iter_forward_to_line_end bool pointer $iter_ptr }
                }
                return 1
            }
        }
        if {[regexp {^([0-9]+)\.([0-9]+)$} $pos -> line char]} {
            gtk_ffi::call gtk_text_buffer_get_iter_at_line_offset void pointer $buf_ptr pointer $iter_ptr int $line int $char
            return 1
        }
        set mark [gtk_ffi::call gtk_text_buffer_get_mark pointer pointer $buf_ptr string $pos]
        if {$mark != 0} {
            gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
            return 1
        }
        return 0
    }

    proc signalEmit {wid signal} {
        set ptr [$wid pointer]
        gtk_ffi::call g_signal_emit_by_name void pointer $ptr string $signal
    }

    proc signal_callback {cmd script args} {
        set ptr [$cmd pointer]
        set root [gtk_ffi::call gtk_widget_get_root pointer pointer $ptr]
        variable ptr_to_cmd
        set root_cmd ""
        if {[info exists ptr_to_cmd($root)]} { set root_cmd $ptr_to_cmd($root) }

        set map [list %W $cmd %w $root_cmd %T $root_cmd]
        
        set val ""
        if {[catch { set val [$cmd cget -value] }]} {
            if {[catch { set val [$cmd cget -active] }]} {
                catch { set val [$cmd cget -text] }
            }
        }
        if {$val eq ""} { set val "0" }
        lappend map %v $val; lappend map %d [$cmd cget -data]
        
        set i 0; foreach arg $args { lappend map "%$i" $arg; incr i }
        set final_script [string map $map $script]
        uplevel 
    }

    proc entry_var_trace {ptr name1 name2 op} {
        if {[info exists ::gcl::entry_updating($ptr)]} { return }
        set val [set ::$name1]
        gtk_ffi::set_property $ptr "text" string $val
    }

    proc label_var_trace {ptr name1 name2 op} {
        if {[info exists ::gcl::label_updating($ptr)]} { return }
        set val [set ::$name1]
        gtk_ffi::set_property $ptr "label" string $val
    }

    proc entry_changed_cb {ptr var_name args} {
        if {[info exists ::gcl::entry_updating($ptr)]} { return }
        set text [gtk_ffi::get_property $ptr "text" string]
        set ::gcl::entry_updating($ptr) 1
        set ::$var_name $text
        unset ::gcl::entry_updating($ptr)
    }

    proc combo_var_trace {ptr name1 name2 op} {
        if {[info exists ::gcl::combo_updating($ptr)]} { return }
        set val [set ::$name1]
        gtk_ffi::call gtk_combo_box_set_active void pointer $ptr int $val
    }

    proc combo_changed_cb {ptr var_name args} {
        if {[info exists ::gcl::combo_updating($ptr)]} { return }
        set idx [gtk_ffi::call gtk_combo_box_get_active int pointer $ptr]
        set ::gcl::combo_updating($ptr) 1
        set ::$var_name $idx
        unset ::gcl::combo_updating($ptr)
    }

    proc get_ptr {val} {
        if {[info commands $val] ne "" && [catch {$val pointer} ptr] == 0} { return $ptr }
        return $val
    }

    proc create_default_tags {ptr} {
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        set table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer $buf]

        proc add_tag {table name props} {
            set tag [gtk_ffi::call gtk_text_tag_new pointer string $name]
            foreach {prop type val} $props {
                gtk_ffi::set_property $tag $prop $type $val
            }
            gtk_ffi::call gtk_text_tag_table_add void pointer $table pointer $tag
        }

        add_tag $table "<h1>" {weight int 800 scale double 2.0}
        add_tag $table "<h2>" {weight int 700 scale double 1.7}
        add_tag $table "<h3>" {weight int 700 scale double 1.4}
        add_tag $table "<h4>" {weight int 700 scale double 1.2}
        add_tag $table "<h5>" {weight int 700 scale double 1.1}

        add_tag $table "<b>" {weight int 700}
        add_tag $table "<i>" {style int 2}
        add_tag $table "<u>" {underline int 1}
        add_tag $table "<s>" {strikethrough bool 1}
        add_tag $table "<small>" {scale double 0.83}
        add_tag $table "<big>" {scale double 1.2}
        add_tag $table "<tt>" {family string "monospace"}
        add_tag $table "<sub>" {rise int -5000 scale double 0.8}
        add_tag $table "<sup>" {rise int 5000 scale double 0.8}
        add_tag $table "<ul>" {underline int 1}
        add_tag $table "<note>" {background-rgba rgba "yellow" foreground-rgba rgba "black"}

        set colors {black blue cyan gray green magenta orange red white yellow}
        foreach c $colors {
            add_tag $table "<span color='$c'>" [list foreground-rgba rgba $c]
            add_tag $table "<span foreground='$c'>" [list foreground-rgba rgba $c]
            add_tag $table "<span background='$c'>" [list background-rgba rgba $c]
        }

        set sizes {xx-small 0.57 x-small 0.64 small 0.83 medium 1.0 large 1.2 x-large 1.44 xx-large 1.73}
        foreach {s v} $sizes {
            add_tag $table "<span size='$s'>" [list scale double $v]
        }

        set weights {light 300 normal 400 bold 700 ultrabold 800 heavy 900}
        foreach {w v} $weights {
            add_tag $table "<span weight='$w'>" [list weight int $v]
        }

        set stretches {ultracondensed 0 extracondensed 1 condensed 2 semicondensed 3 normal 4 semiexpanded 5 expanded 6 extraexpanded 7 ultraexpanded 8}
        foreach {s v} $stretches {
            add_tag $table "<span stretch='$s'>" [list stretch int $v]
        }

        add_tag $table "<span variant='normal'>" {variant int 0}
        add_tag $table "<span variant='smallcaps'>" {variant int 1}
        
        add_tag $table "<span underline='none'>" {underline int 0}
        add_tag $table "<span underline='single'>" {underline int 1}
        add_tag $table "<span underline='double'>" {underline int 2}
        add_tag $table "<span underline='low'>" {underline int 3}
        add_tag $table "<span underline='error' underline_color='red'>" {underline int 4 underline-rgba rgba "red"}

        add_tag $table "<span face='sans'>" {family string "sans"}
        add_tag $table "<span face='serif'>" {family string "serif"}
    }

    proc insertMarkup {ptr markup pos} {
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        
        set active_tags {}
        set i 0
        set len [string length $markup]
        
        gtk_ffi::call gtk_text_buffer_begin_user_action void pointer $buf

        while {$i < $len} {
            set next_lt [string first "<" $markup $i]
            if {$next_lt == -1} { set next_lt $len }
            
            if {$next_lt > $i} {
                set text [string range $markup $i [expr {$next_lt - 1}]]
                set text [string map {&lt; < &gt; > &amp; & &quot; \" &#39; '} $text]
                
                set iter [gtk_ffi::malloc 80]
                if {[gcl::posToIter $buf $pos $iter]} {
                    set start_mark [gtk_ffi::call gtk_text_buffer_create_mark pointer pointer $buf string "tmp_m_start" pointer $iter bool 1]
                    gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $text int -1
                    
                    if {[llength $active_tags] > 0} {
                        set end_iter [gtk_ffi::malloc 80]
                        gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $start_mark
                        gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $end_iter pointer [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
                        
                        foreach t $active_tags {
                            gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string $t pointer $iter pointer $end_iter
                        }
                        gtk_ffi::free $end_iter
                    }
                    gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer $start_mark
                }
                gtk_ffi::free $iter
                set i $next_lt
            }
            
            if {$i >= $len} break
            
            set next_gt [string first ">" $markup $i]
            if {$next_gt == -1} {
                set i $len
                break
            }
            
            set tag [string range $markup $i $next_gt]
            if {[string index $tag 1] eq "/"} {
                set tags_to_close [string range $tag 2 end-1]
                if {$tags_to_close eq "span"} {
                    set found -1
                    for {set k [expr {[llength $active_tags] - 1}]} {$k >= 0} {incr k -1} {
                        if {[string match "<span$" [lindex $active_tags $k]]} {
                            set found $k
                            break
                        }
                    }
                    if {$found != -1} { set active_tags [lreplace $active_tags $found $found] }
                } else {
                    set full_tag_name "<$tags_to_close>"
                    set found [lsearch -exact $active_tags $full_tag_name]
                    if {$found != -1} { set active_tags [lreplace $active_tags $found $found] }
                }
            } else {
                lappend active_tags $tag
            }
            set i [expr {$next_gt + 1}]
        }
        
        gtk_ffi::call gtk_text_buffer_end_user_action void pointer $buf
    }

    proc configure_widget {cmd_name ptr type opts} {
        variable options; variable policy_map; variable orientation_map; variable wrap_mode_map; variable data_store; variable signal_handlers
        foreach {opt val} $opts {
            if {$opt eq "-tooltip"} { gtk_ffi::set_property $ptr "tooltip-text" string $val; continue }
            if {$opt eq "-data"} { set data_store($ptr) $val; continue }
            if {$opt eq "-style"} { gcl::apply_css $ptr $val; continue }
            if {$opt eq "-canTarget"} {
                gtk_ffi::call gtk_widget_set_can_target void pointer $ptr bool $val
                continue
            }
            if {[dict exists $options($type) $opt]} {
                set entry [dict get $options($type) $opt]; set mode [lindex $entry 0]
                if {$mode eq "property"} {
                    set p_type [lindex $entry 2]
                    set p_val $val
                    if {$p_type eq "object"} { set p_val [gcl::get_ptr $val] }
                    gtk_ffi::set_property $ptr [lindex $entry 1] $p_type $p_val
                } elseif {$mode eq "signal"} {
                    set signal [lindex $entry 1]; set sig_args [lindex $entry 2]
                    set connect_ptr $ptr
                    if {$type eq "text" && ($signal eq "changed" || $signal eq "insert-text" || $signal eq "delete-range")} {
                        set connect_ptr [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    }
                    if {[info exists signal_handlers($connect_ptr,$opt)]} { 
                        gtk_ffi::call g_signal_handler_disconnect void pointer $connect_ptr ulong $signal_handlers($connect_ptr,$opt) 
                    }
                    set id [gtk_ffi::signal_connect $connect_ptr $signal $sig_args [list gcl::signal_callback $cmd_name $val]]
                    set signal_handlers($connect_ptr,$opt) $id
                } elseif {$mode eq "special"} {
                    if {$opt eq "-orientation"} {
                        set orient 0
                        if {$val eq "vertical" || $val == 1} { set orient 1 }
                        gtk_ffi::call gtk_orientable_set_orientation void pointer $ptr int $orient
                    } elseif {$opt eq "-child"} {
                        set child_ptr [gcl::get_ptr $val]
                        if {$type eq "window"} { gtk_ffi::call gtk_window_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "scrolledWindow"} { gtk_ffi::call gtk_scrolled_window_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "expander"} { gtk_ffi::call gtk_expander_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "frame"} { gtk_ffi::call gtk_frame_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "revealer"} { gtk_ffi::call gtk_revealer_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "searchBar"} { gtk_ffi::call gtk_search_bar_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "headerBar"} { gtk_ffi::call gtk_header_bar_set_title_widget void pointer $ptr pointer $child_ptr
                        }
                    } elseif {$opt eq "-align"} {
                        set h 3
                        if {$val eq "left" || $val eq "start"} { set h 1 } elseif {$val eq "right" || $val eq "end"} { set h 2 }
                        gtk_ffi::call gtk_widget_set_halign void pointer $ptr int $h
                    } elseif {$opt eq "-scrollbar"} {
                        set h automatic; set v automatic
                        if {[llength $val] == 2} { set h [lindex $val 0]; set v [lindex $val 1] } else { set h $val; set v $val }
                        gtk_ffi::set_property $ptr "hscrollbar-policy" int [dict get $policy_map $h]
                        gtk_ffi::set_property $ptr "vscrollbar-policy" int [dict get $policy_map $v]
                    } elseif {$opt eq "-value"} {
                        gtk_ffi::call gtk_range_set_value void pointer $ptr double $val
                    } elseif {$opt eq "-file" && $type eq "image"} {
                        gtk_ffi::call gtk_image_set_from_file void pointer $ptr string $val
                    } elseif {($opt eq "-iconName" || $opt eq "-stock") && $type eq "image"} {
                        gtk_ffi::call gtk_image_set_from_icon_name void pointer $ptr string $val
                    } elseif {$opt eq "-iconName" && $type eq "button"} {
                        gtk_ffi::set_property $ptr "icon-name" string $val
                    } elseif {($opt eq "-currentName" || $opt eq "-filename") && $type eq "fileChooser"} {
                        gtk_ffi::call gtk_file_chooser_set_current_name void pointer $ptr string $val
                    } elseif {$opt eq "-currentFolder" && $type eq "fileChooser"} {
                        set gfile [gtk_ffi::call g_file_new_for_path pointer string $val]
                        gtk_ffi::call gtk_file_chooser_set_current_folder bool pointer $ptr pointer $gfile pointer 0
                        gtk_ffi::call g_object_unref void pointer $gfile
                    } elseif {$opt eq "-variable" && ($type eq "entry" || $type eq "comboBox" || $type eq "label")} {
                        set gcl::${type}_vars($ptr) $val
                        if {$type eq "label"} {
                            trace remove variable ::$val write [list gcl::label_var_trace $ptr]
                            trace add variable ::$val write [list gcl::label_var_trace $ptr]
                            if {[info exists ::$val]} { gtk_ffi::set_property $ptr "label" string [set ::$val] }
                        } else {
                            if {$type eq "entry"} {
                                if {[info exists ::$val]} { gtk_ffi::set_property $ptr "text" string [set ::$val] }
                                trace remove variable ::$val write [list gcl::entry_var_trace $ptr]
                                trace add variable ::$val write [list gcl::entry_var_trace $ptr]
                                if {[info exists signal_handlers($ptr,-variable)]} {
                                     gtk_ffi::call g_signal_handler_disconnect void pointer $ptr ulong $signal_handlers($ptr,-variable)
                                }
                                set signal_handlers($ptr,-variable) [gtk_ffi::signal_connect $ptr "changed" {pointer} [list gcl::entry_changed_cb $ptr $val]]
                            } elseif {$type eq "comboBox"} {
                                if {[info exists ::$val]} { gtk_ffi::call gtk_combo_box_set_active void pointer $ptr int [set ::$val] }
                                trace remove variable ::$val write [list gcl::combo_var_trace $ptr]
                                trace add variable ::$val write [list gcl::combo_var_trace $ptr]
                                if {[info exists signal_handlers($ptr,-variable)]} {
                                     gtk_ffi::call g_signal_handler_disconnect void pointer $ptr ulong $signal_handlers($ptr,-variable)
                                }
                                set signal_handlers($ptr,-variable) [gtk_ffi::signal_connect $ptr "changed" {pointer} [list gcl::combo_changed_cb $ptr $val]]
                            }
                        }
                    } elseif {$opt eq "-popover" && $type eq "menuButton"} {
                        set pop_ptr [gcl::get_ptr $val]
                        gtk_ffi::call gtk_menu_button_set_popover void pointer $ptr pointer $pop_ptr
                    } elseif {$opt eq "-label" && $type eq "menuButton"} {
                        gtk_ffi::call gtk_menu_button_set_label void pointer $ptr string $val
                    } elseif {$opt eq "-iconName" && $type eq "menuButton"} {
                        gtk_ffi::call gtk_menu_button_set_icon_name void pointer $ptr string $val
                    } elseif {$opt eq "-fileFilters" && ($type eq "fileChooser" || $type eq "fileDialog")} {
                        if {$type eq "fileDialog"} {
                            set filter_type [gtk_ffi::call gtk_file_filter_get_type ulong]
                            set store [gtk_ffi::call g_list_store_new pointer ulong $filter_type]
                            foreach {filter_name patterns} $val {
                                set filter [gtk_ffi::call gtk_file_filter_new pointer]
                                gtk_ffi::call gtk_file_filter_set_name void pointer $filter string $filter_name
                                foreach p $patterns {
                                    gtk_ffi::call gtk_file_filter_add_pattern void pointer $filter string $p
                                }
                                gtk_ffi::call g_list_store_append void pointer $store pointer $filter
                                gtk_ffi::call g_object_unref void pointer $filter
                            }
                            gtk_ffi::call gtk_file_dialog_set_filters void pointer $ptr pointer $store
                            gtk_ffi::call g_object_unref void pointer $store
                        } else {
                            foreach {filter_name patterns} $val {
                                set filter [gtk_ffi::call gtk_file_filter_new pointer]
                                gtk_ffi::call gtk_file_filter_set_name void pointer $filter string $filter_name
                                foreach p $patterns {
                                    gtk_ffi::call gtk_file_filter_add_pattern void pointer $filter string $p
                                }
                                gtk_ffi::call gtk_file_chooser_add_filter void pointer $ptr pointer $filter
                            }
                        }
                    } elseif {$opt eq "-initialFolder" && $type eq "fileDialog"} {
                        set gfile [gtk_ffi::call g_file_new_for_path pointer string $val]
                        if {$gfile != 0} {
                            gtk_ffi::call gtk_file_dialog_set_initial_folder void pointer $ptr pointer $gfile
                            gtk_ffi::call g_object_unref void pointer $gfile
                        }
                    } elseif {$opt eq "-initialFile" && $type eq "fileDialog"} {
                        set gfile [gtk_ffi::call g_file_new_for_path pointer string $val]
                        if {$gfile != 0} {
                            gtk_ffi::call gtk_file_dialog_set_initial_file void pointer $ptr pointer $gfile
                            gtk_ffi::call g_object_unref void pointer $gfile
                        }
                    } elseif {$opt eq "-fullscreen" && $type eq "window"} {
                        if {$val} { gtk_ffi::call gtk_window_fullscreen void pointer $ptr } else { gtk_ffi::call gtk_window_unfullscreen void pointer $ptr }
                    } elseif {$opt eq "-transient" && $type eq "window"} {
                        set parent_ptr [gcl::get_ptr $val]
                        if {$parent_ptr != 0} { 
                            set parent_top [gtk_ffi::call gtk_widget_get_root pointer pointer $parent_ptr]
                            if {$parent_top == 0} { set parent_top $parent_ptr }
                            gtk_ffi::call gtk_window_set_transient_for void pointer $ptr pointer $parent_top 
                        }
                    } elseif {$opt eq "-geometry" && $type eq "window"} {
                        set w [lindex $val 2]; set h [lindex $val 3]
                        gtk_ffi::call gtk_window_set_default_size void pointer $ptr int $w int $h
                    } elseif {$opt eq "-setSize" && $type eq "window"} {
                        set display [gtk_ffi::call gtk_widget_get_display pointer pointer $ptr]
                        set monitors [gtk_ffi::call gdk_display_get_monitors pointer pointer $display]
                        set monitor [gtk_ffi::call g_list_model_get_item pointer pointer $monitors int 0]
                        if {$monitor != 0} {
                            set geo [gtk_ffi::monitor_geometry $monitor]
                            set sw [lindex $geo 2]; set sh [lindex $geo 3]
                            set w [expr {int($sw  $val)}]; set h [expr {int($sh $ $val)}]
                            gtk_ffi::call gtk_window_set_default_size void pointer $ptr int $w int $h
                        }
                    } elseif {$opt eq "-monitor" && $type eq "window"} {
                        set ::gcl::window_monitor($ptr) $val
                    } elseif {($opt eq "-x" || $opt eq "-y") && $type eq "window"} {
                        set cur_x [expr {[info exists ::gcl::window_x($ptr)] ? $::gcl::window_x($ptr) : 0}]
                        set cur_y [expr {[info exists ::gcl::window_y($ptr)] ? $::gcl::window_y($ptr) : 0}]
                        if {$opt eq "-x"} { set cur_x $val } else { set cur_y $val }
                        set ::gcl::window_x($ptr) $cur_x
                        set ::gcl::window_y($ptr) $cur_y
                        gcl::x11_move $ptr $cur_x $cur_y
                    } elseif {$opt eq "-filename" && $type eq "video"} {
                        set gfile [gtk_ffi::call g_file_new_for_path pointer string $val]
                        gtk_ffi::call gtk_video_set_file void pointer $ptr pointer $gfile
                        gtk_ffi::call g_object_unref void pointer $gfile
                    } elseif {$opt eq "-file" && $type eq "picture"} {
                        set gfile [gtk_ffi::call g_file_new_for_path pointer string $val]
                        gtk_ffi::call gtk_picture_set_file void pointer $ptr pointer $gfile
                        gtk_ffi::call g_object_unref void pointer $gfile
                    } elseif {$opt eq "-headerBar" && $type eq "window"} {
                        set hb_ptr [gcl::get_ptr $val]
                        gtk_ffi::call gtk_window_set_titlebar void pointer $ptr pointer $hb_ptr
                    } elseif {$opt eq "-useMarkup"} {
                        set ::gcl::use_markup($ptr) $val
                        if {$val} { gcl::create_default_tags $ptr }
                    } elseif {$opt eq "-widthGroup" || $opt eq "-heightGroup"} {
                        set mode [expr {$opt eq "-widthGroup" ? 1 : 2}]
                        if {![info exists ::gcl::size_groups($val,$mode)]} {
                            set ::gcl::size_groups($val,$mode) [gtk_ffi::call gtk_size_group_new pointer int $mode]
                        }
                        gtk_ffi::call gtk_size_group_add_widget void pointer $::gcl::size_groups($val,$mode) pointer $ptr
                    } elseif {$opt eq "-activeBackgroundColor" || $opt eq "-normalBackgroundColor" || $opt eq "-prelightBackgroundColor"} {
                        set state ""
                        if {$opt eq "-activeBackgroundColor"} { set state ":checked" }
                        if {$opt eq "-prelightBackgroundColor"} { set state ":hover" }
                        set css "$ { background-color: $val; }"
                        if {$state ne ""} { set css "$$state, $$state contents, $$state check { background-color: $val; }" }
                        gcl::apply_css $ptr $css
                    } elseif {$opt eq "-baseFont"} {
                        gcl::apply_css $ptr "$ { font: $val; }"
                    } elseif {$opt eq "-wrapMode"} {
                        set enum_val [dict get $wrap_mode_map $val]
                        gtk_ffi::set_property $ptr "wrap-mode" int $enum_val
                    } elseif {$opt eq "-logo" && $type eq "aboutDialog"} {
                        set path [string map {"%/" ""} $val]
                        set texture [gtk_ffi::call gdk_texture_new_from_filename pointer string $path pointer 0]
                        if {$texture != 0} {
                            gtk_ffi::call gtk_about_dialog_set_logo void pointer $ptr pointer $texture
                            gtk_ffi::call g_object_unref void pointer $texture
                        }
                    } elseif {$opt eq "-variable" || $opt eq "-onValue" || $opt eq "-offValue" || $opt eq "-value"} {
                        if {$opt eq "-variable"} { set ::gcl::check_vars($ptr) $val }
                        if {$opt eq "-onValue"} { set ::gcl::check_on($ptr) $val }
                        if {$opt eq "-offValue"} { set ::gcl::check_off($ptr) $val }
                        if {![info exists ::gcl::check_on($ptr)]} { set ::gcl::check_on($ptr) 1 }
                        if {![info exists ::gcl::check_off($ptr)]} { set ::gcl::check_off($ptr) 0 }
                        if {$opt eq "-value"} {
                            set is_on [expr {$val eq $::gcl::check_on($ptr)}]
                            gtk_ffi::set_property $ptr "active" bool $is_on
                        }
                        if {[info exists ::gcl::check_vars($ptr)]} {
                            set varname $::gcl::check_vars($ptr)
                            if {[info exists ::$varname]} {
                                set is_on [expr {[set ::$varname] eq $::gcl::check_on($ptr)}]
                                gtk_ffi::set_property $ptr "active" bool $is_on
                            }
                            trace remove variable ::$varname write [list gcl::check_var_trace $ptr]
                            trace add variable ::$varname write [list gcl::check_var_trace $ptr]
                            if {[info exists signal_handlers($ptr,-variable)]} {
                                 gtk_ffi::call g_signal_handler_disconnect void pointer $ptr ulong $signal_handlers($ptr,-variable)
                            }
                            set id [gtk_ffi::signal_connect $ptr "toggled" {} [list gcl::check_toggled_cb $ptr $varname]]
                            set signal_handlers($ptr,-variable) $id
                        }
                        if {$type eq "checkButton" || $type eq "toggleButton"} {
                             set is_on [gtk_ffi::get_property $ptr "active" bool]
                             if {[info exists ::gcl::check_vars($ptr)]} {
                                 set vn $::gcl::check_vars($ptr)
                                 set ::$vn [expr {$is_on ? $::gcl::check_on($ptr) : $::gcl::check_off($ptr)}]
                             }
                        }
                    }
                }
            }
        }
    }

    proc cget_widget {ptr type opt} {
        variable options; variable data_store
        if {$opt eq "-tooltip"} { return [gtk_ffi::get_property $ptr "tooltip-text" string] }
        if {$opt eq "-data"} { return [expr {[info exists data_store($ptr)] ? $data_store($ptr) : ""}] }
        if {[dict exists $options($type) $opt]} {
            set entry [dict get $options($type) $opt]
            if {[lindex $entry 0] eq "property"} { return [gtk_ffi::get_property $ptr [lindex $entry 1] [lindex $entry 2]] }
            if {$opt eq "-active" && ($type eq "comboBox" || $type eq "checkButton" || $type eq "toggleButton")} { 
                if {$type eq "comboBox"} { return [gtk_ffi::call gtk_combo_box_get_active int pointer $ptr] }
                return [gtk_ffi::get_property $ptr "active" bool]
            }
            if {$opt eq "-value"} { 
                if {$type eq "checkButton" || $type eq "toggleButton"} {
                    set is_on [gtk_ffi::get_property $ptr "active" bool]
                    if {$is_on} { return $::gcl::check_on($ptr) } else { return $::gcl::check_off($ptr) }
                }
                return [gtk_ffi::call gtk_range_get_value double pointer $ptr] 
            }
            if {$opt eq "-variable"} { 
                if {[info exists ::gcl::entry_vars($ptr)]} { return $::gcl::entry_vars($ptr) }
                if {[info exists ::gcl::combo_vars($ptr)]} { return $::gcl::combo_vars($ptr) }
                if {[info exists ::gcl::check_vars($ptr)]} { return $::gcl::check_vars($ptr) }
                return ""
            }
            if {$opt eq "-fullscreen" && $type eq "window"} {
                return 0 
            }
            if {$opt eq "-geometry" && $type eq "window"} {
                set w [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
                set h [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
                return [list 0 0 $w $h]
            }
            if {$opt eq "-child"} {
                set child_ptr [gtk_ffi::get_property $ptr "child" object]
                if {$child_ptr == 0} { return "" }
                variable ptr_to_cmd
                if {[info exists ptr_to_cmd($child_ptr)]} { return $ptr_to_cmd($child_ptr) }
                return $child_ptr
            }
            if {$opt eq "-monitor" && $type eq "window"} {
                set display [gtk_ffi::call gtk_widget_get_display pointer pointer $ptr]
                set native [gtk_ffi::call gtk_widget_get_native pointer pointer $ptr]
                if {$native == 0} { return 0 }
                set surface [gtk_ffi::call gtk_native_get_surface pointer pointer $native]
                if {$surface == 0} { return 0 }
                set monitor [gtk_ffi::call gdk_display_get_monitor_at_surface pointer pointer $display pointer $surface]
                if {$monitor == 0} { return 0 }
                set monitors [gtk_ffi::call gdk_display_get_monitors pointer pointer $display]
                set n [gtk_ffi::call g_list_model_get_n_items int pointer $monitors]
                for {set i 0} {$i < $n} {incr i} {
                    if {[gtk_ffi::call g_list_model_get_item pointer pointer $monitors int $i] == $monitor} { return $i }
                }
                return 0
            }
            if {($opt eq "-x" || $opt eq "-y") && $type eq "window"} {
                if {$opt eq "-x"} { return [expr {[info exists ::gcl::window_x($ptr)] ? $::gcl::window_x($ptr) : 0}] }
                return [expr {[info exists ::gcl::window_y($ptr)] ? $::gcl::window_y($ptr) : 0}]
            }
            if {$opt eq "-headerBar" && $type eq "window"} {
                set hb_ptr [gtk_ffi::call gtk_window_get_titlebar pointer pointer $ptr]
                if {$hb_ptr == 0} { return "" }
                variable ptr_to_cmd
                if {[info exists ptr_to_cmd($hb_ptr)]} { return $ptr_to_cmd($hb_ptr) }
                return $hb_ptr
            }
        }
        error "Unknown option '$opt' for widget type '$type'"
    }

    proc create_widget_command {cmd ptr type} {
        variable ptr_to_cmd; set ptr_to_cmd($ptr) $cmd
        variable commands; variable subCommands
        if {$type ne "window" && $type ne "menu" && $type ne "menuItem"} { 
            gtk_ffi::call gtk_widget_set_visible void pointer $ptr bool 1 
        }
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr; set type $type; set cmd_name $cmd
            
            set is_valid 0
            if {[lsearch -exact $gcl::commands(universal) $sub] != -1} { set is_valid 1 }
            if {[info exists gcl::commands($type)] && [lsearch -exact $gcl::commands($type) $sub] != -1} { set is_valid 1 }
            
            if {!$is_valid} {
                error "Unknown command '$sub' for widget type '$type'. Valid commands: [lsort [concat $gcl::commands(universal) [expr {[info exists gcl::commands($type)] ? $gcl::commands($type) : ""}]]]"
            }

            if {[info exists gcl::subCommands($type,$sub)]} {
                set sub_sub [lindex $args 0]
                if {[lsearch -exact $gcl::subCommands($type,$sub) $sub_sub] == -1} {
                    error "Unknown sub-command '$sub_sub' for '$type $sub'. Valid: $gcl::subCommands($type,$sub)"
                }
            }

            switch -- $sub {
                pointer { return $ptr }
                type { return $type }
                configure { gcl::configure_widget $cmd $ptr $type $args }
                popup { gtk_ffi::call gtk_popover_popup void pointer $ptr }
                popdown { gtk_ffi::call gtk_popover_popdown void pointer $ptr }
                open {
                    if {$type ne "fileDialog"} { error "Command 'open' only for fileDialog" }
                    set parent 0; set callback ""
                    foreach {o v} $args {
                        if {$o eq "-parent"} { set parent [gcl::get_ptr $v] }
                        if {$o eq "-callback"} { set callback $v }
                    }
                    set cb_ptr [gtk_ffi::get_async_cb]
                    set data_ptr [gtk_ffi::new_async_data [list gcl::file_dialog_complete $callback "open"]]
                    gtk_ffi::call gtk_file_dialog_open void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr
                }
                save {
                    if {$type eq "fileDialog"} {
                        set parent 0; set callback ""
                        foreach {o v} $args {
                            if {$o eq "-parent"} { set parent [gcl::get_ptr $v] }
                            if {$o eq "-callback"} { set callback $v }
                        }
                        set cb_ptr [gtk_ffi::get_async_cb]
                        set data_ptr [gtk_ffi::new_async_data [list gcl::file_dialog_complete $callback "save"]]
                        gtk_ffi::call gtk_file_dialog_save void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr
                    } elseif {$type eq "text"} {
                        set filename ""; set format "text"
                        set idx 0
                        while {$idx < [llength $args]} {
                            set a [lindex $args $idx]
                            if {$a eq "-format"} {
                                set format [lindex $args [incr $idx]]
                            } else {
                                set filename $a
                            }
                            incr $idx
                        }
                        if {$filename eq ""} { error "save requires a filename" }
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        if {$format eq "markup"} {
                            set iter_start [gtk_ffi::malloc 80]; set iter_end [gtk_ffi::malloc 80]
                            gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf pointer $iter_start
                            gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $iter_end
                            set text [gtk_ffi::get_markup $buf $iter_start $iter_end]
                            gtk_ffi::free $iter_start; gtk_ffi::free $iter_end
                        } elseif {$format eq "tcl"} {
                            set text [gtk_ffi::dump $buf]
                        } else {
                            set iter_start [gtk_ffi::malloc 80]; set iter_end [gtk_ffi::malloc 80]
                            gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf pointer $iter_start
                            gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $iter_end
                            set text [gtk_ffi::call gtk_text_buffer_get_text string pointer $buf pointer $iter_start pointer $iter_end bool 0]
                            gtk_ffi::free $iter_start; gtk_ffi::free $iter_end
                        }
                        set fp [open $filename w]
                        puts -nonewline $fp $text
                        close $fp
                    } else {
                        error "Command 'save' not supported for widget type '$type'"
                    }
                }
                cget { return [gcl::cget_widget $ptr $type [lindex $args 0]] }
                show { 
                    if {"$type" eq "fileChooser"} {
                        gtk_ffi::call gtk_native_dialog_show void pointer $ptr
                    } else {
                        gtk_ffi::call gtk_widget_set_visible void pointer $ptr bool 1
                        if {"$type" eq "window"} { gtk_ffi::call gtk_window_present void pointer $ptr } 
                    }
                }
                hide { gtk_ffi::call gtk_widget_set_visible void pointer $ptr bool 0 }
                destroy {
                    if {[info exists gcl::label_vars($ptr)]} {
                        set var_name [set gcl::label_vars($ptr)]
                        trace remove variable ::$var_name write [list gcl::label_var_trace $ptr]
                        unset gcl::label_vars($ptr)
                    }
                    if {[info exists gcl::entry_vars($ptr)]} {
                        set var_name [set gcl::entry_vars($ptr)]
                        trace remove variable ::$var_name write [list gcl::entry_var_trace $ptr]
                        unset gcl::entry_vars($ptr)
                    }
                    unset -nocomplain gcl::data_store($ptr); unset -nocomplain gcl::ptr_to_cmd($ptr)
                    foreach k [array names gcl::signal_handlers "$ptr,$"] { unset gcl::signal_handlers($k) }
                    if {"$type" eq "window"} { gtk_ffi::call gtk_window_destroy void pointer $ptr } else { gtk_ffi::call g_object_unref void pointer $ptr }
                }
                add {
                    if {[lsearch -exact {box window grid scrolledWindow notebook frame aspectFrame paned expander paned stack actionBar flowBox listBox revealer overlay searchBar headerBar menu popover menuButton} $type] == -1} {
                        error "Command 'add' only for containers"
                    }
                    set child_cmd [lindex $args 0]
                    set child_ptr [$child_cmd pointer]
                    set extra [lrange $args 1 end]
                    switch -- $type {
                        box {
                            gtk_ffi::call gtk_box_append void pointer $ptr pointer $child_ptr 
                            set orient [gtk_ffi::call gtk_orientable_get_orientation int pointer $ptr]
                            set fill [expr {$orient == 0 ? {0 1} : {1 0}}]
                            set expand 0
                            foreach {o v} $extra {
                                if {$o eq "-expand"} { set expand $v }
                                if {$o eq "-fill"} { set fill $v }
                            }
                            if {$orient == 0} {
                                gtk_ffi::call gtk_widget_set_hexpand void pointer $child_ptr bool $expand
                            } else {
                                gtk_ffi::call gtk_widget_set_vexpand void pointer $child_ptr bool $expand
                            }
                            if {[llength $fill] == 1} { set hf $fill; set vf $fill } else { set hf [lindex $fill 0]; set vf [lindex $fill 1] }
                            gtk_ffi::call gtk_widget_set_halign void pointer $child_ptr int [expr {$hf ? 0 : 3}]
                            gtk_ffi::call gtk_widget_set_valign void pointer $child_ptr int [expr {$vf ? 0 : 3}]
                        }
                        actionBar { gtk_ffi::call gtk_action_bar_pack_start void pointer $ptr pointer $child_ptr }
                        flowBox { gtk_ffi::call gtk_flow_box_insert void pointer $ptr pointer $child_ptr int -1 }
                        listBox { gtk_ffi::call gtk_list_box_append void pointer $ptr pointer $child_ptr }
                        grid {
                            set col 0; set row 0; set cw 1; set rh 1
                            foreach {o v} $extra {
                                if {$o eq "-column"} { set col $v }
                                if {$o eq "-row"} { set row $v }
                                if {$o eq "-columnSpan"} { set cw $v }
                                if {$o eq "-rowSpan"} { set rh $v }
                            }
                            gtk_ffi::call gtk_grid_attach void pointer $ptr pointer $child_ptr int $col int $row int $cw int $rh
                        }
                        window { gtk_ffi::call gtk_window_set_child void pointer $ptr pointer $child_ptr }
                        frame { gtk_ffi::call gtk_frame_set_child void pointer $ptr pointer $child_ptr }
                        aspectFrame { gtk_ffi::call gtk_aspect_frame_set_child void pointer $ptr pointer $child_ptr }
                        paned {
                            set start [gtk_ffi::call gtk_paned_get_start_child pointer pointer $ptr]
                            if {$start == 0} {
                                gtk_ffi::call gtk_paned_set_start_child void pointer $ptr pointer $child_ptr
                            } else {
                                gtk_ffi::call gtk_paned_set_end_child void pointer $ptr pointer $child_ptr
                            }
                        }
                        scrolledWindow { gtk_ffi::call gtk_scrolled_window_set_child void pointer $ptr pointer $child_ptr }
                        expander { gtk_ffi::call gtk_expander_set_child void pointer $ptr pointer $child_ptr }
                        overlay { gtk_ffi::call gtk_overlay_set_child void pointer $ptr pointer $child_ptr }
                        revealer { gtk_ffi::call gtk_revealer_set_child void pointer $ptr pointer $child_ptr }
                        notebook {
                            set label "Page"
                            foreach {o v} $extra { if {$o eq "-label"} { set label $v } }
                            set lbl [gtk_ffi::call gtk_label_new pointer string $label]
                            gtk_ffi::call gtk_notebook_append_page int pointer $ptr pointer $child_ptr pointer $lbl
                        }
                        headerBar {
                            set side "start"
                            foreach {o v} $extra {
                                if {$o eq "-side"} { set side $v }
                            }
                            if {$side eq "end"} {
                                gtk_ffi::call gtk_header_bar_pack_end void pointer $ptr pointer $child_ptr
                            } else {
                                gtk_ffi::call gtk_header_bar_pack_start void pointer $ptr pointer $child_ptr
                            }
                        }
                        menu {
                            if {[$child_cmd type] eq "menu"} { gtk_ffi::call g_menu_append_submenu void pointer $ptr string [$child_cmd label] pointer $child_ptr } \
                            else { gtk_ffi::call g_menu_append_item void pointer $ptr pointer $child_ptr }
                        }
                        stack {
                            set name "page[incr ::gcl::widget_count]"
                            set title $name
                            foreach {o v} $extra {
                                if {$o eq "-name"} { set name $v }
                                if {$o eq "-title"} { set title $v }
                            }
                            gtk_ffi::call gtk_stack_add_titled void pointer $ptr pointer $child_ptr string $name string $title
                        }
                        scrolledWindow { gtk_ffi::call gtk_scrolled_window_set_child void pointer $ptr pointer $child_ptr }
                        frame { gtk_ffi::call gtk_frame_set_child void pointer $ptr pointer $child_ptr }
                        aspectFrame { gtk_ffi::call gtk_aspect_frame_set_child void pointer $ptr pointer $child_ptr }
                        expander { gtk_ffi::call gtk_expander_set_child void pointer $ptr pointer $child_ptr }
                        revealer { gtk_ffi::call gtk_revealer_set_child void pointer $ptr pointer $child_ptr }
                        overlay { gtk_ffi::call gtk_overlay_set_child void pointer $ptr pointer $child_ptr }
                        searchBar { gtk_ffi::call gtk_search_bar_set_child void pointer $ptr pointer $child_ptr }
                        popover { gtk_ffi::call gtk_popover_set_child void pointer $ptr pointer $child_ptr }
                        menuButton { gtk_ffi::call gtk_menu_button_set_child void pointer $ptr pointer $child_ptr }
                        default { puts "Warning: add not implemented for $type" }
                    }
                }
                maximize { if {"$type" eq "window"} { gtk_ffi::call gtk_window_maximize void pointer $ptr } }
                unmaximize { if {"$type" eq "window"} { gtk_ffi::call gtk_window_unmaximize void pointer $ptr } }
                fullscreen { if {"$type" eq "window"} { gtk_ffi::call gtk_window_fullscreen void pointer $ptr } }
                unfullscreen { if {"$type" eq "window"} { gtk_ffi::call gtk_window_unfullscreen void pointer $ptr } }
                minimize -
                iconify { if {"$type" eq "window"} { gtk_ffi::call gtk_window_minimize void pointer $ptr } }
                play {
                    if {$type ne "video"} { error "play only for video" }
                    set stream [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]
                    if {$stream != 0} { gtk_ffi::call gtk_media_stream_play void pointer $stream }
                }
                pause {
                    if {$type ne "video"} { error "pause only for video" }
                    set stream [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]
                    if {$stream != 0} { gtk_ffi::call gtk_media_stream_pause void pointer $stream }
                }
                stop {
                    if {$type ne "video"} { error "stop only for video" }
                    set stream [gtk_ffi::call gtk_video_get_media_stream pointer pointer $ptr]
                    if {$stream != 0} { 
                        gtk_ffi::call gtk_media_stream_pause void pointer $stream
                        gtk_ffi::call gtk_media_stream_seek void pointer $stream int64 0
                    }
                }
                present { if {"$type" eq "window"} { gtk_ffi::call gtk_window_present void pointer $ptr } }
                beep { 
                    set disp \[gtk_ffi::call gdk_display_get_default pointer\]
                    if {$disp} { gtk_ffi::call gdk_display_beep void pointer $disp }
                }
                center -
                centre {
                    if {"$type" eq "window"} {
                        set disp \[gtk_ffi::call gtk_widget_get_display pointer pointer $ptr\]
                        set native \[gtk_ffi::call gtk_widget_get_native pointer pointer $ptr\]
                        if {$native != 0} {
                            set surface \[gtk_ffi::call gtk_native_get_surface pointer pointer $native\]
                            if {$surface != 0} {
                                set monitor \[gtk_ffi::call gdk_display_get_monitor_at_surface pointer pointer $disp pointer $surface\]
                                if {$monitor != 0} {
                                    set mgeo \[gtk_ffi::monitor_geometry $monitor\]
                                    set mx \[lindex $mgeo 0\]; set my \[lindex $mgeo 1\]
                                    set mw \[lindex $mgeo 2\]; set mh \[lindex $mgeo 3\]
                                    set ww \[gtk_ffi::call gtk_widget_get_width int pointer $ptr\]
                                    set wh \[gtk_ffi::call gtk_widget_get_height int pointer $ptr\]
                                    set nx \[expr {$mx + ($mw - $ww) / 2}\]
                                    set ny \[expr {$my + ($mh - $wh) / 2}\]
                                    
                                    gtk_ffi::call gtk_window_present void pointer $ptr 
                                    gcl::update
                                    
                                    after 500 \[list gcl::x11_move $ptr $nx $ny\]
                                }
                            }
                        }
                        gtk_ffi::call gtk_window_present void pointer $ptr 
                    }
                }
                close {
                    if {"$type" eq "window"} { gtk_ffi::call gtk_window_close void pointer $ptr }
                }
                setFocus {
                    if {"$type" eq "window"} {
                        set target [lindex $args 0]
                        set target_ptr [gcl::get_ptr $target]
                        if {$target_ptr != 0} {
                            gtk_ffi::call gtk_window_set_focus void pointer $ptr pointer $target_ptr
                        }
                    }
                }
                pointer {
                    return "0 0"
                }
                defaultSize {
                    if {"$type" eq "window" && [llength $args] == 2} {
                        gtk_ffi::call gtk_window_set_default_size void pointer $ptr int [lindex $args 0] int [lindex $args 1]
                    }
                }
                remove {
                    if {"$type" eq "window"} { gtk_ffi::call gtk_window_set_child void pointer $ptr pointer 0 }
                }
                moveToMonitor {
                    if {"$type" eq "window"} {
                        set idx \[lindex $args 0\]
                        set disp \[gtk_ffi::call gtk_widget_get_display pointer pointer $ptr\]
                        set monitors \[gtk_ffi::call gdk_display_get_monitors pointer pointer $disp\]
                        set monitor \[gtk_ffi::call g_list_model_get_item pointer pointer $monitors int $idx\]
                        if {$monitor != 0} {
                            gtk_ffi::call gtk_window_fullscreen_on_monitor void pointer $ptr pointer $monitor
                        }
                    }
                }
                set {
                    set val [lindex $args 0]
                    if {"$type" eq "entry"} {
                        gtk_ffi::call gtk_editable_set_text void pointer $ptr string $val
                    } elseif {"$type" eq "text"} {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string $val int -1
                    }
                }
                get {
                    if {"$type" eq "fileChooser"} {
                        set is_multi [gtk_ffi::call gtk_file_chooser_get_select_multiple bool pointer $ptr]
                        if {$is_multi} {
                            set list_model [gtk_ffi::call gtk_file_chooser_get_files pointer pointer $ptr]
                            if {$list_model == 0} { return "" }
                            set n [gtk_ffi::call g_list_model_get_n_items int pointer $list_model]
                            set res {}
                            for {set i 0} {$i < $n} {incr i} {
                                set gfile [gtk_ffi::call g_list_model_get_item pointer pointer $list_model int $i]
                                set path [gtk_ffi::call g_file_get_path string pointer $gfile]
                                lappend res $path
                                gtk_ffi::call g_object_unref void pointer $gfile
                            }
                            gtk_ffi::call g_object_unref void pointer $list_model
                            return $res
                        }
                        set gfile [gtk_ffi::call gtk_file_chooser_get_file pointer pointer $ptr]
                        if {$gfile == 0} { return "" }
                        set path [gtk_ffi::call g_file_get_path string pointer $gfile]
                        gtk_ffi::call g_object_unref void pointer $gfile
                        return $path
                    }
                    if {"$type" eq "entry"} {
                        return [gtk_ffi::call gtk_entry_get_text string pointer $ptr]
                    } elseif {"$type" eq "text"} {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        if {[llength $args] >= 2} {
                            set start_pos [lindex $args 0]; set end_pos [lindex $args 1]
                            set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                            set txt ""
                            if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                                set txt [gtk_ffi::call gtk_text_buffer_get_text string pointer $buf pointer $iter1 pointer $iter2 bool 0]
                            }
                            gtk_ffi::free $iter1; gtk_ffi::free $iter2
                            return $txt
                        }
                        return [gtk_ffi::get_text $buf]
                    }
                    return ""
                }
                index {
                    if {$type eq "text"} {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        set pos [lindex $args 0]
                        set iter [gtk_ffi::malloc 80]
                        if {[gcl::posToIter $buf $pos $iter]} {
                            set line [gtk_ffi::call gtk_text_iter_get_line int pointer $iter]
                            set char [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter]
                            gtk_ffi::free $iter
                            return "$line.$char"
                        }
                        gtk_ffi::free $iter; return ""
                    }
                }
                insert {
                    set val [lindex $args 0]
                    if {"$type" eq "entry"} {
                        gtk_ffi::call gtk_editable_insert_text void pointer $ptr string $val int [string length $val] pointer 0
                    } elseif {"$type" eq "text"} {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        if {[llength $args] > 1} { set pos [lindex $args 1] } else { set pos "insert" }
                        if {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} {
                            gcl::insertMarkup $ptr $val $pos
                        } else {
                            set iter [gtk_ffi::malloc 80]
                            if {[gcl::posToIter $buf $pos $iter]} {
                                gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $val int -1
                            }
                            gtk_ffi::free $iter
                        }
                    }
                }
                child {
                    if {[llength $args] > 0} {
                        set child_cmd [lindex $args 0]
                        $cmd_name configure -child $child_cmd
                    } else {
                        return [$cmd_name cget -child]
                    }
                }
                clear {
                    if {"$type" eq "entry"} {
                        gtk_ffi::call gtk_editable_set_text void pointer $ptr string ""
                    } elseif {"$type" eq "text"} {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string "" int 0
                    }
                }
                append { 
                    if {"$type" eq "comboBox"} { 
                        gtk_ffi::call gtk_combo_box_text_append_text void pointer $ptr string [lindex $args 0] 
                    } elseif {"$type" eq "text"} {
                        set val [lindex $args 0]
                        if {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} {
                            gcl::insertMarkup $ptr $val "end"
                        } else {
                            set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                            gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer $buf string $val int -1
                        }
                    }
                }
                erase {
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set start_pos [lindex $args 0]; set end_pos [expr {[llength $args] > 1 ? [lindex $args 1] : "$start_pos + 1c"}]
                    set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                    if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                        gtk_ffi::call gtk_text_buffer_delete void pointer $buf pointer $iter1 pointer $iter2
                    }
                    gtk_ffi::free $iter1; gtk_ffi::free $iter2
                }
                tag {
                    if {$type ne "text"} { error "Command 'tag' is only valid for text widgets" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer $buf]
                    set tag_sub [lindex $args 0]
                    if {$tag_sub eq "cmds"} { return $gcl::subCommands(text,tag) }
                    if {$tag_sub eq "options"} { return [lsort [dict keys $gcl::options(textTag)]] }
                    switch -- $tag_sub {
                        create {
                            set tag_name [lindex $args 1]; set tag_args [lrange $args 2 end]
                            set tag [gtk_ffi::call gtk_text_tag_new pointer string $tag_name]
                            gtk_ffi::call gtk_text_tag_table_add void pointer $table pointer $tag
                            if {[llength $tag_args] > 0} { gcl::configure_widget $cmd $tag textTag $tag_args }
                            return $tag_name
                        }
                        configure {
                            set tag_name [lindex $args 1]; set tag_args [lrange $args 2 end]
                            set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]
                            if {$tag == 0} { error "Tag '$tag_name' not found" }
                            gcl::configure_widget $cmd $tag textTag $tag_args
                        }
                        cget {
                            set tag_name [lindex $args 1]; set tag_args [lrange $args 2 end]
                            set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]
                            if {$tag == 0} { error "Tag '$tag_name' not found" }
                            return [gcl::cget_widget $tag textTag [lindex $tag_args 0]]
                        }
                        add {
                            set tag_name [lindex $args 1]; set start_pos [lindex $args 2]; set end_pos [lindex $args 3]
                            set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                            if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                                gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string $tag_name pointer $iter1 pointer $iter2
                            }
                            gtk_ffi::free $iter1; gtk_ffi::free $iter2
                        }
                        apply {
                            set start_pos [lindex $args 1]; set end_pos [lindex $args 2]
                            set tag_list {}
                            if {[lindex $args 3] eq "-tags"} { set tag_list [lindex $args 4] } else { set tag_list [lindex $args 3] }
                            set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                            if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                                foreach tag_name $tag_list {
                                    gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string $tag_name pointer $iter1 pointer $iter2
                                }
                            }
                            gtk_ffi::free $iter1; gtk_ffi::free $iter2
                        }
                        clear {
                            set tag_names [gtk_ffi::get_tag_names $table]
                            foreach tag_name $tag_names {
                                set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]
                                if {$tag != 0} {
                                    gtk_ffi::call gtk_text_tag_table_remove void pointer $table pointer $tag
                                }
                            }
                        }
                        get {
                            set pos [lindex $args 1]
                            set iter [gtk_ffi::malloc 80]
                            set names {}
                            if {[gcl::posToIter $buf $pos $iter]} {
                                set slist [gtk_ffi::call gtk_text_iter_get_tags pointer pointer $iter]
                                set cur $slist
                                while {$cur != 0} {
                                    set tag [gtk_ffi::peek $cur 0 pointer]
                                    set name [gtk_ffi::get_property $tag name string]
                                    if {$name ne ""} { lappend names $name }
                                    set cur [gtk_ffi::peek $cur 8 pointer]
                                }
                                gtk_ffi::call g_slist_free void pointer $slist
                            }
                            gtk_ffi::free $iter
                            return $names
                        }
                        remove {
                            if {[llength $args] == 4} {
                                set start_pos [lindex $args 1]; set end_pos [lindex $args 2]; set tag_list [lindex $args 3]
                                set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                                if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                                    foreach tag_name $tag_list {
                                        gtk_ffi::call gtk_text_buffer_remove_tag_by_name void pointer $buf string $tag_name pointer $iter1 pointer $iter2
                                    }
                                }
                                gtk_ffi::free $iter1; gtk_ffi::free $iter2
                            } else {
                                set tag_name [lindex $args 1]; set start_pos [lindex $args 2]; set end_pos [lindex $args 3]
                                set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                                if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                                    gtk_ffi::call gtk_text_buffer_remove_tag_by_name void pointer $buf string $tag_name pointer $iter1 pointer $iter2
                                }
                                gtk_ffi::free $iter1; gtk_ffi::free $iter2
                            }
                        }
                        delete {
                            set tag_name [lindex $args 1]
                            set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer $table string $tag_name]
                            if {$tag != 0} { gtk_ffi::call gtk_text_tag_table_remove void pointer $table pointer $tag }
                        }
                        names {
                            return [gtk_ffi::get_tag_names $table]
                        }
                        default { error "Unknown tag sub-command: $tag_sub" }
                    }
                }
                mark {
                    if {$type ne "text"} { error "Command 'mark' is only valid for text widgets" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set mark_sub [lindex $args 0]
                    if {$mark_sub eq "cmds"} { return $gcl::subCommands(text,mark) }
                    if {$mark_sub eq "options"} { return [lsort [dict keys $gcl::options(textMark)]] }
                    switch -- $mark_sub {
                        create {
                            set mark_name [lindex $args 1]; set pos [lindex $args 2]
                            set gravity 0
                            foreach {o v} [lrange $args 3 end] { if {$o eq "-leftGravity"} { set gravity $v } }
                            set iter [gtk_ffi::malloc 80]
                            if {[gcl::posToIter $buf $pos $iter]} {
                                gtk_ffi::call gtk_text_buffer_create_mark pointer pointer $buf string $mark_name pointer $iter bool $gravity
                            }
                            gtk_ffi::free $iter
                        }
                        move {
                            set mark_name [lindex $args 1]; set pos [lindex $args 2]
                            set iter [gtk_ffi::malloc 80]
                            if {[gcl::posToIter $buf $pos $iter]} {
                                gtk_ffi::call gtk_text_buffer_move_mark_by_name void pointer $buf string $mark_name pointer $iter
                            }
                            gtk_ffi::free $iter
                        }
                        delete {
                            gtk_ffi::call gtk_text_buffer_delete_mark_by_name void pointer $buf string [lindex $args 1]
                        }
                        getIndex {
                            set mark_name [lindex $args 1]
                            set mark [gtk_ffi::call gtk_text_buffer_get_mark pointer pointer $buf string $mark_name]
                            if {$mark != 0} {
                                set iter [gtk_ffi::malloc 80]
                                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark
                                set line [gtk_ffi::call gtk_text_iter_get_line int pointer $iter]
                                set char [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter]
                                gtk_ffi::free $iter
                                return "$line.$char"
                            }
                            return ""
                        }
                    }
                }
                undo {
                    if {$type ne "text"} { error "Command 'undo' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::call gtk_text_buffer_undo void pointer $buf
                }
                redo {
                    if {$type ne "text"} { error "Command 'redo' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::call gtk_text_buffer_redo void pointer $buf
                }
                getLineCount {
                    if {$type ne "text"} { error "Command 'getLineCount' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    return [gtk_ffi::call gtk_text_buffer_get_line_count int pointer $buf]
                }
                getLength {
                    if {$type ne "text"} { error "Command 'getLength' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    return [gtk_ffi::call gtk_text_buffer_get_char_count int pointer $buf]
                }
                setCursor {
                    if {$type ne "text"} { error "Command 'setCursor' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set pos [lindex $args 0]
                    set iter [gtk_ffi::malloc 80]
                    if {[gcl::posToIter $buf $pos $iter]} {
                        gtk_ffi::call gtk_text_buffer_place_cursor void pointer $buf pointer $iter
                    }
                    gtk_ffi::free $iter
                }
                getCursor {
                    if {$type ne "text"} { error "Command 'getCursor' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
                    set iter [gtk_ffi::malloc 80]
                    gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark
                    set line [gtk_ffi::call gtk_text_iter_get_line int pointer $iter]
                    set offset [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter]
                    gtk_ffi::free $iter
                    return "$line.$offset"
                }
                scrollToMark {
                    if {$type ne "text"} { error "Command 'scrollToMark' only for text" }
                    set mark_name [lindex $args 0]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set mark [gtk_ffi::call gtk_text_buffer_get_mark pointer pointer $buf string $mark_name]
                    if {$mark != 0} {
                         gtk_ffi::call gtk_text_view_scroll_to_mark void pointer $ptr pointer $mark double 0.0 bool 0 double 0.0 double 0.0
                    }
                }
                search {
                    if {$type ne "text"} { error "Command 'search' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set pattern ""; set start_pos "1.0"; set flags 0
                    set idx 0
                    while {$idx < [llength $args]} {
                        set arg [lindex $args $idx]
                        if {$arg eq "-nocase"} { set flags [expr {$flags | 1}] } \
                        elseif {$arg eq "-backwards"} { 
                        } \
                        else {
                             set pattern $arg
                             if {$idx + 1 < [llength $args]} { set start_pos [lindex $args [expr {$idx + 1}]] }
                             break
                        }
                        incr idx
                    }
                    set iter_start [gtk_ffi::malloc 80]; set iter_match_start [gtk_ffi::malloc 80]; set iter_match_end [gtk_ffi::malloc 80]
                    set res ""
                    if {[gcl::posToIter $buf $start_pos $iter_start]} {
                        set found [gtk_ffi::call gtk_text_iter_forward_search bool pointer $iter_start string $pattern int $flags pointer $iter_match_start pointer $iter_match_end pointer 0]
                        if {$found} {
                            set line [gtk_ffi::call gtk_text_iter_get_line int pointer $iter_match_start]
                            set offset [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $iter_match_start]
                            set res "$line.$offset"
                        }
                    }
                    gtk_ffi::free $iter_start; gtk_ffi::free $iter_match_start; gtk_ffi::free $iter_match_end
                    return $res
                }
                copy {
                    if {$type ne "text"} { error "Command 'copy' only for text" }
                    set clipboard [gtk_ffi::call gtk_widget_get_clipboard pointer pointer $ptr]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::call gtk_text_buffer_copy_clipboard void pointer $buf pointer $clipboard
                }
                cut {
                    if {$type ne "text"} { error "Command 'cut' only for text" }
                    set clipboard [gtk_ffi::call gtk_widget_get_clipboard pointer pointer $ptr]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::call gtk_text_buffer_cut_clipboard void pointer $buf pointer $clipboard bool 1
                }
                paste {
                    if {$type ne "text"} { error "Command 'paste' only for text" }
                    set clipboard [gtk_ffi::call gtk_widget_get_clipboard pointer pointer $ptr]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::call gtk_text_buffer_paste_clipboard void pointer $buf pointer $clipboard pointer 0 bool 1
                }
                select {
                    if {$type ne "text"} { error "Command 'select' only for text" }
                    set sub_select [lindex $args 0]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    switch -- $sub_select {
                        set {
                            set start_pos [lindex $args 1]
                            set end_pos [lindex $args 2]
                            set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                            if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                                gtk_ffi::call gtk_text_buffer_select_range void pointer $buf pointer $iter1 pointer $iter2
                            }
                            gtk_ffi::free $iter1; gtk_ffi::free $iter2
                        }
                        clear {
                            set iter [gtk_ffi::malloc 80]
                            set insert [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
                            gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $insert
                            gtk_ffi::call gtk_text_buffer_select_range void pointer $buf pointer $iter pointer $iter
                            gtk_ffi::free $iter
                        }
                    }
                }
                selection {
                    if {$type ne "text"} { error "Command 'selection' only for text" }
                    set sub_sel [lindex $args 0]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    switch -- $sub_sel {
                        get {
                            set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                            set has_sel [gtk_ffi::call gtk_text_buffer_get_selection_bounds bool pointer $buf pointer $iter1 pointer $iter2]
                            if {$has_sel} {
                                set text [gtk_ffi::call gtk_text_buffer_get_text string pointer $buf pointer $iter1 pointer $iter2 bool 0]
                                gtk_ffi::free $iter1; gtk_ffi::free $iter2
                                return $text
                            }
                            gtk_ffi::free $iter1; gtk_ffi::free $iter2
                            return ""
                        }
                        delete {
                            set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                            set has_sel [gtk_ffi::call gtk_text_buffer_get_selection_bounds bool pointer $buf pointer $iter1 pointer $iter2]
                            if {$has_sel} {
                                gtk_ffi::call gtk_text_buffer_delete void pointer $buf pointer $iter1 pointer $iter2
                            }
                            gtk_ffi::free $iter1; gtk_ffi::free $iter2
                        }
                    }
                }
                replace {
                    if {$type ne "text"} { error "Command 'replace' only for text" }
                    set start_pos [lindex $args 0]; set end_pos [lindex $args 1]; set new_text [lindex $args 2]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                    if {[gcl::posToIter $buf $start_pos $iter1] && [gcl::posToIter $buf $end_pos $iter2]} {
                        gtk_ffi::call gtk_text_buffer_begin_user_action void pointer $buf
                        gtk_ffi::call gtk_text_buffer_delete void pointer $buf pointer $iter1 pointer $iter2
                        gcl::posToIter $buf $start_pos $iter1
                        gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter1 string $new_text int -1
                        gtk_ffi::call gtk_text_buffer_end_user_action void pointer $buf
                    }
                    gtk_ffi::free $iter1; gtk_ffi::free $iter2
                }
                getMarkup {
                    if {$type ne "text"} { error "Command 'getMarkup' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set start_pos "0.0"; set end_pos "end"
                    if {[llength $args] >= 2} { set start_pos [lindex $args 0]; set end_pos [lindex $args 1] }
                    set iter_start [gtk_ffi::malloc 80]; set iter_end [gtk_ffi::malloc 80]
                    if {[gcl::posToIter $buf $start_pos $iter_start] && [gcl::posToIter $buf $end_pos $iter_end]} {
                        set res [gtk_ffi::get_markup $buf $iter_start $iter_end]
                    } else {
                        set res ""
                    }
                    gtk_ffi::free $iter_start; gtk_ffi::free $iter_end
                    return $res
                }
                insertMarkup {
                    if {$type ne "text"} { error "Command 'insertMarkup' only for text" }
                    set markup [lindex $args 0]
                    set pos "insert"
                    if {[llength $args] > 1} { set pos [lindex $args 1] }
                    gcl::insertMarkup $ptr $markup $pos
                }
                dump {
                    if {$type ne "text"} { error "Command 'dump' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    return [gtk_ffi::dump $buf]
                }
                load {
                    if {$type ne "text"} { error "Command 'load' only for text" }
                    set filename ""; set format "text"
                    set idx 0
                    while {$idx < [llength $args]} {
                        set a [lindex $args $idx]
                        if {$a eq "-format"} {
                            set format [lindex $args [incr idx]]
                        } else {
                            set filename $a
                        }
                        incr idx
                    }
                    if {$filename eq ""} { error "load requires a filename" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set fp [open $filename r]
                    set text [read $fp]
                    close $fp
                    if {$format eq "markup"} {
                        gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string "" int 0
                        set iter [gtk_ffi::malloc 80]
                        gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf pointer $iter
                        gtk_ffi::call gtk_text_buffer_insert_markup void pointer $buf pointer $iter string $text int -1
                        gtk_ffi::free $iter
                    } elseif {$format eq "tcl"} {
                        gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string "" int 0
                        foreach item $text {
                            set txt [lindex $item 0]; set tags [lindex $item 1]
                            set iter [gtk_ffi::malloc 80]
                            gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $iter
                            set start_mark [gtk_ffi::call gtk_text_buffer_create_mark pointer pointer $buf string "tmpsmark" pointer $iter bool 1]
                            gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $txt int -1
                            set end_iter [gtk_ffi::malloc 80]
                            gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer $end_iter
                            set start_iter [gtk_ffi::malloc 80]
                            gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $start_iter pointer $start_mark
                            foreach t $tags {
                                gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string $t pointer $start_iter pointer $end_iter
                            }
                            gtk_ffi::call gtk_text_buffer_delete_mark void pointer $buf pointer $start_mark
                            gtk_ffi::free $iter; gtk_ffi::free $end_iter; gtk_ffi::free $start_iter
                        }
                    } else {
                        gtk_ffi::call gtk_text_buffer_set_text void pointer $buf string $text int -1
                    }
                }
                addOverlay {
                    if {"$type" ne "overlay"} { error "Command 'addOverlay' only for overlay" }
                    set child_cmd [lindex $args 0]
                    set child_ptr [gcl::get_ptr $child_cmd]
                    gtk_ffi::call gtk_overlay_add_overlay void pointer $ptr pointer $child_ptr
                    gtk_ffi::call gtk_widget_set_visible void pointer $child_ptr bool 1
                }
                pointer { return $ptr }
                type { return $type }
                class {
                    return [gtk_ffi::get_type_name $ptr]
                }
                parent {
                    set p_ptr [gtk_ffi::call gtk_widget_get_parent pointer pointer $ptr]
                    if {$p_ptr == 0} { return "" }
                    if {[info exists gcl::ptr_to_cmd($p_ptr)]} { return $gcl::ptr_to_cmd($p_ptr) }
                    return $p_ptr
                }
                commands {
                    set res $gcl::commands(universal)
                    if {[info exists gcl::commands($type)]} { lappend res {$}$gcl::commands($type) }
                    return [lsort -unique $res]
                }
                options {
                    set res {-tooltip -data -style -cssFile -canTarget}
                    if {[info exists gcl::options($type)]} {
                        lappend res {$}[dict keys $gcl::options($type)]
                    }
                    return [lsort -unique $res]
                }
                description {
                    if {[info exists gcl::descriptions($type)]} {
                        return $gcl::descriptions($type)
                    }
                    return "No description available for $type."
                }
                lorem {
                    if {"$type" ne "text"} { error "Command 'lorem' only for text" }
                    set val $::gcl::samples(lorem)
                    if {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} {
                        gcl::insertMarkup $ptr $val "insert"
                    } else {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer $buf string $val int -1
                    }
                }
                verse {
                    if {"$type" ne "text"} { error "Command 'verse' only for text" }
                    set n [expr {[llength $args] > 0 ? [lindex $args 0] : 1}]
                    if {![info exists ::gcl::samples(verse,$n)]} { set n 1 }
                    set val $::gcl::samples(verse,$n)
                    if {[info exists ::gcl::use_markup($ptr)] && $::gcl::use_markup($ptr)} {
                        gcl::insertMarkup $ptr $val "insert"
                    } else {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer $buf string $val int -1
                    }
                }
                default { error "Unknown command for $type: '$sub' (args: $args)" }
            }
        }]
    }

    proc widgets {} {
        variable options
        return [lsort [array names options]]
    }

    proc commands {} {
        set res {init mainLoop widgets update dialog signalEmit commands monitors version}
        return [lsort [concat $res [widgets]]]
    }

    proc version {{flag "-all"}} {
        variable LIBRARY_VERSION
        
        set major [gtk_ffi::call gtk_get_major_version int]
        set minor [gtk_ffi::call gtk_get_minor_version int]
        set micro [gtk_ffi::call gtk_get_micro_version int]
        set gtk_v "$major.$minor.$micro"
        
        set display [gtk_ffi::call gdk_display_get_default pointer]
        set backend "unknown"
        if {$display != 0} {
            set backend_name [gtk_ffi::call gdk_display_get_name string pointer $display]
            set backend_type [gtk_ffi::get_type_name $display]
            set backend "$backend_type ($backend_name)"
        }

        switch -- $flag {
            "-library" { return $LIBRARY_VERSION }
            "-gtk"     { return $gtk_v }
            "-backend" { return $backend }
            "-all" -
            default {
                return [list library $LIBRARY_VERSION gtk $gtk_v backend $backend]
            }
        }
    }

    proc monitors {} {
        set disp [gtk_ffi::call gdk_display_get_default pointer]
        if {$disp == 0} { return 0 }
        set monitors [gtk_ffi::call gdk_display_get_monitors pointer pointer $disp]
        return [gtk_ffi::call g_list_model_get_n_items int pointer $monitors]
    }

    proc x11_move {ptr x y} {
        set gdisplay [gtk_ffi::call gtk_widget_get_display pointer pointer $ptr]
        set native [gtk_ffi::call gtk_widget_get_native pointer pointer $ptr]
        if {$native == 0} { return }
        set surface [gtk_ffi::call gtk_native_get_surface pointer pointer $native]
        if {$surface == 0} { return }
        
        if {[catch {set xid [gtk_ffi::call gdk_x11_surface_get_xid ulong pointer $surface]} err]} {
            return
        }
        
        if {$xid != 0} {
            set xdisplay [gtk_ffi::call XOpenDisplay pointer pointer 0]
            if {$xdisplay != 0} {
                gtk_ffi::call XMoveWindow void pointer $xdisplay ulong $xid int $x int $y
                gtk_ffi::call XFlush void pointer $xdisplay
                gtk_ffi::call XCloseDisplay void pointer $xdisplay
            }
        }
    }

    proc apply_css {ptr css} {
        if {[string first "{" $css] == -1} { set css "$ { $css }" }
        set provider [gtk_ffi::call gtk_css_provider_new pointer]
        gtk_ffi::call gtk_css_provider_load_from_data void pointer $provider string $css int -1
        set context [gtk_ffi::call gtk_widget_get_style_context pointer pointer $ptr]
        gtk_ffi::call gtk_style_context_add_provider void pointer $context pointer $provider int 600
        gtk_ffi::call g_object_unref void pointer $provider
    }

    proc check_var_trace {ptr name1 name2 op} {
        set varname $name1
        if {$name2 ne ""} { append varname ($name2) }
        if {[info exists ::$varname]} {
            set val [set ::$varname]
            set is_on [expr {$val eq $::gcl::check_on($ptr)}]
            gtk_ffi::set_property $ptr "active" bool $is_on
        }
    }

    proc check_toggled_cb {ptr varname} {
        set is_active [gtk_ffi::get_property $ptr "active" bool]
        set val [expr {$is_active ? $::gcl::check_on($ptr) : $::gcl::check_off($ptr)}]
        trace remove variable ::$varname write [list gcl::check_var_trace $ptr]
        set ::$varname $val
        trace add variable ::$varname write [list gcl::check_var_trace $ptr]
    }

    proc file_dialog_complete {user_callback mode source res} {
        set gfile 0
        if {$mode eq "open"} {
            set gfile [gtk_ffi::call gtk_file_dialog_open_finish pointer pointer $source pointer $res pointer 0]
        } elseif {$mode eq "save"} {
            set gfile [gtk_ffi::call gtk_file_dialog_save_finish pointer pointer $source pointer $res pointer 0]
        } elseif {$mode eq "selectFolder"} {
            set gfile [gtk_ffi::call gtk_file_dialog_select_folder_finish pointer pointer $source pointer $res pointer 0]
        }
        
        set path ""
        if {$gfile != 0} {
            set path [gtk_ffi::call g_file_get_path string pointer $gfile]
            gtk_ffi::call g_object_unref void pointer $gfile
        }
        
        if {$user_callback ne ""} {
            set cmd [string map [list %v $path] $user_callback]
            if {[catch {uplevel 
            }
        }
        return $path
    }
    proc update {args} {
        while {[gtk_ffi::call g_main_context_iteration bool pointer 0 bool 0]} {}
    }

    proc dialog {args} {
        set text ""
        set child ""
        set title "Dialog"
        foreach {o v} $args { 
            if {$o eq "-text"} { set text $v } 
            if {$o eq "-child"} { set child $v }
            if {$o eq "-title"} { set title $v }
        }
        set win [window -title $title -setSize 0.1]
        set outer [box -orientation vertical -spacing 15 -style "box { padding: 20px; }"]
        
        if {$child ne ""} {
            $outer add $child -expand 1 -fill 1
        } elseif {$text ne ""} {
            set lbl [label -text $text -wrap 1]
            $outer add $lbl
        } else {
            set lbl [label -text "Message" -wrap 1]
            $outer add $lbl
        }
        
        set btn [button -text "OK" -onClicked "$win destroy"]
        $outer add $btn
        $win configure -child $outer
        $win show
        return $win
    }

    proc selection {} {
        return ""
    }

    proc new_id {prefix} {
        variable widget_count
        return "gcl_${prefix}[incr widget_count]"
    }

    proc introspect {type args} {
        variable commands; variable options; variable descriptions; variable subCommands
        set sub [lindex $args 0]
        if {$sub eq "commands"} { 
            set res $commands(universal)
            if {[info exists commands($type)]} { lappend res {$}$commands($type) }
            return [lsort -unique $res]
        }
        if {$sub eq "options"} { 
             if {[info exists options($type)]} { return [lsort [dict keys $options($type)]] }
             return {}
        }
        if {$sub eq "description"} { 
             if {[info exists descriptions($type)]} { return $descriptions($type) }
             return "No description available for $type."
        }
        if {[info exists subCommands($type,$sub)]} {
            set sub_sub [lindex $args 1]
            if {$sub_sub eq "cmds"} { return $subCommands($type,$sub) }
            if {$sub_sub eq "options"} {
                set type_map [dict create tag textTag mark textMark]
                if {[dict exists $type_map $sub]} {
                    set target [dict get $type_map $sub]
                    return [lsort [dict keys $options($target)]]
                }
            }
        }
        error "Unknown command or option: $args"
    }

    variable blueprints
    set blueprints(aspectFrame) "aspectframe \{\n    background-color: 
    set blueprints(button) "button \{\n    background-color: @theme_bg_color;\n    border: 1px solid @border_color;\n    border-radius: 4px;\n    padding: 4px 8px;\n\}"
    set blueprints(text) "textview \{\n    color: @theme_fg_color;\n    background-color: @theme_base_color;\n    font-family: monospace;\n\}"
    set blueprints(entry) "entry \{\n    background-color: @theme_base_color;\n    border: 1px solid @border_color;\n    padding: 4px;\n\}"
    set blueprints(window) "window \{\n    background-color: @theme_bg_color;\n\}"
    set blueprints(scale) "scale contents trough \{\n    background-color: 
    set blueprints(checkButton) "checkbutton check \{\n    background-color: white;\n    border: 1px solid 
    set blueprints(comboBox) "combobox \{\n    background-color: 

    proc css {sub args} {
        variable options; variable blueprints
        
        if {$sub eq "set"} {
            set wid [lindex $args 0]
            set opts [lrange $args 1 end]
            set ptr [gcl::get_ptr $wid]
            foreach {opt val} $opts {
                if {$opt eq "-data"} {
                    gcl::apply_css $ptr $val
                } elseif {$opt eq "-cssFile"} {
                    if {[file exists $val]} {
                        set f [open $val r]; set css [read $f]; close $f
                        gcl::apply_css $ptr $css
                    } else {
                        error "CSS file not found: $val"
                    }
                } else {
                    error "Unknown option: $opt. Expected -data or -cssFile"
                }
            }
            return
        }

        if {$sub eq "node"} {
            set wid [lindex $args 0]
            set ptr [gcl::get_ptr $wid]
            return [gtk_ffi::call gtk_widget_get_css_name string pointer $ptr]
        }

        if {$sub eq "blueprint"} {
            set type [lindex $args 0]
            if {[info exists blueprints($type)]} { return $blueprints($type) }
            return "$type \{ \}"
        }
        
        set type $sub
        if {[info commands $sub] ne "" && [catch {$sub type} t] == 0} {
            set type $t
        }
        
        if {[info exists options($type)]} {
            set res {}
            dict for {opt val} $options($type) {
                if {[string match "special css_$" [lindex $val 0] ] || [lindex $val 0] eq "special" && [string match "css_$" [lindex $val 1]]} {
                    lappend res $opt
                }
            }
            return [lsort $res]
        }
        
        error "Unknown CSS subcommand or widget type: $sub"
    }

    proc window {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect window {$}$args] }
        set ptr [gtk_ffi::call gtk_window_new pointer]
        
        set title [file tail [info script]]
        if {$title ne ""} { gtk_ffi::call gtk_window_set_title void pointer $ptr string $title }

        set cmd [new_id win]
        create_widget_command $cmd $ptr window
        set group [gtk_ffi::call g_simple_action_group_new pointer]
        gtk_ffi::call gtk_widget_insert_action_group void pointer $ptr string "win" pointer $group
        set ::${cmd}_group $group
        $cmd configure {$}$args
        return $cmd 
    }
    proc button {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect button {$}$args] }
        set ptr [gtk_ffi::call gtk_button_new_with_label pointer string ""]; set cmd [new_id btn]; create_widget_command $cmd $ptr button; $cmd configure {$}$args; return $cmd }
    proc label {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect label {$}$args] }
        set ptr [gtk_ffi::call gtk_label_new pointer string ""]; set cmd [new_id lbl]; create_widget_command $cmd $ptr label; $cmd configure {$}$args; return $cmd }
    proc entry {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect entry {$}$args] }
        set ptr [gtk_ffi::call gtk_entry_new pointer]; set cmd [new_id ent]; create_widget_command $cmd $ptr entry; $cmd configure {$}$args; return $cmd }
    proc text {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect text {$}$args] }
        set ptr [gtk_ffi::call gtk_text_view_new pointer]
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        gtk_ffi::call gtk_text_buffer_set_enable_undo void pointer $buf bool 1
        set cmd [new_id txt]
        create_widget_command $cmd $ptr text
        $cmd configure {$}$args
        return $cmd 
    }
    proc fileChooser {args} {
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect fileChooser {$}$args] }
        set action 0; 
        set title "Select File"
        foreach {opt val} $args {
            if {$opt eq "-title"} { set title $val }
            if {$opt eq "-action"} {
                if {$val eq "open"} { set action 0 }
                if {$val eq "save"} { set action 1 }
                if {$val eq "selectFolder"} { set action 2 }
                if {$val eq "createFolder"} { set action 3 }
            }
        }
        set ptr [gtk_ffi::call gtk_file_chooser_native_new pointer string $title pointer 0 int $action string "_Open" string "_Cancel"]
        set cmd [new_id file]
        create_widget_command $cmd $ptr fileChooser
        $cmd configure {$}[dict remove $args -action -title]
        return $cmd
    }

    proc fileChooserDialog {args} {
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect fileChooser {$}$args] }
        set dlg [fileChooser {$}$args]
        set ::_fc_res ""
        set ::_fc_done 0
        $dlg configure -onResponse {
            if {%r == -3} { set ::_fc_res [%w get] }
            set ::_fc_done 1
        }
        $dlg show
        vwait ::_fc_done
        set res $::_fc_res
        $dlg destroy
        unset ::_fc_done
        unset ::_fc_res
        return $res
    }
    proc box {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect box {$}$args] }
        set ptr [gtk_ffi::call gtk_box_new pointer int 0 int 5]; set cmd [new_id box]; create_widget_command $cmd $ptr box; $cmd configure {$}$args; return $cmd }
    proc hBox {args} { return [box -orientation 0 {$}$args] }
    proc vBox {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect box {$}$args] }
        set ptr [gtk_ffi::call gtk_box_new pointer int 1 int 5]; set cmd [new_id box]; create_widget_command $cmd $ptr box; $cmd configure {$}$args; return $cmd }
    proc checkButton {args} { set ptr [gtk_ffi::call gtk_check_button_new pointer]; set cmd [new_id chk]; create_widget_command $cmd $ptr checkButton; $cmd configure {$}$args; return $cmd }
    proc comboBox {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect comboBox {$}$args] }
        set ptr [gtk_ffi::call gtk_combo_box_text_new pointer]; set cmd [new_id cmb]; create_widget_command $cmd $ptr comboBox; $cmd configure {$}$args; return $cmd }
    proc spinButton {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect spinButton {$}$args] }
        set ptr [gtk_ffi::call gtk_spin_button_new_with_range pointer double 0 double 100 double 1]; set cmd [new_id spn]; create_widget_command $cmd $ptr spinButton; $cmd configure {$}$args; return $cmd }
    proc scale {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect scale {$}$args] }
        set ptr [gtk_ffi::call gtk_scale_new_with_range pointer int 0 double 0 double 100 double 1]; set cmd [new_id scl]; create_widget_command $cmd $ptr scale; $cmd configure {$}$args; return $cmd }
    proc progressBar {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect progressBar {$}$args] }
        set ptr [gtk_ffi::call gtk_progress_bar_new pointer]; set cmd [new_id prg]; create_widget_command $cmd $ptr progressBar; $cmd configure {$}$args; return $cmd }
    proc image {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect image {$}$args] }
        set file ""
        foreach {o v} $args { if {$o eq "-file"} { set file $v } }
        if {$file ne ""} {
            set ptr [gtk_ffi::call gtk_image_new_from_file pointer string $file]
        } else {
            set ptr [gtk_ffi::call gtk_image_new pointer]
        }
        set cmd [new_id img]
        create_widget_command $cmd $ptr image; 
        $cmd configure {$}$args; 
        return $cmd 
    }
    proc frame {args} { set ptr [gtk_ffi::call gtk_frame_new pointer string ""]; set cmd [new_id frm]; create_widget_command $cmd $ptr frame; $cmd configure {$}$args; return $cmd }
    proc scrolledWindow {args} { set ptr [gtk_ffi::call gtk_scrolled_window_new pointer]; set cmd [new_id scr]; create_widget_command $cmd $ptr scrolledWindow; $cmd configure {$}$args; return $cmd }
    proc aboutDialog {args} { 
        if {[llength $args] > 0 && ![string match "-$" [lindex $args 0]]} { return [introspect aboutDialog {$}$args] }
        set ptr [gtk_ffi::call gtk_about_dialog_new pointer]
        set cmd [new_id abd]
        create_widget_command $cmd $ptr aboutDialog
        $cmd configure {$}$args
        $cmd show
        return $cmd 
    }
    proc actionBar {args} { set ptr [gtk_ffi::call gtk_action_bar_new pointer]; set cmd [new_id abr]; create_widget_command $cmd $ptr actionBar; $cmd configure {$}$args; return $cmd }
    proc aspectFrame {args} { set ptr [gtk_ffi::call gtk_aspect_frame_new pointer float 0.5 float 0.5 float 1.0 bool 0]; set cmd [new_id asp]; create_widget_command $cmd $ptr aspectFrame; $cmd configure {$}$args; return $cmd }
    proc calendar {args} { set ptr [gtk_ffi::call gtk_calendar_new pointer]; set cmd [new_id cal]; create_widget_command $cmd $ptr calendar; $cmd configure {$}$args; return $cmd }
    proc colorButton {args} { set ptr [gtk_ffi::call gtk_color_button_new pointer]; set cmd [new_id clb]; create_widget_command $cmd $ptr colorButton; $cmd configure {$}$args; return $cmd }
    proc drawingArea {args} { set ptr [gtk_ffi::call gtk_drawing_area_new pointer]; set cmd [new_id dra]; create_widget_command $cmd $ptr drawingArea; $cmd configure {$}$args; return $cmd }
    proc expander {args} { set ptr [gtk_ffi::call gtk_expander_new pointer string ""]; set cmd [new_id exp]; create_widget_command $cmd $ptr expander; $cmd configure {$}$args; return $cmd }
    proc flowBox {args} { set ptr [gtk_ffi::call gtk_flow_box_new pointer]; set cmd [new_id flb]; create_widget_command $cmd $ptr flowBox; $cmd configure {$}$args; return $cmd }
    proc fontButton {args} { set ptr [gtk_ffi::call gtk_font_button_new pointer]; set cmd [new_id fob]; create_widget_command $cmd $ptr fontButton; $cmd configure {$}$args; return $cmd }
    proc grid {args} { set ptr [gtk_ffi::call gtk_grid_new pointer]; set cmd [new_id grd]; create_widget_command $cmd $ptr grid; $cmd configure {$}$args; return $cmd }
    proc headerBar {args} { set ptr [gtk_ffi::call gtk_header_bar_new pointer]; set cmd [new_id hdb]; create_widget_command $cmd $ptr headerBar; $cmd configure {$}$args; return $cmd }
    proc infoBar {args} { set ptr [gtk_ffi::call gtk_info_bar_new pointer]; set cmd [new_id ifb]; create_widget_command $cmd $ptr infoBar; $cmd configure {$}$args; return $cmd }
    proc linkButton {args} { set ptr [gtk_ffi::call gtk_link_button_new_with_label pointer string "" string ""]; set cmd [new_id lnb]; create_widget_command $cmd $ptr linkButton; $cmd configure {$}$args; return $cmd }
    proc listBox {args} { set ptr [gtk_ffi::call gtk_list_box_new pointer]; set cmd [new_id lsb]; create_widget_command $cmd $ptr listBox; $cmd configure {$}$args; return $cmd }
    proc paned {args} { 
        set orient 0
        set idx [lsearch -exact $args "-orientation"]
        if {$idx != -1} {
            set val [lindex $args [expr {$idx + 1}]]
            if {$val eq "vertical"} { set orient 1 }
        }
        set ptr [gtk_ffi::call gtk_paned_new pointer int $orient]
        set cmd [new_id pan]
        create_widget_command $cmd $ptr paned
        $cmd configure {$}$args
        return $cmd 
    }
    proc notebook {args} { set ptr [gtk_ffi::call gtk_notebook_new pointer]; set cmd [new_id not]; create_widget_command $cmd $ptr notebook; $cmd configure {$}$args; return $cmd }
    proc overlay {args} { set ptr [gtk_ffi::call gtk_overlay_new pointer]; set cmd [new_id ovl]; create_widget_command $cmd $ptr overlay; $cmd configure {$}$args; return $cmd }
    proc revealer {args} { set ptr [gtk_ffi::call gtk_revealer_new pointer]; set cmd [new_id rev]; create_widget_command $cmd $ptr revealer; $cmd configure {$}$args; return $cmd }
    proc searchBar {args} { set ptr [gtk_ffi::call gtk_search_bar_new pointer]; set cmd [new_id sba]; create_widget_command $cmd $ptr searchBar; $cmd configure {$}$args; return $cmd }
    proc toggleButton {args} { set ptr [gtk_ffi::call gtk_toggle_button_new pointer]; set cmd [new_id tgl]; create_widget_command $cmd $ptr toggleButton; $cmd configure {$}$args; return $cmd }
    proc menuButton {args} { set ptr [gtk_ffi::call gtk_menu_button_new pointer]; set cmd [new_id mbtn]; create_widget_command $cmd $ptr menuButton; $cmd configure {$}$args; return $cmd }
    proc video {args} { set ptr [gtk_ffi::call gtk_video_new pointer]; set cmd [new_id vid]; create_widget_command $cmd $ptr video; $cmd configure {$}$args; return $cmd }
    proc picture {args} { set ptr [gtk_ffi::call gtk_picture_new pointer]; set cmd [new_id pic]; create_widget_command $cmd $ptr picture; $cmd configure {$}$args; return $cmd }
    proc searchEntry {args} { set ptr [gtk_ffi::call gtk_search_entry_new pointer]; set cmd [new_id sent]; create_widget_command $cmd $ptr searchEntry; $cmd configure {$}$args; return $cmd }
    proc passwordEntry {args} { set ptr [gtk_ffi::call gtk_password_entry_new pointer]; set cmd [new_id pent]; create_widget_command $cmd $ptr passwordEntry; $cmd configure {$}$args; return $cmd }
    proc levelBar {args} { set ptr [gtk_ffi::call gtk_level_bar_new pointer]; set cmd [new_id lvl]; create_widget_command $cmd $ptr levelBar; $cmd configure {$}$args; return $cmd }
    proc popover {args} { set ptr [gtk_ffi::call gtk_popover_new pointer]; set cmd [new_id pop]; create_widget_command $cmd $ptr popover; $cmd configure {$}$args; return $cmd }
    proc stackSwitcher {args} { set ptr [gtk_ffi::call gtk_stack_switcher_new pointer]; set cmd [new_id ssw]; create_widget_command $cmd $ptr stackSwitcher; $cmd configure {$}$args; return $cmd }
    proc separator {args} { set ptr [gtk_ffi::call gtk_separator_new pointer int 0]; set cmd [new_id sep]; create_widget_command $cmd $ptr separator; $cmd configure {$}$args; return $cmd }
    proc spinner {args} { set ptr [gtk_ffi::call gtk_spinner_new pointer]; set cmd [new_id spi]; create_widget_command $cmd $ptr spinner; $cmd configure {$}$args; return $cmd }
    proc fileDialog {args} {
        set ptr [gtk_ffi::call gtk_file_dialog_new pointer]
        if {$ptr == 0} { return "" }
        
        set action "open"
        set parent 0
        set clean_args {}
        
        foreach {opt val} $args {
            if {$opt eq "-action"} {
                set action $val
            } elseif {$opt eq "-parent"} {
                if {[info commands $val] ne ""} { set parent [$val pointer] } else { set parent $val }
            } else {
                lappend clean_args $opt $val
            }
        }
        
        gcl::configure_widget "" $ptr fileDialog $clean_args
        
        set ::gcl::_fd_res ""
        set ::gcl::_fd_done 0
        
        set cb_ptr [gtk_ffi::get_async_cb]
        set data_ptr [gtk_ffi::new_async_data [list apply {{mode source res} {
            set path [::gcl::file_dialog_complete "" $mode $source $res]
            set ::gcl::_fd_res $path
            set ::gcl::_fd_done 1
        }} $action]]
        
        update
        
        after 0 [list apply {{ptr parent cb_ptr data_ptr action} {
            switch -- $action {
                "save" {
                    gtk_ffi::call gtk_file_dialog_save void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr
                }
                "selectFolder" {
                    gtk_ffi::call gtk_file_dialog_select_folder void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr
                }
                "open" -
                default {
                    gtk_ffi::call gtk_file_dialog_open void pointer $ptr pointer $parent pointer 0 pointer $cb_ptr pointer $data_ptr
                }
            }
        }} $ptr $parent $cb_ptr $data_ptr $action]
        
        vwait ::gcl::_fd_done
        set res $::gcl::_fd_res
        
        gtk_ffi::call g_object_unref void pointer $ptr
        unset ::gcl::_fd_done
        unset ::gcl::_fd_res
        
        return $res
    }
    proc stack {args} { set ptr [gtk_ffi::call gtk_stack_new pointer]; set cmd [new_id sta]; create_widget_command $cmd $ptr stack; $cmd configure {$}$args; return $cmd }
    proc switch {args} { set ptr [gtk_ffi::call gtk_switch_new pointer]; set cmd [new_id swi]; create_widget_command $cmd $ptr switch; $cmd configure {$}$args; return $cmd }
    
    proc menu {args} { set ptr [gtk_ffi::call g_menu_new pointer]; set cmd [new_id men]; create_widget_command $cmd $ptr menu; set label ""; foreach {opt val} $args { if {$opt eq "-label"} { set label $val } }; set body [info body ::$cmd]; proc ::$cmd {sub args} "set ptr $ptr; set label \"$label\"; if {$sub eq \"label\"} { return $label }; $body"; $cmd configure {$}$args; return $cmd }
    proc menuItem {args} { 
        set label ""; set action ""
        foreach {opt val} $args { 
            if {$opt eq "-label" || $opt eq "-text"} { set label $val } 
            if {$opt eq "-action"} { set action $val }
            if {$opt eq "-command"} { 
            }
        }
        set ptr [gtk_ffi::call g_menu_item_new pointer string $label string $action]
        set cmd [new_id mit]
        create_widget_command $cmd $ptr menuItem
        return $cmd 
    }
    proc menuBar {args} { 
        set model ""
        foreach {opt val} $args { if {$opt eq "-model"} { set model $val } }
        if {$model eq "" && [llength $args] > 0 && [string index [lindex $args 0] 0] ne "-"} { set model [lindex $args 0] }
        if {$model eq ""} { error "menuBar requires a -model" }
        set ptr [gtk_ffi::call gtk_popover_menu_bar_new_from_model pointer pointer [$model pointer]]
        set cmd [new_id mbr]
        create_widget_command $cmd $ptr menuBar
        return $cmd 
    }

    proc registerAction {win_cmd name script} { set group [set ::${win_cmd}_group]; set action [gtk_ffi::call g_simple_action_new pointer string $name pointer 0]; gtk_ffi::call g_action_map_add_action void pointer $group pointer $action; gtk_ffi::signal_connect $action activate {pointer pointer} "gcl::signal_callback {$win_cmd} {$script}" }
    proc _process_events {} {
        while {[gtk_ffi::call g_main_context_iteration int pointer 0 int 0]} {}
        after 10 gcl::_process_events
    }

    proc init {} { 
        gtk_ffi::call gtk_init void 
        _process_events

        gtk_ffi::set_main_loop
    }
    proc mainLoop {} {
        if {![info exists ::gcl::loop_started]} {
            set ::gcl::loop_started 1
            vwait forever
        }
    }
}

gcl::init


