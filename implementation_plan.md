# Gtk4Tcl Graphics & Layout Stabilization Plan (v1.2.0 Update)

Finalizing advanced canvas geometries, game-loop mechanics, and cross-platform OpenGL stability.

## Phase 13: OpenGL & Grid Systems ✅
- [x] **OpenGL Pipeline Hardening**:
    - [x] Resolved segmentation faults in `glArea` by enforcing explicit pointer resolution in FFI callbacks.
    - [x] Restored `glteapot_demo.tcl` and `glcube_demo.tcl` functionality.
    - [x] Implemented `glwalkingman_demo.tcl` to demonstrate hierarchical matrix modeling.
- [x] **Advanced View Widgets**:
    - [x] Implemented `gcl::gridView` high-level wrapper in `src/Gtk4Tcl_List.tcl`.
    - [x] Added support for `GtkGridView` properties (`-maxColumns`, `-minColumns`, `-enableRubberband`).
- [x] **FFI Precision**:
    - [x] Expanded `gcl::lint` to verify modern widget options against the latest C-FFI mappings.

## Phase 14: Canvas Engine Expansion & Interactivity ✅
- [x] **B-Spline Geometry**:
    - [x] Implemented native `bspline` item type for `gcl::canvas` using uniform cubic B-Spline algorithms.
    - [x] Added `canvas_bspline_demo.tcl` with interactive control point manipulation.
- [x] **High-Fidelity Interaction**:
    - [x] Integrated `EventControllerKey` support for real-time keyboard handling in games.
    - [x] Enhanced `pong.tcl` with CPU mode, timer, mouse wheel support, and refined aesthetics.
- [x] **Game Logic & Stabilization**:
    - [x] Finalized `reversi_demo.tcl` with robust hit-testing and state management.
- [x] **Complex Path Geometry**:
    - [x] Implemented `path` item type for complex SVG-like drawing (MoveTo, LineTo, CurveTo).
    - [x] Added support for path-closing logic and hit-testing on arbitrary shapes.
    - [x] Developed `asteroids.tcl` and `breakout.tcl` to demonstrate high-speed canvas interaction.

## Phase 15: Memory & Lifecycle Audit ✅
- [x] **OpenGL Resource Management**:
    - [x] Audited `glteapot_demo.tcl` for memory leaks in `floatArray` and matrix FFI calls.
    - [x] Ensured OpenGL shaders and buffers are correctly released on widget destruction.
- [x] **FFI Cleanup**:
    - [x] Audited `malloc` and `free` usage across `src/Gtk4Tcl_Core.tcl` and `src/Gtk4Tcl_GL.tcl`.
    - [x] Standardized the "tick" callback mechanism across canvas and GL widgets to prevent timer leaks.

## Phase 16: Gemini Integration Attempt & Removal ✅
- [x] **gcl::keyFile Module**:
    - [x] Implemented `src/Gtk4Tcl_KeyFile.tcl` for native `.ini` file read/write support.
    - [x] Extended `Gtk4Tcl_Widgets.tcl` with `write`, `save`, and `get comment` commands.
    - [x] Registered `keyFile` in the central widget command dispatcher.
- [x] **gcl::dropDown Enhancement**:
    - [x] Added `get` as a standard alias for `get_selected_string` on `dropDown` widgets.
    - [x] Updated `Gtk4Tcl_Config.tcl` command manifest accordingly.
- [x] **Gemini Integration (Removed)**:
    - [x] Implemented `src/Gtk4Tcl_Gemini.tcl` module (Proposition/Object dual-text input, background curl execution, markdown rendering).
    - [x] Implemented `demos/samples/Gemini-Gtk4Notebook.tcl` application shell.
    - [x] Resolved widget option, `apply` syntax, and brace-balance issues during development.
    - [x] **Decision**: Integration removed from framework. `Gtk4Tcl_Gemini.tcl`, `Gemini-Gtk4Notebook.tcl`, and the `gcl::Gemini` auto-load stub in `Gtk4Tcl_Core.tcl` have been deleted.

## Phase 17: VTE Terminal Integration ✅
- [x] **Native Terminal Support**:
    - [x] Implemented `src/Gtk4Tcl_Terminal.tcl` module using the `libvte-2.91-gtk4` library.
    - [x] Implemented `gtk_ffi::terminal_spawn` in `src/tcl_gtk_ffi.c` to handle asynchronous shell process initialization.
    - [x] Integrated terminal stubs into `Gtk4Tcl_Core.tcl` (loader) and `Gtk4Tcl_Config.tcl` (properties/commands).
