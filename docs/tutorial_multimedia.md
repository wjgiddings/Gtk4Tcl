# Multimedia & 3D Graphics Tutorial

Gtk4Tcl provides powerful tools for integrating high-performance graphics and multimedia into your Tcl applications. This tutorial covers video playback, hardware-accelerated 3D rendering with OpenGL, and the built-in 3D math library.

## 1. Video and Audio Playback

Gtk4Tcl uses the native `GtkVideo` and `GtkMediaStream` systems powered by GStreamer.

### Basic Video Player
```tcl
# Create an autoplaying video widget
set vid [gcl::video -autoplay 1 -loop 1]
$vid configure -file "assets/intro_video.mp4"

# Controls
$vid play
$vid pause
$vid seek 5000000 ;# Seek to 5 seconds (in microseconds)
```

### Audio Playback
For background music or sound effects, use `gcl::audio`:
```tcl
set aud [gcl::audio -file "assets/background.mp3" -autoplay 1]
```

---

## 2. 3D Graphics with GtkGLArea

The `gcl::glArea` widget provides a dedicated OpenGL rendering context.

### Minimal Setup
```tcl
set gla [gcl::glArea -onRender on_render -hasDepthBuffer 1]

proc on_render {context} {
    # 1. Initialize context if needed
    gcl::glClearColor 0.1 0.1 0.2 1.0
    gcl::glClear 0x4100 ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT
    
    # 2. Draw your geometry here...
    
    return 1 ;# Return 1 to indicate rendering was handled
}
```

### Context Management
*   **make_current**: Ensure the GL context is active on the current thread.
*   **queue_render**: Request a redraw of the widget.
*   **get_error**: Check for GL initialization or compilation errors.

---

## 3. High-Performance 3D Math

Gtk4Tcl includes a high-speed Tcl-based 3D math library for managing vectors, matrices, and quaternions.

### Vectors and Matrices
```tcl
# Create a perspective projection matrix
set projection [gcl::math::perspective 45.0 [expr {640.0/480.0}] 0.1 100.0]

# Create a camera (View) matrix
set view [gcl::math::lookAt {0 0 5} {0 0 0} {0 1 0}]

# Multiply matrices
set mvp [gcl::math::mat4_mult $projection $view]
```

### Transformations
```tcl
set model [gcl::math::mat4_identity]
set model [gcl::math::mat4_rotate $model 45.0 {0 1 0}]
set model [gcl::math::mat4_translate $model {1 0 0}]
```

---

## 4. Shaders and Buffers (FFI Integration)

For advanced usage, you can interact directly with the GL state using the FFI bridge.

```tcl
# Example: Creating a Vertex Buffer Object (VBO)
set vertices { -0.5 -0.5 0.0  0.5 -0.5 0.0  0.0 0.5 0.0 }
set vbo [gcl::glGenBuffers 1]
gcl::glBindBuffer 0x8892 $vbo ;# GL_ARRAY_BUFFER
gcl::glBufferData 0x8892 $vertices 0x88E4 ;# GL_STATIC_DRAW
```

## 5. Optimization: Shared Memory Visualizers

For high-frequency UI updates (e.g., audio oscilloscopes), avoid disk I/O by using `/dev/shm`:

1.  Generate an SVG or Bitmap in Tcl.
2.  Write it to a file in `/dev/shm/`.
3.  Point your `gcl::image` or `gcl::picture` to that file.

This technique allows for 60fps+ updates with minimal overhead.
