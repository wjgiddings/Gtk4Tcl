# Gtk4Tcl Tutorial: Dynamic Drawing with SVG

In GTK4, creating custom graphics traditionally requires a `GtkDrawingArea` and Cairo C-callbacks. For Tcl developers, Gtk4Tcl provides a more elegant and powerful "SVG Bridge" approach. This allows you to generate vector graphics directly in Tcl and render them with hardware acceleration using the `GtkPicture` widget.

## Why use the SVG Bridge?
1.  **Pure Tcl**: No need for complex Cairo FFI bindings or C-side callbacks.
2.  **Hardware Accelerated**: GTK4 renders SVGs using the GPU via `librsvg`.
3.  **Scalable**: Vector graphics look crisp at any window size.
4.  **Responsive**: High refresh rates (25fps+) are easily achievable for animations.

---

## Basic Example: The Animated Wave

This example creates a simple animated sine wave on a technical grid.

### 1. The Setup
First, create the UI with a `picture` widget inside a black container.

```tcl
set win [gcl::window -title "Drawing Area Tutorial" -width 600 -height 400]
set box [gcl::box -orientation vertical -style "box { background: black; }"]
$win add $box

# GtkPicture is the best widget for SVG rendering
set canvas [gcl::picture -hexpand 1 -vexpand 1]
$box add $canvas
```

### 2. The SVG Generator
Create a procedure to generate the SVG string based on dynamic data.

```tcl
proc generate_svg {width height phase} {
    set points {}
    for {set x 0} {$x <= $width} {incr x 10} {
        # Calculate Y using a sine wave
        set y [expr {($height / 2.0) + (sin(($x + $phase) * 0.05) * 50)}]
        lappend points "$x,$y"
    }
    set polyline [join $points " "]

    return "<?xml version='1.0' encoding='UTF-8'?>
    <svg width='$width' height='$height' viewBox='0 0 $width $height' xmlns='http://www.w3.org/2000/svg'>
        <rect width='100%' height='100%' fill='#111'/>
        <g stroke='#333' stroke-width='1'>
            <line x1='0' y1='50%' x2='100%' y2='50%'/>
        </g>
        <polyline points='$polyline' fill='none' stroke='#00ff00' stroke-width='3' stroke-linejoin='round'/>
    </svg>"
}
```

### 3. The Animation Loop
To prevent GTK from caching the image, we toggle between two temporary files.

```tcl
set phase 0
set toggle 0

proc update_canvas {} {
    global canvas phase toggle
    
    set svg [generate_svg 600 400 $phase]
    set fname [file normalize "canvas_temp_${toggle}.svg"]
    
    # Save to disk
    set f [open $fname w]
    puts $f $svg
    close $f
    
    # Update widget
    $canvas configure -file $fname -keepAspectRatio 0
    
    # Update state
    set phase [expr {$phase + 5}]
    set toggle [expr {!$toggle}]
    
    # Refresh at ~25 FPS
    after 40 update_canvas
}

update_canvas
$win show
gcl::mainLoop
```

---

## Advanced Tips

### Cache Busting
GTK4 is very efficient at caching images by filename. If you only write to `temp.svg`, the widget may never update. Always toggle between two names (`temp_0.svg` and `temp_1.svg`) to force a re-render.

### ViewBox Scaling
Always include a `viewBox` in your SVG header. This allows the `GtkPicture` widget to scale your coordinates to fit the window even if the user resizes it.

### Performance
For extremely high-frequency updates (60fps), consider using a RAM disk (`/dev/shm` on Linux) to store the temporary SVG files, reducing disk I/O latency.

---
*Gtk4Tcl: Bridging Tcl and Modern GTK.*
