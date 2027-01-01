# Gtk4Tcl Roadmap

This document outlines the completed milestones, current focus, and planned direction for **Gtk4Tcl** (Tcl 8.6 / 9.0+ bridge to GTK 4).

---

## Recently Completed (1.2.5 – 1.2.6)

- **Composite `gcl::multiPaned` Widget** (`src/Gtk4Tcl_MultiPaned.tcl`)
  - Arbitrary `N` resizable panes backed by an iterative chain of `N - 1` nested `GtkPaned` widgets.
  - Supports `-orientation`, `-children`, `-positions`, `-proportions`, `-shrinkChildren`, `-resizeMode` (`last` | `even` | `middle`), `-wideHandle`, `-onPositionChanged`.
  - Full dynamic pane management (`add`, `insert`, `remove`, `clear`, `setPosition`/`getPosition`, per-child shrink/resize overrides).
  - Registered in `gtk4tcl.spec`, covered by `test_multiPaned.tcl --self-test`, and available in the dashboard (`demos/widgets/multiPaned.tcl`).
- **WebKitGTK 6.0 Engine Hardening (`gcl::webView`)**
  - FFI ABI alignment, detailed `script-message-received::` signal routing, `-uri` special option, `-backgroundColor` transparency, Web Inspector, custom URI schemes, and `-onConsoleMessage`.
- **Scroll Event Controller Support (`addScrollController`)**
  - Universal widget subcommand wrapping GTK4's `GtkEventControllerScroll` (`src/Gtk4Tcl_Widgets.tcl`, `src/Gtk4Tcl_Config.tcl`, `src/Gtk4Tcl_Core.tcl`).
  - Supports `-flags` (`none` | `vertical` | `horizontal` | `both_axes` | `discrete` | `kinetic`), `-phase` (default `capture`), and `-onScroll {dx dy state} { body }` with GDK4 modifier decoding (`control`, `shift`, `alt`, etc.) and `GDK_EVENT_STOP` / `GDK_EVENT_PROPAGATE` return semantics for `Ctrl + Scroll` zoom alongside native `GtkScrolledWindow` panning.
- **Font Chooser Enhancements**
  - Script & language filtering (`-language`) on `gcl::fontButton` and `gcl::fontDialogButton`.

---

## Near-Term (1.3.x)

- **Layout & Composite Widgets**
  - Proportional sizing on initial realize/map for `gcl::multiPaned` (`-proportions`).
  - Save/restore layout state helpers for `multiPaned` (serialize/deserialize divider positions).
  - Additional composite widgets following the `gcl::widget_command` dispatch pattern.
  - Companion `GtkGestureZoom` (`addZoomController`) for pinch-to-zoom and optional `gcl::poppler` module for in-memory PDF page rendering.
- **GTK 4.18–4.24 Alignment & Deprecation Cleanup**
  - Ensure `gtk_init()` is always invoked before any `gdk_display_get_default()` / `gdk_display_open()` calls (stricter upstream initialization requirement).
  - Migrate any remaining `GtkTreeView` / `GtkIconView` / `GtkComboBox` / `GtkCellRenderer` helpers and demos to `GtkListView`, `GtkColumnView`, `GtkGridView`, and `GtkDropDown`.
  - Audit and phase out deprecated `GtkShortcutsWindow` usage in favor of modern shortcuts dialogs.
  - Audit `src/Gtk4Tcl_Pixbuf.tcl` and `src/gtk4tcl_pixbuf_helper.c` for deprecated `gdk_texture_new_for_pixbuf()` usage (GTK 4.20+), preferring `GdkTexture` / `GdkPaintable` directly for `GtkPicture` and `GtkImage`.
  - Respect system reduced-motion settings and avoid deprecated `gtk_render_*` / `gtk_style_context_save()` patterns in custom widgets.
- **Testing & CI**
  - Expand headless `--self-test` coverage across composite and core widgets.
  - Add automated validation of `gtk4tcl.spec` against registered `options(*)` and `commands(*)` tables.
- **Documentation**
  - Add Yelp/Project Mallard user documentation (`help/C/`) synchronized with project reference docs.
  - Keep `NEWS.md`, `ROADMAP.md`, and `Gtk4Tcl_Dashboard.tcl` demos aligned with every new widget.

---

## Long-Term (2.0 / GTK 5 Readiness)

- **GTK 5 Preparation**
  - Complete removal of legacy cell-renderer (`GtkCellRenderer`, `GtkTreeView`, `GtkComboBox`) and themed-rendering (`gtk_render_*`) API bindings ahead of GTK 5.
  - Focus rendering and platform integration on Wayland-first modern backends (as X11 and Broadway are deprecated in GTK 4 ahead of GTK 5) and Vulkan/NGL renderers (legacy GL renderer removed).
  - Track upstream `GdkColorState` / HDR color management, `gtk_snapshot_set_snap` fractional scaling pixel snapping, and AccessKit accessibility backends.
  - Evaluate optional `libglycin-gtk4` integration for safe, asynchronous, sandboxed image loading directly into `GdkTexture` (modern formats including AVIF, HEIF, JXL, WebP, SVG).
  - Compile C FFI helpers with `-Werror=deprecated-declarations` against newer GTK 4 releases to catch removals early.
- **Tcl 9.0 / 9.1 First-Class Support**
  - Audit remaining C FFI helpers for 64-bit `Tcl_Size` (replacing `int` lengths/indices in `Tcl_ListObjLength`, `Tcl_GetStringFromObj`, etc.) with a `TCL_SIZE_MAX` compatibility shim for dual Tcl 8.6 / 9.x builds.
  - Ensure `Tcl_InitStubs(interp, "8.5-10", 0)` is used consistently for cross-version stubs compatibility.
  - Verify all Tcl modules assume UTF-8 `source` encoding by default, avoid removed legacy APIs (`::tcl_precision`, `case`, `trace variable`/`vdelete`/`vinfo`, `binary` encoding alias), and handle strict I/O encoding errors.
  - Take advantage of modern Tcl 9.0/9.1 features where appropriate: native zipfs single-file packaging, `epoll()`/`kqueue()` scalable event loops, `lmap`/`lseq`/`lfilter`, Unicode normalization (`unicode`), and high-resolution monotonic timers (`timer`).
- **Tooling & Developer Experience**
  - Richer introspection and live property editing in the Gtk4Tcl Dashboard.
  - Expanded GL/Cairo/Pango integration examples and performance profiling benchmarks.
