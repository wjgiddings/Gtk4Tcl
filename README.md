# Gtk4Tcl

Gtk4Tcl is a Tcl extension that provides a Gcl-style interface for GTK4 using FFI (Foreign Function Interface).

## Features
- Robust GTK4 bindings via `libffi`.
- Gcl-compatible command syntax.
- Pango markup support in text widgets (with automatic tag mapping).
- Modern WebKitGTK 6.0 (`webView`) integration: two-way JS-Tcl messaging, synchronous and asynchronous script evaluation, alpha transparency, Web Inspector, custom URI schemes (`app://`), and console interception.
- High-level composite widgets including `gcl::multiPaned` (N-way resizable panes) and `gcl::preferencesDialog`.
- Dynamic property and signal management.
- **Interactive Demo Dashboard** for exploring the widget suite.
- **Diagnostics & Debugging Subsystem** (`Gtk4Tcl::Debug` package) for safe pointer validation, GObject introspection, and dynamic FFI call tracing.

## Building
To build the extension, run:
```bash
make
```

## Usage
Add the package directory to your `TCLLIBPATH` or install it to your Tcl library directory.
```tcl
package require Gtk4Tcl
gcl::window -title "Hello Gtk4Tcl" -width 400 -height 300
gcl::mainLoop
```

## Demos
Check the `demos/` directory for examples. You can also launch the interactive dashboard to browse all available demos:
```bash
./Gtk4Tcl_Dashboard.tcl
```

## Important Note: Window Positioning
GTK4 does not natively support direct window positioning (e.g., `-x`, `-y`, `-geometry`, or `center`) on modern backends like Wayland. To use these features, you must force the X11 backend by setting the environment variable:

```bash
export GDK_BACKEND=x11
```
