# Gtk4Tcl Project TODO

## Critical Issues

- [x] **Fix `glteapot_demo.tcl` (Regression)**: Demo is currently not working.
- [x] **GTK4 Titlebar Decoration Regression**
    - **Problem**: On modern GTK4 environments using Client-Side Decorations (CSD), `GtkWindow` often renders a blank titlebar (no text, no buttons) when created without an explicit `GtkHeaderBar`. Setting the `title` property via `g_object_set` or `gtk_window_set_title` is sometimes ignored by the decoration engine unless a `HeaderBar` is present.
    - **Current Workaround**: Manually create a `gcl::headerBar` and set it as the window's `-headerBar`.
    - **Proposed Solution**: Implement an optional but default-on automatic HeaderBar management in the `window` constructor that doesn't "smash" custom layouts but ensures basic window controls are always present.

## Widgets & Features

- [x] Complete `GtkDropDown` implementation.
- [x] Implement `GtkCenterBox`.
- [x] Implement `GtkGridView`.
- [x] Stabilize `GtkGLArea` across different driver/EGL configurations.
- [x] **Implement `gcl::label -angle` (Label Rotation Support)**: Add `-angle` configuration option to `gcl::label` using GTK4 CSS transforms (`transform: rotate(...)`) to replace removed GTK3 `gtk_label_set_angle`. See `docs/feature_request_label_angle.md`.
- [x] **Implement `gcl::text -smartQuotes` (Typographic Quotes Support)**: Add `-smartQuotes`, `-smartQuoteStyle`, and `-smartQuotesWrapSelection` configuration options to `gcl::text` to enable automatic typographic curly quotes, contractions, and selection wrapping. See `docs/feature_request_smart_quotes.md`.
- [ ] **Implement `gcl::fontButton` and `gcl::fontDialogButton` `-language` & `-features` Options**: Add script/locale filtering (`-language`) and OpenType layout features (`-features` / `-fontFeatures`) to Gtk4Tcl font chooser/dialog widgets to support multilingual translation workbench previews. See `docs/feature_request_font_button_languages_and_features.md`.

## Tooling & Documentation

- [x] Finalize `pkgIndex.tcl` generation script.
- [x] Complete the `gcl::lint` tool for widget option verification.
- [x] Implement the `gcl::clipboard` and `gcl::selection` APIs (System-wide copy/paste & real-time on-screen highlight monitoring).
- [x] Expand the CSS parser to handle nested rules better.
- [x] Add more complex 3D demos (e.g., textures, lighting).
