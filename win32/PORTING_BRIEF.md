# Gtk4Tcl Windows Porting Brief (`windows-port`)

- **Repository / Workspace:** `/home/wjgiddings/Gtk4Tcl-Win`
- **Branch:** `windows-port` (branched from `main` at `v1.2.4`, commit `239304e`)
- **Target Platform:** 64-bit Microsoft Windows (`x86_64`, LLP64 ABI)

---

## 1. Agreed Decisions

1. **Build & CI Toolchain:** GitHub Actions `windows-latest` + `msys2/setup-msys2@v2` (`UCRT64`) + Inno Setup (`iscc`). No local Linux cross-compilation.
2. **Scope for v1 (Core Only):**
   - **Included:** GTK4 core widgets, Canvas/Cairo, SVG (`librsvg`), Pango, OpenGL (`glArea` via `libepoxy`), `GtkTable`, `GtkSourceView5` + custom C gutters (`gutter.c`), Spellchecking (`libspelling`), Printing (`GtkPrintOperation`), KeyFile, Drag & Drop, Pixbuf C filters, Themes, and the Dashboard.
   - **Omitted for v1:** `gcl::webView` (WebKitGTK 6.0 not available on Windows), `gcl::terminal` (VTE is Unix-PTY-only), and GStreamer multimedia (`video`, `audio`, `waveform`, `filmStrip`, `webcam` — which uses `v4l2src`/`/dev/video*`). Any invoked omitted widget/module must fail gracefully with a clear `"not supported on Windows"` message rather than crashing or blocking compilation.
3. **USB Offline Packaging:** Produce both:
   - `Gtk4Tcl-1.2.4-win64-setup.exe` — Per-user Inno Setup installer (`%LOCALAPPDATA%\Gtk4Tcl`, no Admin rights required, Start Menu shortcuts + uninstaller).
   - `Gtk4Tcl-1.2.4-win64-portable.zip` — Self-contained portable archive runnable directly from a USB drive.
   - Both bundle Tcl, GTK4 + transitive UCRT64 DLLs, `gschemas.compiled`, Adwaita/hicolor icons, GDK-Pixbuf loaders + `loaders.cache`, `gspawn-win64-helper.exe` / `gspawn-win64-helper-console.exe`, GtkSourceView language/style specs, licenses, and a small `-mwindows` console-free GUI launcher `.exe`.
4. **Isolation Rule:** Quarantine all Windows-specific files inside `win32/` (`Makefile.win`, `platform_win.c`, `platform_win.h`, `launcher.c`, `bundle.sh`, `gtk4tcl.iss`) and `.github/workflows/windows-build.yml`. Keep the Linux `Makefile`, `.github/workflows/ci.yml`, and Linux `#ifndef _WIN32` codepaths intact so Linux builds and memory behavior remain unaffected.

---

## 2. Technical Checklist

### C Bridge (`src/tcl_gtk_ffi.c`, `src/gtk4tcl_pixbuf_helper.c`, `src/gtk-table.h`, `src/gutter.c`)
- **Dynamic Loader & Symbol Cache (`src/tcl_gtk_ffi.c`):**
  - Replace POSIX `dlopen`/`dlsym`/`RTLD_DEFAULT` on Windows with `GModule` (`g_module_open`/`g_module_symbol`) or `LoadLibraryW`/`GetProcAddress`.
  - Maintain a loaded-module registry (Windows PE/COFF DLLs have no `RTLD_GLOBAL` / `RTLD_DEFAULT` and `GetProcAddress` does not search transitive dependencies). Pre-register `gtk4tcl.dll` itself (via `GetModuleHandleEx`) and core GTK4 stack DLLs: `libgtk-4-1.dll`, `libglib-2.0-0.dll`, `libgobject-2.0-0.dll`, `libgio-2.0-0.dll`, `libpango-1.0-0.dll`, `libpangocairo-1.0-0.dll`, `libgdk_pixbuf-2.0-0.dll`, `libcairo-2.dll`, `libgraphene-1.0-0.dll`, `librsvg-2-2.dll`, plus any DLL loaded via `gtk_ffi::dlopen`.
  - Add a `GHashTable` symbol-name → function-pointer cache for fast `gtk_ffi::call` dispatch.
