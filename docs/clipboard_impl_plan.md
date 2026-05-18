# Implementation Plan: Gtk4Tcl Clipboard & Selection System

Introduce dedicated, high-level `gcl::clipboard` and `gcl::selection` APIs inside Gtk4Tcl. This integrates standard system-level copy/paste and active highlight tracking natively, removing the need for developers to write boilerplate FFI routines.

---

## 1. API Specifications

### A. System Clipboard (`gcl::clipboard`)
Handles standard copy/paste buffers (typically mapped to `Ctrl+C` / `Ctrl+V`).

*   **`gcl::clipboard set <text>`**: Writes plain text to the system clipboard.
*   **`gcl::clipboard get`**: Reads plain text from the system clipboard. Coordinates with the asynchronous finishing loops to block until the GDK task returns, presenting a simple synchronous API to the Tcl developer.
*   **`gcl::clipboard clear`**: Clears the system clipboard contents.

### B. Highlighting Buffer (`gcl::selection`)
Handles the primary selection buffer, populated automatically when highlighting text in any application (browser, terminal, editor).

*   **`gcl::selection get`**: Retrieves the currently highlighted on-screen text.
*   **`gcl::selection set <text>`**: Sets the current primary selection text.
*   **`gcl::selection monitor <script>`**: Installs a persistent listener. The provided `<script>` is evaluated in the global Tcl scope whenever the user highlights a new selection in any window.
*   **`gcl::selection cancel`**: Unregisters the active selection monitor.

---

## 2. Implementation Phases

```mermaid
graph TD
    A[Phase 1: Config & Metadata] --> B[Phase 2: Core Command Registry]
    B --> C[Phase 3: Synchronous & Async FFI Bindings]
    C --> D[Phase 4: Real-time Selection Monitoring]
    D --> E[Phase 5: Documentation & Demos]
```

### Phase 1: Configuration & Metadata Schema
Map the new commands, subcommands, and descriptions in `src/Gtk4Tcl_Config.tcl` to support full runtime command introspection:

1.  **Register Global Commands**:
    Add `clipboard` and `selection` to the `global` commands list:
    ```tcl
    set res {init mainLoop widgets update dialog signalEmit commands monitors version clipboard selection}
    ```
2.  **Add Introspection Descriptions**:
    ```tcl
    global,clipboard "Accesses and manipulates the standard system clipboard."
    global,selection "Accesses, manipulates, or monitors the primary highlighted text selection."
    ```

---

### Phase 2: Core Command Registry
Integrate the command dispatch entry points inside `src/Gtk4Tcl_Core.tcl`:

1.  **Register `gcl::clipboard`**:
    ```tcl
    proc clipboard {sub args} {
        switch -exact -- $sub {
            set { return [gcl::_clipboard_set {*}$args] }
            get { return [gcl::_clipboard_get {*}$args] }
            clear { return [gcl::_clipboard_clear {*}$args] }
            default { error "Unknown clipboard subcommand: $sub" }
        }
    }
    ```
2.  **Register `gcl::selection`**:
    ```tcl
    proc selection {sub args} {
        switch -exact -- $sub {
            get { return [gcl::_selection_get {*}$args] }
            set { return [gcl::_selection_set {*}$args] }
            monitor { return [gcl::_selection_monitor {*}$args] }
            cancel { return [gcl::_selection_cancel {*}$args] }
            default { error "Unknown selection subcommand: $sub" }
        }
    }
    ```

---

### Phase 3: Synchronous & Async FFI Bindings
Implement the underlying dynamic C FFI bindings in `src/Gtk4Tcl_Core.tcl`:

1.  **Get Display & Clipboard Helpers**:
    ```tcl
    proc _get_gdk_clipboard {{primary 0}} {
        set display [gtk_ffi::call gdk_display_get_default pointer]
        if {$primary} {
            return [gtk_ffi::call gdk_display_get_primary_clipboard pointer pointer $display]
        }
        return [gtk_ffi::call gdk_display_get_clipboard pointer pointer $display]
    }
    ```
2.  **Synchronous `get` Block (Event Loop Driven)**:
    Since GDK fetches text asynchronously, implement a synchronized `vwait` mechanism so the developer receives the string as a normal return value:
    ```tcl
    proc _clipboard_get {} {
        set clip [_get_gdk_clipboard 0]
        set ::gcl::_clip_done 0
        set ::gcl::_clip_val ""
        
        # Setup async data and read
        set cb_data [gtk_ffi::call gtk_ffi::new_async_data pointer "_clip_read_callback"]
        gtk_ffi::call gdk_clipboard_read_text_async void pointer $clip pointer 0 pointer [gtk_ffi::call gtk_ffi::get_async_cb pointer] pointer $cb_data
        
        # Block without freezing the GUI
        vwait ::gcl::_clip_done
        return $::gcl::_clip_val
    }
    ```

---

### Phase 4: Real-time Selection Monitoring
Implement the signal bindings that monitor selection changes:

1.  **Signal Watcher Registration**:
    When `gcl::selection monitor <script>` is called, Gtk4Tcl maps the `"changed"` signal of the primary clipboard to the script:
    ```tcl
    proc _selection_monitor {script} {
        variable selection_handler_id
        set clip [_get_gdk_clipboard 1]
        
        # Clear existing handler if active
        _selection_cancel
        
        # Connect GClosure
        set selection_handler_id [gtk_ffi::signal_connect $clip "changed" {pointer} [list _selection_monitor_cb $script]]
    }
    ```
2.  **Callback Processing**:
    Convert the GObject changed event, trigger the async read, and invoke the user-supplied script with the highlighted text as a parameter:
    ```tcl
    proc _selection_monitor_cb {user_script args} {
        # Fire async read of primary buffer
        # When read finishes, execute: uplevel #0 [list {*}$user_script $text]
    }
    ```

---

### Phase 5: Documentation & Validation
1.  **Update `generate_docs.tcl`**:
    Document `gcl::clipboard` and `gcl::selection` under the global utility commands guide.
2.  **Write Demo Unit Tests**:
    Create `demos/widgets/clipboard_demo.tcl` to verify all get, set, clear, and monitoring features are 100% operational under dynamic Wayland and X11 display servers.
