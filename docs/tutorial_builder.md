# GtkBuilder and UI Serialization Tutorial

Gtk4Tcl provides deep integration with `GtkBuilder`, allowing you to use industry-standard XML UI definitions (created with tools like Cambalache or Glade) while maintaining a clean, Tcl-driven application logic.

## 1. Loading UI Files

The `gcl::builder` command parses GTK XML files and instantiates the defined widgets.

```tcl
# Load a UI file
set objects [gcl::builder -file "main.ui"]

# Get a widget reference by its XML 'id'
set win [dict get $objects "main_window"]
$win show
```

## 2. Exposing IDs as Global Commands

To avoid constantly performing dictionary lookups, use the `-expose` flag. This automatically creates Tcl command aliases matching the XML IDs.

```tcl
gcl::builder -file "layout.ui" -expose

# Now you can use the ID directly as a command
btn_save configure -text "Submit"
entry_name get
```

## 3. Connecting Signals Automatically

If your XML defines signal handlers (e.g., `<signal name="clicked" handler="on_save_clicked"/>`), use the `-connect` flag to automatically link them to Tcl procedures of the same name.

```tcl
proc on_save_clicked {args} {
    puts "Save button was clicked!"
}

gcl::builder -file "layout.ui" -connect
```

## 4. UI Serialization (Live Export)

Gtk4Tcl unique feature is the ability to export a live widget tree back into a GtkBuilder XML file. This is useful for saving dynamically generated layouts or for rapid prototyping.

```tcl
# Create a complex layout in Tcl
set b [gcl::box -orientation vertical]
$b add [gcl::label -text "Dynamic UI"]
$b add [gcl::button -text "Action"]

# Export the whole hierarchy to XML
set xml [gcl::export_xml $b]

# Save to file
set f [open "exported.ui" w]; puts $f $xml; close $f
```

### What gets exported?
*   Widget hierarchy (recursive).
*   All configured properties (margins, spacing, text, etc.).
*   Signal mappings.
*   CSS class assignments.

## 5. Best Practices

1.  **Unique IDs**: Ensure every widget you intend to interact with has a unique `id` in the XML.
2.  **Relative Paths**: Use `gcl::assets` to manage paths to icons and UI files relative to your script.
3.  **Mixing Tcl and XML**: You can load a base layout with `gcl::builder` and then dynamically add custom widgets created in Tcl using the `$container add $widget` command.
