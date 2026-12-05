# Feature Request: Implement `-angle` Option for `gcl::label`

**Project:** Gtk4Tcl  
**Component:** `gcl::label` (`src/Gtk4Tcl_Config.tcl`, `src/Gtk4Tcl_Core.tcl`)  
**Type:** Feature Request / API Compatibility  
**Status:** Implemented  

---

## 1. Summary

In legacy Gnocl (GTK 2/3), `gnocl::label` supported an `-angle` option (e.g. `-angle 90`) to rotate the label text. This is commonly used in desktop user interfaces for vertical tab titles, sidebar docking toggle strips, and table/grid headers.

In Gtk4Tcl, invoking:
```tcl
set lbl [gcl::label -text "DICTIONARY" -angle 90]
```
triggers an unrecognized option warning:
```
Warning: Unrecognized option '-angle' for widget type 'label'. Ignoring to prevent smearing.
```
and opens a warning dialog (`gcl::show_warning`), ignoring the rotation parameter.

This feature request specifies the implementation of native `-angle` support on `gcl::label` widgets.

---

## 2. Background & Problem Statement

### Trigger Context
During the port of the CONZE authoring environment to GTK4 (`editor_widget.tcl`, Line 76), a vertical button strip is constructed:
```tcl
set dictStrip [gcl::button -tooltip "Toggle Dictionaries" -valign fill]
set dictStripLbl [gcl::label -text "DICTIONARY" -angle 90]
$dictStrip configure -child $dictStripLbl -onClicked [list [self] toggleDictionary]
```

### GTK 4 Architectural Changes
* In GTK 2 and GTK 3, `GtkLabel` provided `gtk_label_set_angle(GtkLabel*, double angle)` and an `angle` GObject property.
* In GTK 4, `gtk_label_set_angle()` and the `angle` property were removed upstream from `GtkLabel`.
* In GTK 4, widget transformations (rotation, scaling, translation) are accomplished via CSS transforms (`transform: rotate(...)`) and snapshot render nodes.

To retain Tcl script compatibility with Gnocl without requiring developers to write raw CSS rules, Gtk4Tcl should map the `-angle` option internally to GTK4 CSS transformations.

---

## 3. Proposed API Specification

### Constructor
```tcl
set lbl [gcl::label -text "Text" -angle 90]
```

### Dynamic Configuration
```tcl
# Rotate by degree angle
$lbl configure -angle 270

# Restore normal horizontal rendering
$lbl configure -angle 0
```

### Introspection (`cget`)
```tcl
set deg [$lbl cget -angle]
# Returns active numeric angle (e.g. 90, 270, 0)
```

### Value Semantics
* Value: Float or integer representing clockwise rotation in degrees.
* Values `0` or `""`: Resets the transformation to standard layout (`transform: none;`).

---

## 4. Implementation Steps in Gtk4Tcl

### Step 1: Register Option in `src/Gtk4Tcl_Config.tcl`
Add `-angle` to `options(label)`:
```tcl
set options(label) {
    ...
    -xalign {property xalign float}
    -yalign {property yalign float}
    -markup {special label_markup string}
    -angle  {special label_angle float}
}
```

Add introspection description:
```tcl
label,-angle "Specifies the clockwise rotation angle of the label in degrees."
```

### Step 2: Handle Configuration in `src/Gtk4Tcl_Core.tcl`
In `proc configure_widget` under the `mode eq "special"` block:
```tcl
} elseif {$opt eq "-angle" && $type eq "label"} {
    set ::gcl::label_angle($ptr) $val
    if {$val eq "" || $val == 0} {
        gcl::apply_css $ptr "label { transform: none; }"
    } else {
        gcl::apply_css $ptr "label { transform: rotate(${val}deg); transform-origin: center center; }"
    }
```

### Step 3: Handle Introspection in `src/Gtk4Tcl_Core.tcl`
In `proc cget_widget`:
```tcl
if {$opt eq "-angle" && $type eq "label"} {
    return [expr {[info exists ::gcl::label_angle($ptr)] ? $::gcl::label_angle($ptr) : 0}]
}
```

### Step 4: Geometry & Container Layout Considerations
* Because CSS rotation transforms visual rendering at the snapshot stage, container size negotiation may retain the unrotated bounds unless size constraints (`-widthRequest`, `-heightRequest`, `-valign`, `-halign`) are set appropriately by the container or script.
* The synthesized CSS transform should coexist cleanly with any user-supplied `-style` rules on the widget.

---

## 5. Temporary Workaround

Until this feature is integrated into Gtk4Tcl, client code can achieve text rotation directly via the `-style` option:

```tcl
set dictStripLbl [gcl::label -text "DICTIONARY" -style "label { transform: rotate(90deg); }"]
```

---

## 6. Acceptance Criteria

* `gcl::label -angle <deg>` executes without generating unrecognized option warnings.
* Label displays rotated clockwise by the requested degree value (0°, 90°, 180°, 270°).
* Dynamic reconfiguration via `$lbl configure -angle <deg>` immediately updates the orientation.
* `$lbl cget -angle` accurately returns the set angle.
* Setting `-angle 0` clears the transformation and restores standard horizontal rendering.
