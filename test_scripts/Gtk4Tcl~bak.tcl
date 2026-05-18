# Gtk4Tcl.tcl - Robust Gcl-style library for Gtk 4 FFI
# Package: Gtk4Tcl 0.1

package provide Gtk4Tcl 0.1
package require Tcl 8.6
package require gtk4tcl 1.0

namespace eval gcl {
    variable widget_count 0
    variable samples
    set samples(lorem) "Lorem ipsum dolor sit amet, ut mel viris alienum suscipit, mea enim recteque constituam te. Nec no vocibus suscipit, usu laudem regione ei. Eos dicit numquam repudiare no, ius ea dictas eloquentiam, tritani interesset duo no. Legere laoreet minimum eam ex. Ex mea magna augue.\nAd sensibus delicata pro. Pri sanctus detracto mandamus te, ne elit vocent mea, nostro adipisci liberavisse usu at. An vis veri incorrupte, mea quis graece timeam no, ex copiosae petentium ullamcorper eos. Dolorem hendrerit sed ad. Mea expetenda vituperata ne, nemore feugait sit ea.\nAd his legere virtute, docendi dissentiunt efficiantur mei at. Pro id legimus propriae torquatos. No usu legere alterum mandamus. At nominati intellegebat eos.\nPri in omittam intellegat quaerendum, mei detracto principes rationibus at. Summo possit semper eos an. Mei in menandri interesset, ad qui erant soleat debitis. Qui in exerci animal dolorum, cum summo choro deterruisset ea. Dicit phaedrum per et. Vivendo patrioque ad pri, commodo omnesque per te, legimus eligendi et sit.\nQuo ut animal aeterno prodesset. Usu eu delenit mediocritatem, habemus menandri sea in. Pro tation voluptaria ad. Ius ut delenit civibus recteque, recteque gubergren mei id.\n"
    set samples(verse,1) "<b><big>Remember</big></b>\n\nRemember me when I am gone away,\nGone far away into the silent land;\nWhen you can no more hold me by the hand,\nNor I half turn to go yet turning stay.\nRemember me when no more day by day\nYou tell me of our future that you plann'd:\nOnly remember me; you understand\nIt will be late to counsel then or pray.\nYet if you should forget me for a while\nAnd afterwards remember, do not grieve:\nFor if the darkness and corruption leave\nA vestige of the thoughts that once I had,\nBetter by far you should forget and smile\nThan that you should remember and be sad.\n\n<i>Christina Rossetti (1830–1894) </i>\n"
    set samples(verse,2) "<b><big>The Tyger</big></b>\nBy William Blake\n\nTyger Tyger, burning bright,\nIn the forests of the night;\nWhat immortal hand or eye,\nCould frame thy fearful symmetry?\n\nIn what distant deeps or skies. \nBurnt the fire of thine eyes?\nOn what wings dare he aspire?\nWhat the hand, dare seize the fire?\n\nAnd what shoulder, & what art,\nCould twist the sinews of thy heart?\nAnd when thy heart began to beat,\nWhat dread hand? & what dread feet?\n\nWhat the hammer? what the chain,\nIn what furnace was thy brain?\nWhat the anvil? what dread grasp,\nDare its deadly terrors clasp!\n\nWhen the stars threw down their spears\nAnd water'd heaven with their tears:\nDid he smile his work to see?\nDid he who made the Lamb make thee?\n\nTyger Tyger burning bright,\nIn the forests of the night:\nWhat immortal hand or eye,\nDare frame thy fearful symmetry?\n"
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
    variable entry_vars
    variable entry_updating

    # Constants
    set HORIZONTAL 0; set VERTICAL 1
    set POLICY_ALWAYS 0; set POLICY_AUTOMATIC 1; set POLICY_NEVER 2

    variable policy_map
    dict set policy_map always 0; dict set policy_map automatic 1; dict set policy_map never 2

    variable orientation_map
    dict set orientation_map horizontal 0; dict set orientation_map vertical 1

    # --- Callback Substitutions ---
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
    array set descriptions {
        global,init "Initializes the GTK4 library and FFI bridge. Must be called before any other gcl command."
        global,mainLoop "Enters the GTK main event loop. This command blocks until all top-level windows are closed."
        global,widgets "Returns a list of all available widget constructor commands."
        global,commands "Returns a sorted list of all implemented gcl commands."
        global,signalEmit "Programmatically triggers a GTK signal on a specific widget."
        global,monitors "Returns the number of connected physical monitors."
        
        common,-data "User-defined string or list associated with the widget. Useful for storing context."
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
        window,-setSize "Resizes the window to a proportion of the monitor resolution (e.g., 0.5)."
        window,maximize "Maximizes the window to fill the available screen area."
        window,minimize "Minimizes the window to the taskbar/dock."
        window,present "Presents the window to the user (brings it to front)."
        
        button "A simple push-button widget that emits a signal when clicked."
        button,-text "The label text displayed on the button."
        button,-onClicked "The Tcl script to execute when the button is pressed."
        button,-iconName "The name of a themed icon to display on the button."
        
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
        checkButton,-onToggled "The Tcl script to execute when the state changes."
        checkButton,-data "User-defined data associated with the widget."
        
        label "A widget that displays a limited amount of read-only text."
        label,-text "The text to display in the label."
        label,-justify "The alignment of the lines in the text of the label (left, right, center)."
        label,-wrap "Whether the text in the label should wrap if it exceeds the widget width."
        
        entry "A single-line text entry widget."
        entry,-text "The contents of the entry field."
        entry,-variable "Tcl variable to be linked to the entry's content."
        entry,-onActivate "Callback executed when the Enter key is pressed in the entry."
        
        box "A container widget that arranges its children in a single row or column."
        box,-orientation "The direction of the box (horizontal or vertical)."
        box,-spacing "The amount of space between children in pixels."
        box,-homogeneous "Whether all children should be given the same size."
        
        checkButton "A discrete toggle button that can be either on or off."
        checkButton,-active "The state of the check button (boolean)."
        checkButton,-onToggled "Callback executed when the button's state changes."
        
        comboBox "A widget that allows selecting an item from a list."
        comboBox,-active "The index of the currently active item."
        comboBox,-onChanged "Callback executed when the selection changes."
        
        spinButton "A widget for entering numeric values with increment/decrement buttons."
        spinButton,-value "The current numeric value."
        spinButton,-onChanged "Callback executed when the value changes."
        
        scale "A slider widget for selecting a value from a range."
        scale,-value "The current value of the slider."
        scale,-orientation "The orientation of the slider (horizontal or vertical)."
        
        progressBar "A widget that indicates the progress of a long-running operation."
        progressBar,-fraction "The progress fraction (0.0 to 1.0)."
        progressBar,-text "Text to be displayed over the progress bar."
        
        image "A widget that displays an image."
        image,-file "The path to the image file to load."
        image,-iconName "The name of a themed icon to display."
        
        aboutDialog "A standard dialog for displaying information about an application."
        aboutDialog,-programName "The name of the program."
        aboutDialog,-version "The version string."
        text "A powerful multi-line text editor widget supporting rich formatting via Pango markup and custom CSS styling."
        text,-text "The text content of the widget. When read, returns the entire buffer content."
        text,-useMarkup "Boolean. If true, the widget interprets Pango markup tags for rich text display."
        text,lorem "Inserts the standard 'Lorem Ipsum' test paragraph at the current cursor position."
        text,verse "Inserts one of five canonical poems (index 1-5) at the current cursor position. Defaults to index 1."
        
        universal,-style "Raw CSS data to apply directly to the widget, allowing for advanced styling like gradients and pseudo-classes."
        universal,-cssFile "Path to an external CSS file to load and apply to the widget."
        
        window "A top-level application window."
    }

    # --- Property Mappings ---
    set options(window) { 
        -title {property title string} 
        -x {special window_pos}
        -y {special window_pos}
        -width {property default-width int} 
        -height {property default-height int} 
        -resizable {property resizable bool} 
        -modal {property modal bool} 
        -decorated {property decorated bool} 
        -deletable {property deletable bool}
        -iconName {property icon-name string}
        -maximized {property maximized bool}
        -fullscreen {special window_fullscreen}
        -transient {special window_transient}
        -destroyWithParent {property destroy-with-parent bool}
        -hideOnClose {property hide-on-close bool}
        -onDestroy {signal close-request {pointer}} 
        -onClose {signal close-request {pointer}} 
        -onRealize {signal realize {pointer}}
        -onMap {signal map {pointer}}
        -onUnmap {signal unmap {pointer}}
        -child {special child}
        -geometry {special window_geometry}
        -onDelete {signal close-request {pointer}}
        -onShow {signal map {pointer}}
        -hasToplevelFocus {property is-active bool}
        -screen {property display object}
        -setSize {special window_set_size}
        -monitor {special window_monitor}
    }
    set options(button) { 
        -text {property label string} 
        -iconName {special button_icon} 
        -sensitive {property sensitive bool} 
        -onClicked {signal clicked {pointer}} 
        -tooltip {property tooltip-text string}
        -useUnderline {property use-underline bool}
        -align {special align}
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
        -widthGroup {special size_group}
        -heightGroup {special size_group}
        -activeBackgroundColor {special css_bg}
        -normalBackgroundColor {special css_bg}
        -prelightBackgroundColor {special css_bg}
        -baseFont {special css_font}
        -variable {special variable_sync}
        -onValue {special variable_sync}
        -offValue {special variable_sync}
        -value {special variable_sync}
        -data {special data}
        -onToggled {signal toggled {}}
        -onButtonPress {signal button-press-event {}}
        -onButtonRelease {signal button-release-event {}}
        -onPopupMenu {signal popup-menu {}}
    }
    set options(label) { 
        -text {property label string} 
        -wrap {property wrap bool} 
        -align {special align}
        -useMarkup {property use-markup bool}
        -selectable {property selectable bool}
    }
    set options(entry) { 
        -text {property text string} 
        -placeholder {property placeholder-text string} 
        -onActivate {signal activate {pointer}} 
        -editable {property editable bool}
        -visibility {property visibility bool}
        -variable {special entry_variable}
    }
    set options(text) { 
        -editable {property editable bool} 
        -cursorVisible {property cursor-visible bool} 
        -wrapMode {property wrap-mode int}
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
        -useMarkup {special use_markup}
    }
    set options(fileChooser) { 
        -title {property title string} 
        -onResponse {signal response {pointer int}} 
        -currentName {special fc_name}
        -filename {special fc_name}
        -currentFolder {special fc_folder}
        -selectMultiple {property select-multiple bool}
        -showHidden {property show-hidden bool}
        -fileFilters {special fc_filters}
    }
    set options(box) { -orientation {special orientation} -spacing {property spacing int} -homogeneous {property homogeneous bool} }
    set options(comboBox) { -active {property active int} -onChanged {signal changed {pointer}} }
    set options(spinButton) { -value {property value double} -onChanged {signal value-changed {pointer}} }
    set options(scale) { -value {special range_value} -orientation {property orientation int} -onChanged {signal value-changed {pointer}} }
    set options(progressBar) { -fraction {property fraction double} -text {property text string} -showText {property show-text bool} }
    set options(image) { 
        -file           {special image_file} 
        -iconName       {special image_icon} 
        -stock          {special image_icon} 
        -pixelSize      {property pixel-size int} 
    }
    set options(frame) { -label {property label string} -child {special child} }
    set options(scrolledWindow) { -hPolicy {property hscrollbar-policy int} -vPolicy {property vscrollbar-policy int} -scrollbar {special scrollbar} -child {special child} }
    set options(notebook) { -scrollable {property scrollable bool} -showTabs {property show-tabs bool} -tabPos {property tab-pos int} }
    
