# Gtk4Tcl NEWS — User-Visible Changes & Release History

Gtk4Tcl is a modern, high-performance Tcl 8.6 / 9.0+ binding to the GTK 4 toolkit using Foreign Function Interface (FFI). It retains the natural command-and-option syntax of the Tcl/Tk ecosystem while providing direct access to the modern GTK4 object model, GtkBuilder, CSS styling engine, and hardware-accelerated graphics.

---

## Overview of Changes in Gtk4Tcl 1.2.6 (December 2026)

### WebView Performance & Dark Mode Polish (`gcl::webView`)
- **Reusable `GdkRGBA` buffer for `-backgroundColor` / `setBackgroundColor`**: Added `::gcl::webview_set_bg_color` in `src/Gtk4Tcl_Web.tcl` backed by a lazily allocated, reusable 16-byte `GdkRGBA` buffer (`webview_rgba_buf`), eliminating per-call `gtk_ffi::malloc` / `gtk_ffi::free` overhead when setting background colors.
- **Direct fast-path for `-onLoadChanged`**: Converted `-onLoadChanged` to a `special` option in `src/Gtk4Tcl_Config.tcl` and `src/Gtk4Tcl_Core.tcl` (with `cget` support). Callbacks without `%` tokens now connect directly to `load-changed` via `gtk_ffi::signal_connect`, skipping `::gcl::signal_callback` substitution overhead while remaining 100% backwards-compatible with `%W`, `%w`, and `%v` scripts.

### New Composite Widget (`gcl::multiPaned`)
- Added `gcl::multiPaned` in `src/Gtk4Tcl_MultiPaned.tcl` supporting an arbitrary number of resizable panes (0, 1, or `N >= 2` backed by `N - 1` iteratively nested `GtkPaned` widgets).
- Supported options: `-orientation` (`horizontal` | `vertical`), `-children`, `-positions`, `-proportions`, `-shrinkChildren`, `-resizeMode` (`last` | `even` | `middle`), `-wideHandle`, `-hexpand`, `-vexpand`, and `-onPositionChanged`.
- Supported subcommands: `add`, `insert`, `remove`, `clear`, `children`, `count`, `paneds`, `setPosition`, `getPosition`, `setPositions`, `getPositions`, `setShrinkChild`, `getShrinkChild`, `setResizeChild`, and `getResizeChild`.
- Registered `multiPaned` in `gtk4tcl.spec` and `src/Gtk4Tcl_Config.tcl`, added standalone self-test `test_multiPaned.tcl`, and added dashboard demo `demos/widgets/multiPaned.tcl`.

### Preferences Dialog Fix (`gcl::preferencesDialog`)
- Fixed `signalConnect` calls for `switch` (`notify::active`) and `color` (`notify::rgba`) rows in `src/Gtk4Tcl_Preferences.tcl` to pass the required `{pointer pointer}` signature list so widget changes immediately sync to `$workingPrefs` before `-onApply`.

### Scroll Event Controller Support (`addScrollController`)
- Added universal widget subcommand `addScrollController` wrapping GTK4's `GtkEventControllerScroll` in `src/Gtk4Tcl_Widgets.tcl` (registered in `commands(universal)` in `src/Gtk4Tcl_Config.tcl`) with companion helper `gcl::scroll_controller_callback` in `src/Gtk4Tcl_Core.tcl`.
- Options: `-flags` (`none` | `vertical` | `horizontal` | `both_axes` | `discrete` | `kinetic` or integer bitmask; default `vertical`), `-phase` (`none` | `capture` | `bubble` | `target`; default `capture` to intercept before `GtkScrolledWindow` panning), and `-onScroll {dx dy state} { body }` (or command-prefix form).
- Decodes GDK4 modifier flags into a Tcl list (`shift`, `lock`, `control`, `alt`, `super`, `hyper`, `meta`) and returns `GDK_EVENT_STOP` (`1`) when the callback returns truthy or `GDK_EVENT_PROPAGATE` (`0`) otherwise (including on error).

## Overview of Changes in Gtk4Tcl 1.2.5 (October 2026)

### WebKitGTK 6.0 Engine Hardening & Web Extensions (`gcl::webView`)
- **FFI ABI Alignment & Crash Prevention (Bug 1)**:
  - Corrected `gcl::evaluate_javascript` to pass all 8 parameters defined by the WebKitGTK 6.0 C ABI with signed 64-bit `long` length (`gssize`), eliminating memory corruption and segmentation faults caused by uninitialized callback registers.
