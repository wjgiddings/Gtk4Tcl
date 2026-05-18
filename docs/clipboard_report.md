# Gtk4Tcl Clipboard Support & Capabilities Report

Gtk4Tcl provides a multi-tiered approach to clipboard integration, ranging from high-level, zero-boilerplate widget subcommands to direct, low-level Foreign Function Interface (FFI) bindings with the underlying `GdkClipboard` and `GdkDisplay` engines.

This report summarizes the current clipboard capabilities, widget APIs, and advanced developer recipes.

---

## 1. Widget-Level Clipboard Integration

Gtk4Tcl integrates clipboard management directly into text-based and terminal-based interactive widgets.

### A. Rich Text & Source Editors (`gcl::text` / `gcl::sourceView`)
Standard editing subcommands are natively bound in [Gtk4Tcl_Widgets.tcl](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Widgets.tcl#L648-L650). They operate on the selected slice of the underlying `GtkTextBuffer` and the active window's `GdkClipboard` instance.

*   **`copy`**: Copies the selected text to the system clipboard.
    ```tcl
    $text_widget copy
    ```
*   **`cut`**: Cuts the selected text to the clipboard (if the text widget is editable).
    ```tcl
    $text_widget cut
    ```
*   **`paste`**: Pastes text from the clipboard at the current insertion cursor position.
    ```tcl
    $text_widget paste
    ```

#### C FFI Execution Under the Hood:
```tcl
# 1. Retrieve the local window's GdkClipboard
set clipboard [gtk_ffi::call gtk_widget_get_clipboard pointer pointer $ptr]

# 2. Retrieve the text widget's GtkTextBuffer
set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]

# 3. Dispatches the action asynchronously
gtk_ffi::call gtk_text_buffer_copy_clipboard void pointer $buf pointer $clipboard
```

### B. VTE Terminal Emulator (`gcl::terminal`)
The terminal widget integrates natively with X11 and Wayland selection buffers through specialized VTE library functions in [Gtk4Tcl_Terminal.tcl](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Terminal.tcl#L58-L61).

*   **`copy`**: Copies the active terminal text selection to the system clipboard.
    ```tcl
    $terminal_widget copy
    ```
*   **`paste`**: Pastes the clipboard text content directly into the terminal shell input.
    ```tcl
    $terminal_widget paste
    ```

#### C FFI Execution Under the Hood:
```tcl
# Copy selection
gtk_ffi::call vte_terminal_copy_clipboard void pointer $ptr

# Paste clipboard content
gtk_ffi::call vte_terminal_paste_clipboard void pointer $ptr
```

---

## 2. Advanced Global Clipboard Interaction (via `gtk_ffi`)

For developers needing global, non-widget-centric clipboard capabilities (e.g., saving generated canvas content, sharing data models, or copying state strings), the `gtk_ffi` namespace provides full, unrestricted access to the entire `GdkClipboard` and `GdkDisplay` C API.

### 📝 Global Clipboard Write (Set Plain Text):
```tcl
# 1. Get the default GDK display
set display [gtk_ffi::call gdk_display_get_default pointer]

# 2. Get the global system clipboard
set clipboard [gtk_ffi::call gdk_display_get_clipboard pointer pointer $display]

# 3. Write text to the clipboard
set text_to_copy "Hello from Gtk4Tcl!"
gtk_ffi::call gdk_clipboard_set_text void pointer $clipboard string $text_to_copy
```

### 📖 Global Clipboard Read (Asynchronous Text Query):
In GTK4, reading from the clipboard is asynchronous to prevent stalling the main event loop. Gtk4Tcl's async FFI callback bridge elegantly handles this:

```tcl
# Callback procedure to handle the clipboard result
proc on_clipboard_read {source async_result} {
    # Retrieve the text from the async task
    set err_ptr [gcl::malloc 8]
    set text_ptr [gtk_ffi::call gdk_clipboard_read_text_finish string pointer $source pointer $async_result pointer $err_ptr]
    
    puts "Clipboard Content: $text_ptr"
    gcl::free $err_ptr
}

# 1. Get default system clipboard
set display [gtk_ffi::call gdk_display_get_default pointer]
set clipboard [gtk_ffi::call gdk_display_get_clipboard pointer pointer $display]

# 2. Setup the async callback data
set cb_data [gtk_ffi::call gtk_ffi::new_async_data pointer]

# 3. Connect async call to Tcl callback
gtk_ffi::call gdk_clipboard_read_text_async void pointer $clipboard pointer 0 pointer [gtk_ffi::call gtk_ffi::get_async_cb pointer] pointer $cb_data
```

---

## 3. Structural Summary & Future Extensions

| Widget / API | Scope | Subcommands | Content Types | Async/Sync |
| :--- | :--- | :--- | :--- | :--- |
| `gcl::text` | Widget-level | `copy`, `cut`, `paste` | UTF-8 Text | Asynchronous |
| `gcl::sourceView` | Widget-level | `copy`, `cut`, `paste` | UTF-8 Text / Source | Asynchronous |
| `gcl::terminal` | Widget-level | `copy`, `paste` | Plain Text | Asynchronous |
| `gtk_ffi::call` (Global) | Application-level | Native GDK APIs | Text, Images, Custom formats | Asynchronous |

*Gtk4Tcl's FFI-first model ensures that any future GdkClipboard features (e.g., drag-and-drop integration or mime-type negotiations) are fully supported without needing engine modifications.*
