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

## Example

```tcl
set src [gcl::sourceView -showLineNumbers 1]
$src loadLanguage "tcl"
$src set "set x 1"
```
