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

## Phase 20: Enchant Spellchecker Integration & Context Menu Features ✅
- [x] **Enchant FFI Extensions**:
    - [x] Implemented `spell_ignore_word` wrapper mapping to `enchant_dict_add_to_session`.
    - [x] Implemented custom PWL dictionary loading via `spell_load_pwl`.
- [x] **State & Highlighting Guard**:
    - [x] Defined non-rendering `ignored-spelling` tag in `GtkTextDoc_Tags.tcl`.
    - [x] Modified highlighting routine to skip words marked with `ignored-spelling` tag.
- [x] **GMenu & Action Model Integration**:
    - [x] Built dynamically updated context menu supporting `Replace All`, `Add to Dictionary`, `Ignore`, and `Ignore All`.
    - [x] Formatted language selections to user-friendly human-readable labels (e.g. `English - Great Britain`) preventing GMenu underscores from registering as mnemonics.
    - [x] Tied simple actions (`AddToDict`, `IgnoreSpelling`, `IgnoreAllSpelling`, `SelectPWL`, `ChangeLanguage`) to view-scoped triggers.

## Phase 21: GtkSourceView Native Features & Integration ✅
- [x] **Native Minimap (`GtkSourceMap`)**:
    - [x] Wrap native `GtkSourceMap` widget in Gtk4Tcl FFI.
    - [x] Integrate native minimap into `GtkTextDoc` to replace the manual `font-size: 5px` GtkTextView implementation, adding a drag-scrollable viewport overlay.
- [x] **Native Search & Highlight (`GtkSourceSearchContext` / `GtkSourceSearchSettings`)**:
    - [x] Wrap `GtkSourceSearchContext` and `GtkSourceSearchSettings` in Gtk4Tcl FFI.
    - [x] Integrate background-thread regex, whole-word, and case-sensitive searching into `GtkTextDoc`, avoiding manual loops and UI thread freezes.
- [x] **Visual Whitespace Rendering (`GtkSourceSpaceDrawer`)**:
    - [x] Wrap `GtkSourceSpaceDrawer` and register option keys in `Gtk4Tcl_Config.tcl`.
    - [x] Add options to render space, tab, newline, and trailing whitespace symbols.
- [x] **Interactive Hover Popovers (`GtkSourceHover`)**:
    - [x] Wrap `GtkSourceHoverProvider` and hover context controllers in Gtk4Tcl FFI.
    - [x] Support popovers on hover for API documentation, grammar diagnostics, or footnotes.
- [x] **Dropdown Autocompletion (`GtkSourceCompletion`)**:
    - [x] Wrap `GtkSourceCompletion` and completion provider callbacks.
    - [x] Implement completion popovers for words, snippets, or AI suggestions.
- [x] **Code Snippets (`GtkSourceSnippet`)**:
    - [x] Add support for `GtkSourceSnippet` objects and snippet manager integrations.
    - [x] Support template expansions with tab-stops and placeholder edits.
- [x] **Smart Punctuation & Auto-Close Pairs**:
    - [x] Add `-autoClosePairs` option to `sourceView` to auto-pair `()`, `[]`, `{}`, `""`, and `''`.
    - [x] Implement smart quote detection to handle contractions/possessives (avoiding auto-pairing when typed after a word character).
    - [x] Support overwrite/skip-over for closing marks and matching backspace deletes.
- [x] **Custom Gutter Renderers (`GtkSourceGutterRenderer`)**:
    - [x] Expose `gcl::gutterRendererPixbuf` and `gcl::gutterRendererText` constructors via Gtk4Tcl FFI.
    - [x] Add `gutter ?left|right? insert|remove|reorder ?renderer? ?priority?` subcommand to `sourceView` and `sourceMap`.
    - [x] Support icon display via `-iconName`, padding/alignment, and per-line `query-data` callbacks (`-onQueryData`).
    - [x] Support text/markup via `gutterRendererText` with `-text` / `-markup` options and `query-data` callbacks.
