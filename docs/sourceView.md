# gcl::sourceView

A powerful multi-line text editor widget that extends `gcl::text` with support for syntax highlighting, line numbers, and code indentation. It is a wrapper for the `GtkSourceView` library.

## Syntax

```tcl
gcl::sourceView ?options?
```

## Options

The `sourceView` widget supports all options of the `gcl::text` widget, plus the following:

| Option | Type | Description |
| :--- | :--- | :--- |
| `-showLineNumbers` | boolean | Whether to display line numbers in the left margin. |
| `-highlightCurrentLine` | boolean | Whether to highlight the line containing the cursor. |
| `-autoIndent` | boolean | Whether to automatically indent new lines. |
| `-indentWidth` | integer | The number of spaces to use for indentation. |
| `-tabWidth` | integer | The width of a tab character in spaces. |

## Commands

In addition to standard `gcl::text` commands, the following are supported:

### loadLanguage *name*

Loads the syntax highlighting definition for the specified language name (e.g., "tcl", "c", "python"). Returns 1 on success, 0 otherwise.

### fold enable

Enables the code folding engine on the `sourceView` widget. This initializes three distinct left-gutter columns:
1. **Line Numbers Column**: Displays 1-based line numbers.
2. **Bookmarks Column**: Displays visual bookmarks (`emblem-favorite-symbolic`) and breakpoints (`media-record-symbolic`).
3. **Fold Column**: Displays interactive `-` (`list-remove-symbolic`) and `+` (`list-add-symbolic`) indicators for code blocks (e.g. `{` brace blocks `}`).

### mark add *line* *category* ?*icon_name*?

Adds a source mark (such as a bookmark or breakpoint) at the specified 0-based line index.
- `line`: 0-based line index.
- `category`: Category string (e.g., `"bookmark"`, `"breakpoint"`).
- `icon_name`: Optional icon theme name (e.g. `"emblem-favorite-symbolic"`, `"media-record-symbolic"`).

### mark remove *line* *category*

Removes any mark of the given category from the specified 0-based line index.

### mark toggle *line* *category* ?*icon_name*?

Toggles a mark of category on or off at the given line index.

### mark has *line* *category*

Returns `1` if the specified line has a mark of category, or `0` otherwise.

## Gutter Layout Architecture

When code folding is enabled, the editor margin is split into **three distinct columns**:

| Column | Position | Renderer | Purpose | Interaction |
| :--- | :--- | :--- | :--- | :--- |
| **1. Line Numbers** | Far Left | `GclGutterRenderer` | Displays line numbers | Visual indicator |
| **2. Bookmarks** | Middle | `GclMarksGutterRenderer` | Displays bookmarks & breakpoints | Click to toggle bookmark |
| **3. Fold Indicators** | Right | `GclFoldGutterRenderer` | Displays block `-`/`+` fold icons | Click to expand/collapse code block |

## Example

```tcl
set src [gcl::sourceView -showLineNumbers 1]
$src loadLanguage "tcl"
$src fold enable

# Add text
$src set "proc hello {} {\n  puts \"Hello World\"\n}"

# Add a bookmark on line index 1 (line 2)
$src mark add 1 "bookmark" "emblem-favorite-symbolic"
```

---

## Colour Schemes

`gcl::sourceView` uses the **GtkSourceView Style Scheme** system for syntax highlighting colours.  A scheme is an XML file that maps logical style names (e.g. `def:keyword`, `def:string`) to foreground/background colours, weight, and decoration.

### Built-in Schemes

The following schemes are available on a standard system without any extra files:

| ID | Name | Variant |
| :--- | :--- | :--- |
| `Adwaita` | Adwaita | light |
| `Adwaita-dark` | Adwaita Dark | dark |
| `classic` | Classic | light |
| `classic-dark` | Classic Dark | dark |
| `cobalt` | Cobalt | dark |
| `cobalt-light` | Cobalt Light | light |
| `kate` | Kate | light |
| `kate-dark` | Kate Dark | dark |
| `oblivion` | Oblivion | dark |
| `solarized-dark` | Solarized Dark | dark |
| `solarized-light` | Solarized Light | light |
| `tango` | Tango | light |
| `Yaru` | Yaru | light |
| `Yaru-dark` | Yaru Dark | dark |

Apply any built-in scheme with `loadScheme`:

```tcl
$src loadScheme "oblivion"
$src loadScheme "solarized-dark"
```

---

### Creating a Custom Scheme

A scheme is an XML file.  Save it anywhere on disk then register its containing **directory** with the style-scheme manager before calling `loadScheme`.

#### Step 1 — Register the Directory

```tcl
# Tell GtkSourceView where to look for extra scheme files
set sm [gtk_ffi::call gtk_source_style_scheme_manager_get_default pointer]
gtk_ffi::call gtk_source_style_scheme_manager_append_search_path \
    void pointer $sm string "/path/to/my/schemes"
```

