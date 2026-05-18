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

## Tooling & Documentation

- [x] Finalize `pkgIndex.tcl` generation script.
- [x] Complete the `gcl::lint` tool for widget option verification.
- [x] Implement the `gcl::clipboard` and `gcl::selection` APIs (System-wide copy/paste & real-time on-screen highlight monitoring).
- [x] Expand the CSS parser to handle nested rules better.
- [x] Add more complex 3D demos (e.g., textures, lighting).
