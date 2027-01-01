# `gcl::preferencesDialog` — User Guide

`gcl::preferencesDialog` is a standardized, crash-resistant preferences dialog megawidget built into **Gtk4Tcl**. It implements **Section 10 (Preferences Dialogs)** of the Conze Suite UI Design Styleguide: a modal master–detail window (`gcl::stackSidebar` + `gcl::stack`) with a two-column form grid, declarative row schemas, automatic dirty-state and validation gating, and safe GTK4/Tcl teardown.

---

## Quick Start

```tcl
package require Gtk4Tcl

set ::prefs [dict create \
    autosave 1 \
    interval 60 \
    theme    "system" \
    sl_font  "Gentium Plus 12" \
    accent   "#d35400" \
]

set dlg [gcl::preferencesDialog \
    -title "MyApp Preferences" \
    -parent $mainWin \
    -prefs $::prefs \
    -onApply [list apply {{newPrefs} {
        set ::prefs $newPrefs
        # persist and apply live updates here
    }}] \
    -onHelp [list openYelp "preferences"]]

$dlg addPage general "General" \
    -subtitle "Core workspace and typography settings." \
    -rows {
        {key autosave type switch label "Auto-save:"      default 1}
        {key interval type spin   label "Interval (sec):" default 60 min 10 max 600 step 10}
        {key theme    type choice label "Theme:"          default "system" values {"System" system "Light" light "Dark" dark}}
        {type separator}
        {type heading text "Typography & Accent"}
        {key sl_font  type font   label "Source Font:"    default "Gentium Plus 12"}
        {key accent   type color  label "Accent Color:"   default "#d35400"}
    }

$dlg show
```

---

## Constructor Options

```tcl
set dlg [gcl::preferencesDialog ?option value ...?]
```

| Option | Default | Description |
|---|---|---|
| `-title` | `"Preferences"` | Window title. |
| `-parent` / `-transient` | `""` | Parent `gcl::window` handle. Validated before calling `gtk_window_set_transient_for`. |
| `-prefs` | `{}` | Initial preferences dict snapshot. Missing keys fall back to each row's `default`. |
| `-defaultWidth` | `760` | Initial window width in pixels (window remains resizable). |
| `-defaultHeight` | `540` | Initial window height in pixels. |
| `-onApply` | `""` | Command prefix invoked as `{*}$cmd $workingPrefs` on **Apply** or **Save & Close**. |
| `-onCancel` | `""` | Command prefix invoked as `{*}$cmd $originalPrefs` on **Cancel** / `Escape` / window close. |
| `-onHelp` | `""` | Command prefix invoked as `{*}$cmd $dlg` on **Help** button or `F1`. If omitted, the **Help** button is hidden. |
| `-onClose` | `""` | Command prefix invoked whenever the dialog closes (either Cancel or Save & Close). |
| `-onValidate` | `""` | Cross-field validator invoked as `{*}$cmd $workingPrefs`. Return `""`, `1`, or `ok` when valid, or an error string to block Apply/Save. |

---

## Adding Pages

### 1. Schema-Driven Pages (`addPage`)

```tcl
$dlg addPage <id> <title> ?-subtitle <text>? -rows <rowSpecList>
```

Creates a `gcl::scrolledWindow` containing a vertical `gcl::box`, bold `<big>` page title, optional `<small>` wrapped subtitle, and a 2-column `gcl::grid` (right-aligned labels in Column 0, expanding controls in Column 1), and registers it in the sidebar/stack.

### 2. Custom Pages (`addCustomPage`)

```tcl
$dlg addCustomPage <id> <title> ?-subtitle <text>? -builder <cmdPrefix>
```

Creates the same scrollable page shell and header, then invokes `{*}$cmdPrefix $dlg $pageBox` so you can pack bespoke GTK4 widgets while keeping sidebar, Help, Apply, and Cancel integration.

### 3. Modular Optional Tabs

Optional tabs (such as an AI Services tab) do not need inheritance or mixins—pass the dialog handle to a module proc that calls `$dlg addPage`:

```tcl
if {[info commands ::myapp::ai::addPrefsTab] ne ""} {
    ::myapp::ai::addPrefsTab $dlg
}
```

---

## Row Specification Reference

Each entry in `-rows` is a Tcl dictionary.

### Common Keys
- `key` — Preference key in the `workingPrefs` dict (required for all data rows).
- `type` — Widget type (defaults to `entry`).
- `label` — Column 0 label text (e.g., `"Timeout (sec):"`).
- `default` — Factory default value (used for missing keys and **Restore Defaults**).
- `tooltip` — Optional hover tooltip applied to both label and control.
- `validate` — Optional command prefix invoked as `{*}$cmd $val $workingPrefs`. Return `""`, `1`, or `ok` if valid, or an error message string.

