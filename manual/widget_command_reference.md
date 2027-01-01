# Gtk4Tcl Widget & Command Reference Manual

---

## 1. Architectural Foundations

Gtk4Tcl uses a highly optimized, FFI-driven runtime architecture powered by `libffi`. Rather than writing compile-time static bindings (which are prone to API lag and binary bloat), the Tcl abstraction layer dynamically queries runtime shared library symbols and intercepts all widget declarations and modifications.

This framework strictly enforces a **Property-Checking Requirement** defined in the central metadata registry ([src/Gtk4Tcl_Config.tcl](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Config.tcl)). Every configuration attempt via `configure` or query via `cget` is validated against strict property specifications before reaching the foreign function interface (FFI) layer. This checks that type boundaries (`string`, `int`, `double`, `bool`, `enum`) are respected, preventing runtime crashes or segmentation faults.

### 1.1 Object Instantiation Paradigm
All widget constructors in Gtk4Tcl follow a standard Tk-like hierarchy mapping and syntax structure:
```tcl
gcl::<widgetClass> <pathName> ?options?
```
*   **`<widgetClass>`**: The dynamic widget class mapping to a GObject subclass constructor (e.g., `gcl::window`, `gcl::button`, `gcl::terminal`).
*   **`<pathName>`**: The unique hierarchical Tcl command pathname (e.g., `.win`, `.win.box.btn`).
*   **`?options?`**: A series of key-value property configurations.

---

## 2. The Universal Command Set

