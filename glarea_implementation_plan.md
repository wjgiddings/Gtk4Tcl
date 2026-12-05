# Goal Description

The goal is to design an implementation plan for enhancing the `gcl::glArea` widget (which maps to GTK4's `GtkGLArea`). Based on the architectural findings from the Tcl3D demos and an inspection of the `~/Gtk4Tcl` codebase, this plan outlines how to bring performant, event-driven OpenGL rendering to Tcl scripts using GTK4, `gtk_ffi`, and a robust approach to wrapping OpenGL functions.

## Proposed Architecture for `gcl::glArea`

Drawing from the event-driven `Togl` architecture in Tcl3D, the `gcl::glArea` widget already exposes GTK4's GL-specific signals (like `-onRender`, `-onResize`, `-onRealize`) as Tcl callbacks. The next step is to improve how Tcl scripts interact with the GL context during those callbacks.

### 1. FFI Memory Bridge (Data Handling)

Tcl3D relied on `tcl3dVector` to avoid passing standard Tcl lists to C functions on every frame. For GTK4 and modern OpenGL, we must implement an efficient raw memory bridge over `gtk_ffi`:

- **Implement `gcl::carray` in pure Tcl:** The `gtk_ffi` extension already provides memory allocation (`gtk_ffi::malloc`) and bulk memory copying (`gtk_ffi::put_data`). We will create a Tcl abstraction `gcl::carray` that uses `binary format` to efficiently convert Tcl lists into byte strings and copies them directly into C memory.
- **Pointer Passing:** Update the Tcl scripts to pass these raw arrays directly to OpenGL functions (like `glBufferData` or `glVertexAttribPointer`) as raw pointers via `gtk_ffi::call`, completely avoiding the overhead of Tcl list conversions during the `-onRender` callback.

### 2. OpenGL API Exposure Strategy

Since GTK4 provides its own OpenGL context and functions are typically loaded via `libepoxy` or the system GL library, we need a robust strategy for wrapping these functions for Tcl. Given that there is currently no defined strategy for this, the plan proposes the following approach using `gtk_ffi`:

- **Dynamic Binding via `gtk_ffi::call`:** The `gtk_ffi::call` implementation inherently falls back to `dlsym(RTLD_DEFAULT)`, meaning it can natively resolve and invoke standard functions from loaded libraries like `libGL.so` or `libepoxy.so` without needing GObject Introspection metadata. Instead of generating hundreds of static C wrappers (like Tcl3D does via SWIG), we will define Tcl procs that wrap `gtk_ffi::call` to invoke these OpenGL functions directly.
- **Core Profile Functions:** We will begin by exposing the modern OpenGL core profile functions necessary for shader-based rendering:
  - Context management: Not strictly needed as GTK4 handles `make_current`.
  - Shader management: `glCreateShader`, `glShaderSource`, `glCompileShader`, `glAttachShader`, `glLinkProgram`, `glUseProgram`.
  - Buffer management: `glGenBuffers`, `glBindBuffer`, `glBufferData`, `glGenVertexArrays`, `glBindVertexArray`.
  - Drawing: `glDrawArrays`, `glDrawElements`, `glClear`, `glClearColor`.
- **Tcl Namespace:** These functions will be placed in a dedicated namespace (e.g., `gcl::gl::*`) so they can be easily called inside the `-onRender` and `-onRealize` callbacks.

## Verification Plan

### Automated Tests
- Create a test script in `~/Gtk4Tcl/demos/graphics/` that instantiates a `gcl::glArea`.
- Verify that a `gcl::carray` (or `gtk_ffi` allocated memory block) can be allocated, populated, and its pointer retrieved.
- Ensure no segmentation faults occur during repeated `-onRender` events.

### Manual Verification
- Update or create a "Hello Triangle" demo script (`glarea_demo.tcl`) in Tcl using `gcl::glArea` and modern OpenGL (shaders + VBOs) to ensure full pipeline functionality and that the colors and geometry render correctly.