    set options(aboutDialog) { -programName {property program-name string} -version {property version string} -copyright {property copyright string} -website {property website string} }
    set options(actionBar) {}
    set options(aspectFrame) { -ratio {property ratio float} -obeyChild {property obey-child bool} }
    set options(calendar) { -year {property year int} -month {property month int} -day {property day int} }
    set options(colorButton) { -title {property title string} }
    set options(dialog) { -title {property title string} }
    set options(expander) { -label {property label string} -expanded {property expanded bool} -child {special child} }
    set options(flowBox) { -spacing {property column-spacing int} -homogeneous {property homogeneous bool} }
    set options(fontButton) { -title {property title string} }
    set options(headerBar) { -showTitleButtons {property show-title-buttons bool} }
    set options(infoBar) { -messageType {property message-type int} -showCloseButton {property show-close-button bool} }
    set options(linkButton) { -uri {property uri string} }
    set options(listBox) { -selectionMode {property selection-mode int} }
    set options(paned) { -orientation {property orientation int} -position {property position int} }
    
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
        -wrapMode       {property wrap-mode int}
    }
    set options(textMark) {
        -name           {property name string}
        -leftGravity    {property left-gravity bool}
    }
    set options(revealer) { -revealChild {property reveal-child bool} -transitionType {property transition-type int} -child {special child} }
    set options(searchBar) { -searchModeEnabled {property search-mode-enabled bool} -child {special child} }
    set options(separator) { -orientation {special orientation} }
    set options(spinner) { -active {property spinning bool} }
    set options(stack) { -transitionType {property transition-type int} -visibleChild {property visible-child-name string} }
    set options(switch) { -active {property active bool} -onStateSet {signal state-set {pointer bool}} }
    set options(menu) {}
    set options(menuBar) {}
    set options(grid) {}

    # --- Command Definitions ---
    set commands(universal) {configure cget show hide destroy pointer type class parent add child commands options description}
    set commands(text) {undo redo getLineCount getLength setCursor getCursor scrollToMark search copy cut paste select selection replace save load insert clear get tag mark getMarkup insertMarkup dump lorem verse}
    set commands(entry) {insert clear get}
    set commands(fileChooser) {show get}
    set commands(comboBox) {append}
    set commands(image) {set}
    set commands(window) {maximize unmaximize fullscreen unfullscreen minimize iconify present beep center centre defaultSize remove moveToMonitor}

    set commands(overlay) {addOverlay}

    set subCommands(text,tag) {add cget configure create delete names remove cmds options}
    set subCommands(text,mark) {create delete getIndex move cmds options}

    # --- Widget Descriptions ---
    set descriptions(window) "A main application window."
    set descriptions(button) "A standard push button."
    set descriptions(label) "A widget that displays a limited amount of read-only text."
    set descriptions(entry) "A single line text entry widget."
    set descriptions(fileChooser) "A native file selection dialog."
    set descriptions(box) "A container widget that arranges its children in a single row or column."
    set descriptions(checkButton) "A discrete toggle button."
    set descriptions(comboBox) "A widget used to choose from a list of items."
    set descriptions(spinButton) "An entry widget for numerical values with increment/decrement buttons."
    set descriptions(scale) "A slider widget for selecting a value from a range."
    set descriptions(progressBar) "A widget that indicates the progress of a long-running operation."
    set descriptions(image) "A widget that displays an image or icon."
    set descriptions(frame) "A container with a decorative border and optional label."
    set descriptions(scrolledWindow) "A container that adds scrollbars to its child widget."
    set descriptions(notebook) "A tabbed container widget."
    set descriptions(aboutDialog) "A dialog for displaying information about an application."
    set descriptions(actionBar) "A toolbar for contextual actions, typically at the bottom of a window."
    set descriptions(aspectFrame) "A frame that maintains a specific aspect ratio for its child."
    set descriptions(calendar) "A widget for selecting dates from a calendar."
    set descriptions(colorButton) "A button that opens a color selection dialog."
    set descriptions(dialog) "A secondary window for user interaction."
    set descriptions(expander) "A container that can hide or reveal its child."
    set descriptions(flowBox) "A container that arranges children in a reflowing grid."
    set descriptions(fontButton) "A button that opens a font selection dialog."
    set descriptions(headerBar) "A title bar replacement with support for custom widgets."
    set descriptions(infoBar) "A widget for displaying contextual messages (e.g., errors or warnings)."
    set descriptions(linkButton) "A button that opens a URL in a web browser."
    set descriptions(listBox) "A vertical list of rows."
    set descriptions(paned) "A container with two adjustable panes."
    set descriptions(revealer) "A container that animates the visibility of its child."
    set descriptions(searchBar) "A container for search-related widgets."
    set descriptions(separator) "A visual line used to separate groups of widgets."
    set descriptions(spinner) "An animated progress indicator."
    set descriptions(stack) "A container that shows only one of its children at a time."
    set descriptions(switch) "A binary 'on/off' toggle switch."
    set descriptions(textTag) "An object for applying styles to ranges of text in a GtkTextBuffer."
    set descriptions(textMark) "A stable position marker in a GtkTextBuffer."
}

