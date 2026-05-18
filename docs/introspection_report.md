# Gtk4Tcl Introspection & Runtime Reflection Report

Gtk4Tcl features a powerful, lightweight, and self-documenting introspection system that enables developers to query widget schemas, options, subcommands, and descriptions directly from the Tcl interpreter or an interactive REPL. 

This report details the architectural design, syntactic dual-routing mechanism, metadata structure, and query capabilities of this reflection subsystem.

---

## 1. Core Architecture & Metadata Engine

The introspection engine relies on a central metadata registry implemented in [Gtk4Tcl_Config.tcl](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Config.tcl). Metadata is organized into three primary global arrays under the `::gcl` namespace:

### A. Widget Descriptions (`descriptions`)
Used to map widget types and global commands to human-readable explanations.
```tcl
array set descriptions {
    global,init "Initializes the GTK4 library and FFI bridge..."
    colorDialog "A high-level dialog for picking colors..."
    universal,add "Adds a child widget to this container..."
}
```

### B. Command Registers (`commands`)
Used to register the valid subcommands for each widget type, alongside `universal` commands shared by all widgets.
```tcl
set commands(universal) {configure cget show hide destroy pointer type class parent ...}
set commands(entry) {insert clear get}
set commands(window) {close maximize unmaximize fullscreen unfullscreen minimize ...}
```

### C. Option Mappings (`options`)
Used to map widget options to their type, default values, signals, or custom handlers.
```tcl
set options(window) { 
    -title {special window_title string} 
    -width {property default-width int} 
    -onDestroy {signal close-request {pointer} bool} 
}
```

---

## 2. Syntactic Dual-Routing Mechanism

Every widget constructor in Gtk4Tcl (e.g., `gcl::button`, `gcl::window`, etc.) uses a dual-routing syntax entry point. 

When a constructor is called, it inspects its arguments. If the first argument does **not** start with a hyphen (`-`), the constructor intercepts the call, treats it as a metadata query, and redirects it to the central `gcl::introspect` engine instead of instantiating a GTK4 C widget.

### Example Entry Point:
```tcl
proc button {args} {
    # If positional arguments are passed without a leading hyphen, route to introspection
    if {[llength $args] > 0 && ![string match "-*" [lindex $args 0]]} { 
        return [introspect button {*}$args] 
    }
    
    # Otherwise, proceed to instantiate widget
    set ptr [gtk_ffi::call gtk_button_new_with_label pointer string ""]
    ...
}
```

---

## 3. The Introspection Dispatcher (`gcl::introspect`)

The dispatcher procedure is located in [Gtk4Tcl_Core.tcl](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Core.tcl#L1325-L1340):

```tcl
proc introspect {type args} {
    variable commands; variable options; variable descriptions; variable subCommands
    set sub [lindex $args 0]
    
    # Query subcommands
    if {$sub eq "commands"} { 
        set res $commands(universal)
        if {[info exists commands($type)]} { 
            return [lsort -unique [concat $res $commands($type)]] 
        }
        return [lsort -unique $res] 
    }
    
    # Query configuration options
    if {$sub eq "options"} { 
        if {[info exists options($type)]} { 
            return [lsort [dict keys $options($type)]] 
        }
        return {} 
    }
    
    # Query documentation text
    if {$sub eq "description"} { 
        if {[info exists descriptions($type)]} { 
            return $descriptions($type) 
        }
        return "No description available for $type." 
    }
    
    # Query sub-element capabilities (e.g. text tag options)
    if {[info exists subCommands($type,$sub)]} {
        set sub_sub [lindex $args 1]
        if {$sub_sub eq "cmds"} { return $subCommands($type,$sub) }
        if {$sub_sub eq "options"} {
            set type_map [dict create tag textTag mark textMark]
            if {[dict exists $type_map $sub]} { 
                set target [dict get $type_map $sub]
                return [lsort [dict keys $options($target)]] 
            }
        }
    }
    error "Unknown command or option: $args"
}
```

---

## 4. Developer API Examples

This introspection system can be queried interactively in a Tcl shell.

### Querying Options:
```tcl
% gcl::button options
-accessibleDescription -accessibleLabel -canFocus -canTarget -cssClasses ... -styleClass -tooltipMarkup -tooltipText -valign -vexpand -visible -widthRequest
```

### Querying Subcommands:
```tcl
% gcl::button commands
add add_css_class cget child clicked configure destroy export getItem hide options parent pointer remove_css_class show tick type
```

### Querying Human-Readable Documentation:
```tcl
% gcl::colorDialog description
A high-level dialog for picking colors, supporting various color spaces and alpha transparency.
```

### Querying Available Widgets and Global Utilities:
*   `gcl::widgets`: Returns a list of all widget constructors.
*   `gcl::commands`: Returns a list of all implemented global operations.

---

## 5. Architectural Benefits
1.  **Zero Overhead**: Metadata is stored statically in Tcl arrays, requiring no FFI calls or dynamic GTK inspections for queries, making introspection lightning-fast.
2.  **No Instantiation Required**: A developer can query the capabilities of a widget type without needing an active X11/Wayland display backend or allocating memory.
3.  **High-Fidelity Tooling**: The `gcl::lint` command uses this exact same option schema to validate live user code scripts and flag FFI mismatches prior to execution.