- [x] **Framework Integration**:
    - [x] Updated `Makefile` to include VTE headers and link-time dependencies.
    - [x] Added `terminal` widget, options, and commands to the documentation generator.
    - [x] Resolved namespace conflicts between `switch` widget and Tcl `switch` command.
- [x] **Demonstration & Verification**:
    - [x] Developed `demos/widgets/terminal_demo.tcl` supporting interactive shells (Bash, Midnight Commander).

## Phase 18: Documentation Gap Fill & Widget Hardening ✅
- [x] **Canvas & Custom Subcommands**:
    - [x] Implemented native item scaling (`scale` subcommand) inside the canvas engine.
    - [x] Documented missing subcommands (`itemConfigure`, `itemCget`, `addTag`, `dTag`, `getTags`, `scale`, `group`, `dndTarget`, `dndSource`) in the Central Option and Command Configuration manifest.
- [x] **Widget Property & Alias Expansion**:
    - [x] Added `-request` option to `canvas` widget for simplified width/height request management.
    - [x] Added `-position` alias to `centerBox` mapping to baseline position.
    - [x] Added `-picked` alias to `emojiChooser` mapping to the emoji selected signal.
    - [x] Added `-spacing` option to `grid` to set both row and column spacing simultaneously.
    - [x] Added `-buttons` alias to `headerBar` mapping to standard control buttons visibility.
    - [x] Upgraded `infoBar` message type to enum mapping (`-messageType`, `-type` alias) to accept Tcl values (`info`, `warning`, etc.).
    - [x] Added `-peek` and `-icon` aliases to `passwordEntry` for peek button visibility.
    - [x] Added `-pages` alias to `printOperation` for total print pages.
    - [x] Added `-mode` and `-enabled` aliases to `searchBar` for search visibility.
    - [x] Added `-changed` alias to `selectionModel` for selection callback binding.
    - [x] Documented `-cursorBlink` option on `terminal` and pruned obsolete options.

## Phase 19: API Stub Generation & AI Integration ✅
- [x] **Dynamic API Autocomplete Stubs**:
    - [x] Implemented [scripts/generate_stubs.tcl](file:///home/wjgiddings/Gtk4Tcl/scripts/generate_stubs.tcl) for runtime introspection of procedures, FFI commands, and variables.
    - [x] Implemented typesafe metadata mappings including option datatypes (`bool`, `int`, `double`, `string`, `script`, `enum`, `list`).
    - [x] Embedded rich natural-language descriptions, boundary ranges, and callback substitutions (e.g. `%W`, `%v`, `%d`) directly in the stubs.
    - [x] Resolved thread context loops with an explicit `exit 0` boundary to ensure lightning-fast non-blocking execution.
- [x] **AI-Assisted Development Integration**:
    - [x] Created [docs/ai_assisted_development.md](file:///home/wjgiddings/Gtk4Tcl/docs/ai_assisted_development.md) playbook on seeding contexts inside modern LLMs (Gemini, Claude) and editor rules.
    - [x] Registered and generated [docs/ai.html](file:///home/wjgiddings/Gtk4Tcl/docs/ai.html) inside [scripts/generate_docs.tcl](file:///home/wjgiddings/Gtk4Tcl/scripts/generate_docs.tcl).
- [x] **Build System Packaging**:
    - [x] Fully automated stub extraction within `make`, `make stubs`, and `make clean`.
    - [x] Packaged [Gtk4Tcl_Stubs.tcl](file:///home/wjgiddings/Gtk4Tcl/Gtk4Tcl_Stubs.tcl) inside the standard install paths, tarballs, and the official [Gtk4Tcl-1.1.0.deb](file:///home/wjgiddings/Gtk4Tcl/Gtk4Tcl-1.1.0.deb) release.

## Current Status
- **Status**: **Phase 19 Complete - Typesafe Autocomplete Stubs & AI Playbook Finalized**
- **Build**: Gtk4Tcl 1.1.0 (Stable Release)
- **Primary Feature**: Dynamic description-enriched API stubs and AI context-seeding framework.

## Roadmap
1. **Dashboard Refinement**: Integrate the terminal demo and arcade suite into the main Dashboard.
2. **Standard Release**: Finalize release documentation for major distribution channels.