- [x] **Encoding Detection (`GtkSourceFileLoader` & `GtkSourceFileSaver`)**:
    - [x] Wrap native file loader and saver systems.
    - [x] Support automatic character encoding detection and line ending normalization (LF vs. CRLF).
    - [x] Resolved dispatcher command-routing bypass bugs and memory safety issues with GError structure reading via pointer offset peeking and g_strdup.

## Phase 22: Managed Tree & List Model Enhancements ✅
- [x] **Arbitrary Nesting Depth**:
    - [x] Refactored `gcl::managedTree` path resolution (`_mt_expander`, `_mt_add`) to support paths of arbitrary nesting depth, removing flat 2-level limitations.
- [x] **Precise Insertions**:
    - [x] Integrated `-before` and `-after` options into `$tree add` to insert root sections or sub-points precisely adjacent to existing nodes.
    - [x] Implemented recursive sibling index shifting and path propagation.
- [x] **Serialization & Deserialization**:
    - [x] Added `get` subcommand to export the tree structure as a nested dictionary of paths, data, and child lists.
    - [x] Added `load` subcommand to dynamically reconstruct the tree from serialized nested dictionary values.
- [x] **Dynamic View Column Generation**:
    - [x] Added automated column expansion to `$tree load` to dynamically create and bind new columns to the attached `columnView` matching the loaded data field width.
- [x] **Node Reordering & Movement**:
    - [x] Added `move` subcommand to reorder nodes manually.
    - [x] Supports `-before`, `-after`, and `-under` destination placement with automatic path adjustment to handle shifts in parent/sibling indices post-removal.
- [x] **Drag-and-Drop Row Reordering**:
    - [x] Implemented `$tree dndRow $cellWidget $listRow` to easily attach drag sources and drop targets to row cells.
    - [x] Includes cell recycling prevention guards and idle-callback task scheduling to prevent GTK signal reentrancy.

## Phase 23: Tree Model Consolidation & Simplification ✅
- [x] **Constructor Renaming & Deprecation**:
    - [x] Rename `gcl::managedTree` constructor to `gcl::tree` (verify that no internal or global namespace conflicts arise).
    - [x] Internalize `gcl::treeListModel` to hide direct GTK FFI primitives, establishing `gcl::tree` as the canonical hierarchical model API.
    - [x] Retain `gcl::managedTree` as a deprecated alias for backwards compatibility.
- [x] **Unified Model API**:
    - [x] Consolidate Tcl command interfaces for both flat (`listStore`) and hierarchical (`tree`) models using standard methods (`get`, `set`, `count`, `insert`, `remove`).
- [x] **State Consolidation**:
    - [x] Unify virtual data storage into a centralized FFI model registry to eliminate duplicate shadow arrays.
- [x] **Incremental FFI Splicing**:
    - [x] Implement C-level splice functions in `tcl_gtk_ffi.c` to allow in-place GListModel modification, eliminating full-stack model rebuilds on single edits.

## Phase 24: Tcl-Native Documentation Pipeline (gcl-doc) ✅
- [x] **Parser Engine Implementation (`gcl-doc.tcl`)**: Developed a native dual-pass parser indexing Tcl procs and C FFI command registrations (`Tcl_CreateObjCommand`) into a unified AST.
- [x] **Tailwind CSS Web Portal**: Designed a responsive glassmorphic dark-mode reference portal with live interactive search.
- [x] **Inline Call Graphs**: Integrated client-side Mermaid.js library rendering beautiful node call diagrams directly under function references.
- [x] **Makefile Integration**: Successfully integrated `make dev-docs` to replace Doxygen/Graphviz build-time dependencies.
- [x] **Robust Parsing & Hex Brace Support**: Fully corrected lexical brace counting bugs using hex representation escapes and defensive dictionary lookups.

## Phase 25: ColumnView Sync & Lifecycle Stabilization ✅
- [x] **Model & Selection Lifecycle Management**:
    - [x] Resolved GIO segmentation faults in `g_list_model_get_n_items` by keeping GtkSelectionModel and GtkStringList references alive on the Tcl side.
    - [x] Implemented namespaced tracking arrays (`::gcl::cv_selections` and `::gcl::cv_models`) to track active widget-bound models.
    - [x] Implemented `_cleanup_columnview_models` and `_cleanup_columnview_sync` to safely release old models and trace callbacks during option updates or widget destruction.