- **Detailed Script Message Signal Segregation (Bug 2)**:
  - Bound `addMessageHandler` to the detailed GObject signal `script-message-received::<handler-name>`, preventing signal crosstalk across multiplexed message handlers. Optimized value unwrapping to consume native WebKitGTK 6.0 `JSCValue*` instances directly via `jsc_value_to_string`.
- **Special `-uri` Option Classification (Bug 3)**:
  - Reclassified `-uri` as a special option to prevent GLib runtime warnings (`property 'uri' of object class 'WebKitWebView' is not writable`), correctly delegating initialization and mutations to `webkit_web_view_load_uri` and queries to `webkit_web_view_get_uri`.
- **Safe Dynamic Library Loading (Bug 4)**:
  - Removed unsafe `libwebkit2gtk-4.1.so.0` (GTK3) fallback from `gcl::init`, restricting loader exclusively to GTK4-compatible WebKit sonames (`libwebkitgtk-6.0.so.4`, `libwebkitgtk-6.0.so`).
- **Synchronous & Asynchronous Script Evaluation (`evaluateWithResult`) (FR 1)**:
  - Added `$wv evaluateWithResult <script> ?callback?` method. When called with a callback script, evaluates asynchronously and dispatches the string result. When called without a callback, evaluates synchronously and returns the result string immediately.
- **Background Color & Alpha Transparency Support (`-backgroundColor`) (FR 2)**:
  - Added `-backgroundColor` option and `$wv setBackgroundColor` / `$wv getBackgroundColor` widget methods with native `GdkRGBA` parsing, enabling alpha-blended transparent web views (e.g. `"rgba(0,0,0,0)"`) to eliminate the initial white flash.
- **Web Inspector & Developer Tools (`-developerExtras`, `$wv inspect`) (FR 3)**:
  - Added `-developerExtras` boolean configuration option and `$wv inspect` (alias: `$wv showInspector`) / `$wv closeInspector` commands to launch and manage the WebKit Web Inspector.
- **Custom In-Process URI Scheme Registration (`gcl::register_uri_scheme`) (FR 4)**:
  - Added `gcl::register_uri_scheme <scheme> <callback>` and request helpers (`gcl::uri_scheme_request_get_uri`, `gcl::uri_scheme_request_get_path`, `gcl::uri_scheme_request_get_scheme`, `gcl::uri_scheme_request_get_web_view`, `gcl::uri_scheme_request_finish`) to serve local HTML, CSS, JavaScript, and binary assets directly from Tcl memory without CORS restrictions or local HTTP server overhead.
- **JavaScript Console & Error Interception (`-onConsoleMessage`) (FR 5)**:
  - Added `-onConsoleMessage` callback option to intercept `console.log`, `console.warn`, `console.error`, `console.info`, `console.debug`, runtime JavaScript exceptions (`window.onerror`), and unhandled promise rejections with caller file source and line number extraction.

### Font Chooser Enhancements (`gcl::fontButton` & `gcl::fontDialogButton`)
- **Script & Language Filtering (`-language`)**:
  - Added `-language` (string, e.g. `"bo"`, `"sa"`, `"en"`, `"zh"`) to filter font dialog listings by target script or locale.
  - Automatically manages underlying `PangoLanguage` pointers via `pango_language_from_string` for both `GtkFontChooser` and `GtkFontDialog`.
- **OpenType Layout Features (`-features` / `-fontFeatures`)**:
  - Added `-features` / `-fontFeatures` (string, e.g. `"liga 1, dlig 1, smcp 1"`) to configure advanced OpenType font features and typography settings.
  - Added full cget and runtime introspection support.
- **Reference & Specifications**:
  - Authored comprehensive specification: `docs/feature_request_font_button_languages_and_features.md`.

### Typographic "Smart Quotes" Engine (`gcl::text` & `gcl::sourceView`)
- **Contextual Curly Quotes (`-smartQuotes`)**:
  - Added native `-smartQuotes` boolean option to enable real-time replacement of straight ASCII quotation marks (`'` and `"`) with contextual typographic curly quotes (`“ ” ‘ ’`) and typographic apostrophes.
- **Localization Presets (`-smartQuoteStyle`)**:
  - Added `-smartQuoteStyle` option supporting presets: `"english"` (`“ ” ‘ ’`), `"german"` (`„ “ ‚ ‘`), `"french"` (`« » ‹ ›`), `"cjk"` (`「 」 『 』`), or custom 4-element token lists.
- **Selection Auto-Wrapping (`-smartQuotesWrapSelection`)**:
  - Added `-smartQuotesWrapSelection` (default `1`): typing a quotation key while text is highlighted wraps the selection atomically instead of overwriting it.