Every widget instance command created in Gtk4Tcl automatically inherits the **Universal Command Set** defined in [src/Gtk4Tcl_Config.tcl:L1659](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Config.tcl#L1659). These methods manage lifecycle, geometry layouts, style class manipulation, and reflection metadata.

| Command | Expected Arguments | Return Type | Description / Usage Example |
| :--- | :--- | :--- | :--- |
| `configure` | `?option value ...?` | String / List | Configures or queries one or more widget attributes.<br>`$widget configure -sensitive 0` |
| `cget` | `-option` | Value | Retrieves the active value of a single configuration property.<br>`set state [$widget cget -visible]` |
| `show` | None | None | Realizes the widget and makes it visible in the UI hierarchy.<br>`.win show` |
| `hide` | None | None | Minimizes or obscures the widget by removing its visible state.<br>`.win.banner hide` |
| `focus` | None | None | Programmatically requests input focus for this widget.<br>`.win.btn focus` |
| `width` | None | Int | Returns the allocated width of the widget in pixels.<br>`set w [.win.btn width]` |
| `height` | None | Int | Returns the allocated height of the widget in pixels.<br>`set h [.win.btn height]` |
| `destroy` | None | None | Recursively unrefs the widget's C-structure and destroys the Tcl command.<br>`.win.btn destroy` |
| `pointer` | None | Pointer (Dec) | Returns the raw decimal C pointer address of the GObject instance.<br>`set ptr [.win pointer]` |
| `type` | None | String | Returns the GObject type name resolved by the GTK4 runtime.<br>`puts [.win type]` (Returns `GtkWindow`) |
| `class` | None | String | Returns the matching Gtk4Tcl internal class name.<br>`puts [.win class]` (Returns `window`) |
| `parent` | None | Command | Returns the pathname of the parent container command, if any.<br>`set parent [.win.btn parent]` (Returns `.win`) |
| `add` | `widgetCmd` | None | Appends a child widget command into the parent's container node.<br>`.win add .box` |
| `child` | None | Command | Returns the pathname of the single child layout pinned to the widget.<br>`set layout [.win child]` |
| `clear` | None | None | Removes all packed children from the widget container's viewport.<br>`.box clear` |
| `commands` | None | List | Self-documenting introspection: returns all valid subcommands.<br>`puts [.win commands]` |
| `options` | None | List | Self-documenting introspection: returns all valid properties.<br>`puts [.win options]` |
| `description` | None | String | Returns a human-readable metadata summary of the widget's purpose.<br>`puts [.win.term description]` |
| `signal_connect` | `signalName script` | String (Handler ID) | Low-level C-signal attachment bypass for direct FFI operations.<br>`.btn signal_connect clicked { puts "Clicked!" }` |
| `getItem` | None | Object pointer | Retrieves the underlying list item context during list virtualizations. |
| `export` | `filename` | None | Exports canvas elements or layout data to a static serialized file. |
| `add_css_class` | `className` | None | Attaches a standard GTK4 stylesheet class inline.<br>`.btn add_css_class "suggested-action"` |
| `remove_css_class`| `className` | None | Detaches an attached CSS class from the widget's layout node.<br>`.btn remove_css_class "suggested-action"` |
| `tick` | `script` | None | Registers an active frame timer update trigger tied directly to the widget. |

---

## 3. Event Routing & Callback Token Directory

Gtk4Tcl routes native GTK4 C-signals directly into Tcl callbacks using a unified signal dispatcher in [src/Gtk4Tcl_Core.tcl:L858](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Core.tcl#L858). When writing callback scripts for any standard widget configuration (e.g. `-onClicked`, `-onChanged`, `-onActivate`, or `attach` routines), you can use specialized **percent-substitution tokens**.

### 3.1 Percent-Token Map
*   **`%W`**: The path name of the originating Tcl widget command executing the script (e.g. `.win.box.btn`).
*   **`%P`**: The raw C decimal pointer address of the originating GObject widget.
*   **`%w` / `%T`**: The command path of the top-level parent window hosting this widget (e.g. `.win`).
*   **`%v`**: The active value representation of the widget, evaluated dynamically by query rules:
    1.  Tries to query the widget's `-value` option.
    2.  Falls back to the widget's `-active` option (for checkboxes/toggle buttons/switches).
    3.  Falls back to the widget's `-text` option (for entries, labels, and text buffers).
    4.  If the object type is `selectionModel`, evaluates `$cmd getSelection` to return selected indexes.
    5.  Defaults to `"0"` if empty.
*   **`%d`**: The custom user-defined payload string registered under the widget's `-data` option.
*   **`%0`, `%1`, `%2`, ... `%N`**: The raw positional arguments forwarded directly from the native GTK C-signal parameters (e.g., coordinates on mouse clicks, key sym strings, drag offsets).

> [!NOTE]
> Utilizing `%v` significantly simplifies state handling, allowing developer callback routines to extract widget values instantly without writing redundant `cget` calls inside event scripts.

---

## 4. Standard Widget Library Catalog

This catalog details the properties, specific subcommands, and callback mappings for the core widget set. All standard widgets also inherit the [Universal Command Set](#2-the-universal-command-set) and all standard options in the [Common Options Registry](#431-common-options-registry).

### 4.1 Windowing & Shells

#### `gcl::window`
Top-level application container. Under Wayland backends, absolute placements are blocked. Enforce `set ::env(GDK_BACKEND) "x11"` prior to loading the package to bypass coordinates limits.

*   **Options**:
    *   `-title` (`window_title string`): Sets the window title string.
    *   `-x` / `-y` (`window_pos int`): Request absolute screen coordinates (X11 only).
    *   `-width` / `-height` (`default-width/height int`): Initial default layout sizes.
    *   `-defaultSize` (`window_size list`): Takes a list: `{width height}`.
    *   `-resizable` (`resizable bool`): Toggles window user resizing (`0` or `1`).
    *   `-modal` (`modal bool`): Controls application-modal focus.
    *   `-decorated` (`decorated bool`): Toggles title bar decorators and borders.
    *   `-deletable` (`deletable bool`): Controls whether close buttons are active.
    *   `-maximized` (`maximized bool`): Toggles maximized state.
    *   `-fullscreen` (`window_fullscreen bool`): Enforces fullscreen representation.
    *   `-transient` (`window_transient widget`): Sets the parent window coordinate anchor.
    *   `-titlebar` / `-headerBar` (`window_headerbar widget`): Sets a custom HeaderBar container.
    *   `-useHeaderBar` (`window_use_header bool`): Force GTK standard custom header bar.
    *   `-onDestroy` / `-onClose` / `-onDelete` (`signal close-request {pointer} bool`): Callback executed when window attempts to close.
    *   `-onRealize` / `-onShow` (`signal realize/map {pointer}`): Realization triggers.
*   **Subcommands**:
    *   `close`: Programmatically requests the window manager close route.
    *   `maximize` / `unmaximize`: Window sizing adjustments.
    *   `fullscreen` / `unfullscreen`: Window presentation overlays.
    *   `minimize` / `iconify`: Window display minimization.
    *   `present`: Brings window to primary desk focus.
    *   `beep`: Triggers an auditory system notification bell.
    *   `center` / `centre`: Forces the window to coordinate center (X11 only).
    *   `defaultSize width height`: Resizes window defaults.
    *   `moveToMonitor index`: Places window on specified graphics hardware index.
    *   `setFocus widgetCmd`: Pins cursor keyboard input to the specified target.
*   **Code Example**:
    ```tcl
    gcl::window .win -title "Supercomputer Console" -width 640 -height 480 -resizable 1
    .win attach destroy -command { exit 0 }
    .win center
    .win show
    ```

#### `gcl::aboutDialog`
Specialized dialogue window presenting package metadata, version numbers, licensing details, and credits. Inherits all options and methods of `gcl::window`.

#### `gcl::shortcutsWindow`
Specialized interactive window detailing shortcut keys and keyboard mapping guides to the developer interface. Inherits all options and methods of `gcl::window`.

*   **Options**:
    *   `-sectionName` (`section-name string`): Focuses display on a specific shortcut section.
    *   `-viewName` (`view-name string`): Filters the displayed coordinate views.

---

### 4.2 Containers & Layout Managers

#### `gcl::box`
A single-dimension array container (rows or columns).
*   **Options**:
    *   `-orientation` (`orientation enum`): Set to `horizontal` or `vertical`.
    *   `-spacing` (`spacing int`): Spacing distance in pixels between children.
    *   `-homogeneous` (`homogeneous bool`): Enforces equal layout sizing across all child elements.
*   **Subcommands**:
    *   `prepend widgetCmd`: Inserts the child at the beginning of the container array.
*   **Code Example**:
    ```tcl
    gcl::box .layout -orientation vertical -spacing 12
    .layout add [gcl::label .layout.lbl -text "Top Element"]
    .layout prepend [gcl::label .layout.lbl2 -text "First Element"]
    ```

#### `gcl::centerBox`
Split container layout dividing rows or columns into three distinct placements: Start, Center, and End.
*   **Options**:
    *   `-baselinePosition` / `-position` (`baseline-position enum`): Baseline alignment control.
*   **Subcommands**:
    *   `set_start_widget` / `set_center_widget` / `set_end_widget` `widgetCmd`
    *   `get_start_widget` / `get_center_widget` / `get_end_widget`
*   **Code Example**:
    ```tcl
    gcl::centerBox .header
    .header set_start_widget [gcl::button .header.btnLeft -label "Back"]
    .header set_center_widget [gcl::label .header.lblTitle -text "Home View"]
    .header set_end_widget [gcl::button .header.btnRight -label "Settings"]
    ```

#### `gcl::grid`
Two-dimensional structural layout manager utilizing grid cell anchors.
*   **Options**:
    *   `-spacing` (`spacing int`): Global spacing between grid coordinate borders.
    *   `-columnSpacing` (`column-spacing int`): Lateral grid spacing offsets.
    *   `-rowSpacing` (`row-spacing int`): Vertical grid spacing offsets.
*   **Subcommands**:
    *   `attach widgetCmd column row colSpan rowSpan`: Maps child to coordinates.
*   **Code Example**:
    ```tcl
    gcl::grid .dash -spacing 10
    .dash attach [gcl::button .dash.btnA -label "A"] 0 0 1 1
    .dash attach [gcl::button .dash.btnB -label "B"] 1 0 1 1
    .dash attach [gcl::button .dash.btnSpan -label "Span Row"] 0 1 2 1
    ```

#### `gcl::paned`
Resizable split pane containing two child viewports separated by a user-sliding divider handle.
*   **Options**:
    *   `-orientation` (`orientation enum`): Set to `horizontal` or `vertical`.
    *   `-shrinkStartChild` (`bool`): Prevent or allow the start pane to shrink below its minimum requested size.
    *   `-shrinkEndChild` (`bool`): Prevent or allow the end pane to shrink below its minimum requested size.
*   **Subcommands**:
    *   `set_start_child` / `set_end_child` `widgetCmd`: Sets the split panel children.
    *   `get_start_child` / `get_end_child`: Retrieves current child paths.
    *   `set_resize_start_child` / `set_resize_end_child` `bool`: Sets container resizing boundaries.
    *   `set_shrink_start_child` / `set_shrink_end_child` `bool`: Sets container shrinking boundaries.
    *   `get_shrink_start_child` / `get_shrink_end_child`: Retrieves current shrinking boundary policies.

#### `gcl::overlay`
Layer container placing auxiliary elements (e.g. badges, warning badges, or indicators) on top of primary views.
*   **Options**:
    *   `-child` (`child widget`): Sets the primary base widget command.
*   **Subcommands**:
    *   `addOverlay widgetCmd`: Pins the overlay element above the base coordinate layout.
*   **Code Example**:
    ```tcl
    gcl::overlay .view -child [gcl::image .view.bg -file "map.png"]
    .view addOverlay [gcl::label .view.badge -text "<b>GPS Online</b>" -useMarkup 1]
    ```

#### `gcl::revealer`
Animated slide-in or fade-in transition container for revealing subcomponents.
*   **Options**:
    *   `-revealChild` (`reveal-child bool`): Active animation target state (`0` or `1`).
    *   `-transitionType` (`transitionType enum`): Sets transition style (e.g., `fade`, `slide-right`, `slide-left`, `slide-up`, `slide-down`).
    *   `-transitionDuration` (`transition-duration uint`): Animation length in milliseconds.
    *   `-child` (`child widget`): Target widget to animate.
*   **Code Example**:
    ```tcl
    gcl::revealer .rev -transitionType slide-down -transitionDuration 500
    .rev set-child [gcl::label .rev.lbl -text "Revealed text!"]
    # Trigger reveal state:
    .rev configure -revealChild 1
    ```

#### `gcl::stack`
Card-style container where only a single child layout page is shown at a time (without native tabs).
*   **Options**:
    *   `-transitionType` (`transition-type enum`): Page slide/fade visual transition style.
    *   `-transitionDuration` (`transition-duration uint`): Page animation duration.
*   **Subcommands**:
    *   `add widgetCmd ?name? ?title?`: Packed page assignments.
    *   `showChild widgetCmd`: Switches the active visible page to the specified child widget.

#### `gcl::stackSwitcher`
A button list linked to a stack widget, automatically generating tabs/buttons to control active stack pages.
*   **Options**:
    *   `-stack` (`stack object`): Path of the target stack command.
*   **Code Example**:
    ```tcl
    gcl::stack .pages
    .pages add [gcl::box .page1] "PageA" "Dashboard"
    .pages add [gcl::box .page2] "PageB" "Database"
    
    gcl::stackSwitcher .switcher -stack .pages
    ```

#### `gcl::headerBar`
Custom, interactive application title bar container.
*   **Options**:
    *   `-title` / `-subtitle` (`string`): Text strings rendered inside the header.
    *   `-buttons` (`bool`): Toggle standard OS close/maximize/minimize window controls.
*   **Subcommands**:
    *   `pack-start` / `pack-end` `widgetCmd`: Packs buttons into left or right areas.

#### `gcl::actionBar`
Action bar container rendering along layouts footers, typically hosting settings or process controls.
*   **Subcommands**:
    *   `add` / `addCenter` / `addEnd` `widgetCmd`: Packs items horizontally into action bar columns.

#### `gcl::frame`
Visual container rendering a drop-shadow border frame and heading text wrapper.
*   **Options**:
    *   `-label` (`label string`): The heading label text string.
    *   `-child` (`child widget`): Child widget command path.

#### `gcl::scrolledWindow`
Dynamic, scrolling viewport frame.
*   **Options**:
    *   `-hPolicy` / `-vPolicy` (`scrollbar enum`): Horiz/Vert scrollbar rules (`always`, `automatic`, `never`).
    *   `-scrollbar` (`enum`): Global scrollbar visibility setting.
    *   `-minContentWidth` / `-minContentHeight` (`int`): Base layout boundaries.
    *   `-maxContentWidth` / `-maxContentHeight` (`int`): Maximum scroll coordinate borders.
    *   `-child` (`child widget`): Inner child widget.
*   **Subcommands**:
    *   `getVScroll` / `getHScroll`: Returns a dict containing the scrollbar's `value`, `page_size`, and `upper` bound natively.
    *   `setVScroll value` / `setHScroll value`: Sets the native scrollbar adjustment to the specified value.

#### `gcl::notebook`
Tabbed container layout.
*   **Options**:
    *   `-scrollable` (`scrollable bool`): Toggle arrow scroll buttons on tab list overflow.
    *   `-showTabs` (`show-tabs bool`): Toggles structural tab list visibility.
    *   `-tabPos` (`tab-pos enum`): Sets tab margins (`top`, `bottom`, `left`, `right`).
*   **Subcommands**:
    *   `tabLabel widgetCmd text`: Dynamically updates the text of a specific child tab's label.
    *   `addPage widgetCmd labelCmd`: Appends a page with custom label widget.
    *   `append-page` / `prepend-page` `widgetCmd labelCmd`
    *   `removePage index`: Deletes page at specific layout index.
    *   `set_current_page` / `get_current_page` `index`: Set or query active notebook tab index.
*   **Code Example**:
    ```tcl
    gcl::notebook .tabs -tabPos left -scrollable 1
    .tabs append-page [gcl::box .tabs.p1] [gcl::label .tabs.l1 -text "Home"]
    .tabs append-page [gcl::box .tabs.p2] [gcl::label .tabs.l2 -text "Logs"]
    ```

---

### 4.3 Standard Controls & Input Fields

#### 4.3.1 Common Options Registry
All widgets (unless explicitly documented otherwise) inherit the options defined in the common metadata array in [src/Gtk4Tcl_Config.tcl:L1559](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Config.tcl#L1559):

| Option | Mapping | Type | Purpose |
| :--- | :--- | :--- | :--- |
| `-onRightClick` | `special on_right_click` | Script | Triggers callback when widget is right-clicked. |
| `-onKeyPress` | `special on_key_press` | Script | Triggers callback when a key is pressed while the widget has focus. |
| `-data` | `special data` | String | Auxiliary developer metadata carrier (queried via `%d`). |
| `-opacity` | `property opacity` | Double | Alpha transparency opacity (range: `0.0` to `1.0`). |
| `-visible` | `property visible` | Bool | Toggles layout display node visibility. |
| `-sensitive` | `property sensitive` | Bool | Toggles control interaction active state. |
| `-canFocus` | `property can-focus` | Bool | Controls whether widget can capture active focus. |
| `-focusable` | `property focusable` | Bool | Focus accessibility capability trigger. |
| `-focusOnClick` | `property focus-on-click` | Bool | Captures keyboard focus instantly on mouse clicks. |
| `-tooltipMarkup` | `property tooltip-markup` | String | Stylized popup tooltips supporting rich Pango tags. |
| `-tooltipText` | `property tooltip-text` | String | Simple plain text popup tooltips. |
| `-name` | `property name` | String | Assigns custom stylesheet names. |
| `-widthRequest` | `property width-request` | Int | Height/width minimum coordinate requests. |
| `-heightRequest`| `property height-request` | Int | Height/width minimum coordinate requests. |
| `-halign` / `-valign` | `special align` | Enum | Layout alignment rules (`fill`, `start`, `end`, `center`). |
| `-hexpand` / `-vexpand`| `property expand` | Bool | Toggles cell coordinate layout expand requests. |
| `-margin` | `special margin` | Int | Sets uniform margins in pixels around all four sides. |
| `-marginTop` / `-marginBottom` | `property margin` | Int | Sets explicit margin pixel counts. |
| `-cssClasses` | `special cssClasses` | List | Applies multiple global theme selector classes. |
| `-styleClass` | `special styleClass` | String | Applies a single global CSS style selector class. |

---

#### `gcl::button`
Standard click button.
*   **Options**:
    *   `-text` / `-label` (`property label string`): Inside text string.
    *   `-iconName` (`special button_icon string`): Standard GTK system icon name.
    *   `-sensitive` (`property sensitive bool`): Interaction toggle state.
    *   `-onClicked` (`signal clicked {}`): Core callback triggered on click event.
    *   `-useUnderline` (`property use-underline bool`): Keyboard alt-shortcut bindings helper.
    *   `-align` (`special align enum`): Internal text align rules.
    *   `-hasFrame` (`property has-frame bool`): Toggle button layout frame.
*   **Subcommands**:
    *   `clicked`: Programmatically triggers a button click event callback.
*   **Code Example**:
    ```tcl
    gcl::button .btn -label "Clear Database" -onClicked { run_wipe_sequence }
    ```

#### `gcl::toggleButton`
Self-locking action button (retains active clicked state).
*   **Options**:
    *   `-active` (`property active bool`): Active state toggle (`0` or `1`).
    *   `-onToggled` (`signal toggled {}`): Triggers callback when lock state changes.

#### `gcl::checkButton`
System checkbox widget.
*   **Options**:
    *   `-active` (`property active bool`): Checkbox state toggle (`0` or `1`).
    *   `-text` / `-label` (`property label string`): Label text beside checkbox.
    *   `-group` (`special check_button_group widget`): Link checks to build radio button sets.
    *   `-variable` (`special variable_sync string`): Link directly to a global Tcl variable.
    *   `-onToggled` (`signal toggled {}`): Callback trigger when active state changes.
*   **Code Example**:
    ```tcl
    # Creating a set of mutual exclusion radio buttons using groups
    gcl::checkButton .r1 -label "Standard Security" -active 1
    gcl::checkButton .r2 -label "High Security" -group .r1
    ```

#### `gcl::menuButton`
Click action button that presents popup popover menus when triggered.
*   **Options**:
    *   `-popover` (`special popover widget`): Link popup menu layout target command.
    *   `-direction` (`property direction enum`): Sets layout direction arrow.

#### `gcl::label`
Styled text label block.
*   **Options**:
    *   `-text` / `-label` / `-markup` (`string`): Target display text.
    *   `-angle` (`special label_angle float`): Clockwise rotation angle of the label in degrees (e.g. `90`, `180`, `270`, or `0` to restore standard horizontal rendering).
    *   `-useMarkup` (`property use-markup bool`): Toggle Pango HTML-like styling parser.
    *   `-wrap` (`property wrap bool`): Enables coordinate boundary text wrapping.
    *   `-wrapMode` (`property wrap-mode enum`): Wrap alignment rules (`word`, `char`, `word-char`).
    *   `-selectable` (`property selectable bool`): Controls text highlighting ability.
    *   `-justify` (`property justification enum`): Alignment (`left`, `right`, `center`, `fill`).
    *   `-ellipsize` (`property ellipsize enum`): Layout truncation helpers (`none`, `start`, `middle`, `end`).
    *   `-variable` (`special variable_sync string`): Binds directly to an active global Tcl variable.
*   **Code Example**:
    ```tcl
    set ::appState "Processing Coordinates..."
    gcl::label .status -useMarkup 1 -variable ::appState

    # Vertical strip / sidebar docking toggle label:
    gcl::label .vstrip -text "DICTIONARY" -angle 90
    ```

#### `gcl::editableLabel`
Inline-editing label widget. Enables users to double-click and type changes directly.
*   **Options**:
    *   `-editing` (`property editing bool`): Programmatic editing mode toggle.
    *   `-text` (`property text string`): Current label text string.

#### `gcl::entry`
Standard text entry box.
*   **Options**:
    *   `-text` (`property text string`): Current entry string value.
    *   `-placeholderText` / `-placeholder` (`string`): Light placeholder hint.
    *   `-editable` (`property editable bool`): Write permissions toggle.
    *   `-maxLength` (`property max-length int`): Input length bounds.
    *   `-variable` (`special variable_sync string`): Link directly to a global Tcl variable.
    *   `-onActivate` (`signal activate {}`): Triggers when Enter is pressed.
    *   `-onChanged` (`signal changed {}`): Triggers on character additions/removals.
*   **Subcommands**:
    *   `get`: Returns the current string inside the entry.
    *   `set string`: Writes a string value into the entry box.
    *   `clear`: Flushes all input characters.
*   **Code Example**:
    ```tcl
    gcl::entry .ent -placeholderText "Enter serial number..." -onActivate {
        puts "Processing Serial: [.ent get]"
    }
    ```

#### `gcl::passwordEntry`
Secure credential entry box masking input characters.
*   **Options**:
    *   `-peek` / `-showPeekIcon` (`property show-peek-icon bool`): Toggles visibility toggle eye icon.
*   **Code Example**:
    ```tcl
    gcl::passwordEntry .pin -peek 1 -placeholderText "PIN Code..."
    ```

#### `gcl::searchEntry`
Search bar input field showing auto-clear "X" button.
*   **Options**:
    *   `-placeholderText` / `-placeholder` (`string`): Search hint text.

#### `gcl::comboBox`
Drop-down options selector utilizing native row selection bindings.
*   **Options**:
    *   `-active` (`property active int`): Index offset of active item (defaults to `0`).
    *   `-onChanged` (`signal changed {}`): Action script triggered on selections.
*   **Subcommands**:
    *   `append string`: Add a string option index to the selection array.

#### `gcl::dropDown`
Modern virtual list selection dropdown.
*   **Options**:
    *   `-selected` (`property selected uint`): Selected option index.
    *   `-enableSearch` (`property enable-search bool`): Toggles search filter field inside popup.
    *   `-onChanged` (`signal notify::selected {}`): Triggers when selection changes.
*   **Subcommands**:
    *   `get`: Returns the selected index integer.
    *   `getSelectedString`: Returns the active selected list option text string (also `get_selected_string` / `get`).
*   **Code Example**:
    ```tcl
    gcl::dropDown .opts -items [list "Red" "Green" "Blue"]
    .opts attach notify::selected {
        puts "User selected: [.opts getSelectedString]"
    }
    ```

#### `gcl::spinButton`
Value adjustment control box with increment/decrement arrows.
*   **Options**:
    *   `-value` (`property value double`): Numeric value.
    *   `-from` / `-to` / `-lower` / `-upper` (`double`): Selection bounds.
    *   `-climbRate` (`property climb-rate double`): Increment rate on click-and-hold.
    *   `-digits` (`property digits uint`): Fractional decimal coordinates precision.
    *   `-onChanged` (`signal changed {}`): Action script triggered when value moves.

#### `gcl::scale`
Slider bar widget (horizontal or vertical).
*   **Options**:
    *   `-value` (`property value double`): Numeric value coordinate.
    *   `-from` / `-to` (`double`): Selection boundaries.
    *   `-orientation` (`orientation enum`): Horizontal/vertical layout setting.
    *   `-digits` (`property digits int`): Decimal coordinate precision.
    *   `-drawValue` (`property draw-value bool`): Toggles drawing the value text beside slider.
*   **Subcommands**:
    *   `get`: Returns the active slider value double.
    *   `set double`: Relocates slider handle to value.
    *   `addMark value position ?markup?`: Places tick indicators.
*   **Code Example**:
    ```tcl
    gcl::scale .sld -orientation horizontal -from 0.0 -to 100.0 -digits 1
    .sld addMark 50.0 top "<b>Threshold</b>"
    ```

#### `gcl::progressBar`
A visual progress bar.
*   **Options**:
    *   `-fraction` (`property fraction double`): Active filling level (range: `0.0` to `1.0`).
    *   `-text` (`property text string`): Overlay text string across bar.
    *   `-showText` (`property show-text bool`): Toggles overlay text display.
    *   `-inverted` (`property inverted bool`): Fill direction inversion.
*   **Subcommands**:
    *   `pulse`: Moves progress block back and forth for indefinite loops.

#### `gcl::spinner`
Indefinite loader animation spinner.
*   **Options**:
    *   `-active` (`property spinning bool`): Spinner active state (`0` or `1`).
*   **Subcommands**:
    *   `start` / `stop`: Controls spinner state.

#### `gcl::image`
Statics layout graphic image node.
*   **Options**:
    *   `-file` / `-resource` (`special file string`): Source path.
    *   `-iconName` (`property icon-name string`): Displays systemic GTK vector icons.
    *   `-pixelSize` (`property pixel-size int`): Scaled display size constraint.

#### `gcl::picture`
Graphic node featuring high performance resource-scaling constraints.
*   **Options**:
    *   `-file` (`special file string`): Target graphic filepath.
    *   `-keepAspectRatio` (`property keep-aspect-ratio bool`): Image scaling constraints.
    *   `-contentFit` (`property content-fit int`): Layout clipping rules.

#### `gcl::levelBar`
Quality or power signal array indicator.
*   **Options**:
    *   `-value` (`property value double`): Active indicator double value.
    *   `-minValue` / `-maxValue` (`double`): Indicator bounds.

#### `gcl::video` / `gcl::audio`
Hardware-accelerated media viewports.
*   **Subcommands**:
    *   `play` / `pause` / `stop`
    *   `seek seconds`: Seeks to timestamp offset.
    *   `getDuration` / `getPosition` / `getPlaying`

#### `gcl::calendar`
Interactive Gregorian calendar widget.
*   **Options**:
    *   `-showHeading` / `-showDayNames` (`bool`): Display style configurations.

#### `gcl::colorButton` / `gcl::colorDialog` / `gcl::colorDialogButton`
RGBA color selection systems.
*   **Subcommands**:
    *   `colorDialog open`: Triggers native RGBA picker dialogue popup.

#### `gcl::fontButton`
Desktop system font face selector button.

#### `gcl::linkButton`
Clickable hyperlink button routing to local browsers via native OS commands.
*   **Options**:
    *   `-uri` (`property uri string`): Target web address (e.g. `https://google.com`).

#### `gcl::infoBar`
Stylized inline banner alerts mapping to system styles (error, warning, info).
*   **Options**:
    *   `-messageType` (`message-type enum`): Style preset (`info`, `warning`, `question`, `error`).
    *   `-showCloseButton` (`property show-close-button bool`): Toggles close button on banner margin.
*   **Code Example**:
    ```tcl
    gcl::infoBar .alert -messageType error -showCloseButton 1
    .alert add [gcl::label .alert.l -text "<b>Engine Failure:</b> Coolant leak." -useMarkup 1]
    ```

#### `gcl::emojiChooser`
Standard emoji selector popup.
*   **Options**:
    *   `-onEmojiPicked` / `-picked` (`signal emoji-picked {string}`): Captures emoji selection.

---

## 5. Dynamic Systems & Specialized Viewports

### 5.1 Virtual Terminal Subsystem (`gcl::terminal`)
The virtual terminal widget integrates native `libvte-2.91-gtk4` into Tcl layouts, spawning fully isolated shell instances asynchronously.

*   **Options**:
    *   `-font` (`special font string`): Monospaced Pango font descriptor (e.g. `"Monospace 12"`).
    *   `-scrollback` (`property scrollback-lines uint`): Scrollback buffer limit.
    *   `-inputEnabled` (`property input-enabled bool`): Toggles write permissions.
    *   `-cursorBlink` (`property cursor-blink-mode int`): `0` = system, `1` = on, `2` = off.
    *   `-cursorShape` (`property cursor-shape int`): `0` = block, `1` = I-beam, `2` = underline.
    *   `-onChildExited` (`signal child-exited {int}`): Triggers when shell process exits (captures code with `%v`).
    *   `-onWindowTitleChanged` (`signal window-title-changed {}`): Triggers on shell escape title changes.
*   **Subcommands**:
    *   `spawn ?workingDir? ?argvList?`: Forks and mounts an asynchronous interactive process.
    *   `feed string`: programmatically injects characters into the input stream (e.g. `feed "ls -la\n"`).
    *   `copy`: Copies active terminal highlights to the OS clipboard.
    *   `paste`: Pastes clipboard content directly into the shell channel.
    *   `selectAll`: Highlights the entire active terminal console log buffer.
*   **Code Example**:
    ```tcl
    gcl::terminal .term -font "Courier New 11" -cursorBlink 1
    .term spawn "/bin/bash"
    .term feed "echo 'INIT COMPLETED'\n"
    ```

### 5.2 OpenGL Context Viewport (`gcl::glArea`)
Provides hardware-accelerated 3D vector graphics contexts inside the widget layout.

*   **Options**:
    *   `-autoRender` (`property auto-render bool`): Automatically schedules render frames.
    *   `-hasDepthBuffer` (`property has-depth-buffer bool`): Enables depth testing calculations.
    *   `-hasStencilBuffer` (`property has-stencil-buffer bool`): Enables stencil testing logic.
    *   `-onRender` (`signal render {pointer}`): Render routine executed on redraw requests.
    *   `-onResize` (`signal resize {int int}`): Resizing routine.
    *   `-onRealize` (`signal realize {pointer}`): Context realized trigger (setup shaders/VBOs).
    *   `-onUnrealize` (`signal unrealize {pointer}`): Context destroyed trigger (release buffers).
*   **Subcommands**:
    *   `queue_render`: Invalidate current viewport and queue a redraw frame.
    *   `make_current`: Bind the OpenGL context to current FFI graphics calling thread.
    *   `set_error` / `get_error`
*   **GPU Shader Compilation**:
    *   `.glArea compileShaders vertexCode fragmentCode`
*   **GPU Cube Draw Utility**:
    *   `.glArea drawCube transformMatrixList`
*   **Code Example**:
    ```tcl
    gcl::glArea .gl -autoRender 1
    .gl bind realize {
        # Setup VAOs, compile GLSL shaders, bind coordinate lists...
    }
    .gl bind render {
        gl::clearColor 0.1 0.1 0.1 1.0
        # draw vertices...
    }
    ```

---

### 5.3 Vector Drawing Engine (`gcl::canvas`)
High performance vector drawing engine built directly on the Cairo vector drawing library.

*   **Options**:
    *   `-request` (`special size-request list`): Request width and height defaults (e.g. `600 400`).
*   **Subcommands**:
    *   `create type ?options?`: Renders item returning integer ID. Supported types:
        *   `rect` (options: `-fill`, `-stroke`, `-strokeWidth`)
        *   `oval` (options: `-fill`, `-stroke`, `-strokeWidth`)
        *   `line` (options: `-stroke`, `-strokeWidth`)
        *   `path` (options: `-fill`, `-stroke`, `-strokeWidth`): SVG-like path descriptions.
        *   `bspline` (options: `-stroke`, `-strokeWidth`): Smooth control-point cubic curves.
        *   `text` (options: `-fill`, `-text` (supports Pango markup), `-font`): Stylized Pango text coordinates.
    *   `coords ID coordList`: Updates coordinates for specific shape ID.
    *   `itemConfigure ID ?option value ...?`: Updates shape visual styles.
    *   `itemCget ID -option`: Queries active shape attribute.
    *   `delete ID`: Removes shape from engine structure.
    *   `scale ID cx cy sx sy`: Scales vector item coordinates about center `(cx, cy)` by ratio scale factors `(sx, sy)`.
    *   `group list`: Groups items to apply transforms or events in unison.
    *   `bind ID event script`: Attaches click/motion callbacks to a specific shape index.
    *   `move ID dx dy`: Translates shapes by layout offset.
*   **Code Example**:
    ```tcl
    gcl::canvas .cv -request "800 600"
    set rectID [.cv create rect -fill "#313244" -stroke "#89b4fa" -strokeWidth 2]
    .cv coords $rectID {50 50 150 150}
    # Translate shape:
    .cv move $rectID 20.0 10.0
    ```

---

### 5.4 WebKit Web View (`gcl::webView`)
Embeds a full WebKit-based web browser viewport.

*   **Options**:
    *   `-uri` (`special uri string`): Target web address.
    *   `-zoomLevel` (`property zoom-level double`): Page zoom scale.
    *   `-backgroundColor` (`special backgroundColor string`): Background color (hex, named color, or `rgb(...)`/`rgba(...)`), useful for dark mode (e.g. `"#0d1117"`) or transparency to eliminate white flash on navigation. Reuses an internal 16-byte `GdkRGBA` buffer to avoid per-call `malloc`/`free`.
    *   `-onLoadChanged` (`special onLoadChanged script`): Triggers on load progress events (`0`: started, `1`: redirected, `2`: committed, `3`: finished). Supports `%W`, `%w`, and `%v` substitutions via `::gcl::signal_callback`; callbacks without `%` tokens use a low-latency direct `gtk_ffi::signal_connect` fast-path.
*   **Subcommands**:
    *   `loadUri url`: Requests and renders target address page.
    *   `loadHtml htmlString ?baseUri?`: Direct HTML raw rendering.
    *   `reload`: Forces page update refresh.
    *   `stop`: Halts active network loading process.
    *   `goBack` / `goForward`: Browser history traversal.
    *   `setBackgroundColor color`: Sets the background color using a CSS/`GdkRGBA` color string (reuses the internal `GdkRGBA` buffer).
    *   `getBackgroundColor`: Returns the current background color as an `rgba(...)` string.
    *   `addMessageHandler name script`: Hooks JavaScript actions to evaluate callback scripts.
    *   `evaluate jsString`: Direct Javascript injection execution.
*   **Code Example**:
    ```tcl
    gcl::webView .web
    .web loadUri "https://google.com"
    .web addMessageHandler "notifyTcl" { puts "JS Message: %v" }
    ```

---

## 6. Virtualized Lists, Trees & Data Models

Instead of injecting thousands of elements directly into UI nodes, Gtk4Tcl implements **lazy virtual list viewports**. It renders only the visible rows on screen, swapping data items as the user scrolls.

```
       [Raw Data Array] -> [gcl::listStore]
                                  |
                                  v
                         [gcl::selectionModel]
                                  |
                                  v
    [gcl::columnView] / [gcl::listView] / [gcl::gridView]
```

### 6.1 Data Collection Wrappers

#### `gcl::listStore`
Manages standard backend data storage elements.
*   **Subcommands**:
    *   `append value`: Adds data item to store, returning index.
    *   `get index`: Returns data item string at index.
    *   `count`: Returns total items inside store.
    *   `clear`: Flushes all storage data arrays.
    *   `destroy`: Deletes model.

#### `gcl::stringList`
Static list model optimized for string data selectors.

---

### 6.2 Virtual Viewports

#### `gcl::columnView`
Multi-column sorted table viewport.
*   **Options**:
    *   `-model` (`special model`): Target selectionModel path.
    *   `-showColumnSeparators` (`bool`): Display column border lines.
    *   `-showRowSeparators` (`bool`): Display row border lines.
    *   `-reorderable` (`bool`): User drag-and-drop column reordering permissions.
*   **Subcommands**:
    *   `addColumn title ?options?`: Adds a ColumnViewColumn instance. Options:
        *   `-setup script`: Widget instantiator executed when row is prepared. Must wrap child and add via `%I add $widgetCmd`.
        *   `-bind script`: Viewport mapper executed during scrolls. Maps data via `%I` cell.
        *   `-teardown script`: Cleans up child widget commands to prevent massive memory leaks.
        *   `-resizable` (`bool`): Column resizable handle toggle.
        *   `-fixedWidth` (`int`): Set static width in pixels.
        *   `-expand` (`bool`): Column expands to fill space.
    *   `enableSorting`: Integrates sorting capabilities on table headers.
    *   `scrollTo index`: Automates view positioning focus.

#### `gcl::listView`
Single-column virtualized list view. Inherits model mappings. Supports `-setup`, `-bind`, and `-teardown` cell factory scripts via `setFactory`.

#### `gcl::gridView`
Grid layout virtualized array panel.
*   **Options**:
    *   `-maxColumns` / `-minColumns` (`uint`): Grid width layout boundaries.
    *   `-enableRubberband` (`bool`): Toggle click-and-drag multi-selection boxes over items.

---

### 6.3 Selection Models & Filtering Pipelines

#### `gcl::selectionModel`
Wraps listStore structures to handle user actions.
*   **Constructors**:
    *   `gcl::singleSelection modelCmd`
    *   `gcl::multiSelection modelCmd`
    *   `gcl::noSelection modelCmd`
*   **Subcommands**:
    *   `getSelection`: Returns active selected index.
    *   `getSelectedData`: Returns selected row data.
    *   `setSelection index`: Programmatic selection assignment.

#### `gcl::treeListModel`
Dynamic model handling nested parent/child hierarchies.
*   **Options**:
    *   `-passthrough` (`bool`): Toggle passthrough.
    *   `-autoexpand` (`bool`): Expand all parents.

#### `gcl::sortListModel` / `gcl::filterListModel`
Applies sorting or filtering algorithms to data streams.

#### `gcl::customSorter` / `gcl::customFilter`
Creates custom comparison hooks powered by Tcl callbacks.
*   **Code Example**:
    ```tcl
    # Compare by column index 1
    gcl::customSorter {
        set d1 [gcl::_cv_get_data %0]
        set d2 [gcl::_cv_get_data %1]
        string compare [lindex $d1 1] [lindex $d2 1]
    }
    ```

---

## 7. Configuration Persistence & System Lifecycle

### 7.1 INI Settings persistent engine (`gcl::keyFile`)
Utility module wrapping GLib KeyFile parsers to manage application configuration settings on disk.

*   **Subcommands**:
    *   `read filepath`: Loads settings from file.
    *   `write group key value ?type?`: Writes config to buffer. Valid type specifiers: `string` (default), `int`/`integer`, `bool`/`boolean`, `double`/`float`.
    *   `get group key ?type?`: Reads and parses config value.
    *   `save ?filepath?`: Writes memory buffer back to disk.
    *   `groups`: Returns list of groups.
    *   `keys group`: Returns list of keys inside group.
    *   `removeGroup group` / `removeKey group key`: Deletes entries.
*   **Code Example**:
    ```tcl
    gcl::keyFile .cfg
    if {[catch {.cfg read "settings.ini"}]} {
        .cfg write "User" "Session" "1" int
        .cfg save "settings.ini"
    } else {
        set s [.cfg get "User" "Session" int]
        .cfg write "User" "Session" [expr {$s + 1}] int
        .cfg save
    }
    ```

### 7.2 Styling (`gcl::theme`)
*   **Methods**:
    *   `addCss cssCodeString`: Injects global styling rules instantly.
    *   `loadStyleSheet filepath`: Loads global CSS stylesheet from disk.

### 7.3 Auditing System (`gcl::lint`)
Integrates a dynamic validation run. It scans active configurations and options arrays, reporting invalid declarations or mismatches. Useful during deployment cycles.
*   **Code Example**:
    ```tcl
    package require Gtk4Tcl
    gcl::lint
    ```

### 7.4 HTML-Style Data Tables (`gcl::table`)
`gcl::table` provides a performant, hardware-accelerated grid optimized for tabular data and HTML-style layouts (supporting row/col spanning).

*   **Constructors**:
    *   `gcl::table ?options?`
*   **Properties**:
    *   `-border` (integer): Table border width.
    *   `-cellpadding` (integer): Cell padding in pixels.
    *   `-onCellSelected` (script): Binds a Tcl script to be executed when a cell is clicked. Substitutes `%r` for row, `%c` for column.
*   **Methods**:
    *   `addRow`: Appends a new row to the table, returning a `table_row` object.
    *   `getHandle`: Returns the raw FFI pointer to the widget.
    *   `pointer`: Returns the raw FFI pointer to the widget. (Alias for getHandle)
    *   `bindCellEdited script`: Binds a Tcl script to be executed when a cell is edited. The script can use `%r`, `%c`, and `%t` to substitute the row, column, and new text respectively.
    *   `set row_idx col_idx text`: Sets the plain text of a cell.
    *   `set_text row_idx col_idx text`: Sets the plain text of a cell. (Alias for set)
    *   `set_raw_text row_idx col_idx text`: Sets the raw internal text for the cell, primarily for the inline editor.
    *   `setMarkup row_idx col_idx markup`: Sets the Pango markup text of a cell.
    *   `setImage row_idx col_idx filepath`: Dynamically changes a cell's contents to an image.
    *   `removeRow row_idx`: Removes a row from the table and shifts subsequent rows up.
    *   `clear ?-clearHeaders?`: Clears all data rows from the table. If -clearHeaders is specified, also removes header rows.
    *   `setHeaderRows rows`: Configures how many top rows are locked as headers and immune to normal clear operations.
*   **`table_row` Methods**:
    *   `addCell ?options?`: Adds a cell to the row.
        *   `-text` (string): Text content for the cell.
        *   `-background` (string): Hex color code for cell background.
        *   `-colspan` (integer): Column span.
        *   `-image` (string): File path to an image to render in the cell.
*   **Code Example**:
    ```tcl
    set table [gcl::table -border 1 -cellpadding 8]
    set row [$table addRow]
    $row addCell -text "Hello" -background "#EEEEEE"
    ```

### 7.5 Split-Action Megawidget (`gcl::actionButton`)
`gcl::actionButton` is an object-oriented composite megawidget (`::gcl::oo::actionButton`) providing a split-action primary button adjacent to a popover dropdown action selector. It supports semantic GTK CSS node classes, layout controls, component introspection, and text-only actions.

*   **Constructors**:
    *   `gcl::actionButton ?options?`
*   **Properties**:
    *   `-actionMap` (dict): Dictionary mapping action keys to item specifications (`label`, `icon`, `tooltip`, `action`).
    *   `-selected` (string): The key of the currently active action item.
    *   `-styleClass` (string / list): CSS class(es) added to the root container box.
    *   `-cssClasses` (list): Full list of CSS classes applied to the root container box (preserving `.action-button`).
    *   `-buttonStyleClass` (string / list): CSS class(es) applied to the primary action button (`actionBtn`).
    *   `-dropdownStyleClass` (string / list): CSS class(es) applied to the dropdown menu button (`dropdownBtn`).
    *   `-dropdownHasFrame` (boolean): Controls `gtk_menu_button_set_has_frame`. Defaults to `0` (frameless) to avoid double borders.
    *   `-spacing` (integer): Horizontal spacing in pixels between the action button and dropdown button (default: `1`).
    *   `-popoverStyleClass` (string / list): CSS class(es) applied to the popover contents container.
    *   `-flat` (boolean): Convenience flag to automatically apply flat styling (`.flat`) to both buttons (default: `0`).
*   **Semantic CSS Nodes**:
    *   `.action-button`: Root container `gcl::box`.
    *   `.action-button-main`: Primary action `gcl::button`.
    *   `.action-button-dropdown`: Dropdown `gcl::menuButton`.
    *   `.action-button-popover`: Dropdown `gcl::popover` and inner container box.
*   **Subcommands**:
    *   `configure ?opt val ...?`: Updates options at runtime.
    *   `cget -option`: Retrieves current option value.
    *   `execute`: Programmatically invokes the callback script for the currently selected action.
    *   `component <name>`: Returns the internal child widget command handle (`root`, `actionBtn`, `dropdownBtn`, `popover`, `popoverBox`).
*   **Code Example (Mixed Icons & Text-Only Actions)**:
    ```tcl
    set exportMap [dict create \
        "png" [dict create label "Export PNG" icon "image-x-generic-symbolic" tooltip "Raster image" action { export_img png }] \
        "svg" [dict create label "Export SVG" icon "image-missing-symbolic"   tooltip "Vector image" action { export_img svg }] \
        "pdf" [dict create label "Export PDF" icon ""                         tooltip "PDF document" action { export_img pdf }] \
    ]

    set actBtn [gcl::actionButton \
        -actionMap $exportMap \
        -selected "png" \
        -buttonStyleClass "suggested-action" \
        -dropdownStyleClass "suggested-action" \
        -dropdownHasFrame 0 \
        -spacing 1]
    
    # Query primary button handle
    set mainBtn [$actBtn component actionBtn]
    ```

