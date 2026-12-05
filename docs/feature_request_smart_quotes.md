# Feature Request: Implement `-smartQuotes` Option for `gcl::text`

**Project:** Gtk4Tcl  
**Component:** `gcl::text` (`src/Gtk4Tcl_Widgets.tcl`, `src/Gtk4Tcl_Config.tcl`, `src/Gtk4Tcl_Core.tcl`, `src/Gtk4Tcl_Text.tcl`)  
**Type:** Feature Request / Text Editing Enhancement  
**Status:** Implemented  
**Target:** Gtk4Tcl 1.2.5+ / Tcl 9.0+  

---

## 1. Summary

"Smart Quotes" (typographic / curly quotation marks and typographic apostrophes) is a standard core feature in modern word processors and desktop text editors (e.g. LibreOffice Writer, Apple Pages, Google Docs, MS Word, Scrivener). When typing text, ASCII straight single (`'`) and double (`"`) quotes are dynamically substituted with contextually appropriate curly quotation marks (`“` `”` `‘` `’`) and typographic apostrophes based on surrounding characters and punctuation boundaries.

Currently, `gcl::text` (wrapping GTK4's `GtkTextView` / `GtkTextBuffer`) performs raw character insertion for `'` and `"`. Applications requiring publication-ready typography (such as the Conze Translator's Workbench, GtkTextDoc, and document preparation tools) must either rely on manual character palette popovers or implement cumbersome ad-hoc key controllers in application space.

This feature request specifies the addition of a native `-smartQuotes` option and related configuration properties (`-smartQuoteStyle`) directly to `gcl::text`.

---

## 2. Motivation & Architectural Precedent

### 2.1 The Need for Toolkit-Level Support
Text widgets are the central data-entry point in desktop productivity tools. While `GtkSourceView` (`gcl::sourceView`) is tailored for code and offers programming conveniences (such as `-autoClosePairs`), `gcl::text` is the primary widget for prose, scholarly translation, commentary, and rich-text authoring. Providing a native `-smartQuotes` toggle eliminates duplicated FFI keystroke-handling code across consumer applications while maintaining clean separation of concerns.

### 2.2 Precedent in Gtk4Tcl
`Gtk4Tcl_Source.tcl` already successfully implements an event-driven typing assistant for `sourceView` widgets via `-autoClosePairs`:
- It attaches a `GtkEventControllerKey` (`gtk_event_controller_key_new`).
- Intercepts keystrokes in the `key-pressed` signal callback (`_sourceview_on_key_press`).
- Inspects adjacent characters using `GtkTextIter` buffer navigation (`gtk_text_iter_backward_char`, `gtk_text_iter_get_char`).
- Modifies buffer content atomically within undo transactions (`gtk_text_buffer_begin_user_action`).

The proposed `-smartQuotes` implementation builds on this proven architectural pattern.

---

## 3. Proposed API Specification

### 3.1 Widget Options
| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `-smartQuotes` | `boolean` | `0` | Enables or disables real-time typographic quote replacement. |
| `-smartQuoteStyle` | `string` / `list` | `"english"` | Typographic style preset or a 4-element custom list `[list openDbl closeDbl openSgl closeSgl]`. |
| `-smartQuotesWrapSelection` | `boolean` | `1` | When enabled, typing a quote key while text is selected wraps the selection in the quote pair instead of replacing it. |

### 3.2 Supported Style Presets
* `"english"`: `“` (U+201C), `”` (U+201D), `‘` (U+2018), `’` (U+2019)
* `"german"`: `„` (U+201E), `“` (U+201C), `‚` (U+201A), `‘` (U+2018)
* `"french"`: `«` (U+00AB), `»` (U+00BB), `‹` (U+2039), `›` (U+203A)
* `"cjk"`: `「` (U+300C), `」` (U+300D), `『` (U+300E), `』` (U+300F)
* Custom 4-element list: `{“ ” ‘ ’}`

### 3.3 Constructor & Dynamic Configuration
```tcl
# Create a text widget with smart quotes enabled
set txt [gcl::text -smartQuotes 1 -smartQuoteStyle english]

# Reconfigure dynamically
$txt configure -smartQuotes 0
$txt configure -smartQuotes 1 -smartQuoteStyle german

# Introspection (cget)
set enabled [$txt cget -smartQuotes]      ;# Returns 1 or 0
set style   [$txt cget -smartQuoteStyle]  ;# Returns "english", "german", or custom list
```

---

## 4. Contextual Substitution Rules & Heuristics

When `keyval` 34 (`"`, `GDK_KEY_quotedbl`) or 39 (`'`, `GDK_KEY_apostrophe`) is intercepted:

### 4.1 Selection Wrapping
If an active selection exists in the `GtkTextBuffer`:
- If `-smartQuotesWrapSelection 1`:
  - Fetch selection bounds: `[gtk_text_buffer_get_selection_bounds]`.
  - Wrap selection atomically: insert closing quote at `end_iter`, then insert opening quote at `start_iter`.
  - Stop event propagation (return `1`).

### 4.2 Cursor Insertion Heuristic (Open vs. Close)
If no selection exists, inspect the character immediately preceding the insert mark (`[gtk_text_buffer_get_insert]`):
1. **Cursor at Buffer Start**: Use **Opening Quote** (`“` or `‘`).
2. **Preceded by Whitespace**: Space (`0x20`), Tab (`0x09`), Line Feed (`0x0A`), Carriage Return (`0x0D`), Non-breaking Space (`0x00A0`).
   -> Use **Opening Quote** (`“` or `‘`).
3. **Preceded by Opening Delimiters**: `(`, `[`, `{`, `—` (Em Dash), `–` (En Dash), `«`, `„`, `‹`.
   -> Use **Opening Quote** (`“` or `‘`).
4. **Preceded by Alphanumeric or Closing Punctuation**: Word characters (`a-z`, `A-Z`, digits, Unicode letters) or punctuation (`.`, `,`, `!`, `?`, `;`, `:`, `)`, `]`, `}`).
   -> Use **Closing Quote** (`”` or `’`).
   *(Note: This rule naturally and correctly converts contractions and possessives like `don’t`, `it’s`, `O’Connor`, and `cats’` into right curly apostrophes U+2019).*

### 4.3 Undo & Atomic Actions
All programmatic insertions must be encapsulated within:
```c
gtk_text_buffer_begin_user_action(buf);
gtk_text_buffer_insert(buf, iter, quote_char, -1);
gtk_text_buffer_end_user_action(buf);
```
This guarantees that pressing `Ctrl+Z` (Undo) removes the smart quote as a single atomic operation.

### 4.4 Immediate Backspace Correction (Escape Mechanism)
If the user presses `Backspace` (`GDK_KEY_BackSpace`, 65288) immediately after an auto-converted quote at the exact insertion position, the system should replace the curly quote with the literal straight ASCII quote (`"` or `'`). This provides a seamless escape hatch for authors who intentionally require ASCII straight quotes without having to disable the option globally.

---

## 5. Technical Implementation Details for Gtk4Tcl

### 5.1 Step 1: Register Options in `src/Gtk4Tcl_Config.tcl`
Add the new options to `options(text)` and `options(sourceView)`:
```tcl
set options(text) {
    ...
    -smartQuotes              {special text_smart_quotes bool}
    -smartQuoteStyle          {special text_smart_quote_style string}
    -smartQuotesWrapSelection {special text_smart_quotes_wrap bool}
}
```

Add introspection documentation strings:
```tcl
text,-smartQuotes "Enables or disables automatic substitution of straight quotes with typographic quotes."
text,-smartQuoteStyle "Specifies the quotation mark style (english, german, french, cjk, or custom list)."
text,-smartQuotesWrapSelection "When 1, typing a quote key wraps highlighted text in quotes."
```

### 5.2 Step 2: Implement Key Controller in `src/Gtk4Tcl_Core.tcl` / `src/Gtk4Tcl_Text.tcl`
In `proc configure_widget`:
```tcl
} elseif {$opt eq "-smartQuotes" && [gcl::is_text_widget $type]} {
    set ::gcl::smart_quotes($ptr) $val
    if {$val} {
        if {![info exists ::gcl::smart_quotes_ctrl($ptr)]} {
            set ec [gtk_ffi::call gtk_event_controller_key_new pointer]
            gtk_ffi::call gtk_event_controller_set_propagation_phase void pointer $ec int 1 ;# GTK_PHASE_CAPTURE
            gtk_ffi::call gtk_widget_add_controller void pointer $ptr pointer $ec
            set sig_id [gtk_ffi::signal_connect $ec "key-pressed" {pointer uint uint uint} [list ::gcl::_text_on_smart_quote_key $ptr]]
            set ::gcl::smart_quotes_ctrl($ptr) [list $ec $sig_id]
        }
    } else {
        if {[info exists ::gcl::smart_quotes_ctrl($ptr)]} {
            lassign $::gcl::smart_quotes_ctrl($ptr) ec sig_id
            gtk_ffi::call g_signal_handler_disconnect void pointer $ec ulong $sig_id
            gtk_ffi::call gtk_widget_remove_controller void pointer $ptr pointer $ec
            unset ::gcl::smart_quotes_ctrl($ptr)
        }
    }
} elseif {$opt eq "-smartQuoteStyle" && [gcl::is_text_widget $type]} {
    set ::gcl::smart_quote_style($ptr) $val
}
```

### 5.3 Step 3: Implement Handler `::gcl::_text_on_smart_quote_key`
```tcl
proc ::gcl::_text_on_smart_quote_key {ptr controller keyval keycode state} {
    if {![info exists ::gcl::smart_quotes($ptr)] || !$::gcl::smart_quotes($ptr)} {
        return 0
    }
    # Ignore Ctrl/Alt modifiers
    if {[expr {$state & (4 | 8)}] != 0} {
        return 0
    }
    # 34 = double quote, 39 = single quote
    if {$keyval != 34 && $keyval != 39} {
        return 0
    }

    set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]

    # Resolve active quote style
    set style "english"
    if {[info exists ::gcl::smart_quote_style($ptr)] && $::gcl::smart_quote_style($ptr) ne ""} {
        set style $::gcl::smart_quote_style($ptr)
    }
    set pairs [::gcl::_resolve_quote_pairs $style]
    lassign $pairs openDbl closeDbl openSgl closeSgl

    # 1. Handle Selection Wrapping
    set wrapSel 1
    if {[info exists ::gcl::smart_quotes_wrap($ptr)]} { set wrapSel $::gcl::smart_quotes_wrap($ptr) }
    if {$wrapSel} {
        set s_iter [gcl::malloc 80]; set e_iter [gcl::malloc 80]
        set has_sel [gtk_ffi::call gtk_text_buffer_get_selection_bounds bool pointer $buf pointer $s_iter pointer $e_iter]
        if {$has_sel} {
            set qOpen  [expr {$keyval == 34 ? $openDbl : $openSgl}]
            set qClose [expr {$keyval == 34 ? $closeDbl : $closeSgl}]
            gtk_ffi::call gtk_text_buffer_begin_user_action void pointer $buf
            gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $e_iter string $qClose int -1
            gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $s_iter string $qOpen int -1
            gtk_ffi::call gtk_text_buffer_end_user_action void pointer $buf
            gcl::free $s_iter; gcl::free $e_iter
            return 1
        }
        gcl::free $s_iter; gcl::free $e_iter
    }

    # 2. Heuristic Context Inspection
    set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
    set iter [gcl::malloc 80]
    gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark

    set is_open 1
    set prev_iter [gcl::malloc 80]
    gcl::memcpy $prev_iter $iter 80
    if {[gtk_ffi::call gtk_text_iter_backward_char bool pointer $prev_iter]} {
        set c [gtk_ffi::call gtk_text_iter_get_char int pointer $prev_iter]
        # Open delimiters: Space (32), Tab (9), LF (10), CR (13), NBSP (160), (, [, {, —, –, «, „
        set openDelims {32 9 10 13 160 40 91 123 8212 8211 171 8222 8249 12300}
        if {[lsearch -exact $openDelims $c] < 0} {
            set is_open 0
        }
    }
    gcl::free $prev_iter

    set charToInsert ""
    if {$keyval == 34} {
        set charToInsert [expr {$is_open ? $openDbl : $closeDbl}]
    } else {
        set charToInsert [expr {$is_open ? $openSgl : $closeSgl}]
    }

    # 3. Insert and Place Cursor
    gtk_ffi::call gtk_text_buffer_begin_user_action void pointer $buf
    gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $charToInsert int -1
    gtk_ffi::call gtk_text_buffer_end_user_action void pointer $buf
    gcl::free $iter

    return 1 ;# Handled: suppress raw ASCII quote
}
```

### 5.4 Step 4: Handle Cleanup on Widget Destroy
In `gcl::destroy_widget` or `proc destroy`:
Ensure `smart_quotes_ctrl($ptr)` event controller and signal disconnect are freed when the widget is destroyed.

---

## 6. Acceptance Criteria

1. **Option Recognition**:
   `gcl::text -smartQuotes 1` executes cleanly without warning dialogs or unhandled option errors.
2. **Context Sensitivity**:
   - Typing `"Hello"` at the start of an empty buffer results in `“Hello”`.
   - Typing `don't` results in `don’t` (U+2019 right single quote/apostrophe).
   - Typing `(quote)` inside parentheses results in `(‘quote’)`.
3. **Selection Wrapping**:
   Selecting `word` and typing `"` results in `“word”`.
4. **Undo Stack Integrity**:
   Pressing `Ctrl+Z` immediately reverts an auto-inserted smart quote in a single step.
5. **Introspection (`cget`)**:
   `$txt cget -smartQuotes` returns `1` or `0`.
   `$txt cget -smartQuoteStyle` returns the active style name or custom definition.
6. **Graceful Disabling**:
   Setting `$txt configure -smartQuotes 0` immediately restores raw ASCII `'` and `"` insertion.
