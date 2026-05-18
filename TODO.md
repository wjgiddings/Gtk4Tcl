# Gtk4Tcl Development TODO

## v1.1.1 Stability & Canvas Fixes (IN PROGRESS)
- [x] Corrected signal return value support in C-FFI bridge for pointer types.
- [x] Synchronized widget metadata (ptr_to_type) during command creation.
- [x] Fixed dashboard 'exit' shadow to correctly destroy demo windows.
- [x] Upgraded 'attach' command to support GtkEventController types (DnD).
- [x] Resolved Cairo rendering order for oval canvas items.
- [x] Stabilize Canvas Drag and Drop (Persistent Block).
- [x] Fix yellow oval creation in canvas DnD demo.

## OpenGL Pipeline Stabilization (COMPLETED)

## Phase 1: OpenGL & Multimedia Hardening (Stage 7) - COMPLETED & STABILIZED
*   **[RESOLVED]** Fixed `glDrawElements` (EBO) crash via explicit `libGL` loading and refreshed state binding.
*   **[COMPLETED]** Implement a robust 3D math library (lookAt, perspective, normalMatrix).
*   **[COMPLETED]** Modern GL demo template (`glstage7_final_demo.tcl`) validated as stable.

## 0.9.0 Beta Hardening (COMPLETED)
- [x] Resolve `gcl::builder` object extraction naming mismatch.
- [x] Conduct systemic typo audit in `Gtk4Tcl_Widgets.tcl` (`ptrarent`, `ptros`, etc.).
- [x] Fix `parent` command variable shadowing bug.
- [x] Clean up all `DEBUG:` console noise from C and Tcl cores.
- [x] Expand `gcl::lint` with modern widget mocks.

## Phase 3: Core API & FFI Stability (COMPLETED)
*   [x] Audit and namespacing of all `GL_` and `GTK_` constants in `gcl::const`.
*   [x] Implement `gcl::signalTrace` and `gcl::errorMonitor` for callback debugging.
*   [x] Expand `gtk_ffi::memset` and `peek` with `int64` support for large pointers/offsets.
*   [x] Add `gtk_ffi::version` for detailed bridge/runtime inspection.
*   [x] Final ABI audit of `gtk4tcl.so` symbols (Minimal export set verified).

## Phase 5: Modular Restructuring (Post-Beta) [COMPLETED]
- [x] Extract 3D Math into `Gtk4Tcl_GL.tcl`.
- [x] Implement stub-based Ghost Dispatcher for GL.
- [x] Decouple Multimedia (`video`, `audio`) into extension.
- [x] Decouple WebView into extension.
- [x] Extract `sourceView` and generalize Ghost Dispatcher.

## Phase 6: Stability & Polish (0.9.x) [COMPLETED]
- [x] Performance Benchmarking (FFI overhead verified).
- [x] Packaging Audit (Makefile/Install synchronized).
- [x] HTML API Documentation generation (Verified).
- [x] Address Beta community feedback (Modularity robustness).

## Phase 7: Advanced Text & Positioning API (COMPLETED)
- [x] Tag API Parity (clear, get, multi-apply/remove).
- [x] Intelligent Positioning (selectionStart, wordEnd, etc.).
- [x] Index Normalization (text index command).
- [x] Descriptive Documentation Generation.

## Phase 8: Path to 1.0 (Stable Release) [IN PROGRESS]
- [x] CI/CD automated testing (GitHub Actions).
- [x] GtkColumnView high-level sorting helpers.
- [x] Multi-window GL/Web stress tests.
- [x] Final 1.0 ABI Audit.
- [x] Fixed Ghost Dispatcher modular loading conflict.
- [x] Stabilized GL constant export for realized widgets.

---
*Last updated: 2026-05-13 12:09*