Or, if you want to register relative to your script:

```tcl
set scheme_dir [file normalize [file join [file dirname [info script]] schemes]]
set sm [gtk_ffi::call gtk_source_style_scheme_manager_get_default pointer]
gtk_ffi::call gtk_source_style_scheme_manager_append_search_path \
    void pointer $sm string $scheme_dir
```

#### Step 2 — Load It

```tcl
# The id must match the id= attribute in the XML file
$src loadScheme "midnight-tcl"
```

---

### Scheme XML Reference

A scheme file has the following top-level structure:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<style-scheme id="my-scheme" _name="My Scheme" version="1.0">
  <author>Your Name</author>
  <_description>Short description of the scheme</_description>

  <metadata>
    <!-- "light" or "dark" — used by adaptive themes -->
    <property name="variant">dark</property>
  </metadata>

  <!-- Named colour aliases (reusable in <style> elements) -->
  <color name="myred"   value="#ff7b72"/>
  <color name="mybg"    value="#0d1117"/>

  <!-- Style mappings -->
  <style name="text"           foreground="myred" background="mybg"/>
  <style name="def:keyword"    foreground="myred" bold="true"/>
  <style name="def:string"     foreground="#7ee787"/>
  ...
</style-scheme>
```

#### `<style>` Attributes

| Attribute | Values | Meaning |
| :--- | :--- | :--- |
| `name` | string | Style ID (see table below) |
| `foreground` | colour name / `#rrggbb` | Text colour |
| `background` | colour name / `#rrggbb` | Background fill |
| `bold` | `"true"` / `"false"` | Bold weight |
| `italic` | `"true"` / `"false"` | Italic style |
| `underline` | `"none"`, `"single"`, `"double"`, `"low"`, `"error"` | Underline style |
| `underline-color` | colour name / `#rrggbb` | Colour of the underline |
| `strikethrough` | `"true"` / `"false"` | Strike-through |
| `scale` | float (e.g. `"1.5"`) | Relative font size multiplier |
| `use-style` | style ID | Inherit all attributes from another style |

#### Core Style Names

| Name | Description |
| :--- | :--- |
| `text` | Default editor text and background |
| `selection` | Selected text |
| `cursor` | Insertion cursor colour |
| `line-numbers` | Gutter line-number text/background |
| `current-line` | Highlight of the active line |
| `current-line-number` | Active line's gutter entry |
| `bracket-match` | Matching bracket pair |
| `bracket-mismatch` | Mismatched bracket |
| `right-margin` | Right-margin column indicator |
| `search-match` | Highlighted search results |
| `draw-spaces` | Visible space/tab indicator glyphs |
| `background-pattern` | Grid / background pattern |
| `snippet-focus` | Snippet tab-stop highlight |

#### Common `def:` Language-Neutral Styles

| Name | Used for |
| :--- | :--- |
| `def:comment` | Single-line and block comments |
| `def:string` | String literals |
| `def:keyword` | Language keywords |
| `def:statement` | Statements / control flow |
| `def:constant` | Named constants |
| `def:number` | Numeric literals |
| `def:floating-point` | Floating point literals |
| `def:boolean` | Boolean literals |
| `def:identifier` | Identifiers / variable names |
| `def:type` | Type names |
| `def:preprocessor` | Preprocessor directives |
| `def:special-char` | Escape sequences, special characters |
| `def:error` | Syntax errors |
| `def:warning` | Warnings |
| `def:note` | Notes / annotations |
| `def:net-address` | URLs and network addresses |

---

### Sample Scheme — "Midnight (Tcl)"

A complete example scheme is provided at `demos/assets/schemes/midnight-tcl.xml`.  It implements a cool-dark palette inspired by GitHub's dark theme.

```tcl
# Load the bundled sample scheme
set sm [gtk_ffi::call gtk_source_style_scheme_manager_get_default pointer]
set scheme_dir [file normalize [file join [file dirname [info script]] \
    demos/assets/schemes]]
gtk_ffi::call gtk_source_style_scheme_manager_append_search_path \
    void pointer $sm string $scheme_dir

$src loadScheme "midnight-tcl"
```

Key palette choices in `midnight-tcl.xml`:

| Role | Colour |
| :--- | :--- |
| Background | `#0d1117` (near-black) |
| Default text | `#c9d1d9` (soft white) |
| Comments | `#8b949e` (grey, italic) |
| Keywords | `#ff7b72` (coral red, bold) |
| Strings | `#7ee787` (mint green) |
| Identifiers / variables | `#79c0ff` (sky blue) |
| Constants / numbers | `#e3b341` (amber) |
| Types | `#d2a8ff` (lavender) |
| Cursor | `#58a6ff` (vivid blue) |