- **Smart Delimiter & Contraction Heuristics**:
  - Contextual awareness handles buffer start, whitespace, opening delimiters (`(`, `[`, `{`, `—`, `–`, guillemets), English contractions (`don’t`, `it’s`), and nested quotation levels.
- **Atomic Undo & Quick Escape**:
  - Transactions enclosed in `gtk_text_buffer_begin_user_action`, enabling single-keystroke `Ctrl+Z` reversion.
  - Pressing `Backspace` immediately after an auto-converted quote reverts it back to literal straight ASCII (`'` or `"`).

### Dynamic LaTeX Math Formula Rendering (`gcl::text` & `gcl::pixbuf`)
- **Direct LaTeX Rendering Pipeline**:
  - Added `insertLatex` subcommand to `gcl::text` to seamlessly embed rendered LaTeX formulas inline within text buffers.
  - Added `gcl::pixbuf fromLatex` helper integrating LaTeX/KaTeX pipelines into Gtk4Tcl's pixbuf subsystem with in-memory raster caching.

### Rotated Label Support (`gcl::label -angle`)
- **Modern GPU-Accelerated Label Rotation**:
  - Added `-angle` (double, degrees `0.0` - `360.0`) configuration option to `gcl::label` to restore vertical and angled text rendering (replacing GTK3's deprecated `gtk_label_set_angle`).
  - Implemented via hardware-accelerated GTK4 CSS transformations (`transform: rotate(...)`) with automatic transform-origin center alignment.

### Expander Widget Enhancements (`gcl::expander`)
- **Rich Disclosure Headers & Mnemonics**:
  - Added `-useMarkup` (bool) for rich Pango XML formatted disclosure headers.
  - Added `-useUnderline` (bool) for keyboard mnemonic access (e.g. `Alt+Key`).
  - Added `-resizeToplevel` (bool) to resize parent windows smoothly upon fold/unfold.
  - Added `-onActivate` signal callback for state tracking and dynamic badges.
- **Interactive Showcase**:
  - Created `demos/widgets/expander_demo.tcl` featuring accordions, live telemetry, form controls, and smart quote testing.

### Paned Proportional Resizing (`gcl::paned -proportion`)
- **Proportional Splitting**:
  - Added `-proportion` (double, `0.0` - `1.0`) option to `gcl::paned` for percentage-based split ratios.
  - Implemented automatic position recalculation on container size-allocate/realize events (`_paned_apply_position`), with seamless fallback between fixed pixel `-position` and dynamic `-proportion`.

### Detachable Notebook Tabs (`gcl::notebook`)
- **Detachable Window Support**:
  - Added `-detachable` boolean option allowing notebook tabs to be dragged out into separate independent windows and re-docked back seamlessly.
  - Integrated window drop targets and lifecycle tracking (`_notebook_page_removed_cb`, `_notebook_return_tabs_cb`).

### Widget Set Expansion & Dialog Components
- **New GTK4 Core Wrappers**:
  - Added `gcl::folderChooserButton` convenience wrapper.
  - Added `gcl::fontDialog` and `gcl::fontDialogButton`.
  - Added `gcl::colorDialog` and `gcl::colorDialogButton`.
  - Added `gcl::mediaControls`, `gcl::lockButton`, `gcl::graphicsOffload`, `gcl::windowControls`, and `gcl::windowHandle`.
- **Advanced Text View Subcommands**:
  - Added coordinate translation methods: `bufferToWindowCoords` and `windowToBufferCoords`.
  - Added overlay and child embedding support: `addChild`, `addOverlay`, and `moveOverlay`.

### Interactive Dashboard Overhaul
- **Categorized Multi-Notebook Grid**:
  - Redesigned "Widget Demos" into organized sub-notebook categories: *Buttons & Inputs*, *Containers & Layout*, *Lists & Data*, *Text & Display*, *Dialogs & Windows*, and *Advanced & Misc*.
  - Live filtering support with instant card isolation, search bar, and isolated subprocess execution.

---

## Overview of Changes in Gtk4Tcl 1.2.4 (June 2026)

### TclOO Megawidget Architecture
- **Object-Oriented Megawidgets**:
  - Migrated internal widget composition from legacy `gcl::defineWidget` to `gcl::defineOOWidget`, eliminating variable scoping collisions and resolving `"invalid command name 'my'"` errors in widget signal callbacks.
  - Introduced `CustomDrawWidget` TclOO base class providing structured Cairo drawing state management and redraw event queuing.

### Data Binding & Virtualized List Fixes
- **Pointer Handle Normalization**:
  - Fixed ColumnView/ListView `_cv_bind` regressions by normalizing pointer handles with `gcl::normalize_ptr`, preventing key mismatches between integer and hexadecimal pointer representations.
- **Token Substitution**:
  - Corrected `%v` token substitution in column factory callbacks, ensuring proper data value unpacking via `lassign`/`lindex`.

### ActionButton Megawidget Enhancements (`gcl::actionButton`)
- **Layout & Style Configuration**:
  - Added `-styleClass`, `-buttonStyleClass`, `-dropdownStyleClass`, `-dropdownHasFrame`, `-spacing`, `-popoverStyleClass`, and `-flat`.
- **Semantic CSS Node Styling**:
  - Replaced hardcoded inline styles with GTK CSS nodes (`.action-button`, `.action-button-main`, `.action-button-dropdown`).
  - Added native text-only action item support and public component introspection.

---

## Overview of Changes in Gtk4Tcl 1.2.0 (June 2026)

### Legacy Gnocl Compatibility in `gcl::keyFile`
- **Option Flag Parity**:
  - Added full support for flag-based argument syntax (`-group`, `-key`, `-value`).
- **Standard Lifecycle Subcommands**:
  - Implemented `clear`, `destroy`, `delete`, and `free` subcommands.
  - Added custom class query returning `"keyfile"` instead of raw FFI GObject.

### Core Engine & Namespace Hardening
- **Namespace Collision Prevention**:
  - Replaced bare `switch` calls across the library with global `::switch` to prevent namespace collisions with the `gcl::switch` widget constructor.
- **Non-blocking Event Loops**:
  - Stabilized `gcl::fileDialog` event loops by replacing blocking `vwait` polling with non-blocking Tcl `::update` event processing.
- **Standardized Variable Traces**:
  - Standardized variable traces using `canonical_varname` and `get_trace_var_val` to prevent invalid trace attempts on non-existent or scoped variables.

### Markdown & Typography Enhancements
- **Dual-Mode Markdown Tables**:
  - Added dual-mode Markdown table rendering supporting virtualized `GtkColumnView` data grids and styled Pango markup tables via `-dynamicMDTable`.
- **Chess GUI Harness**:
  - Ported legacy Chess GUI harness with Cairo canvas piece rendering.

---

## Overview of Changes in Gtk4Tcl 1.1.0 (May 2026)

### 3D Graphics & OpenGL Hardening (`GtkGLArea`)
- **Intel Mesa & Wayland Pipeline Stabilization**:
  - Stabilized OpenGL 3D pipelines across Intel Mesa, Wayland, and X11 backends.
  - Restored and enhanced interactive 3D demos: `glteapot_demo`, `glcube_demo`, orbiting lighting models, and texture mapping.
  - Rigorous matrix and shader allocation audits to eliminate graphics memory leaks.

### Virtualized Grid Views (`GtkGridView`)
- **High-Performance Grid Rendering**:
  - Introduced high-level `gcl::gridView` wrapper utilizing virtualized `GtkFactory` callbacks to render thousands of items with minimal memory consumption.

### Canvas 2D Vector Geometries
- **Parametric Paths & Serialization**:
  - Added native B-splines, cubic Bézier paths, and vector geometries.
  - Added Cairo canvas snapshot and SVG serialization support.

### VTE Terminal Emulator Integration
- **Embedded Shell Sessions**:
  - Added native `gcl::terminal` wrapping `libvte-2.91-gtk4` for embedded shell sessions and CLI integration.

### `Gtk4Tcl::Debug` Subsystem
- **Runtime Auditing & Introspection**:
  - Added safe pointer validation, FFI memory leak audits, and GObject type introspection.
  - Added automated generator for type-safe Tcl completion stubs.

---

## Overview of Changes in Gtk4Tcl 1.0.0 (May 2026)

### Production Release of Gtk4Tcl
- **Robust FFI Bridge**:
  - Stable FFI C-bridge (`tcl_gtk_ffi.c`) interfacing with GTK 4.10+.
- **Two-Way GtkBuilder XML Serialization**:
  - Export live Tcl widget hierarchies to standard GtkBuilder XML and import UI files via `gcl::builder`.
- **Extensive Widget Coverage**:
  - Over 70 GTK4 widgets mapped to idiomatic Tcl commands with option introspection and signal callbacks.
- **Global CSS & Event Controllers**:
  - Global CSS stylesheet engine (`gcl::apply_global_css`) and per-widget styling.
  - `EventController` support for mouse gestures, keyboard capture, and drag-and-drop.

---

## Overview of Changes in Gtk4Tcl 0.9.0 (May 2026)

### Initial Public Beta
- Foundation FFI bridge binding GTK 4 C libraries directly to Tcl.
- Core widget implementations: `window`, `box`, `button`, `label`, `entry`, `scrolledWindow`.
- Basic signal connection and event dispatching.