namespace eval gcl {
    ## @brief Translates a Gcl-style position string to a GtkTextIter.
    #  @param buf_ptr Pointer to the GtkTextBuffer.
    #  @param pos Position string (e.g. "1.0", "end", "insert").
    #  @param iter_ptr Pointer to allocated memory for GtkTextIter.
    proc posToIter {buf_ptr pos iter_ptr} {
        if {$pos eq "end"} {
            gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf_ptr pointer $iter_ptr
        } elseif {$pos eq "insert"} {
            set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf_ptr]
            gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
        } elseif {$pos eq "selection_bound"} {
            set mark [gtk_ffi::call gtk_text_buffer_get_selection_bound pointer pointer $buf_ptr]
            gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
        } elseif {[regexp {^([0-9]+)\.([0-9]+)$} $pos -> line char]} {
            gtk_ffi::call gtk_text_buffer_get_iter_at_line_offset void pointer $buf_ptr pointer $iter_ptr int $line int $char
        } else {
            set mark [gtk_ffi::call gtk_text_buffer_get_mark pointer pointer $buf_ptr string $pos]
            if {$mark != 0} {
                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf_ptr pointer $iter_ptr pointer $mark
            } else {
                return 0
            }
        }
        return 1
    }

    # --- Core Logic ---
    ## @brief High-level signal callback dispatcher.
    #  @param cmd The widget command name.
    #  @param script The Tcl script to execute.
    #  @param args Additional arguments passed from the signal.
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
        # Try -value first (for scales, ranges), then -text (for entries, labels)
        if {[catch { set val [$cmd cget -value] }]} {
            catch { set val [$cmd cget -text] }
        }
        lappend map %v $val; lappend map %d [$cmd cget -data]
        
        # positional arguments
        set i 0; foreach arg $args { lappend map "%$i" $arg; incr i }
        set final_script [string map $map $script]
        uplevel #0 $final_script
    }

    ## @brief Internal trace for -variable entry binding.
    proc entry_var_trace {ptr name1 name2 op} {
        if {[info exists ::gcl::entry_updating($ptr)]} { return }
        set val [set ::$name1]
        gtk_ffi::set_property $ptr "text" string $val
    }

    ## @brief Internal callback for -variable entry binding.
    proc entry_changed_cb {ptr var_name args} {
        set text [gtk_ffi::get_property $ptr "text" string]
        set ::gcl::entry_updating($ptr) 1
        set ::$var_name $text
        unset ::gcl::entry_updating($ptr)
    }

    ## @brief Resolves a widget command name to its pointer.
    proc get_ptr {val} {
        if {[info commands $val] ne "" && [catch {$val pointer} ptr] == 0} { return $ptr }
        return $val
    }

    ## @brief Configures widget properties and signals.
    #  @param cmd_name The name of the widget command.
    #  @param ptr The internal C pointer to the GTK widget.
    #  @param type The widget type (e.g., button, window).
    #  @param options A list of key-value pairs of options to configure.
    proc create_default_tags {ptr} {
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        set table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer $buf]

        # Helper to create and add a tag
        proc add_tag {table name props} {
            set tag [gtk_ffi::call gtk_text_tag_new pointer string $name]
            foreach {prop type val} $props {
                gtk_ffi::set_property $tag $prop $type $val
            }
            gtk_ffi::call gtk_text_tag_table_add void pointer $table pointer $tag
        }

        # 1. Headers
        add_tag $table "<h1>" {weight int 800 scale double 2.0}
        add_tag $table "<h2>" {weight int 700 scale double 1.7}
        add_tag $table "<h3>" {weight int 700 scale double 1.4}
        add_tag $table "<h4>" {weight int 700 scale double 1.2}
        add_tag $table "<h5>" {weight int 700 scale double 1.1}

        # 2. Basic Formatting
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

        # 3. Colors (Foreground & Background)
        set colors {black blue cyan gray green magenta orange red white yellow}
        foreach c $colors {
            add_tag $table "<span color='$c'>" [list foreground-rgba rgba $c]
            add_tag $table "<span foreground='$c'>" [list foreground-rgba rgba $c]
            add_tag $table "<span background='$c'>" [list background-rgba rgba $c]
        }

        # 4. Sizes
        set sizes {xx-small 0.57 x-small 0.64 small 0.83 medium 1.0 large 1.2 x-large 1.44 xx-large 1.73}
        foreach {s v} $sizes {
            add_tag $table "<span size='$s'>" [list scale double $v]
        }

        # 5. Weights
        set weights {light 300 normal 400 bold 700 ultrabold 800 heavy 900}
        foreach {w v} $weights {
            add_tag $table "<span weight='$w'>" [list weight int $v]
        }

        # 6. Stretches
        set stretches {ultracondensed 0 extracondensed 1 condensed 2 semicondensed 3 normal 4 semiexpanded 5 expanded 6 extraexpanded 7 ultraexpanded 8}
        foreach {s v} $stretches {
            add_tag $table "<span stretch='$s'>" [list stretch int $v]
        }

        # 7. Variants & Underlines
        add_tag $table "<span variant='normal'>" {variant int 0}
        add_tag $table "<span variant='smallcaps'>" {variant int 1}
        
        add_tag $table "<span underline='none'>" {underline int 0}
        add_tag $table "<span underline='single'>" {underline int 1}
        add_tag $table "<span underline='double'>" {underline int 2}
        add_tag $table "<span underline='low'>" {underline int 3}
        add_tag $table "<span underline='error' underline_color='red'>" {underline int 4 underline-rgba rgba "red"}

        # 8. Faces
        add_tag $table "<span face='sans'>" {family string "sans"}
        add_tag $table "<span face='serif'>" {family string "serif"}
    }

    ## @brief Inserts Pango-style markup into a GtkTextView.
    #  @param ptr The internal C pointer to the GTK widget.
    #  @param markup The markup string.
    #  @param pos The position to insert at.
    proc insertMarkup {ptr markup pos} {
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        
        set active_tags {}
        set i 0
        set len [string length $markup]
        
        # Start insert block
        gtk_ffi::call gtk_text_buffer_begin_user_action void pointer $buf

        while {$i < $len} {
            set next_lt [string first "<" $markup $i]
            if {$next_lt == -1} { set next_lt $len }
            
            # Handle text before next tag
            if {$next_lt > $i} {
                set text [string range $markup $i [expr {$next_lt - 1}]]
                set text [string map {&lt; < &gt; > &amp; & &quot; \" &#39; '} $text]
                
                set iter [gtk_ffi::malloc 80]
                if {[gcl::posToIter $buf $pos $iter]} {
                    # Insert text
                    set start_mark [gtk_ffi::call gtk_text_buffer_create_mark pointer pointer $buf string "tmp_m_start" pointer $iter bool 1]
                    gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $text int -1
                    
                    # Apply active tags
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
            
            # Handle tag
            set next_gt [string first ">" $markup $i]
            if {$next_gt == -1} {
                # Malformed markup, just treat as text
                set i $len
                break
            }
            
            set tag [string range $markup $i $next_gt]
            if {[string index $tag 1] eq "/"} {
                # Close tag
                set tags_to_close [string range $tag 2 end-1]
                # If closing a span, handle by checking the stack
                if {$tags_to_close eq "span"} {
                    set found -1
                    for {set k [expr {[llength $active_tags] - 1}]} {$k >= 0} {incr k -1} {
                        if {[string match "<span*" [lindex $active_tags $k]]} {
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
                # Open tag
                lappend active_tags $tag
            }
            set i [expr {$next_gt + 1}]
        }
        
        gtk_ffi::call gtk_text_buffer_end_user_action void pointer $buf
    }

    proc configure_widget {cmd_name ptr type opts} {
        variable options; variable policy_map; variable orientation_map; variable data_store; variable signal_handlers
        foreach {opt val} $opts {
            if {$opt eq "-tooltip"} { gtk_ffi::set_property $ptr "tooltip-text" string $val; continue }
            if {$opt eq "-data"} { set data_store($ptr) $val; continue }
            if {$opt eq "-style"} { gcl::apply_css $ptr $val; continue }
            if {$opt eq "-cssFile"} {
                if {[file exists $val]} {
                    set f [open $val r]; set css [read $f]; close $f
                    gcl::apply_css $ptr $css
                }
                continue 
            }
            if {[dict exists $options($type) $opt]} {
                set entry [dict get $options($type) $opt]; set mode [lindex $entry 0]
                if {$mode eq "property"} {
                    gtk_ffi::set_property $ptr [lindex $entry 1] [lindex $entry 2] $val
                } elseif {$mode eq "signal"} {
                    set signal [lindex $entry 1]
                    set sig_args [lindex $entry 2]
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
                        set child_ptr [get_ptr $val]
                        if {$type eq "window"} { gtk_ffi::call gtk_window_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "scrolledWindow"} { gtk_ffi::call gtk_scrolled_window_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "expander"} { gtk_ffi::call gtk_expander_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "frame"} { gtk_ffi::call gtk_frame_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "revealer"} { gtk_ffi::call gtk_revealer_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "searchBar"} { gtk_ffi::call gtk_search_bar_set_child void pointer $ptr pointer $child_ptr
                        } elseif {$type eq "headerBar"} { gtk_ffi::call gtk_header_bar_set_title_widget void pointer $ptr pointer $child_ptr
                        }
                    } elseif {$opt eq "-align"} {
                        set h 3; # center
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
                    } elseif {$opt eq "-fileFilters" && $type eq "fileChooser"} {
                        foreach {filter_name patterns} $val {
                            set filter [gtk_ffi::call gtk_file_filter_new pointer]
                            gtk_ffi::call gtk_file_filter_set_name void pointer $filter string $filter_name
                            foreach p $patterns {
                                gtk_ffi::call gtk_file_filter_add_pattern void pointer $filter string $p
                            }
                            gtk_ffi::call gtk_file_chooser_add_filter void pointer $ptr pointer $filter
                        }
                    } elseif {$opt eq "-variable"} {
                        set ::gcl::entry_vars($ptr) $val
                        if {[info exists ::$val]} {
                            gtk_ffi::set_property $ptr "text" string [set ::$val]
                        }
                        trace remove variable ::$val write [list gcl::entry_var_trace $ptr]
                        trace add variable ::$val write [list gcl::entry_var_trace $ptr]
                        if {[info exists signal_handlers($ptr,-variable)]} {
                             gtk_ffi::call g_signal_handler_disconnect void pointer $ptr ulong $signal_handlers($ptr,-variable)
                        }
                        set id [gtk_ffi::signal_connect $ptr "changed" {pointer} [list gcl::entry_changed_cb $ptr $val]]
                        set signal_handlers($ptr,-variable) $id
                    } elseif {$opt eq "-fullscreen" && $type eq "window"} {
                        if {$val} { gtk_ffi::call gtk_window_fullscreen void pointer $ptr } else { gtk_ffi::call gtk_window_unfullscreen void pointer $ptr }
                    } elseif {$opt eq "-transient" && $type eq "window"} {
                        set parent_ptr [get_ptr $val]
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
                            set w [expr {int($sw * $val)}]; set h [expr {int($sh * $val)}]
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
                        set css "* { background-color: $val; }"
                        if {$state ne ""} { set css "*$state, *$state contents, *$state check { background-color: $val; }" }
                        gcl::apply_css $ptr $css
                    } elseif {$opt eq "-baseFont"} {
                        gcl::apply_css $ptr "* { font: $val; }"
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
                    }
                }
            }
        }
    }

} ;# namespace end

namespace eval gcl {


    ## @brief Retrieves a widget property or data value.
    #  @param ptr The internal C pointer to the GTK widget.
    #  @param type The widget type.
    #  @param opt The option name to retrieve.
    #  @return The current value of the property.
    proc cget_widget {ptr type opt} {
        variable options; variable data_store
        if {$opt eq "-tooltip"} { return [gtk_ffi::get_property $ptr "tooltip-text" string] }
        if {$opt eq "-data"} { return [expr {[info exists data_store($ptr)] ? $data_store($ptr) : ""}] }
        if {[dict exists $options($type) $opt]} {
            set entry [dict get $options($type) $opt]
            if {[lindex $entry 0] eq "property"} { return [gtk_ffi::get_property $ptr [lindex $entry 1] [lindex $entry 2]] }
            if {$opt eq "-value"} { return [gtk_ffi::call gtk_range_get_value double pointer $ptr] }
            if {$opt eq "-variable"} { return [expr {[info exists ::gcl::entry_vars($ptr)] ? $::gcl::entry_vars($ptr) : ""}] }
            if {$opt eq "-fullscreen" && $type eq "window"} {
                # GTK4 doesn't have a simple getter for fullscreen, we'd need to track it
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
        }
        # Fallback for common properties not explicitly in dict if needed
        return ""
    }
} ;# namespace end


# largest proc in pkgs
namespace eval gcl {
    ## @brief Creates a new Tcl command bound to a GTK widget pointer.
    #  @param cmd The name for the new Tcl command.
    #  @param ptr The internal C pointer to the GTK widget.
    #  @param type The widget type.
    proc create_widget_command {cmd ptr type} {
        variable ptr_to_cmd; set ptr_to_cmd($ptr) $cmd
        variable commands; variable subCommands
        proc ::$cmd {sub args} [subst -nocommands {
            set ptr $ptr; set type $type; set cmd_name $cmd
            
            # Validation
            set is_valid 0
            if {[lsearch -exact \$gcl::commands(universal) \$sub] != -1} { set is_valid 1 }
            if {[info exists gcl::commands(\$type)] && [lsearch -exact \$gcl::commands(\$type) \$sub] != -1} { set is_valid 1 }
            
            if {!\$is_valid} {
                error "Unknown command '\$sub' for widget type '\$type'. Valid commands: [lsort [concat \$gcl::commands(universal) [expr {[info exists gcl::commands(\$type)] ? \$gcl::commands(\$type) : ""}]]]"
            }

            # Sub-command validation
            if {[info exists gcl::subCommands(\$type,\$sub)]} {
                set sub_sub [lindex \$args 0]
                if {[lsearch -exact \$gcl::subCommands(\$type,\$sub) \$sub_sub] == -1} {
                    error "Unknown sub-command '\$sub_sub' for '\$type \$sub'. Valid: \$gcl::subCommands(\$type,\$sub)"
                }
            }

            switch -- \$sub {
                pointer { return $ptr }
                type { return $type }
                configure { gcl::configure_widget $cmd $ptr $type \$args }
                cget { return [gcl::cget_widget $ptr $type [lindex \$args 0]] }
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
                    if {[info exists gcl::entry_vars($ptr)]} {
                        set var_name [set gcl::entry_vars($ptr)]
                        trace remove variable ::\$var_name write [list gcl::entry_var_trace $ptr]
                        unset gcl::entry_vars($ptr)
                    }
                    unset -nocomplain gcl::data_store($ptr); unset -nocomplain gcl::ptr_to_cmd($ptr)
                    foreach k [array names gcl::signal_handlers "$ptr,*"] { unset gcl::signal_handlers(\$k) }
                    if {"$type" eq "window"} { gtk_ffi::call gtk_window_destroy void pointer $ptr } else { gtk_ffi::call g_object_unref void pointer $ptr }
                }
                add {
                    if {[lsearch -exact {box window grid scrolledWindow notebook frame expander paned stack actionBar flowBox listBox revealer overlay searchBar headerBar} \$type] == -1} {
                        error "Command 'add' only for containers"
                    }
                    set child_cmd [lindex \$args 0]
                    set child_ptr [\$child_cmd pointer]
                    set extra [lrange \$args 1 end]
                    switch -- \$type {
                        box {
                            gtk_ffi::call gtk_box_append void pointer $ptr pointer \$child_ptr 
                            set orient [gtk_ffi::call gtk_orientable_get_orientation int pointer $ptr]
                            set fill [expr {\$orient == 0 ? {0 1} : {1 0}}]
                            set expand 0
                            foreach {o v} \$extra {
                                if {\$o eq "-expand"} { set expand \$v }
                                if {\$o eq "-fill"} { set fill \$v }
                            }
                            if {\$orient == 0} {
                                gtk_ffi::call gtk_widget_set_hexpand void pointer \$child_ptr bool \$expand
                            } else {
                                gtk_ffi::call gtk_widget_set_vexpand void pointer \$child_ptr bool \$expand
                            }
                            if {[llength \$fill] == 1} { set hf \$fill; set vf \$fill } else { set hf [lindex \$fill 0]; set vf [lindex \$fill 1] }
                            gtk_ffi::call gtk_widget_set_halign void pointer \$child_ptr int [expr {\$hf ? 0 : 3}]
                            gtk_ffi::call gtk_widget_set_valign void pointer \$child_ptr int [expr {\$vf ? 0 : 3}]
                        }
                        actionBar { gtk_ffi::call gtk_action_bar_pack_start void pointer $ptr pointer \$child_ptr }
                        flowBox { gtk_ffi::call gtk_flow_box_insert void pointer $ptr pointer \$child_ptr int -1 }
                        listBox { gtk_ffi::call gtk_list_box_append void pointer $ptr pointer \$child_ptr }
                        grid {
                            set col 0; set row 0; set cw 1; set rh 1
                            foreach {o v} \$extra {
                                if {\$o eq "-column"} { set col \$v }
                                if {\$o eq "-row"} { set row \$v }
                                if {\$o eq "-columnSpan"} { set cw \$v }
                                if {\$o eq "-rowSpan"} { set rh \$v }
                            }
                            gtk_ffi::call gtk_grid_attach void pointer $ptr pointer \$child_ptr int \$col int \$row int \$cw int \$rh
                        }
                        window { gtk_ffi::call gtk_window_set_child void pointer $ptr pointer \$child_ptr }
                        frame { gtk_ffi::call gtk_frame_set_child void pointer $ptr pointer \$child_ptr }
                        scrolledWindow { gtk_ffi::call gtk_scrolled_window_set_child void pointer $ptr pointer \$child_ptr }
                        expander { gtk_ffi::call gtk_expander_set_child void pointer $ptr pointer \$child_ptr }
                        overlay { gtk_ffi::call gtk_overlay_set_child void pointer $ptr pointer \$child_ptr }
                        revealer { gtk_ffi::call gtk_revealer_set_child void pointer $ptr pointer \$child_ptr }
                        notebook {
                            set label "Page"
                            foreach {o v} \$extra { if {\$o eq "-label"} { set label \$v } }
                            set lbl [gtk_ffi::call gtk_label_new pointer string \$label]
                            gtk_ffi::call gtk_notebook_append_page int pointer $ptr pointer \$child_ptr pointer \$lbl
                        }
                        headerBar {
                            set side "start"
                            foreach {o v} \$extra {
                                if {\$o eq "-side"} { set side \$v }
                            }
                            if {\$side eq "end"} {
                                gtk_ffi::call gtk_header_bar_pack_end void pointer \$ptr pointer \$child_ptr
                            } else {
                                gtk_ffi::call gtk_header_bar_pack_start void pointer \$ptr pointer \$child_ptr
                            }
                        }
                        menu {
                            if {[\$child_cmd type] eq "menu"} { gtk_ffi::call g_menu_append_submenu void pointer $ptr string [\$child_cmd label] pointer \$child_ptr } \
                            else { gtk_ffi::call g_menu_append_item void pointer $ptr pointer \$child_ptr }
                        }
                        stack {
                            set name "page[incr ::gcl::widget_count]"
                            set title \$name
                            foreach {o v} \$extra {
                                if {\$o eq "-name"} { set name \$v }
                                if {\$o eq "-title"} { set title \$v }
                            }
                            gtk_ffi::call gtk_stack_add_titled void pointer $ptr pointer \$child_ptr string \$name string \$title
                        }
                        default { puts "Warning: add not implemented for \$type" }
                    }
                }
                maximize { if {"$type" eq "window"} { gtk_ffi::call gtk_window_maximize void pointer $ptr } }
                unmaximize { if {"$type" eq "window"} { gtk_ffi::call gtk_window_unmaximize void pointer $ptr } }
                fullscreen { if {"$type" eq "window"} { gtk_ffi::call gtk_window_fullscreen void pointer $ptr } }
                unfullscreen { if {"$type" eq "window"} { gtk_ffi::call gtk_window_unfullscreen void pointer $ptr } }
                minimize -
                iconify { if {"$type" eq "window"} { gtk_ffi::call gtk_window_minimize void pointer $ptr } }
                present { if {"$type" eq "window"} { gtk_ffi::call gtk_window_present void pointer $ptr } }
                beep { 
                    set disp \[gtk_ffi::call gdk_display_get_default pointer\]
                    if {\$disp} { gtk_ffi::call gdk_display_beep void pointer \$disp }
                }
                center -
                centre {
                    if {"$type" eq "window"} {
                        set disp \[gtk_ffi::call gtk_widget_get_display pointer pointer $ptr\]
                        set native \[gtk_ffi::call gtk_widget_get_native pointer pointer $ptr\]
                        if {\$native != 0} {
                            set surface \[gtk_ffi::call gtk_native_get_surface pointer pointer \$native\]
                            if {\$surface != 0} {
                                set monitor \[gtk_ffi::call gdk_display_get_monitor_at_surface pointer pointer \$disp pointer \$surface\]
                                if {\$monitor != 0} {
                                    set mgeo \[gtk_ffi::monitor_geometry \$monitor\]
                                    set mx \[lindex \$mgeo 0\]; set my \[lindex \$mgeo 1\]
                                    set mw \[lindex \$mgeo 2\]; set mh \[lindex \$mgeo 3\]
                                    set ww \[gtk_ffi::call gtk_widget_get_width int pointer $ptr\]
                                    set wh \[gtk_ffi::call gtk_widget_get_height int pointer $ptr\]
                                    set nx \[expr {\$mx + (\$mw - \$ww) / 2}\]
                                    set ny \[expr {\$my + (\$mh - \$wh) / 2}\]
                                    
                                    # Ensure window is presented FIRST so XID is realized
                                    gtk_ffi::call gtk_window_present void pointer $ptr 
                                    gcl::update
                                    
                                    # Try X11 move with a larger delay to allow WM to frame it
                                    after 500 \[list gcl::x11_move $ptr \$nx \$ny\]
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
                        set target [lindex \$args 0]
                        set target_ptr [gcl::get_ptr \$target]
                        if {\$target_ptr != 0} {
                            gtk_ffi::call gtk_window_set_focus void pointer $ptr pointer \$target_ptr
                        }
                    }
                }
                pointer {
                    return "0 0"
                }
                defaultSize {
                    if {"$type" eq "window" && [llength \$args] == 2} {
                        gtk_ffi::call gtk_window_set_default_size void pointer $ptr int [lindex \$args 0] int [lindex \$args 1]
                    }
                }
                remove {
                    if {"$type" eq "window"} { gtk_ffi::call gtk_window_set_child void pointer $ptr pointer 0 }
                }
                moveToMonitor {
                    if {"$type" eq "window"} {
                        set idx \[lindex \$args 0\]
                        set disp \[gtk_ffi::call gtk_widget_get_display pointer pointer $ptr\]
                        set monitors \[gtk_ffi::call gdk_display_get_monitors pointer pointer \$disp\]
                        set monitor \[gtk_ffi::call g_list_model_get_item pointer pointer \$monitors int \$idx\]
                        if {\$monitor != 0} {
                            gtk_ffi::call gtk_window_fullscreen_on_monitor void pointer $ptr pointer \$monitor
                        }
                    }
                }
                set {
                    set val [lindex \$args 0]
                    if {"$type" eq "entry"} {
                        gtk_ffi::call gtk_editable_set_text void pointer $ptr string \$val
                    } elseif {"$type" eq "text"} {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        gtk_ffi::call gtk_text_buffer_set_text void pointer \$buf string \$val int -1
                    }
                }
                get {
                    if {"$type" eq "fileChooser"} {
                        set is_multi [gtk_ffi::call gtk_file_chooser_get_select_multiple bool pointer $ptr]
                        if {\$is_multi} {
                            set list_model [gtk_ffi::call gtk_file_chooser_get_files pointer pointer $ptr]
                            if {\$list_model == 0} { return "" }
                            set n [gtk_ffi::call g_list_model_get_n_items int pointer \$list_model]
                            set res {}
                            for {set i 0} {\$i < \$n} {incr i} {
                                set gfile [gtk_ffi::call g_list_model_get_item pointer pointer \$list_model int \$i]
                                set path [gtk_ffi::call g_file_get_path string pointer \$gfile]
                                lappend res \$path
                                gtk_ffi::call g_object_unref void pointer \$gfile
                            }
                            gtk_ffi::call g_object_unref void pointer \$list_model
                            return \$res
                        }
                        set gfile [gtk_ffi::call gtk_file_chooser_get_file pointer pointer $ptr]
                        if {\$gfile == 0} { return "" }
                        set path [gtk_ffi::call g_file_get_path string pointer \$gfile]
                        gtk_ffi::call g_object_unref void pointer \$gfile
                        return \$path
                    }
                    if {"$type" eq "entry"} {
                        return [gtk_ffi::call gtk_entry_get_text string pointer $ptr]
                    } elseif {"$type" eq "text"} {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        if {[llength \$args] >= 2} {
                            set start_pos [lindex \$args 0]; set end_pos [lindex \$args 1]
                            set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                            set txt ""
                            if {[gcl::posToIter \$buf \$start_pos \$iter1] && [gcl::posToIter \$buf \$end_pos \$iter2]} {
                                set txt [gtk_ffi::call gtk_text_buffer_get_text string pointer \$buf pointer \$iter1 pointer \$iter2 bool 0]
                            }
                            gtk_ffi::free \$iter1; gtk_ffi::free \$iter2
                            return \$txt
                        }
                        return [gtk_ffi::get_text \$buf]
                    }
                    return ""
                }
                insert {
                    set val [lindex \$args 0]
                    if {"$type" eq "entry"} {
                        gtk_ffi::call gtk_editable_insert_text void pointer $ptr string \$val int [string length \$val] pointer 0
                    } elseif {"$type" eq "text"} {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        if {[llength \$args] > 1} { set pos [lindex \$args 1] } else { set pos "insert" }
                        if {[info exists ::gcl::use_markup($ptr)] && \$::gcl::use_markup($ptr)} {
                            gcl::insertMarkup $ptr \$val \$pos
                        } else {
                            set iter [gtk_ffi::malloc 80]
                            if {[gcl::posToIter \$buf \$pos \$iter]} {
                                gtk_ffi::call gtk_text_buffer_insert void pointer \$buf pointer \$iter string \$val int -1
                            }
                            gtk_ffi::free \$iter
                        }
                    }
                }
                child {
                    if {[llength \$args] > 0} {
                        set child_cmd [lindex \$args 0]
                        \$cmd_name configure -child \$child_cmd
                    } else {
                        return [\$cmd_name cget -child]
                    }
                }
                clear {
                    if {"$type" eq "entry"} {
                        gtk_ffi::call gtk_editable_set_text void pointer $ptr string ""
                    } elseif {"$type" eq "text"} {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        gtk_ffi::call gtk_text_buffer_set_text void pointer \$buf string "" int 0
                    }
                }
                append { 
                    if {"$type" eq "comboBox"} { 
                        gtk_ffi::call gtk_combo_box_text_append_text void pointer $ptr string [lindex \$args 0] 
                    } elseif {"$type" eq "text"} {
                        set val [lindex \$args 0]
                        if {[info exists ::gcl::use_markup($ptr)] && \$::gcl::use_markup($ptr)} {
                            gcl::insertMarkup $ptr \$val "end"
                        } else {
                            set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                            gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer \$buf string \$val int -1
                        }
                    }
                }
                erase {
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set start_pos [lindex \$args 0]; set end_pos [expr {[llength \$args] > 1 ? [lindex \$args 1] : "\$start_pos + 1c"}]
                    set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                    if {[gcl::posToIter \$buf \$start_pos \$iter1] && [gcl::posToIter \$buf \$end_pos \$iter2]} {
                        gtk_ffi::call gtk_text_buffer_delete void pointer \$buf pointer \$iter1 pointer \$iter2
                    }
                    gtk_ffi::free \$iter1; gtk_ffi::free \$iter2
                }
                tag {
                    if {\$type ne "text"} { error "Command 'tag' is only valid for text widgets" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set table [gtk_ffi::call gtk_text_buffer_get_tag_table pointer pointer \$buf]
                    set tag_sub [lindex \$args 0]
                    if {\$tag_sub eq "cmds"} { return \$gcl::subCommands(text,tag) }
                    if {\$tag_sub eq "options"} { return [lsort [dict keys \$gcl::options(textTag)]] }
                    switch -- \$tag_sub {
                        create {
                            set tag_name [lindex \$args 1]; set tag_args [lrange \$args 2 end]
                            set tag [gtk_ffi::call gtk_text_tag_new pointer string \$tag_name]
                            gtk_ffi::call gtk_text_tag_table_add void pointer \$table pointer \$tag
                            if {[llength \$tag_args] > 0} { gcl::configure_widget $cmd \$tag textTag \$tag_args }
                            return \$tag_name
                        }
                        configure {
                            set tag_name [lindex \$args 1]; set tag_args [lrange \$args 2 end]
                            set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer \$table string \$tag_name]
                            if {\$tag == 0} { error "Tag '\$tag_name' not found" }
                            gcl::configure_widget $cmd \$tag textTag \$tag_args
                        }
                        cget {
                            set tag_name [lindex \$args 1]; set tag_args [lrange \$args 2 end]
                            set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer \$table string \$tag_name]
                            if {\$tag == 0} { error "Tag '\$tag_name' not found" }
                            return [gcl::cget_widget \$tag textTag [lindex \$tag_args 0]]
                        }
                        add {
                            set tag_name [lindex \$args 1]; set start_pos [lindex \$args 2]; set end_pos [lindex \$args 3]
                            set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                            if {[gcl::posToIter \$buf \$start_pos \$iter1] && [gcl::posToIter \$buf \$end_pos \$iter2]} {
                                gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer \$buf string \$tag_name pointer \$iter1 pointer \$iter2
                            }
                            gtk_ffi::free \$iter1; gtk_ffi::free \$iter2
                        }
                        remove {
                            set tag_name [lindex \$args 1]; set start_pos [lindex \$args 2]; set end_pos [lindex \$args 3]
                            set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                            if {[gcl::posToIter \$buf \$start_pos \$iter1] && [gcl::posToIter \$buf \$end_pos \$iter2]} {
                                gtk_ffi::call gtk_text_buffer_remove_tag_by_name void pointer \$buf string \$tag_name pointer \$iter1 pointer \$iter2
                            }
                            gtk_ffi::free \$iter1; gtk_ffi::free \$iter2
                        }
                        delete {
                            set tag_name [lindex \$args 1]
                            set tag [gtk_ffi::call gtk_text_tag_table_lookup pointer pointer \$table string \$tag_name]
                            if {\$tag != 0} { gtk_ffi::call gtk_text_tag_table_remove void pointer \$table pointer \$tag }
                        }
                        names {
                            return [gtk_ffi::get_tag_names \$table]
                        }
                        default { error "Unknown tag sub-command: \$tag_sub" }
                    }
                }
                mark {
                    if {\$type ne "text"} { error "Command 'mark' is only valid for text widgets" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set mark_sub [lindex \$args 0]
                    if {\$mark_sub eq "cmds"} { return \$gcl::subCommands(text,mark) }
                    if {\$mark_sub eq "options"} { return [lsort [dict keys \$gcl::options(textMark)]] }
                    switch -- \$mark_sub {
                        create {
                            set mark_name [lindex \$args 1]; set pos [lindex \$args 2]
                            set gravity 0
                            foreach {o v} [lrange \$args 3 end] { if {\$o eq "-leftGravity"} { set gravity \$v } }
                            set iter [gtk_ffi::malloc 80]
                            if {[gcl::posToIter \$buf \$pos \$iter]} {
                                gtk_ffi::call gtk_text_buffer_create_mark pointer pointer \$buf string \$mark_name pointer \$iter bool \$gravity
                            }
                            gtk_ffi::free \$iter
                        }
                        move {
                            set mark_name [lindex \$args 1]; set pos [lindex \$args 2]
                            set iter [gtk_ffi::malloc 80]
                            if {[gcl::posToIter \$buf \$pos \$iter]} {
                                gtk_ffi::call gtk_text_buffer_move_mark_by_name void pointer \$buf string \$mark_name pointer \$iter
                            }
                            gtk_ffi::free \$iter
                        }
                        delete {
                            gtk_ffi::call gtk_text_buffer_delete_mark_by_name void pointer \$buf string [lindex \$args 1]
                        }
                        getIndex {
                            set mark_name [lindex \$args 1]
                            set mark [gtk_ffi::call gtk_text_buffer_get_mark pointer pointer \$buf string \$mark_name]
                            if {\$mark != 0} {
                                set iter [gtk_ffi::malloc 80]
                                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer \$buf pointer \$iter pointer \$mark
                                set line [gtk_ffi::call gtk_text_iter_get_line int pointer \$iter]
                                set char [gtk_ffi::call gtk_text_iter_get_line_offset int pointer \$iter]
                                gtk_ffi::free \$iter
                                return "\$line.\$char"
                            }
                            return ""
                        }
                    }
                }
                undo {
                    if {\$type ne "text"} { error "Command 'undo' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::call gtk_text_buffer_undo void pointer \$buf
                }
                redo {
                    if {\$type ne "text"} { error "Command 'redo' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::call gtk_text_buffer_redo void pointer \$buf
                }
                getLineCount {
                    if {\$type ne "text"} { error "Command 'getLineCount' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    return [gtk_ffi::call gtk_text_buffer_get_line_count int pointer \$buf]
                }
                getLength {
                    if {\$type ne "text"} { error "Command 'getLength' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    return [gtk_ffi::call gtk_text_buffer_get_char_count int pointer \$buf]
                }
                setCursor {
                    if {\$type ne "text"} { error "Command 'setCursor' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set pos [lindex \$args 0]
                    set iter [gtk_ffi::malloc 80]
                    if {[gcl::posToIter \$buf \$pos \$iter]} {
                        gtk_ffi::call gtk_text_buffer_place_cursor void pointer \$buf pointer \$iter
                    }
                    gtk_ffi::free \$iter
                }
                getCursor {
                    if {\$type ne "text"} { error "Command 'getCursor' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer \$buf]
                    set iter [gtk_ffi::malloc 80]
                    gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer \$buf pointer \$iter pointer \$mark
                    set line [gtk_ffi::call gtk_text_iter_get_line int pointer \$iter]
                    set offset [gtk_ffi::call gtk_text_iter_get_line_offset int pointer \$iter]
                    gtk_ffi::free \$iter
                    return "\$line.\$offset"
                }
                scrollToMark {
                    if {\$type ne "text"} { error "Command 'scrollToMark' only for text" }
                    set mark_name [lindex \$args 0]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set mark [gtk_ffi::call gtk_text_buffer_get_mark pointer pointer \$buf string \$mark_name]
                    if {\$mark != 0} {
                         gtk_ffi::call gtk_text_view_scroll_to_mark void pointer $ptr pointer \$mark double 0.0 bool 0 double 0.0 double 0.0
                    }
                }
                search {
                    if {\$type ne "text"} { error "Command 'search' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set pattern ""; set start_pos "1.0"; set flags 0
                    set idx 0
                    while {\$idx < [llength \$args]} {
                        set arg [lindex \$args \$idx]
                        if {\$arg eq "-nocase"} { set flags [expr {\$flags | 1}] } \
                        elseif {\$arg eq "-backwards"} { # backwards not implemented } \
                        else {
                             set pattern \$arg
                             if {\$idx + 1 < [llength \$args]} { set start_pos [lindex \$args [expr {\$idx + 1}]] }
                             break
                        }
                        incr idx
                    }
                    set iter_start [gtk_ffi::malloc 80]; set iter_match_start [gtk_ffi::malloc 80]; set iter_match_end [gtk_ffi::malloc 80]
                    set res ""
                    if {[gcl::posToIter \$buf \$start_pos \$iter_start]} {
                        set found [gtk_ffi::call gtk_text_iter_forward_search bool pointer \$iter_start string \$pattern int \$flags pointer \$iter_match_start pointer \$iter_match_end pointer 0]
                        if {\$found} {
                            set line [gtk_ffi::call gtk_text_iter_get_line int pointer \$iter_match_start]
                            set offset [gtk_ffi::call gtk_text_iter_get_line_offset int pointer \$iter_match_start]
                            set res "\$line.\$offset"
                        }
                    }
                    gtk_ffi::free \$iter_start; gtk_ffi::free \$iter_match_start; gtk_ffi::free \$iter_match_end
                    return \$res
                }
                copy {
                    if {\$type ne "text"} { error "Command 'copy' only for text" }
                    set clipboard [gtk_ffi::call gtk_widget_get_clipboard pointer pointer $ptr]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::call gtk_text_buffer_copy_clipboard void pointer \$buf pointer \$clipboard
                }
                cut {
                    if {\$type ne "text"} { error "Command 'cut' only for text" }
                    set clipboard [gtk_ffi::call gtk_widget_get_clipboard pointer pointer $ptr]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::call gtk_text_buffer_cut_clipboard void pointer \$buf pointer \$clipboard bool 1
                }
                paste {
                    if {\$type ne "text"} { error "Command 'paste' only for text" }
                    set clipboard [gtk_ffi::call gtk_widget_get_clipboard pointer pointer $ptr]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    gtk_ffi::call gtk_text_buffer_paste_clipboard void pointer \$buf pointer \$clipboard pointer 0 bool 1
                }
                select {
                    if {\$type ne "text"} { error "Command 'select' only for text" }
                    set sub_select [lindex \$args 0]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    switch -- \$sub_select {
                        set {
                            set start_pos [lindex \$args 1]
                            set end_pos [lindex \$args 2]
                            set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                            if {[gcl::posToIter \$buf \$start_pos \$iter1] && [gcl::posToIter \$buf \$end_pos \$iter2]} {
                                gtk_ffi::call gtk_text_buffer_select_range void pointer \$buf pointer \$iter1 pointer \$iter2
                            }
                            gtk_ffi::free \$iter1; gtk_ffi::free \$iter2
                        }
                        clear {
                            set iter [gtk_ffi::malloc 80]
                            set insert [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer \$buf]
                            gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer \$buf pointer \$iter pointer \$insert
                            gtk_ffi::call gtk_text_buffer_select_range void pointer \$buf pointer \$iter pointer \$iter
                            gtk_ffi::free \$iter
                        }
                    }
                }
                selection {
                    if {\$type ne "text"} { error "Command 'selection' only for text" }
                    set sub_sel [lindex \$args 0]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    switch -- \$sub_sel {
                        get {
                            set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                            set has_sel [gtk_ffi::call gtk_text_buffer_get_selection_bounds bool pointer \$buf pointer \$iter1 pointer \$iter2]
                            if {\$has_sel} {
                                set text [gtk_ffi::call gtk_text_buffer_get_text string pointer \$buf pointer \$iter1 pointer \$iter2 bool 0]
                                gtk_ffi::free \$iter1; gtk_ffi::free \$iter2
                                return \$text
                            }
                            gtk_ffi::free \$iter1; gtk_ffi::free \$iter2
                            return ""
                        }
                        delete {
                            set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                            set has_sel [gtk_ffi::call gtk_text_buffer_get_selection_bounds bool pointer \$buf pointer \$iter1 pointer \$iter2]
                            if {\$has_sel} {
                                gtk_ffi::call gtk_text_buffer_delete void pointer \$buf pointer \$iter1 pointer \$iter2
                            }
                            gtk_ffi::free \$iter1; gtk_ffi::free \$iter2
                        }
                    }
                }
                replace {
                    if {\$type ne "text"} { error "Command 'replace' only for text" }
                    set start_pos [lindex \$args 0]; set end_pos [lindex \$args 1]; set new_text [lindex \$args 2]
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set iter1 [gtk_ffi::malloc 80]; set iter2 [gtk_ffi::malloc 80]
                    if {[gcl::posToIter \$buf \$start_pos \$iter1] && [gcl::posToIter \$buf \$end_pos \$iter2]} {
                        gtk_ffi::call gtk_text_buffer_begin_user_action void pointer \$buf
                        gtk_ffi::call gtk_text_buffer_delete void pointer \$buf pointer \$iter1 pointer \$iter2
                        # Re-get iter because delete might invalidate it or move it
                        gcl::posToIter \$buf \$start_pos \$iter1
                        gtk_ffi::call gtk_text_buffer_insert void pointer \$buf pointer \$iter1 string \$new_text int -1
                        gtk_ffi::call gtk_text_buffer_end_user_action void pointer \$buf
                    }
                    gtk_ffi::free \$iter1; gtk_ffi::free \$iter2
                }
                getMarkup {
                    if {\$type ne "text"} { error "Command 'getMarkup' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set start_pos "0.0"; set end_pos "end"
                    if {[llength \$args] >= 2} { set start_pos [lindex \$args 0]; set end_pos [lindex \$args 1] }
                    set iter_start [gtk_ffi::malloc 80]; set iter_end [gtk_ffi::malloc 80]
                    if {[gcl::posToIter \$buf \$start_pos \$iter_start] && [gcl::posToIter \$buf \$end_pos \$iter_end]} {
                        set res [gtk_ffi::get_markup \$buf \$iter_start \$iter_end]
                    } else {
                        set res ""
                    }
                    gtk_ffi::free \$iter_start; gtk_ffi::free \$iter_end
                    return \$res
                }
                insertMarkup {
                    if {\$type ne "text"} { error "Command 'insertMarkup' only for text" }
                    set markup [lindex \$args 0]
                    set pos "insert"
                    if {[llength \$args] > 1} { set pos [lindex \$args 1] }
                    gcl::insertMarkup $ptr \$markup \$pos
                }
                dump {
                    if {\$type ne "text"} { error "Command 'dump' only for text" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    return [gtk_ffi::dump \$buf]
                }
                save {
                    if {\$type ne "text"} { error "Command 'save' only for text" }
                    set filename ""; set format "text"
                    set idx 0
                    while {\$idx < [llength \$args]} {
                        set a [lindex \$args \$idx]
                        if {\$a eq "-format"} {
                            set format [lindex \$args [incr idx]]
                        } else {
                            set filename \$a
                        }
                        incr idx
                    }
                    if {\$filename eq ""} { error "save requires a filename" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    if {\$format eq "markup"} {
                        set iter_start [gtk_ffi::malloc 80]; set iter_end [gtk_ffi::malloc 80]
                        gtk_ffi::call gtk_text_buffer_get_start_iter void pointer \$buf pointer \$iter_start
                        gtk_ffi::call gtk_text_buffer_get_end_iter void pointer \$buf pointer \$iter_end
                        set text [gtk_ffi::get_markup \$buf \$iter_start \$iter_end]
                        gtk_ffi::free \$iter_start; gtk_ffi::free \$iter_end
                    } elseif {\$format eq "tcl"} {
                        set text [gtk_ffi::dump \$buf]
                    } else {
                        set iter_start [gtk_ffi::malloc 80]; set iter_end [gtk_ffi::malloc 80]
                        gtk_ffi::call gtk_text_buffer_get_start_iter void pointer \$buf pointer \$iter_start
                        gtk_ffi::call gtk_text_buffer_get_end_iter void pointer \$buf pointer \$iter_end
                        set text [gtk_ffi::call gtk_text_buffer_get_text string pointer \$buf pointer \$iter_start pointer \$iter_end bool 0]
                        gtk_ffi::free \$iter_start; gtk_ffi::free \$iter_end
                    }
                    set fp [open \$filename w]
                    puts -nonewline \$fp \$text
                    close \$fp
                }
                load {
                    if {\$type ne "text"} { error "Command 'load' only for text" }
                    set filename ""; set format "text"
                    set idx 0
                    while {\$idx < [llength \$args]} {
                        set a [lindex \$args \$idx]
                        if {\$a eq "-format"} {
                            set format [lindex \$args [incr idx]]
                        } else {
                            set filename \$a
                        }
                        incr idx
                    }
                    if {\$filename eq ""} { error "load requires a filename" }
                    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                    set fp [open \$filename r]
                    set text [read \$fp]
                    close \$fp
                    if {\$format eq "markup"} {
                        gtk_ffi::call gtk_text_buffer_set_text void pointer \$buf string "" int 0
                        set iter [gtk_ffi::malloc 80]
                        gtk_ffi::call gtk_text_buffer_get_start_iter void pointer \$buf pointer \$iter
                        gtk_ffi::call gtk_text_buffer_insert_markup void pointer \$buf pointer \$iter string \$text int -1
                        gtk_ffi::free \$iter
                    } elseif {\$format eq "tcl"} {
                        gtk_ffi::call gtk_text_buffer_set_text void pointer \$buf string "" int 0
                        foreach item \$text {
                            set txt [lindex \$item 0]; set tags [lindex \$item 1]
                            set iter [gtk_ffi::malloc 80]
                            gtk_ffi::call gtk_text_buffer_get_end_iter void pointer \$buf pointer \$iter
                            set start_mark [gtk_ffi::call gtk_text_buffer_create_mark pointer pointer \$buf string "tmpsmark" pointer \$iter bool 1]
                            gtk_ffi::call gtk_text_buffer_insert void pointer \$buf pointer \$iter string \$txt int -1
                            set end_iter [gtk_ffi::malloc 80]
                            gtk_ffi::call gtk_text_buffer_get_end_iter void pointer \$buf pointer \$end_iter
                            set start_iter [gtk_ffi::malloc 80]
                            gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer \$buf pointer \$start_iter pointer \$start_mark
                            foreach t \$tags {
                                gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer \$buf string \$t pointer \$start_iter pointer \$end_iter
                            }
                            gtk_ffi::call gtk_text_buffer_delete_mark void pointer \$buf pointer \$start_mark
                            gtk_ffi::free \$iter; gtk_ffi::free \$end_iter; gtk_ffi::free \$start_iter
                        }
                    } else {
                        gtk_ffi::call gtk_text_buffer_set_text void pointer \$buf string \$text int -1
                    }
                }
                addOverlay {
                    if {$type ne "overlay"} { error "Command 'addOverlay' only for overlay" }
                    set child_cmd [lindex \$args 0]
                    set child_ptr [get_ptr \$child_cmd]
                    gtk_ffi::call gtk_overlay_add_overlay void pointer $ptr pointer \$child_ptr
                }
                pointer { return \$ptr }
                type { return \$type }
                class {
                    return [gtk_ffi::get_type_name \$ptr]
                }
                parent {
                    set p_ptr [gtk_ffi::call gtk_widget_get_parent pointer pointer \$ptr]
                    if {\$p_ptr == 0} { return "" }
                    if {[info exists gcl::ptr_to_cmd(\$p_ptr)]} { return \$gcl::ptr_to_cmd(\$p_ptr) }
                    return \$p_ptr
                }
                commands {
                    set res \$gcl::commands(universal)
                    if {[info exists gcl::commands(\$type)]} { lappend res {*}\$gcl::commands(\$type) }
                    return [lsort -unique \$res]
                }
                options {
                    if {[info exists gcl::options(\$type)]} {
                        return [lsort [dict keys \$gcl::options(\$type)]]
                    }
                    return {}
                }
                description {
                    if {[info exists gcl::descriptions(\$type)]} {
                        return \$gcl::descriptions(\$type)
                    }
                    return "No description available for \$type."
                }
                lorem {
                    if {"$type" ne "text"} { error "Command 'lorem' only for text" }
                    set val \$::gcl::samples(lorem)
                    if {[info exists ::gcl::use_markup($ptr)] && \$::gcl::use_markup($ptr)} {
                        gcl::insertMarkup $ptr \$val "insert"
                    } else {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer \$buf string \$val int -1
                    }
                }
                verse {
                    if {"$type" ne "text"} { error "Command 'verse' only for text" }
                    set n [expr {[llength \$args] > 0 ? [lindex \$args 0] : 1}]
                    if {![info exists ::gcl::samples(verse,\$n)]} { set n 1 }
                    set val \$::gcl::samples(verse,\$n)
                    if {[info exists ::gcl::use_markup($ptr)] && \$::gcl::use_markup($ptr)} {
                        gcl::insertMarkup $ptr \$val "insert"
                    } else {
                        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                        gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer \$buf string \$val int -1
                    }
                }
                default { error "Unknown command for \$type: '\$sub' (args: \$args)" }
            }
        }]
    }
} ;# namspace end

namespace eval gcl {
    proc widgets {} {
        variable options
        return [lsort [array names options]]
    }

    ## @brief Returns a list of all implemented commands in the gcl namespace.
    proc commands {} {
        set res {init mainLoop widgets update dialog signalEmit commands monitors}
        return [lsort [concat $res [widgets]]]
    }

    ## @brief Returns the number of monitors available on the default display.
    proc monitors {} {
        set disp [gtk_ffi::call gdk_display_get_default pointer]
        if {$disp == 0} { return 0 }
        set monitors [gtk_ffi::call gdk_display_get_monitors pointer pointer $disp]
        return [gtk_ffi::call g_list_model_get_n_items int pointer $monitors]
    }

    ## @brief Low-level helper to move a window using X11 direct calls.
    #  Only works on X11/XWayland sessions.
    proc x11_move {ptr x y} {
        set gdisplay [gtk_ffi::call gtk_widget_get_display pointer pointer $ptr]
        set native [gtk_ffi::call gtk_widget_get_native pointer pointer $ptr]
        if {$native == 0} { return }
        set surface [gtk_ffi::call gtk_native_get_surface pointer pointer $native]
        if {$surface == 0} { return }
        
        # Try to get XID. This will only work if we are on X11 backend.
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

    ## @brief Applies custom CSS to a specific widget.
    proc apply_css {ptr css} {
        set provider [gtk_ffi::call gtk_css_provider_new pointer]
        gtk_ffi::call gtk_css_provider_load_from_data void pointer $provider string $css int -1
        set context [gtk_ffi::call gtk_widget_get_style_context pointer pointer $ptr]
        # GTK_STYLE_PROVIDER_PRIORITY_APPLICATION = 600
        gtk_ffi::call gtk_style_context_add_provider void pointer $context pointer $provider int 600
        gtk_ffi::call g_object_unref void pointer $provider
    }

    ## @brief Trace callback for variables linked to check buttons.
    proc check_var_trace {ptr name1 name2 op} {
        set varname $name1
        if {$name2 ne ""} { append varname ($name2) }
        if {[info exists ::$varname]} {
            set val [set ::$varname]
            set is_on [expr {$val eq $::gcl::check_on($ptr)}]
            gtk_ffi::set_property $ptr "active" bool $is_on
        }
    }

    ## @brief Signal callback for check button toggle events.
    proc check_toggled_cb {ptr varname} {
        set is_active [gtk_ffi::get_property $ptr "active" bool]
        set val [expr {$is_active ? $::gcl::check_on($ptr) : $::gcl::check_off($ptr)}]
        # Temporarily remove trace to avoid recursion
        trace remove variable ::$varname write [list gcl::check_var_trace $ptr]
        set ::$varname $val
        trace add variable ::$varname write [list gcl::check_var_trace $ptr]
    }
    proc update {args} {
        while {[gtk_ffi::call g_main_context_iteration bool pointer 0 bool 0]} {}
    }

    ## @brief Displays a simple message dialog.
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

    ## @brief Returns the current primary selection text (STUB for now).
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
            if {[info exists commands($type)]} { lappend res {*}$commands($type) }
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

    # --- Constructors ---
    ## @brief Creates a new GtkWindow.
    #  @param args Standard widget options (-title, -width, etc.)
    proc window {args} { 
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect window {*}$args] }
        set ptr [gtk_ffi::call gtk_window_new pointer]
        
        # Set default title to script name
        set title [file tail [info script]]
        if {$title ne ""} { gtk_ffi::call gtk_window_set_title void pointer $ptr string $title }

        set cmd [new_id win]
        create_widget_command $cmd $ptr window
        set group [gtk_ffi::call g_simple_action_group_new pointer]
        gtk_ffi::call gtk_widget_insert_action_group void pointer $ptr string "app" pointer $group
        set ::${cmd}_group $group
        $cmd configure {*}$args
        return $cmd 
    }
    ## @brief Creates a new GtkButton.
    #  @param args Options (-text, -onClicked, etc.)
    proc button {args} { 
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect button {*}$args] }
        set ptr [gtk_ffi::call gtk_button_new_with_label pointer string ""]; set cmd [new_id btn]; create_widget_command $cmd $ptr button; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkLabel.
    #  @param args Options (-text, -useMarkup, etc.)
    proc label {args} { 
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect label {*}$args] }
        set ptr [gtk_ffi::call gtk_label_new pointer string ""]; set cmd [new_id lbl]; create_widget_command $cmd $ptr label; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkEntry.
    #  @param args Options (-text, -onActivate, etc.)
    proc entry {args} { 
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect entry {*}$args] }
        set ptr [gtk_ffi::call gtk_entry_new pointer]; set cmd [new_id ent]; create_widget_command $cmd $ptr entry; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkTextView.
    #  @param args Options (-editable, etc.)
    proc text {args} { 
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect text {*}$args] }
        set ptr [gtk_ffi::call gtk_text_view_new pointer]
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        gtk_ffi::call gtk_text_buffer_set_enable_undo void pointer $buf bool 1
        set cmd [new_id txt]
        create_widget_command $cmd $ptr text
        $cmd configure {*}$args
        return $cmd 
    }
    proc fileChooser {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect fileChooser {*}$args] }
        set action 0; # GTK_FILE_CHOOSER_ACTION_OPEN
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
        $cmd configure {*}[dict remove $args -action -title]
        return $cmd
    }

    ## @brief Standard file chooser dialog (blocking).
    #  @param args Options (-title, -action, etc.)
    #  @return The selected file path or empty string.
    proc fileChooserDialog {args} {
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect fileChooser {*}$args] }
        set dlg [fileChooser {*}$args]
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
    ## @brief Creates a new GtkBox.
    #  @param args Options (-orientation, -spacing, etc.)
    proc box {args} { 
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect box {*}$args] }
        set ptr [gtk_ffi::call gtk_box_new pointer int 0 int 5]; set cmd [new_id box]; create_widget_command $cmd $ptr box; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a horizontal box (shorthand for box -orientation 0).
    #  @param args Box options.
    proc hBox {args} { return [box -orientation 0 {*}$args] }
    ## @brief Creates a vertical box (shorthand for box -orientation 1).
    #  @param args Box options.
    proc vBox {args} { 
        if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { return [introspect box {*}$args] }
        set ptr [gtk_ffi::call gtk_box_new pointer int 1 int 5]; set cmd [new_id box]; create_widget_command $cmd $ptr box; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkCheckButton.
    #  @param args Options (-text, -onToggled, etc.)
    proc checkButton {args} { set ptr [gtk_ffi::call gtk_check_button_new pointer]; set cmd [new_id chk]; create_widget_command $cmd $ptr checkButton; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkComboBoxText.
    #  @param args Options (-onChanged, etc.)
    proc comboBox {args} { set ptr [gtk_ffi::call gtk_combo_box_text_new pointer]; set cmd [new_id cmb]; create_widget_command $cmd $ptr comboBox; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkSpinButton.
    #  @param args Options (-value, -onChanged, etc.)
    proc spinButton {args} { set ptr [gtk_ffi::call gtk_spin_button_new_with_range pointer double 0 double 100 double 1]; set cmd [new_id spn]; create_widget_command $cmd $ptr spinButton; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkScale.
    #  @param args Options (-value, -orientation, etc.)
    proc scale {args} { set ptr [gtk_ffi::call gtk_scale_new_with_range pointer int 0 double 0 double 100 double 1]; set cmd [new_id scl]; create_widget_command $cmd $ptr scale; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkProgressBar.
    #  @param args Options (-fraction, -text, etc.)
    proc progressBar {args} { set ptr [gtk_ffi::call gtk_progress_bar_new pointer]; set cmd [new_id prg]; create_widget_command $cmd $ptr progressBar; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkImage.
    #  @param args Options (-file, -iconName, etc.)
    proc image {args} { 
        set file ""
        foreach {o v} $args { if {$o eq "-file"} { set file $v } }
        if {$file ne ""} {
            set ptr [gtk_ffi::call gtk_image_new_from_file pointer string $file]
        } else {
            set ptr [gtk_ffi::call gtk_image_new pointer]
        }
        set cmd [new_id img]
        create_widget_command $cmd $ptr image; 
        $cmd configure {*}$args; 
        return $cmd 
    }
    ## @brief Creates a new GtkFrame.
    #  @param args Options (-label, etc.)
    proc frame {args} { set ptr [gtk_ffi::call gtk_frame_new pointer string ""]; set cmd [new_id frm]; create_widget_command $cmd $ptr frame; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkScrolledWindow.
    #  @param args Options (-hPolicy, -vPolicy, etc.)
    proc scrolledWindow {args} { set ptr [gtk_ffi::call gtk_scrolled_window_new pointer]; set cmd [new_id scr]; create_widget_command $cmd $ptr scrolledWindow; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkAboutDialog.
    #  @param args Options (-programName, -version, etc.)
    proc aboutDialog {args} { set ptr [gtk_ffi::call gtk_about_dialog_new pointer]; set cmd [new_id abd]; create_widget_command $cmd $ptr aboutDialog; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkActionBar.
    #  @param args Standard options.
    proc actionBar {args} { set ptr [gtk_ffi::call gtk_action_bar_new pointer]; set cmd [new_id abr]; create_widget_command $cmd $ptr actionBar; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkAspectFrame.
    #  @param args Options (-ratio, -obeyChild, etc.)
    proc aspectFrame {args} { set ptr [gtk_ffi::call gtk_aspect_frame_new pointer float 0.5 float 0.5 float 1.0 bool 0]; set cmd [new_id asp]; create_widget_command $cmd $ptr aspectFrame; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkCalendar.
    #  @param args Options (-year, -month, -day, etc.)
    proc calendar {args} { set ptr [gtk_ffi::call gtk_calendar_new pointer]; set cmd [new_id cal]; create_widget_command $cmd $ptr calendar; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkColorButton.
    #  @param args Options (-title, etc.)
    proc colorButton {args} { set ptr [gtk_ffi::call gtk_color_button_new pointer]; set cmd [new_id clb]; create_widget_command $cmd $ptr colorButton; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkDrawingArea.
    #  @param args Standard options.
    proc drawingArea {args} { set ptr [gtk_ffi::call gtk_drawing_area_new pointer]; set cmd [new_id dra]; create_widget_command $cmd $ptr drawingArea; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkExpander.
    #  @param args Options (-label, -expanded, etc.)
    proc expander {args} { set ptr [gtk_ffi::call gtk_expander_new pointer string ""]; set cmd [new_id exp]; create_widget_command $cmd $ptr expander; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkFlowBox.
    #  @param args Options (-spacing, -homogeneous, etc.)
    proc flowBox {args} { set ptr [gtk_ffi::call gtk_flow_box_new pointer]; set cmd [new_id flb]; create_widget_command $cmd $ptr flowBox; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkFontButton.
    #  @param args Options (-title, etc.)
    proc fontButton {args} { set ptr [gtk_ffi::call gtk_font_button_new pointer]; set cmd [new_id fob]; create_widget_command $cmd $ptr fontButton; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkGrid.
    #  @param args Standard options.
    proc grid {args} { set ptr [gtk_ffi::call gtk_grid_new pointer]; set cmd [new_id grd]; create_widget_command $cmd $ptr grid; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkHeaderBar.
    #  @param args Options (-showTitleButtons, etc.)
    proc headerBar {args} { set ptr [gtk_ffi::call gtk_header_bar_new pointer]; set cmd [new_id hdb]; create_widget_command $cmd $ptr headerBar; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkInfoBar.
    #  @param args Options (-messageType, -showCloseButton, etc.)
    proc infoBar {args} { set ptr [gtk_ffi::call gtk_info_bar_new pointer]; set cmd [new_id ifb]; create_widget_command $cmd $ptr infoBar; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkLinkButton.
    #  @param args Options (-uri, etc.)
    proc linkButton {args} { set ptr [gtk_ffi::call gtk_link_button_new_with_label pointer string "" string ""]; set cmd [new_id lnb]; create_widget_command $cmd $ptr linkButton; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkListBox.
    #  @param args Options (-selectionMode, etc.)
    proc listBox {args} { set ptr [gtk_ffi::call gtk_list_box_new pointer]; set cmd [new_id lsb]; create_widget_command $cmd $ptr listBox; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkNotebook.
    #  @param args Options (-scrollable, -showTabs, -tabPos, etc.)
    proc notebook {args} { set ptr [gtk_ffi::call gtk_notebook_new pointer]; set cmd [new_id not]; create_widget_command $cmd $ptr notebook; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkOverlay.
    #  @param args Standard options.
    proc overlay {args} { set ptr [gtk_ffi::call gtk_overlay_new pointer]; set cmd [new_id ovl]; create_widget_command $cmd $ptr overlay; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkPaned.
    #  @param args Options (-orientation, -position, etc.)
    proc paned {args} { set ptr [gtk_ffi::call gtk_paned_new pointer int 0]; set cmd [new_id pan]; create_widget_command $cmd $ptr paned; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkRevealer.
    #  @param args Options (-revealChild, -transitionType, etc.)
    proc revealer {args} { set ptr [gtk_ffi::call gtk_revealer_new pointer]; set cmd [new_id rev]; create_widget_command $cmd $ptr revealer; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkSearchBar.
    #  @param args Options (-searchModeEnabled, etc.)
    proc searchBar {args} { set ptr [gtk_ffi::call gtk_search_bar_new pointer]; set cmd [new_id sba]; create_widget_command $cmd $ptr searchBar; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkSeparator.
    #  @param args Options (-orientation, etc.)
    proc separator {args} { set ptr [gtk_ffi::call gtk_separator_new pointer int 0]; set cmd [new_id sep]; create_widget_command $cmd $ptr separator; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkSpinner.
    #  @param args Options (-active, etc.)
    proc spinner {args} { set ptr [gtk_ffi::call gtk_spinner_new pointer]; set cmd [new_id spi]; create_widget_command $cmd $ptr spinner; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkStack.
    #  @param args Options (-transitionType, etc.)
    proc stack {args} { set ptr [gtk_ffi::call gtk_stack_new pointer]; set cmd [new_id sta]; create_widget_command $cmd $ptr stack; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new GtkSwitch.
    #  @param args Options (-active, -onStateSet, etc.)
    proc switch {args} { set ptr [gtk_ffi::call gtk_switch_new pointer]; set cmd [new_id swi]; create_widget_command $cmd $ptr switch; $cmd configure {*}$args; return $cmd }
    
    ## @brief Creates a new GMenu.
    #  @param args Options (-label, etc.)
    proc menu {args} { set ptr [gtk_ffi::call g_menu_new pointer]; set cmd [new_id men]; create_widget_command $cmd $ptr menu; set label ""; foreach {opt val} $args { if {$opt eq "-label"} { set label $val } }; set body [info body ::$cmd]; proc ::$cmd {sub args} "set ptr $ptr; set label \"$label\"; if {\$sub eq \"label\"} { return \$label }; $body"; $cmd configure {*}$args; return $cmd }
    ## @brief Creates a new menu item.
    #  @param args Options (-text, -command, etc.)
    proc menuItem {args} { 
        variable action_count; set label ""; set script ""; set action_name "act[incr action_count]"
        foreach {opt val} $args { 
            if {$opt eq "-text"} { set label $val } 
            if {$opt eq "-command"} { set script $val }
        }
        set cmd [new_id mit]
        proc ::$cmd {sub args} [subst { 
            if {\$sub eq "label"} { return "$label" }
            if {\$sub eq "action"} { return "$action_name" }
            if {\$sub eq "command"} { return [list $script] }
            if {\$sub eq "type"} { return "menuItem" } 
        }]
        return $cmd 
    }
    ## @brief Creates a new GtkPopoverMenuBar.
    #  @param args Options (-model, etc.)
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

    ## @brief Registers a GAction on a window's action group.
    #  @param win_cmd The window command.
    #  @param name The action name.
    #  @param script The Tcl script to execute.
    proc registerAction {win_cmd name script} { set group [set ::${win_cmd}_group]; set action [gtk_ffi::call g_simple_action_new pointer string $name pointer 0]; gtk_ffi::call g_action_map_add_action void pointer $group pointer $action; gtk_ffi::signal_connect $action activate {pointer pointer} "gcl::signal_callback {$win_cmd} {$script}" }
    proc _process_events {} {
        # Process pending GTK events without blocking
        while {[gtk_ffi::call g_main_context_iteration int pointer 0 int 0]} {}
        # Schedule next iteration
        after 10 gcl::_process_events
    }

    ## @brief Initializes the GTK library and starts event processing.
    proc init {} { 
        gtk_ffi::call gtk_init void 
        _process_events

        # Register the custom main loop via the C extension
        gtk_ffi::set_main_loop
    }
    ## @brief Enters the Tcl main event loop.
    proc mainLoop {} {
        # With the Tcl_SetMainLoop integration, this is now largely decorative
        # for scripts that want to be explicit, but it will be triggered 
        # automatically at script end if gcl_set_main_loop was called.
        if {![info exists ::gcl::loop_started]} {
            set ::gcl::loop_started 1
            vwait forever
        }
    }
}

# Auto-initialize on package load
gcl::init

