# Gtk4Tcl Global Commands Reference Manual

Comprehensive technical documentation of all 13 global utility commands available in the `gcl::` namespace, detailing exact syntax, arguments, options, return types, FFI mappings, and operational examples.

---

## 1. Core Lifecycle Commands

### 1.1 `gcl::init`
Initializes the GTK4 toolkit runtime and establishes the dynamic FFI CIF bridge.
*   **Syntax**: `gcl::init`
*   **Arguments**: None.
*   **Return Value**: Empty string (`""`).
*   **FFI Details**: Resolves handles to `libgtk-4.so`, compiles signal marshaller closures, and invokes `gtk_init` safely.
*   **Example**:
    ```tcl
    package require Gtk4Tcl
    gcl::init ;# Establish runtime context
    ```

### 1.2 `gcl::mainLoop`
Enters the standard GTK4 event loop, blocking execution on the main thread until all windows are destroyed.
*   **Syntax**: `gcl::mainLoop`
*   **Arguments**: None.
*   **Return Value**: Empty string (`""`).
*   **FFI Details**: Hands control to the GLib/GDK main loop driver.
*   **Example**:
    ```tcl
    gcl::mainLoop ;# Freezes thread, drawing UI elements
    ```

---

## 2. Introspection & Exploration Commands

### 2.1 `gcl::widgets`
Queries available constructors or retrieves registered methods for specific widget classes.
*   **Syntax**: `gcl::widgets ?type?`
*   **Arguments**:
    *   `type` *(optional)*: The name of a widget type (e.g. `button`, `window`).
*   **Return Value**: A list of commands/constructors.
*   **Example**:
    ```tcl
    set all_constructors [gcl::widgets] ;# Returns list of widgets
    set button_subcommands [gcl::widgets button] ;# Returns list of button methods
    ```

### 2.2 `gcl::commands`
Lists all public commands registered within Gtk4Tcl.
*   **Syntax**: `gcl::commands`
*   **Arguments**: None.
*   **Return Value**: A sorted list of strings.
*   **Example**:
    ```tcl
    puts [gcl::commands] ;# Lists all 13 utility commands + all widgets
    ```

### 2.3 `gcl::version`
Inspects versions of Gtk4Tcl, the GDK/GTK shared library, the platform display backend, and libffi.
*   **Syntax**: `gcl::version ?flag?`
*   **Arguments / Options**:
    *   `-library`: Returns the Gtk4Tcl wrapper release string (e.g., `1.1.0`).
    *   `-gtk`: Returns the runtime GTK library version.
    *   `-backend`: Returns the platform display driver (`wayland` or `x11`).
    *   `-ffi`: Returns the libffi bridge version.
    *   `-all` *(default)*: Returns all details in an alternate key-value list format.
*   **Example**:
    ```tcl
    set backend [gcl::version -backend] ;# Returns e.g. "wayland"
    ```

---

## 3. Operations & Manipulation Commands

### 3.1 `gcl::update`
Flushes and runs the event dispatcher queue once without blocking, useful for running animations or processing manual traces.
*   **Syntax**: `gcl::update`
*   **Arguments**: None.
*   **Example**:
    ```tcl
    # Refresh layout inside long calculation loops
    gcl::update
    ```

### 3.2 `gcl::signalEmit`
Programmatically triggers a GTK GObject signal on a target widget.
*   **Syntax**: `gcl::signalEmit widget_command signal_name ?arg1 arg2 ...?`
*   **Arguments**:
    *   `widget_command`: The command name of the widget (e.g., `::btn1`).
    *   `signal_name`: The signal string to trigger (e.g., `clicked`).
    *   `args`: Optional parameters mapped to the signal signature.
*   **Example**:
    ```tcl
    gcl::signalEmit ::btn1 clicked
    ```

### 3.3 `gcl::dialog`
Helper method to construct a standard modal message box.
*   **Syntax**: `gcl::dialog ?options?`
*   **Options**:
    *   `-title <string>`: Header title text (defaults to `"Dialog"`).
    *   `-text <string>`: Message body text.
    *   `-child <widget>`: A child container to pack instead of a simple label.
*   **Return Value**: Command handle of the dialog window.
*   **Example**:
    ```tcl
    gcl::dialog -title "Warning" -text "Operation completed successfully!"
    ```

### 3.4 `gcl::assets`
Registers and resolves localized relative paths for media files (images, audio, video).
*   **Syntax**: `gcl::assets subcommand ?arg ...?`
*   **Subcommands**:
    *   `add <name> <path>`: Stores a named file reference.
    *   `get <name>`: Retrieves the saved file reference path.
    *   `path <name>`: Returns the absolute platform file URL.
*   **Example**:
    ```tcl
    gcl::assets add logo "logo.png"
    set absolute_path [gcl::assets path logo]
    ```

### 3.5 `gcl::css`
Queries or registers custom styling blocks directly to GTK's native CSS parsing engine.
*   **Syntax**: `gcl::css subcommand ?arg ...?`
*   **Subcommands**:
    *   `set <widget> -data <string>`: Applies inline styling strings to the widget.
    *   `set <widget> -cssFile <path>`: Parses and binds a CSS file.
    *   `node <widget>`: Queries Gtk's internal CSS node name.
    *   `blueprint <widget_type>`: Returns template options blueprint.
*   **Example**:
    ```tcl
    gcl::css set ::win1 -data "window { background-color: #2c3e50; }"
    ```

---

## 4. Clipboard & Selection Commands

### 4.1 `gcl::clipboard`
Handles interaction with standard system copy/paste buffers.
*   **Syntax**: `gcl::clipboard subcommand ?args?`
*   **Subcommands**:
    *   `set <text>`: Copies plain text to standard clipboard.
    *   `get`: Synchronously blocking query that fetches and returns plain text.
    *   `clear`: Clears the clipboard contents.
*   **Example**:
    ```tcl
    gcl::clipboard set "Copied string"
    set text [gcl::clipboard get]
    ```

### 4.2 `gcl::selection`
Queries, updates, or listens to the primary highlighted text buffer.
*   **Syntax**: `gcl::selection subcommand ?args?`
*   **Subcommands**:
    *   `get`: Reads current primary highlighted text on screen.
    *   `set <text>`: Sets current primary selection text.
    *   `monitor <script>`: Installs a non-blocking background listener. Evaluates `<script>` globally, passing the captured string as an argument whenever selections change.
    *   `cancel`: Removes the selection watcher.
*   **Example**:
    ```tcl
    # Real-time highlight printing:
    gcl::selection monitor {puts "User highlighted text: %v"}
    ```