- [x] **Non-Reentrant Class Styling**:
    - [x] Modified `-classes` / `-cssClasses` widget configuration to update the native `css-classes` GObject property (as `strv`) instead of sequentially appending to it.
    - [x] Prevented layout/styling reentrancy crashes by transitioning `columnview_demo.tcl` from dynamic inline `-style` configuration to declarative `-classes` swapping.

## Phase 26: Native Screenshot Utility (gcl::screenshot)  [x]
- [x] **FFI Screenshot Support**:
    - [x] Wrap native `GtkSnapshot`, `GskRenderNode`, and `GskRenderer` FFI calls to enable widget-to-texture rendering.
    - [x] Expose `gcl::screenshot` procedure inside `src/Gtk4Tcl_Media.tcl` or a new dedicated module.
- [x] **Flexible Output Options**:
    - [x] Implement `-widget` targeting (resolving widget pointer via `gcl::get_ptr`).
    - [x] Implement `-file` saving via GDK's native `gdk_texture_save_to_png`.
    - [x] Implement `-return` modes: `file` (path string), `base64` (in-memory base64 encoded PNG data via temp file read), and `texture` (returning GObject pointer).
- [x] **Refinement Options**:
    - [x] Implement coordinate-based subregion cropping via `-crop {x y width height}` passed to bounds struct.
    - [x] Implement high-resolution scaling support via `-scale <factor>`.
- [x] **Documentation & Integration**:
    - [x] Register options and subcommands in command manifest.
    - [x] Document `gcl::screenshot` command, options, and returns in `docs/` and reference guides.
    - [x] Create interactive screenshot demo (`demos/commands/screenshot_demo.tcl`).

## Phase 27: Dashboard Integration & Deskew Fixes ✅
- [x] **Dashboard Integration & Relocation**:
    - [x] Relocated `pixbuf_demo.tcl` to `demos/widgets/pixbuf_demo.tcl` for dynamic auto-discovery and card placement in the dashboard's default "Widget Demos" tab.
    - [x] Updated relative `auto_path` lookup (`.. ..`) and resource path resolutions (`..`) within the script to resolve package dependencies and sample image assets.
- [x] **Cairo DSL & Deskew Fix**:
    - [x] Fixed a rotation double-conversion bug in the simulated document generator (`draw_document_skew`), passing degrees directly to the DSL `rotate` command instead of manually pre-converting to radians.
    - [x] Verified Hough analysis accuracy and slider reactivity headlessly and interactively.
- [x] **Refined Implementation Improvements**:
    - [x] Refactored `draw_document_skew` to resolve geometry dynamically using `geometry` subcommand and center translation instead of magic numbers.
    - [x] Replaced global `::gcl::cairo_dsl::angle_deg` namespace variable pollution with safe dynamic inline code evaluation using `subst -nocommands`.
    - [x] Upgraded `apply_deskew_correction` to demonstrate actual, file-backed correction (saving the skewed canvas, applying the calculated negative skew angle via Cairo rotation, painting the loaded surface, and clean-up) rather than just redrawing the straight page from scratch.
- [x] **Documentation Updates**:
    - [x] Added dedicated "Interactive Deskew Analysis Workspace" section to `scripts/generate_docs.tcl`.
    - [x] Rebuilt documentation to compile updated `docs/pixbuf_deskew.html` page.

## Phase 28: Pointer Normalization & State Hardening ✅
- [x] **Centralized Normalization Logic**:
    - [x] Implemented `gcl::normalize_ptr` utility in `Gtk4Tcl_Core.tcl` to convert pointers to standard lowercase 16-character hexadecimal representation (`0x0000...`), resolving potential ASLR string mismatches.
    - [x] Updated `gcl::get_ptr` to automatically utilize `gcl::normalize_ptr`.