- **Fix LLP64 (`sizeof(long) == 4`) vs LP64 (`sizeof(long) == 8`) ABI Bug:**
  - Zero-initialize return buffer `rc` with `calloc(1, 64)` instead of `malloc(64)`.
  - Handle `long` and `ulong` separately from `TYPE_POINTER` in `GetInternalType()` / `GtkFfi_CallObjCmd()` (`*(long*)rc`, `*(unsigned long*)rc`) so 4-byte `long` returns do not read 4 bytes of stack/heap garbage via `*(void**)rc`.
  - Add explicit 64-bit FFI types (`gtype`, `size`, `ssize`) and update ~25 Tcl call sites currently using `long`/`ulong` for `GType`, `gsize`/`gssize`, and `GLsizeiptr` (`Gtk4Tcl_Canvas.tcl`, `Gtk4Tcl_Core.tcl`, `Gtk4Tcl_GL.tcl`, `Gtk4Tcl_Widgets.tcl`, `Gtk4Tcl_Web.tcl`).
- **Decouple X11 & VTE:**
  - Guard `<X11/Xlib.h>`, `GtkFfi_IgnoreXErrors`, and `XSetErrorHandler` with `#if !defined(_WIN32) && defined(HAVE_X11)`.
  - Guard `<vte/vte.h>` and `vte_terminal_spawn_async` in `GtkFfi_TerminalSpawnObjCmd` with `#ifdef HAVE_VTE`.
- **OpenGL via `libepoxy`:**
  - Switch `<GL/gl.h>` + `-lGL` (`glUniform1f`, `glUniformMatrix4fv`) to `<epoxy/gl.h>` + `-lepoxy` (`opengl32.dll` only exports GL 1.1).
  - Replace the C99 VLA `float mat[16 * count];` with `g_new(float, 16 * count)` / `g_free()`.
- **DLL Exports & Tcl Stubs:**
  - Replace GCC-only `__attribute__((visibility("default")))` and missing exports with a portable macro (`G_MODULE_EXPORT` / `__declspec(dllexport)` / `EXTERN`) across `tcl_gtk_ffi.c` (`Gtk4tcl_Init`), `gtk4tcl_pixbuf_helper.c`, `gtk-table.h`, and `gutter.c`.
  - Compile with `-DUSE_TCL_STUBS` and link `tclstub`.
- **Win32 Event Loop:**
  - Verify GLib + Tcl Win32 message pumping (`GtkFfi_MainLoopProc` / `GlibTimerProc`) so Tcl `after` timers and socket/fileevents wake promptly without waiting on user input.

### Tcl Modules (`src/*.tcl`, `pkgIndex.tcl`)
- **Shared Library Resolution:**
  - Use `[info sharedlibextension]` for `gtk4tcl` and `libgclgutter` in `pkgIndex.tcl`, `src/Gtk4Tcl.tcl`, `src/Gtk4Tcl_Source.tcl`, and `src/Gtk4Tcl_Lint.tcl`.
  - Add a central `gcl::load_native_lib` helper mapping logical names (`gtksourceview`, `epoxy`, `spelling`, `rsvg`, etc.) to platform-specific `.so` / MSYS2 `.dll` filenames across `Gtk4Tcl_Core.tcl`, `Gtk4Tcl_GL.tcl`, `Gtk4Tcl_Spelling.tcl`, `Gtk4Tcl_Widgets.tcl`, etc.
- **Win32 Window Move & Cursor Position:**
  - Add Win32 `HWND` equivalents (`gdk_win32_surface_get_handle` + `SetWindowPos` / `GetCursorPos` in `user32.dll` or `win32/platform_win.c`) for `x11_move` (`src/Gtk4Tcl_Core.tcl:3057`) and `_x11_get_cursor_position` (`src/Gtk4Tcl_Widgets.tcl:2240`).
- **Temp Paths & Environment:**
  - Replace hardcoded `/tmp/gcl_*_cache` in `src/Gtk4Tcl_Pixbuf.tcl` and `src/Gtk4Tcl_Vector.tcl` with cross-platform temp resolution (`$::env(TEMP)` / `file tempdir`).
  - Handle Windows memory reporting gracefully in `src/Gtk4Tcl_Profile.tcl` (`/proc/self/statm` absent on Windows).
  - Guard `webView`, `terminal`, and GStreamer modules cleanly when disabled/unavailable on Windows.
- **Tcl Version Check:**
  - Verify whether MSYS2 UCRT64 provides Tcl 9.0 or Tcl 8.6 on `windows-latest`; if Tcl 8.6 only, build Tcl 9.0 in the workflow (or verify 8.6/9.0 compatibility).

---

## 3. Verification Plan
1. Confirm Linux build and tests remain unbroken (`make clean && make && make ci`).
2. Push `windows-port` to GitHub and trigger `.github/workflows/windows-build.yml`.
3. Verify Windows smoke tests pass on `windows-latest` (`package require Gtk4Tcl`, widget/canvas/sourceview/GL checks).
4. Download `Gtk4Tcl-1.2.4-win64-setup.exe` and `Gtk4Tcl-1.2.4-win64-portable.zip` from the workflow artifacts, copy to USB, and test on the Windows laptop.
