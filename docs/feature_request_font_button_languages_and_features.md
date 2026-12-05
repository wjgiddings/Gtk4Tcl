# Feature Request: Implement `-language` and `-features` for Font Selection (`gcl::fontButton` / `gcl::fontDialogButton`)

**Project:** Gtk4Tcl  
**Component:** `gcl::fontButton`, `gcl::fontDialogButton`, `gcl::fontDialog` (`src/Gtk4Tcl_Config.tcl`, `src/Gtk4Tcl_Widgets.tcl`, `src/Gtk4Tcl_Core.tcl`)  
**Reference:** [GTK 4 GtkFontDialogButton](https://docs.gtk.org/gtk4/class.FontDialogButton.html), [GTK 4 GtkFontDialog](https://docs.gtk.org/gtk4/class.FontDialog.html), [GTK 4 GtkFontChooser](https://docs.gtk.org/gtk4/iface.FontChooser.html)  
**Type:** Feature Request / API Enhancement  
**Status:** Completed / Implemented  

---

## 1. Summary

In multilingual authoring and scholarly text workbench applications (such as Conze for CJK, Sanskrit/IAST, Tibetan, and Pali text translation), font selection must filter and preview glyphs according to language scripts and OpenType layout features (such as ligatures, small caps, oldstyle figures, and localized forms).

Currently in Gtk4Tcl:
1. `gcl::fontButton` (wrapping `GtkFontButton` / `GtkFontChooser`) only exposes `-title` in `options(fontButton)`. It lacks exposed bindings for `-font`, `-language`, and OpenType font features (`-features` / `-fontFeatures`).
2. GTK 4 introduced `GtkFontDialog` and `GtkFontDialogButton` as the modern asynchronous replacement for `GtkFontButton`. `GtkFontDialog` natively supports:
   - `language` (`GtkFontDialog:language`): A `PangoLanguage` determining script-specific sample text, font coverage, and font shaping preview.
   - `font-features` (`GtkFontDialogButton:font-features`): OpenType layout feature strings (e.g., `dlig 1`, `smcp 1`, `locl 1`).

This feature request specifies the addition of `-language` and `-features` configuration and query options in Gtk4Tcl for font picker widgets.

---

## 2. Background & Problem Statement

### Use Case: Conze Translator Workbench Preferences
In multilingual editing environments:
- **Source Text (SL)**: Classical Chinese / Buddhist Sanskrit requiring CJK or Devanagari script sample preview and appropriate localized font listings (e.g. `zh-cn`, `zh-hant`, `sa`, `bo`).
- **Target Text (TL)**: Scholarly English translations requiring diacritics, OpenType typographic features, and localized quotes (e.g. `en-gb`, `en-us`).

When configuring font selection:
```tcl
set fb [gcl::fontButton -title "Select Source Font" -font "Noto Sans CJK HK 13" -language "zh-cn"]
```
or with modern `fontDialogButton`:
```tcl
set fnd [gcl::fontDialog -title "Select Source Font" -language "zh-cn"]
set fdb [gcl::fontDialogButton -dialog $fnd -font "Noto Sans CJK HK 13"]
```
Without exposed `-language` and `-features` options in Gtk4Tcl, the font chooser dialog defaults to the operating system's global locale (e.g. `en_GB`), preventing script-sensitive font filtering and previewing non-Latin scripts accurately.

---

## 3. Proposed API Specification

### 3.1 `gcl::fontButton` (GtkFontButton / GtkFontChooser Interface)

#### Constructor & Configure Options
- **`-font` / `-fontName`**: (string) Full Pango font description string (e.g. `"Noto Sans CJK HK 13"`, `"Gentium Book Plus 12"`).
- **`-language`**: (string) BCP-47 / POSIX language tag (e.g. `"zh-cn"`, `"zh-hant"`, `"sa"`, `"bo"`, `"en-gb"`).
  - Internally converts string via `pango_language_from_string(lang)` and invokes `gtk_font_chooser_set_language(GTK_FONT_CHOOSER(ptr), lang_ptr)`.
  - Supports `cget -language` via `gtk_font_chooser_get_language(GTK_FONT_CHOOSER(ptr))`.
- **`-features` / `-fontFeatures`**: (string) OpenType feature tag string (e.g. `"liga 1, dlig 1, smcp 1"`).
  - Configures font feature settings for typographic previews.
- **`-useFont`**: (bool) Use the chosen font to render the button label.
- **`-useSize`**: (bool) Use the chosen font size to render the button label.

#### Commands
- **`$btn get`**: Returns the selected font description string (equivalent to `cget -font`).
- **`$btn set <fontString>`**: Sets the active font description.

```tcl
# Example usage:
set fb [gcl::fontButton \
    -title "Select Canonical Source Font" \
    -font "Noto Serif CJK SC 11" \
    -language "zh-cn" \
    -useFont 1 \
    -useSize 1 \
    -onFontSet {
        puts "Selected font: [%W get]"
    }]

# Query language:
puts "Language: [$fb cget -language]"

# Update language dynamically:
$fb configure -language "sa"
```

---

### 3.2 Modern `gcl::fontDialog` & `gcl::fontDialogButton`

In GTK 4.10+, `GtkFontDialog` and `GtkFontDialogButton` represent the canonical dialog architecture.

#### `gcl::fontDialog` Options:
- **`-title`**: (string) Window title for font dialog.
- **`-modal`**: (bool) Whether dialog is modal.
- **`-language`**: (string) `PangoLanguage` filter and preview language.
- **`-filter`**: (pointer/filter) Custom font filter callback or object.

#### `gcl::fontDialogButton` Options:
- **`-dialog`**: (`gcl::fontDialog` command or pointer) Associated dialog controller.
- **`-font` / `-fontDesc`**: (string or `PangoFontDescription` pointer) Current font description.
- **`-fontFeatures` / `-features`**: (string) OpenType layout feature specification.
- **`-useFont`**: (bool) Whether to use chosen font to render button label.
- **`-useSize`**: (bool) Whether to use chosen font size to render button label.

```tcl
# Modern GTK 4.10+ usage:
set fnd [gcl::fontDialog -title "Source Font" -language "zh-cn"]
set fdb [gcl::fontDialogButton -dialog $fnd -font "Noto Sans CJK HK 13" -features "kern 1"]

# Dynamically update language or features:
$fnd configure -language "bo"
$fdb configure -features "liga 1, calt 1"
```

---

## 4. Implementation Details in Gtk4Tcl

### 4.1 `src/Gtk4Tcl_Config.tcl`
Register option definitions:
```tcl
# In options(fontButton):
set options(fontButton) {
    -title        {property title string}
    -font         {property font string}
    -fontName     {property font string}
    -language     {special fontbutton_language string}
    -features     {special fontbutton_features string}
    -useFont      {property use-font bool}
    -useSize      {property use-size bool}
    -modal        {property modal bool}
    -onFontSet    {signal font-set {}}
}

# In options(fontDialog):
set options(fontDialog) {
    -title        {property title string}
    -modal        {property modal bool}
    -language     {special fontdialog_language string}
}

# In options(fontDialogButton):
set options(fontDialogButton) {
    -dialog       {property dialog object}
    -fontDesc     {property font-desc pointer}
    -fontFeatures {property font-features string}
    -useFont      {property use-font bool}
    -useSize      {property use-size bool}
}
```

### 4.2 `src/Gtk4Tcl_Core.tcl` / `src/Gtk4Tcl_Widgets.tcl`
In `configure_widget` / `cget_widget`:
```tcl
# For GtkFontChooser / GtkFontButton:
if {$opt eq "-language"} {
    set langPtr [gtk_ffi::call pango_language_from_string pointer string $val]
    gtk_ffi::call gtk_font_chooser_set_language void pointer $ptr pointer $langPtr
}
```
And in `cget_widget`:
```tcl
if {$opt eq "-language" && $type eq "fontButton"} {
    return [gtk_ffi::call gtk_font_chooser_get_language string pointer $ptr]
}
```

---

## 5. Acceptance Criteria & Test Plan

1. **Option Registration**:
   - `[gcl::fontButton] options` includes `-language` and `-features` (or `-fontFeatures`).
2. **Runtime Configuration**:
   - Creating `gcl::fontButton -font "Noto Sans CJK HK 13" -language "zh-cn"` applies the language filter to the dialog.
   - `$fb cget -language` returns `"zh-cn"`.
   - `$fb configure -language "sa"` correctly switches preview language to Sanskrit.
3. **Integration Verification**:
   - Conze workbench preferences dialog sets `-font` and `-language` matching editor/document SL/TL preferences.