- [x] **Lookups and Dispatch Normalization**:
    - [x] Modified `signal_callback`, `gesture_click_callback`, and `_gutter_query_data_cb` ingress points to normalize incoming pointers prior to `::gcl::ptr_to_cmd` array checks.
    - [x] Hardened widget command dispatchers (`create_widget_command` and `widget_command`) to store and retrieve using normalized hexadecimal keys.
    - [x] Normalized returned child pointers in notebook, paned, overlay, and centerbox command handlers before command/wrapper lookup.
- [x] **Module Hardening**:
    - [x] Updated `keyFile` and `timer` constructors and clear methods to store and wrap under normalized pointer names.
    - [x] Normalized pointer checks in `recursive_cleanup`, `recursive_delete_cmd`, and `_wrap_pointer`.
    - [x] Updated `GtkBuilder` XML generation (`ctx_get_object_xml` and child iteration) to normalize pointers.
    - [x] Normalized newly generated pointers and updated dispatcher rewrites inside the Cairo drawing routine (`pixbuf_cairo_draw` in `Gtk4Tcl_Pixbuf.tcl`), resolving the `gdk_texture_new_for_pixbuf` FFI segmentation fault.
- [x] **Verification**:
    - [x] Confirmed compatibility with underlying C-FFI layer using 64-bit hexadecimal addresses.
    - [x] Successfully verified and passed all pre-flight lints and CI pre-flight/smoke tests.

## Phase 29: ListView/GridView Data Binding Regression Fix & Verification ✅
- [x] **Pointer Normalization in Bind Pipeline**:
    - [x] Normalized the child pointer returned by `gtk_list_item_get_child` inside `_cv_bind` using `gcl::normalize_ptr`.
    - [x] This resolves the mismatch between raw C integer pointers and Tcl-side normalized hexadecimal string keys, preventing early returns in the cell binding routine.
- [x] **Data Token Evaluation Fix**:
    - [x] Corrected `%v` token mapping inside `_cv_bind` to bind to the actual list value (`$::gcl::v`) instead of the literal variable reference name (`{$::gcl::v}`).
    - [x] This enables proper list extraction/unpacking via `lassign` and `lindex` under the new parameter-safe `eval_callback` framework, restoring data rendering in the Proto-Indo-European Roots Dictionary Browser and Gallery views.
- [x] **Verification**:
    - [x] Confirmed zero console errors or warnings under execution, and verified full compatibility against all CI tests.

## Current Status
- **Status**: **Phase 29 Completed Successfully**
- **Build**: Gtk4Tcl 1.2.4-release
- **Primary Feature**: Full Pointer Normalization across the framework, child-pointer lookup normalization in signal bindings, corrected dynamic token evaluation for ListView/GridView `%v` list assignments, dashboard integration, asynchronous file loaders, native GtkSourceView Completion/Hover/Snippet FFI support, Tcl-Native Documentation, ColumnView Sync/Lifecycle Stabilization, Unified Tree API, and fully updated documentation suite.

## Roadmap
1. **Standard Release**: Finalize release documentation for major distribution channels and build stable package.
2. **Framework Hardening & Safety Suggestions**:
    - **Pointer Normalization** ✅: Centralized pointer formatting into a dedicated `normalize_ptr` procedure (converting to a standardized lowercase 16-character hexadecimal string) to avoid ASLR integer overflows and mismatching hex/decimal pointer lookup keys.
    - **C-Side Widget Destruction** ✅: Automatically bind to GtkWidget's `destroy` signal during widget creation to proactively clean up Tcl commands and namespaced array variables when objects are freed on the C side, preventing memory leaks and registry pollution.
    - **GObject Ownership & Ref-Counting** ✅: Enforced explicit ownership of GObjects by calling `g_object_ref_sink` on creation. Implemented `gtk_ffi::weak_ref` to bind Tcl-side teardown to C-side finalization, preventing use-after-free conditions on unparented widget destruction.
    - **Safe Callback Parameter Evaluation** ✅: Replaced string-interpolation-based `uplevel #0 $final_script` callback invocations with parameter-safe `eval_callback` dynamic token binding to eliminate command injection risks and formatting errors.
    - **Asynchronous Execution Patterns** ✅: Implemented automatic duration monitoring for callbacks via `callback_warn_threshold` to print block warnings to `stderr` and added asynchronous guidelines to the developer documentation.