### Supported Row Types

| `type` | Widget | Extra Keys |
|---|---|---|
| `switch` | `gcl::switch` | — |
| `entry` | `gcl::entry` | `placeholder` |
| `password` | `gcl::passwordEntry` (with peek icon) | `action {Label cmdPrefix}` — adds an inline button invoking `{*}$cmd $dlg $key $val` |
| `spin` | `gcl::spinButton` | `min`, `max`, `step`, `digits` |
| `choice` | `gcl::dropDown` + `gcl::stringList` | `values {DisplayLabel storedValue ...}` |
| `font` | `gcl::fontDialogButton` | — |
| `color` | `gcl::colorDialogButton` | — |
| `file` | `gcl::entry` + **Browse…** (`fileDialog open`) | `title` |
| `dir` | `gcl::entry` + **Browse…** (`fileDialog selectFolder`) | `title` |
| `heading` | Bold section sub-header (spans 2 columns) | `text` |
| `separator` | Horizontal `gcl::separator` (spans 2 columns) | — |
| `custom` | User-supplied widget for Column 1 | `builder cmdPrefix` (`{*}$cmd $dlg $key $initialVal`), optional `onSync cmdPrefix` (`{*}$cmd $dlg $widget $newVal`) |

---

## Instance Methods

| Method | Description |
|---|---|
| `$dlg show` / `$dlg present` | Display the preferences dialog. |
| `$dlg getPrefs` | Return the current `workingPrefs` dict. |
| `$dlg getPref $key ?$fallback?` | Return a single preference value from `workingPrefs`. |
| `$dlg setPref $key $val` | Update `workingPrefs`, sync the bound widget (under `syncing` guard), and recompute dirty/valid state. |
| `$dlg getWidget $key` | Return the underlying `gcl::*` widget handle for `$key`. |
| `$dlg getWindow` | Return the `gcl::window` handle. |
| `$dlg onApply` | Validate, invoke `-onApply`, and checkpoint `originalPrefs`. Returns `1` on success, `0` on failure. |
| `$dlg onSaveAndClose` | Run `onApply` and close if it succeeds. |
| `$dlg onRestoreDefaults` | Reset `workingPrefs` to schema defaults and re-sync all widgets without persisting. |
| `$dlg onCancel` | Discard uncommitted changes and close. |
| `$dlg close` | Safely destroy the window and schedule deferred TclOO object destruction. |

---

## Behavior, Validation & Shortcuts

- **Dirty & Valid Gating:** **Apply** is sensitive only when `workingPrefs` differs from `originalPrefs` *and* all validators pass. **Save & Close** is sensitive whenever all validators pass. Invalid widgets receive the `error` CSS class and the first error message appears in the bottom bar.
- **Apply → Cancel Checkpointing:** Clicking **Apply** commits `workingPrefs` and updates `originalPrefs` to match. Clicking **Cancel** afterward only discards edits made *since the last Apply*.
- **Restore Defaults:** Resets all schema-defined keys to their `default` values in `workingPrefs` and updates every widget, without writing to disk. The user can still **Cancel** to keep their previous settings.
- **Keyboard Shortcuts:** `Escape` triggers **Cancel**; `F1` triggers **Help** (when `-onHelp` is configured).

---

## Crash-Safety Design

`gcl::preferencesDialog` prevents the most common GTK4/Tcl segmentation faults:

1. **Deferred Destruction:** Closing sets `closing = 1` immediately (turning late GTK signals into no-ops), destroys the `gcl::window`, and schedules `my destroy` via `after idle` so Tcl never frees the object while C/GTK is unwinding a signal handler.
2. **Re-Entrancy Guard:** Widget population runs under `syncing = 1` inside `try ... finally`, preventing feedback loops between `Restore Defaults` and `-onChanged`.
3. **Defensive Input Normalization:** Unknown `choice` values, out-of-range `spin` numbers, and empty/malformed `font` or `color` strings fall back cleanly to schema defaults instead of passing invalid values to GTK4/Pango/GdkRGBA.
4. **Callback Isolation:** User callbacks are executed inside `catch` so Tcl errors cannot unwind across the C FFI boundary.

---

## Demo & Automated Stress Test

See [preferences_dialog_demo.tcl](../demos/widgets/preferences_dialog_demo.tcl):

```bash
# Launch interactive demo
tclsh demos/widgets/preferences_dialog_demo.tcl

# Run 20-cycle automated lifecycle, validation & leak test
tclsh demos/widgets/preferences_dialog_demo.tcl --test
```
