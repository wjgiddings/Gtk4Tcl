#!/usr/bin/tclsh
# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# generate_docs.tcl - Documentation generator for Gtk4Tcl
# This script introspects the gcl namespace and creates HTML reference pages.

cd [file normalize [file join [file dirname [info script]] ..]]
source src/Gtk4Tcl.tcl

set out_dir "docs"
file mkdir $out_dir

set cmd_details {
    init {
        syntax "gcl::init"
        args {}
        example "package require Gtk4Tcl\ngcl::init"
        details "Initializes the GTK4 toolkit runtime and establishes the dynamic FFI CIF bridge. This must be invoked before executing any other Gtk4Tcl commands."
    }
    mainLoop {
        syntax "gcl::mainLoop"
        args {}
        example "gcl::mainLoop"
        details "Enters the standard GTK4 event loop. This call blocks the main thread, handling window drawing, user events, and timeouts until all top-level windows are closed."
    }
    widgets {
        syntax "gcl::widgets ?type?"
        args {{"type (optional)" "The name of a widget type to inspect (e.g., button, label)."}}
        example "set all_widgets [gcl::widgets]\nset button_commands [gcl::widgets button]"
        details "Returns a list of all available widget constructor commands, or a list of supported subcommands if a widget type is specified."
    }
    commands {
        syntax "gcl::commands"
        args {}
        example "set all_cmds [gcl::commands]"
        details "Returns a sorted list of all registered utility and widget constructor commands within Gtk4Tcl."
    }
    update {
        syntax "gcl::update"
        args {}
        example "gcl::update"
        details "Processes all pending GTK events once without blocking. Ideal for running background worker traces or smooth animation ticks."
    }
    signalEmit {
        syntax "gcl::signalEmit widget_command signal_name ?args?"
        args {
            {"widget_command" "The command name of the target widget (e.g., ::btn1)."}
            {"signal_name" "The name of the GObject signal to trigger (e.g., clicked)."}
            {"args (optional)" "Parameters that match the GObject signal's native C signature."}
        }
        example "gcl::signalEmit ::btn1 clicked"
        details "Programmatically triggers a native GTK/GObject signal on the specified widget."
    }
    monitors {
        syntax "gcl::monitors ?flag?"
        args {{"-info" "Returns a detailed key-value list for each connected screen instead of just the count."}}
        example "set count [gcl::monitors]\nset info [gcl::monitors -info]"
        details "Returns the number of connected physical monitors, or a detailed list of monitor parameters (geometry, manufacturer, scale, refresh rate)."
    }
    version {
        syntax "gcl::version ?flag?"
        args {
            {"-library" "Returns the Gtk4Tcl library package version."}
            {"-gtk" "Returns the runtime GTK version."}
            {"-backend" "Returns the platform display driver (wayland or x11)."}
            {"-ffi" "Returns the libffi bridge version."}
            {"-all" "Returns all metadata inside an alternate key-value list."}
        }
        example "set backend [gcl::version -backend]"
        details "Inspects and returns version and system configuration metadata for Gtk4Tcl, GDK, Wayland/X11, and libffi."
    }
    clipboard {
        syntax "gcl::clipboard subcommand ?args?"
        args {
            {"set <text>" "Copies the string to the standard system clipboard."}
            {"get" "Synchronously queries and returns plain text from the clipboard."}
            {"clear" "Clears the standard clipboard contents."}
        }
        example "gcl::clipboard set \"Hello\"\nset text [gcl::clipboard get]"
        details "Manipulates and queries the standard system clipboard buffer (typically bound to Ctrl+C/Ctrl+V)."
    }
    selection {
        syntax "gcl::selection subcommand ?args?"
        args {
            {"get" "Reads the currently highlighted selection on screen."}
            {"set <text>" "Manually populates the primary selection text."}
            {"monitor <script>" "Registers a background listener that runs <script> with the selection as an argument whenever highlights change."}
            {"cancel" "Removes the selection monitor."}
        }
        example "gcl::selection monitor {puts \"Highlighted: %v\"}\ngcl::selection cancel"
        details "Accesses, updates, or monitors the primary highlighted text selection buffer (PRIMARY selection across all applications)."
    }
    dialog {
        syntax "gcl::dialog ?options?"
        args {
            {"-title <string>"          "Sets the window title (defaults to Dialog)."}
            {"-text <string>"           "Applies a label with the given text in the dialog body."}
            {"-child <widget>"          "Packs a custom child layout instead of a text label."}
            {"-buttons <list>"          "Flat list of alternating label and responseId values. Defaults to a single OK button (response -5). Buttons are ordered left-to-right."}
            {"-onResponse <script>"     "Callback script invoked when any button is clicked or the dialog is closed. Substitutions: %r (response ID), %W (window), %l (button label)."}
            {"-defaultResponse <int>"   "Response ID of the button activated by the Enter key. Defaults to -5 (OK)."}
            {"-modal <bool>"            "If 1 (default), blocks until the dialog is dismissed and returns the integer response ID. If 0, returns the window command immediately."}
        }
        example "# Simple informational dialog (backward-compatible)\ngcl::dialog -title \"Notice\" -text \"Action successful!\"\n\n# Confirmation dialog with multiple buttons\nset r \[gcl::dialog -title \"Confirm Delete\" \\\\\n    -text \"This cannot be undone.\" \\\\\n    -buttons {\"Cancel\" -6  \"Delete\" -5} \\\\\n    -defaultResponse -6\]\nif {\$r == -5} { file delete \$path }\n\n# Non-modal dialog\nset dlg \[gcl::dialog -title \"Working...\" -text \"Please wait.\" \\\\\n    -buttons {\"Abort\" -2} -modal 0 \\\\\n    -onResponse { puts \"Response: %r\" }\]"
        details "Convenience command that constructs and renders a high-level message dialog. When -modal is 1 (the default), the proc blocks until the dialog is closed and returns the integer response ID. Standard GTK response ID constants are available in the gcl::const namespace (e.g. gcl::const::RESPONSE_OK, gcl::const::RESPONSE_CANCEL)."
    }
    assets {
        syntax "gcl::assets subcommand ?args?"
        args {
            {"add <name> <path>" "Registers a relative named file asset."}
            {"get <name>" "Retrieves the saved asset path."}
            {"path <name>" "Returns the absolute system file URL for the asset."}
        }
        example "gcl::assets add banner \"banner.png\"\nset abs_path [gcl::assets path banner]"
        details "Manages and resolves absolute paths for project media assets (images, fonts, stylesheets, videos)."
    }
    css {
        syntax "gcl::css subcommand ?args?"
        args {
            {"set <widget> -data <css>" "Applies inline CSS styling string to a widget."}
            {"set <widget> -cssFile <path>" "Parses and applies a stylesheet file."}
            {"node <widget>" "Queries GTK's native CSS node identifier for the widget."}
            {"blueprint <widget_type>" "Returns the blueprint layout skeleton."}
        }
        example "gcl::css set ::win1 -data \"window { background: #333; }\""
        details "Integrates and registers custom styling directly to GTK's native CSS style provider engine. Note: In GTK4, this only applies to the root node of the widget."
    }
    apply_global_css {
        syntax "gcl::apply_global_css css_string"
        args {
            {"css_string" "A string containing raw CSS to apply globally."}
        }
        example "gcl::apply_global_css \"notebook.giant-tabs tab label { font-size: 50pt; }\""
        details "Applies CSS styling globally to the entire GTK display. This is essential for styling internal child nodes of complex widgets (like notebook tabs or header bars) where the standard -style option does not cascade in GTK4. <b>Note:</b> This command maintains exactly one global custom CSS provider for your entire application. Calling it a second time will completely unload and replace the previous CSS. If you need multiple styles, combine them into a single string before calling this command."
    }
    registerAction {
        syntax "gcl::registerAction win_cmd name script"
        args {
            {"win_cmd" "The command name of the top-level window widget (e.g. \$win)."}
            {"name" "A short action identifier string (e.g. \"quit\", \"save\"). The action will be addressable as win.<name> inside menus and shortcut specifications."}
            {"script" "A Tcl script body to evaluate when the action is activated. Standard percent substitutions apply."}
        }
        example "set win \[gcl::window -title \"My App\"\]\n\ngcl::registerAction \$win \"new\"  { puts \"Creating a new file...\" }\ngcl::registerAction \$win \"save\" { puts \"Saving...\" }\ngcl::registerAction \$win \"quit\" { gcl::exit }\n\n# Reference actions from menu items\nset file_menu \[gcl::menu -label \"File\"\]\n\$file_menu add \[gcl::menuItem -label \"New\"  -action \"win.new\"\]\n\$file_menu add \[gcl::menuItem -label \"Save\" -action \"win.save\"\]\n\$file_menu add \[gcl::menuItem -label \"Quit\" -action \"win.quit\"\]"
        details "Registers a named GAction on the given window's GActionGroup and binds a Tcl script to its activate signal. The action name is automatically scoped under the <b>win.</b> prefix, making it available to menu items, keyboard shortcuts, and toolbar buttons without direct widget coupling."
    }
    buildMenuModel {
        syntax "gcl::buildMenuModel win_cmd menu_dict"
        args {
            {"win_cmd" "The command name of the top-level window widget (e.g. \$win)."}
            {"menu_dict" "A nested Tcl dictionary containing the menu structure, actions, labels, shortcuts, and scripts."}
        }
        example "set dict {\n  File {\n    new { label \"New\" accel \"<Control>n\" script { puts \"New!\" } }\n    quit { label \"Quit\" script { exit } }\n  }\n}\nset main_menu \[gcl::buildMenuModel \$win \$dict\]\nset menu_bar \[gcl::menuBar -model \$main_menu\]"
        details "Convenience command that automatically iterates over a Tcl dictionary to construct a complete GMenu model. It automatically registers the actions (gcl::registerAction) and shortcut accelerators (gcl::bindShortcut) on the provided window, drastically reducing boilerplate code."
    }
    bindShortcut {
        syntax "gcl::bindShortcut win_cmd keyspec action_name ?description?"
        args {
            {"win_cmd" "The command name of the top-level window widget (e.g. \$win)."}
            {"keyspec" "A string defining the keyboard shortcut. Modifiers are wrapped in angle brackets, like <Control>s or <Shift><Alt>F1."}
            {"action_name" "The name of the GAction to activate, as passed to gcl::registerAction. Can be bare (e.g. 'save') or prefixed (e.g. 'win.save')."}
            {"description" "(Optional) A human-readable description for the action, used in the auto-generated Shortcuts Dialog."}
        }
        example "set win \[gcl::window\]\ngcl::registerAction \$win \"save\" { puts \"Saving...\" }\ngcl::bindShortcut \$win \"<Control>s\" \"save\" \"Save Document\""
        details "Creates a GtkShortcutController attached to the window and maps a key combination to an existing GAction. This is the recommended way to add global shortcuts to your application. Calling this command automatically registers the shortcut for use in gcl::showShortcutsDialog."
    }
    showShortcutsDialog {
        syntax "gcl::showShortcutsDialog win_cmd ?title?"
        args {
            {"win_cmd" "The command name of the top-level window widget."}
            {"title" "(Optional) The title of the shortcuts dialog. Defaults to 'Keyboard Shortcuts'."}
        }
        example "gcl::showShortcutsDialog \$win"
        details "Automatically generates and presents a GtkShortcutsWindow populated with all keyboard shortcuts bound via gcl::bindShortcut for the specified window."
    }
    log {
        syntax "gcl::log subcommand ?args?"
        args {
            {"suppress ?bool?" "Queries or sets the console warning/critical message suppression state."}
            {"configure -suppress ?bool?" "Configures the suppression option."}
            {"cget -suppress" "Queries the current suppression state."}
        }
        example "gcl::log suppress 1  ;# Turn off console warnings\nputs \[gcl::log cget -suppress\]"
        details "Enables dynamic suppression of GLib and GTK warning/critical messages to prevent console pollution."
    }
    addWrappedColumn {
        syntax "gcl::addWrappedColumn cv_cmd title data_idx ?width? ?expand?"
        args {
            {"cv_cmd" "The ColumnView widget command."}
            {"title" "The visible title of the column."}
            {"data_idx" "The column index to bind to from the backing listStore item data list."}
            {"width" "(Optional) Fixed width for the column. Defaults to 200."}
            {"expand" "(Optional) Whether the column should expand to fill horizontal space (0 or 1). Defaults to 0."}
        }
        example "gcl::addWrappedColumn \$cv \"Description\" 2 300 1"
        details "Adds a column with line-wrapping support and Pango markup to a ColumnView. Returns a ColumnViewColumn object command."
    }
    selectionModel {
        syntax "gcl::selectionModel model ?type?"
        args {
            {"model" "The backing listStore or tree to wrap."}
            {"type" "The selection type: single (default), multi, or none."}
        }
        example "set sel \[gcl::selectionModel \$store multi\]"
        details "Wraps a list model (like a listStore or tree) to manage single, multi, or no-selection states. It can then be passed to a ListView or GridView."
    }
    stringSorter {
        syntax "gcl::stringSorter col_idx"
        args {
            {"col_idx" "The index of the string element within the listStore item data list to sort by."}
        }
        example "set sorter \[gcl::stringSorter 0\]\nset sorted_model \[gcl::sortListModel \$store \$sorter\]"
        details "Creates a custom sorter for comparing string properties at a specific index in a listStore's row items."
    }
    alert {
        syntax "gcl::alert ?-message msg? ?-detail detail? ?-parent widget?"
        args {
            {"-message" "The main text message of the alert."}
            {"-detail" "Optional detailed description text shown below the message."}
            {"-parent" "Optional parent window widget to make the alert modal transient to."}
        }
        example "gcl::alert -message \"Save Failed\" -detail \"Permission denied.\" -parent \$win"
        details "Displays a modern, high-level alert dialog. Uses native GTK4 GtkAlertDialog API (available in Gtk 4.10+)."
    }
    message_dialog {
        syntax "gcl::message_dialog ?-message msg? ?-type type? ?-parent widget?"
        args {
            {"-message" "The text message shown in the dialog."}
            {"-type" "The type of message: info (default), question, warning, or error."}
            {"-parent" "Optional parent window widget."}
        }
        example "gcl::message_dialog -message \"Process finished successfully.\" -type info"
        details "Creates and displays a standard modal GTK Message Dialog. The dialog is automatically destroyed when dismissed."
    }
    customFilter {
        syntax "gcl::customFilter callback_script"
        args {
            {"callback_script" "A Tcl callback script that receives a list item and must return 1 to keep the item or 0 to filter it out."}
        }
        example "set filter \[gcl::customFilter {apply {{item} { string match \"A*\" \$item }}}\]"
        details "Creates a custom GtkCustomFilter wrapper driven by a user-defined Tcl callback script."
    }
    customSorter {
        syntax "gcl::customSorter callback_script"
        args {
            {"callback_script" "A Tcl callback script that receives two list items and must return -1, 0, or 1 based on comparison."}
        }
        example "set sorter \[gcl::customSorter {apply {{a b} { string compare \$a \$b }}}\]"
        details "Creates a custom GtkCustomSorter wrapper driven by a user-defined Tcl callback script."
    }
    multiSorter {
        syntax "gcl::multiSorter ?sorter1 sorter2 ...?"
        args {
            {"sorters" "One or more GtkSorter objects."}
        }
        example "set ms \[gcl::multiSorter \$sorter_name \$sorter_date\]"
        details "Creates a composite multi-sorter. Comparison falls through to subsequent sorters if previous sorters return 0 (equality)."
    }
    numericSorter {
        syntax "gcl::numericSorter col_idx"
        args {
            {"col_idx" "The index of the numeric element within the listStore item data list to sort by."}
        }
        example "set sorter \[gcl::numericSorter 1\]\nset sorted_model \[gcl::sortListModel \$store \$sorter\]"
        details "Creates a sorter for comparing numerical properties at a specific index in a listStore's row items."
    }
    singleSelection {
        syntax "gcl::singleSelection model"
        args {
            {"model" "The backing GListModel to wrap."}
        }
        example "set sel \[gcl::singleSelection \$store\]"
        details "Shortcut command to wrap a list model in a single selection model (equivalent to calling <code>gcl::selectionModel \$model single</code>)."
    }
    multiSelection {
        syntax "gcl::multiSelection model"
        args {
            {"model" "The backing GListModel to wrap."}
        }
        example "set sel \[gcl::multiSelection \$store\]"
        details "Shortcut command to wrap a list model in a multi-selection model (equivalent to calling <code>gcl::selectionModel \$model multi</code>)."
    }
    noSelection {
        syntax "gcl::noSelection model"
        args {
            {"model" "The backing GListModel to wrap."}
        }
        example "set sel \[gcl::noSelection \$store\]"
        details "Shortcut command to wrap a list model in a no-selection model (equivalent to calling <code>gcl::selectionModel \$model none</code>)."
    }
    stringList {
        syntax "gcl::stringList list_of_strings"
        args {
            {"list_of_strings" "A standard Tcl list of strings."}
        }
        example "set sl \[gcl::stringList {Apple Banana Cherry}\]"
        details "Creates a static, read-only GtkStringList containing the provided Tcl strings."
    }
    listStore {
        syntax "gcl::listStore"
        args {}
        example "set store \[gcl::listStore\]\n\$store append \"Item 1\"\n\$store clear"
        details "Creates a virtualized GtkStringList data store for dynamic MVC model binding. Backing data is stored in Tcl arrays to prevent GTK overhead."
    }
    sortListModel {
        syntax "gcl::sortListModel model sorter"
        args {
            {"model" "The backing GListModel to sort."}
            {"sorter" "The GtkSorter object to use."}
        }
        example "set sorted \[gcl::sortListModel \$store \$sorter\]"
        details "Wraps a backing list model with GtkSortListModel to display sorted items dynamically without mutating the original list."
    }
    filterListModel {
        syntax "gcl::filterListModel model filter"
        args {
            {"model" "The backing GListModel to filter."}
            {"filter" "The GtkFilter object to use."}
        }
        example "set filtered \[gcl::filterListModel \$store \$filter\]"
        details "Wraps a backing list model with GtkFilterListModel to display filtered items dynamically without mutating the original list."
    }
    nativeStringSorter {
        syntax "gcl::nativeStringSorter"
        args {}
        example "set sorter \[gcl::nativeStringSorter\]"
        details "Creates a native string sorter that compares GtkStringObject wrappers by their string property values using C-level optimizations."
    }
    x11_move {
        syntax "gcl::x11_move widget_command x y"
        args {
            {"widget_command" "The widget command name (typically a top-level window)."}
            {"x" "The absolute X screen coordinate."}
            {"y" "The absolute Y screen coordinate."}
        }
        example "gcl::x11_move \$win 100 150"
        details "Moves the underlying X11 window associated with a widget directly using absolute Xlib calls. Only works on X11 display backends."
    }
    bind {
        syntax "gcl::bind list_variable widget_command ?item_create_script?"
        args {
            {"list_variable" "The name of a global Tcl list variable."}
            {"widget_command" "The target container widget (e.g. a box)."}
            {"item_create_script" "(Optional) A Tcl callback script evaluated for each item in the list. Must return a widget command name. If omitted, standard labels are created."}
        }
        example "set items {Red Green Blue}\ngcl::bind items \$my_box {apply {{color} { gcl::label -text \$color }}}\n# Appending to items will automatically update the box\nlappend items \"Yellow\""
        details "Establishes a dynamic MVC-style data binding. It synchronizes a Tcl list variable with a container widget. Any write trace to the variable causes the container children to rebuild automatically."
    }
    lint {
        syntax "gcl::lint ?script_path?"
        args {
            {"script_path" "(Optional) Path to a Gtk4Tcl script to perform dry-run syntax verification on."}
        }
        example "gcl::lint \"main.tcl\""
        details "Pre-flight DX diagnostics utility. Verifies GTK4 runtime, FFI bridge binary, optional LibAdwaita presence, syntax parsing checks, and asserts registered widget option schemas."
    }
    register_uri_scheme {
        syntax "gcl::register_uri_scheme scheme callback ?context?"
        args {
            {"scheme" "The custom URI scheme name to register (e.g. 'app', 'board')."}
            {"callback" "A Tcl callback receiving the WebKitURISchemeRequest pointer. Return [list mime_type payload] to respond directly."}
            {"context (optional)" "WebKitWebContext pointer (defaults to the default context)."}
        }
        example "gcl::register_uri_scheme \"app\" [list apply {{req} {\n    set path [gcl::uri_scheme_request_get_path \$req]\n    return [list \"text/html\" \"<html><body><h1>App Page</h1><p>Path: \$path</p></body></html>\"]\n}}]\n\$wv loadUri \"app://board/index.html\""
        details "Registers an in-process custom URI scheme handler in WebKitGTK. Enables loading local assets, HTML/JS bundles, and ES modules directly from Tcl memory without CORS restrictions or local HTTP server overhead."
    }
    defineOOWidget {
        syntax "gcl::defineOOWidget name spec body"
        args {
            {"name" "The name of the new megawidget class (e.g. <code>TitledProgressCard</code>)."}
            {"spec" "A dictionary mapping option names to default values (e.g., <code>-title \"Default\"</code>)."}
            {"body" "The constructor body that builds the internal widget layout, registers components, and returns the root container."}
        }
        example "gcl::defineOOWidget myHeader {-title \"Hello\"} {\n  set root \[gcl::box -orientation horizontal\]\n  set lbl \[gcl::label\]\n  \$root add \$lbl\n  my registerComponent lbl \$lbl\n  return \$root\n}\n\noo::define ::gcl::oo::myHeader {\n  method setTitle {val} {\n    \[my component lbl\] configure -text \$val\n  }\n}"
        details "Defines a custom object-oriented megawidget class utilizing TclOO. It creates a constructor helper command under <code>gcl::</code> and a TclOO class in the <code>::gcl::oo</code> namespace."
    }
    defineCustomWidget {
        syntax "gcl::defineCustomWidget name spec body"
        args {
            {"name" "The name of the new custom draw widget class (e.g., <code>Gauge</code>)."}
            {"spec" "A dictionary mapping custom options to default values or lists of default values and event handlers."}
            {"body" "The Cairo vector graphics drawing body utilizing the high-level Cairo DSL."}
        }
        example "gcl::defineCustomWidget Gauge {\n  -value 0.0\n  -min 0.0\n  -max 100.0\n  -color \"#00b894\"\n} {\n  # Clear background\n  set_source_rgba 0.07 0.08 0.11 1.0\n  paint\n  # Draw cairo vector graphic based on value...\n}"
        details "Defines a custom vector graphics drawing widget. Under the hood, this generates a TclOO class inheriting from <code>CustomDrawWidget</code>, allowing options to be modified dynamically via <code>configure</code> while automatically scheduling widget redraws."
    }
    keyFile {
        syntax "gcl::keyFile ?subcommand? ?args?"
        args {
            {"new" "Creates a keyFile object without loading a file immediately."}
            {"load ?filename?" "Loads the key file from filename (defaults to <script_name>.ini)."}
            {"save/write ?filename?" "Saves changes back to the file."}
            {"get ?subcmd? ?opts?" "Gets value/list/metadata. Subcmds: value (default), string, integer, boolean, double, comment, groups, keys, startgroup. Options: -group, -key, -locale, -list."}
            {"set ?subcmd? ?opts?" "Sets value/list/metadata. Subcmds: value, string, integer, boolean, double, comment, separator. Options: -group, -key, -value, -locale, -list."}
            {"has -group <grp> ?-key <k>?" "Returns 1 if the group (or key within the group) exists, 0 otherwise."}
            {"remove <type> <group> ?-key <k>?" "Removes a group or key/comment. Type can be: group, comment."}
            {"clear" "Resets the keyFile object structure to a clean state."}
            {"class" "Returns 'keyfile' to identify the object type."}
            {"destroy/free/delete" "Unreferences the keyFile object and cleans up all associated resources."}
        }
        example "set kf \[gcl::keyFile new\]\n\$kf set comment -value \"Global settings\"\n\$kf set string -group \"User\" -key \"name\" -value \"William\"\n\$kf set integer -group \"User\" -key \"age\" -value 42\n\$kf save \"config.ini\"\n\nputs \"Name: \[\$kf get string -group \"User\" -key \"name\"\]\""
        details "Creates a GKeyFile configuration reader/writer object supporting legacy Gnocl-compatible flag-based options, list serialization, and locale-aware configurations. It also preserves backward-compatibility with old positional Gtk4Tcl syntax."
    }
    print_operation {
        syntax "gcl::print_operation ?options?"
        args {
            {"-nPages <int>" "Sets the total number of pages to print."}
            {"-jobName <string>" "Sets the name of the print job shown in the print queue."}
            {"-onBeginPrint <script>" "Callback run when printing starts."}
            {"-onDrawPage <script>" "Callback run for rendering each page. Substitutions: %2 (cairo context), %p (page number)."}
            {"-onEndPrint <script>" "Callback run when printing is complete."}
        }
        example "set op \[gcl::print_operation -nPages 1 -onDrawPage {draw_cb %2 %p}\]\n\$op run print_dialog \$parent_win"
        details "Creates a new print operation helper object to manage page setup, printer selection dialog, rendering callbacks, and execution."
    }
    screenshot {
        syntax "gcl::screenshot ?options?"
        args {
            {"-widget <name>" "Specifies the target widget to capture (e.g. \$win, \$button). Defaults to the active window."}
            {"-file <path>" "File path where the captured PNG will be saved. Required if -return is 'file'."}
            {"-return <mode>" "Determines the format of the output. Options: file (returns absolute path to saved file, default), base64 (returns base64-encoded image string), texture (returns a GdkTexture pointer)."}
            {"-scale <double>" "Resolution scaling factor (e.g. 2.0 for high-dpi rendering). Must be a positive floating-point number. Defaults to 1.0."}
            {"-crop <list>" "Specifies a sub-region coordinates list {x y width height} to crop the snapshot."}
        }
        example "# Save window to file\ngcl::screenshot -widget \$win -file \"screenshot.png\"\n\n# Get base64 representation of a button\nset base64_data \[gcl::screenshot -widget \$btn -return base64\]\n\n# Retrieve texture pointer and render to picture widget\nset tex \[gcl::screenshot -widget \$card -return texture\]\n\$previewPic configure -paintable \$tex\ngcl::unref \$tex"
        details "Captures a high-fidelity rendering of any GTK widget or window using GTK4's native snapshotting and rendering pipeline. Ensures proper resource cleanup for generated texture pointers using gcl::unref."
    }
    unref {
        syntax "gcl::unref <pointer>"
        args {
            {"pointer" "The C pointer of the GObject (e.g., GdkTexture) whose reference count should be decremented."}
        }
        example "set tex \[gcl::screenshot -widget \$win -return texture\]\n# ... use the texture ...\ngcl::unref \$tex"
        details "Decrements the reference count of the given GObject pointer. Essential for managing the lifecycle of GObjects that are manually returned to the Tcl layer, such as rendered textures."
    }
    timer {
        syntax "gcl::timer"
        args {
            {"start" "Starts the timer, or resumes it if paused."}
            {"stop" "Pauses/stops the timer."}
            {"continue" "Resumes the paused timer."}
            {"elapsed" "Queries the elapsed duration in seconds as a double-precision floating-point number."}
            {"destroy/free/delete" "Destroys the timer object and frees all associated GLib GTimer resources."}
        }
        example "set t \[gcl::timer\]\n\$t start\nafter 1500\nputs \"Elapsed: \[\$t elapsed\] seconds\"\n\$t stop\n\$t destroy"
        details "Creates a high-precision monotonic GLib timer object. Because GLib's GTimer uses monotonic system clocks, it is completely immune to Tcl event loop latency, thread scheduling delays, and blocking modal dialogs."
    }
}

# Helper: HTML Escape and Format
proc html_escape {text} {
    set text [string map {& &amp; < &lt; > &gt; \" &quot; ' &#39;} $text]
    # Re-allow specific formatting tags
    set text [string map {&lt;b&gt; <b> &lt;/b&gt; </b> &lt;i&gt; <i> &lt;/i&gt; </i> &lt;code&gt; <code> &lt;/code&gt; </code>} $text]
    # Convert newlines to breaks
    set text [string map {"\n" "<br/>"} $text]
    # Highlight substitutions
    set text [regsub "Substitutions:" $text "<br/><small><strong>Substitutions:</strong>"]
    if {[string match "*Substitutions:*" $text]} { append text "</small>" }
    return $text
}

# Helper: HTML Escape for Code blocks (does not convert \n to <br/>)
proc html_escape_code {text} {
    set text [string map {& &amp; < &lt; > &gt; \" &quot; ' &#39;} $text]
    set text [string map {&lt;b&gt; <b> &lt;/b&gt; </b> &lt;i&gt; <i> &lt;/i&gt; </i> &lt;code&gt; <code> &lt;/code&gt; </code>} $text]
    return $text
}

# Helper: Generate Header
proc generate_header {title} {
    return "<html><head><title>$title</title>
    <link rel='stylesheet' href='style.css'>
    <link href='https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;600&family=Fira+Code&display=swap' rel='stylesheet'>
    <link rel='stylesheet' href='https://cdnjs.cloudflare.com/ajax/libs/prism/1.29.0/themes/prism-tomorrow.min.css'>
    <link rel='stylesheet' href='https://cdnjs.cloudflare.com/ajax/libs/prism/1.29.0/plugins/line-numbers/prism-line-numbers.min.css'>
    <script src='https://cdnjs.cloudflare.com/ajax/libs/prism/1.29.0/prism.min.js'></script>
    <script src='https://cdnjs.cloudflare.com/ajax/libs/prism/1.29.0/components/prism-tcl.min.js'></script>
    <script src='https://cdnjs.cloudflare.com/ajax/libs/prism/1.29.0/plugins/line-numbers/prism-line-numbers.min.js'></script>
    <script src='theme.js'></script>
    </head><body><div class='container'>"
}

# Helper: Generate Sidebar
proc generate_sidebar {widgets active_page} {
    set submenu_config {
        text {
            "Tags"            "widget_textTag.html"
            "Marks"           "widget_textMark.html"
            "Offset Keywords" "text_offsets.html"
            "Markup Strings"  "markup.html"
            "Markdown Rendering" "markdown.html"
        }
        canvas {
            "Items (create)"  "canvas_items.html"
            "Gradients"       "canvas_gradients.html"
            "Patterns"        "canvas_patterns.html"
        }
        pixbuf {
            "Drawing Actions" "pixbuf_actions.html"
            "Filters"         "pixbuf_filters.html"
            "Deskew Angle"    "pixbuf_deskew.html"
        }
        shortcutsWindow {
            "Sections"        "widget_shortcutsSection.html"
            "Groups"          "widget_shortcutsGroup.html"
            "Shortcuts"       "widget_shortcutsShortcut.html"
        }
    }

    set sidebar "<aside><button id='theme-toggle' title='Toggle Dark/Light Mode'>🌙</button><img src='logo.png' alt='Gtk4Tcl Logo' class='logo'><div class='version'>Version $gcl::LIBRARY_VERSION</div><div class='version'>Tcl $::tcl_patchLevel</div><h2>Gtk4Tcl</h2>"
    append sidebar "<div class='search-container'><input type='text' id='search' placeholder='Filter widgets...' autocomplete='off'></div>"
    append sidebar "<nav>"
    append sidebar "<a href='index.html' class='nav-link [expr {$active_page eq "index" ? "active" : ""}]'>Introduction</a>"
    append sidebar "<a href='dependencies.html' class='nav-link [expr {$active_page eq "dependencies" ? "active" : ""}]'>External Dependencies</a>"
    append sidebar "<a href='tutorial.html' class='nav-link [expr {$active_page eq "tutorial" ? "active" : ""}]'>Beginner's Tutorial</a>"
    append sidebar "<a href='reference.html' class='nav-link [expr {$active_page eq "reference" ? "active" : ""}]'>Reference Guide</a>"
    append sidebar "<a href='widget_common.html' class='nav-link [expr {$active_page eq "widget_common" ? "active" : ""}]'>Common Options Spec</a>"

    # --- Widgets Section ---
    set widgets_open ""
    if {([string match "widget_*" $active_page] && $active_page ne "widget_common") || $active_page in {text_offsets markup canvas_items canvas_gradients canvas_patterns pixbuf_actions pixbuf_filters pixbuf_deskew}} { set widgets_open "open" }
    append sidebar "<details class='sidebar-section' $widgets_open>"
    append sidebar "<summary>Widgets</summary>"
    foreach w [lsort $widgets] {
        if {$w in {textTag textMark common managedTree gutterRendererText gutterRendererPixbuf}} { continue }
        
        set link "widget_$w.html"
        set active_class [expr {$active_page eq "widget_$w" ? "active" : ""}]
        
        if {[dict exists $submenu_config $w]} {
            set is_submenu_active 0
            if {$active_page eq "widget_$w"} {
                set is_submenu_active 1
            } else {
                dict for {label target} [dict get $submenu_config $w] {
                    set target_page [file rootname [file tail $target]]
                    if {$active_page eq $target_page} {
                        set is_submenu_active 1
                        break
                    }
                }
            }
            
            append sidebar "<div class='sidebar-submenu-container'>"
            append sidebar "<a href='$link' class='nav-link $active_class'>[string totitle $w]</a>"
            
            if {$is_submenu_active} {
                append sidebar "<div class='submenu-items'>"
                dict for {label target} [dict get $submenu_config $w] {
                    set sub_active ""
                    set target_page [file rootname [file tail $target]]
                    if {$active_page eq $target_page} {
                        set sub_active "active"
                    }
                    append sidebar "<a href='$target' class='submenu-link $sub_active'>$label</a>"
                }
                append sidebar "</div>"
            }
            append sidebar "</div>"
        } else {
            append sidebar "<a href='$link' class='nav-link $active_class'>[string totitle $w]</a>"
        }
    }
    append sidebar "</details>"

    # --- Commands Section ---
    set commands_only {}
    foreach k [array names gcl::descriptions "global,*"] {
        lappend commands_only [lindex [split $k ","] 1]
    }
    
    set commands_open ""
    append sidebar "<details class='sidebar-section' $commands_open>"
    append sidebar "<summary>Commands</summary>"
    foreach c [lsort $commands_only] {
        append sidebar "<a href='reference.html#$c' class='nav-link'>$c</a>"
    }
    append sidebar "</details>"

    # --- Guides Section ---
    append sidebar "<details class='sidebar-section' open>"
    append sidebar "<summary>Guides</summary>"
    append sidebar "<a href='markdown.html' class='nav-link [expr {$active_page eq "markdown" ? "active" : ""}]'>Markdown Rendering</a>"
    append sidebar "<a href='markup.html' class='nav-link [expr {$active_page eq "markup" ? "active" : ""}]'>Pango Markup Strings</a>"
    append sidebar "<a href='binding.html' class='nav-link [expr {$active_page eq "binding" ? "active" : ""}]'>MVC &amp; Data Binding</a>"
    append sidebar "<a href='styling.html' class='nav-link [expr {$active_page eq "styling" ? "active" : ""}]'>Styling &amp; CSS</a>"
    append sidebar "<a href='accessibility.html' class='nav-link [expr {$active_page eq "accessibility" ? "active" : ""}]'>Accessibility &amp; A11y</a>"
    append sidebar "<a href='multimedia.html' class='nav-link [expr {$active_page eq "multimedia" ? "active" : ""}]'>Multimedia & Graphics</a>"
    append sidebar "<a href='dnd.html' class='nav-link [expr {$active_page eq "dnd" ? "active" : ""}]'>Drag and Drop (DnD)</a>"
    append sidebar "<a href='lint.html' class='nav-link [expr {$active_page eq "lint" ? "active" : ""}]'>Linting &amp; Debugging</a>"
    append sidebar "<a href='actions.html' class='nav-link [expr {$active_page eq "actions" ? "active" : ""}]'>GActions &amp; Menus</a>"
    append sidebar "<a href='ai.html' class='nav-link [expr {$active_page eq "ai" ? "active" : ""}]'>AI Assisted Development</a>"
    append sidebar "<a href='callbacks.html' class='nav-link [expr {$active_page eq "callbacks" ? "active" : ""}]'>Signal Callbacks</a>"
    append sidebar "<a href='guide_sourceview_schemes.html' class='nav-link [expr {$active_page eq "guide_sourceview_schemes" ? "active" : ""}]'>SourceView Colour Schemes</a>"
    append sidebar "</details>"

    append sidebar "</nav></aside>"
    return $sidebar
}

# 1. Gather Data
set widgets [gcl::widgets]
set universal_cmds {
    {add {childWidget}}
    {cget {-option}}
    {class {}}
    {commands {}}
    {configure {-option value ...}}
    {description {}}
    {destroy {}}
    {hide {}}
    {options {}}
    {parent {}}
    {pointer {}}
    {show {}}
    {type {}}
}

# Gather option maps
array set widget_data {}
foreach w $widgets {
    set widget_data($w) $gcl::options($w)
}

# Gather command list (for reference page)
set widget_cmds {}
foreach w $widgets {
    if {[info exists gcl::commands($w)]} {
        set cmd_list {}
        foreach c $gcl::commands($w) {
            # Try to find subcommands
            set sub_cmds {}
            if {[info exists gcl::subCommands($w,$c)]} {
                set sub_cmds $gcl::subCommands($w,$c)
            }
            lappend cmd_list [list $c $sub_cmds]
        }
        dict set widget_cmds $w $cmd_list
    }
}

# Samples (Hardcoded for now)
# Samples (Hardcoded for now)
set widget_samples {
    window "set win \[gcl::window -title \"Hello\"\]\n\$win show"
    table "set table \[gcl::table -border 1 -cellpadding 8\]\nset row \[\$table addRow\]\n\$row addCell -text \"Hello\" -background \"#EEEEEE\""
    button "gcl::button -text \"Click Me\" -onClicked { puts \"Clicked!\" }"
    label "gcl::label -text \"<b>Bold Text</b>\" -naturalWrapMode word -justify center\n\n# Markdown rendering (tables, headings, bold, italic, code)\nset lbl \[gcl::label -useMarkdown 1 -wrap 1\]\n\$lbl set \"# Report\\n\\n| Service | Status |\\n| :--- | :---: |\\n| Web Server | Running |\"\n\n# Rotated label (e.g. vertical tab / sidebar strip)\nset vlbl \[gcl::label -text \"DICTIONARY\" -angle 90\]"
    expander "# Standard expander with Pango markup and mnemonic\nset exp \[gcl::expander -label \"<b>_Advanced Options</b>\" -useMarkup 1 -useUnderline 1 -expanded 0\]\nset box \[gcl::box -orientation vertical -spacing 8\]\n\$box add \[gcl::checkButton -label \"Enable Hardware Acceleration\"\]\n\$box add \[gcl::checkButton -label \"Debug Mode\"\]\n\$exp configure -child \$box\n\n# Programmatic toggle & state query\nset isOpen \[\$exp cget -expanded\]\n\$exp configure -expanded 1"
    text "set txt \[gcl::text -smartQuotes 1 -smartQuoteStyle english -wrapMode word\]\n# Typing straight quotes dynamically inserts typographic quotes:\n# \"Hello\" -> “Hello”, don't -> don’t, ('quote') -> (‘quote’)\n# Selecting text and typing a quote wraps the selection:\n# Select 'word', type \" -> “word\""
    entry "gcl::entry -placeholder \"Search...\" -primaryIcon \"edit-find-symbolic\" -onIconPress { puts \"Searching...\" }"
    image "gcl::image -iconName \"utilities-terminal-symbolic\" -pixelSize 64 -alternativeText \"System Terminal Icon\""
    checkButton "set r1 \[gcl::checkButton -text \"Option A\"\]\nset r2 \[gcl::checkButton -text \"Option B\" -group \$r1\]"
    box "set b \[gcl::box -orientation vertical\]\n\$b add \[gcl::button -text \"Top\"\]\n\$b add \[gcl::button -text \"Bottom\"\]"
    builder "set wids \[gcl::builder -xml \$ui_string\]\nset btn \[dict get \$wids myButton\]\n\$btn configure -onClicked { puts \"Builder button clicked!\" }"
    assets "# Get path to a picture\nset path \[gcl::assets pictures my_icon.png\]\n\n# Register new category\ngcl::assets set audio \"/path/to/sounds\""
    sourceView "set src \[gcl::sourceView -showLineNumbers 1 -autoIndent 1\]\n\$src loadLanguage tcl\n\$src set {puts \"Hello World\"}"
    centerBox "set cbx \[gcl::centerBox\]\n\$cbx add \[gcl::button -text \"Start\"\] -side start\n\$cbx add \[gcl::label -text \"Centered\"\] -side center\n\$cbx add \[gcl::button -text \"End\"\] -side end"
    dropDown "set store \[gcl::listStore\]\n\$store append \"Option 1\"\n\$store append \"Option 2\"\ngcl::dropDown -model \[\$store pointer\] -enableSearch 1 -onChanged { puts \"Selected index: %v\" }"
    actionButton "# Define an action map with mixed icon and text-only actions:
set map \[dict create \\
  \"save\"   {label \"Save\" icon \"document-save-symbolic\" tooltip \"Save file to disk\" action {puts \"Saved!\"}} \\
  \"export\" {label \"Export PDF\" tooltip \"Export as PDF document\" action {puts \"Exporting...\"}} \\
  \"print\"  {label \"Print\" icon \"document-print-symbolic\" tooltip \"Send to printer\" action {puts \"Printed!\"}} \\
\]

# Create actionButton with custom layout & styling options:
set actBtn \[gcl::actionButton \\
  -actionMap \$map \\
  -selected \"save\" \\
  -buttonStyleClass \"suggested-action\" \\
  -dropdownHasFrame 0 \\
  -spacing 1\]

# Inspect internal child component handles:
set mainBtn \[\$actBtn component actionBtn\]
set menuBtn \[\$actBtn component dropdownBtn\]
set pop     \[\$actBtn component popover\]"
    gridView "set gdv \[gcl::gridView -model \$mySelectionModel\]\n\$gdv setFactory -setup { gcl::image } -bind { %W configure -file \[lindex %v 0\] }"
    emojiChooser "set emo \[gcl::emojiChooser -onEmojiPicked { puts \"Picked: %v\" }\]\n\$emo popup"
    shortcutsWindow "set swin \[gcl::shortcutsWindow -title \"Help\"\]\n\$swin present"
    shortcutsSection "set sec \[gcl::shortcutsSection -title \"Help\" -maxHeight 10\]"
    shortcutsGroup "set grp \[gcl::shortcutsGroup -title \"Editing\"\]"
    shortcutsShortcut "set shrt \[gcl::shortcutsShortcut -accelerator \"&lt;Control&gt;s\" -title \"Save Document\" -actionName \"win.save\"\]"
    editableLabel "gcl::editableLabel -text \"Edit me\" -onChanged { puts \"New text: %v\" }"
    glArea "set gla \[gcl::glArea -onRender { gcl::glClearColor 0.2 0.3 0.3 1.0; gcl::glClear 0x4000; return 1 }\]"
    glGears "set gla \[gcl::glArea -onRender on_render -onResize on_resize -hasDepthBuffer 1\]"
    drawingArea "set da \[gcl::drawingArea -onDraw {cr w h} { \n  # Cairo drawing code here\n  gtk_ffi::call cairo_set_source_rgb void pointer \$cr double 1.0 double 0.0 double 0.0\n  gtk_ffi::call cairo_arc void pointer \$cr double \[expr {\$w/2.0}\] double \[expr {\$h/2.0}\] double 50.0 double 0.0 double \[expr {2.0 * 3.14159}\]\n  gtk_ffi::call cairo_fill void pointer \$cr\n  return 1\n}\]"
    popover "set pop \[gcl::popover -relativeTo \$target\]\n\$pop configure -child \[gcl::label -text \"Context Menu\"\]\n\$target configure -onRightClick \"\$pop popup\""
    dropTarget "set target \[gcl::dropTarget -formats {text/plain} -actions copy\]\n\$target attach \$dst_box\n\$target configure -onDrop { puts \"Dropped!\" }"
    dropTargetAsync "set target \[gcl::dropTargetAsync -formats {text/plain} -actions copy\]\n\$target attach \$dst_box\n\$target configure -onDrop { \n  set drop %1\n  gtk_ffi::drop_read_value_async \$drop \[gtk_ffi::gtype string\] {\n    puts \"Received: %V\"\n    gtk_ffi::call gdk_drop_finish void pointer \$drop int 1\n  }\n}"
    terminal "set term \[gcl::terminal -font \"Monospace 12\" -scrollback 10000\]\n\$term spawn \"\" \"/bin/bash\""
    canvas "set can \[gcl::canvas -width 400 -height 300 -grid 50 -snap 10 -background \"#ffffff\"\]
# 1. Hierarchical Groups & Transformations
set r1 \[\$can create rect 0 0 100 100 -fill \"#e74c3c\"\]
set c1 \[\$can create oval 25 25 75 75 -fill \"#f1c40f\"\]
set grp \[\$can create group -origin {50 50} -rotate 45\]
\$can group add \$grp all
\$can itemConfigure \$grp -translate {100 100}

# 2. Vector Exports
\$can save \"diagram.svg\" ;# Native SVG
\$can save \"report.pdf\"  ;# Native PDF

# 3. State Serialization
set state \[\$can dump\]
\$can load \$state"
    assistant "set ast \[gcl::assistant -title \"Project Wizard\" -linear 1 -onApply { puts \"Finished!\" }\]
set p1 \[\$ast addPage -title \"Intro\"\]
\$ast page configure \$p1 -child \[gcl::label -text \"Welcome to the assistant!\"\]
\$ast page configure \$p1 -complete 1
\$ast show"
    equalizer "set eq \[gcl::equalizer -bands {31 62 125 250 500 1k 2k 4k 8k 16k} -preamp 0.0 -bypass 0 -onChanged {puts \"Band %b changed to %v dB\"}\]\n\$eq set 1k 3.5"
    webcam "set cam \[gcl::webcam -device \"/dev/video0\" -controls 1 -onChanged {puts \"Action %b value %v\"}\]\n\$cam play"
    waveform "set wf \[gcl::waveform -waveColor \"#4a4a5a\" -progressColor \"#00d2ff\" -playheadColor \"#ff007f\" -barWidth 3 -barSpacing 2 -onSeek { puts \"Seeked to %v\" }\]\n\$wf configure -file \"audio.mp3\""
    filmStrip "set fs \[gcl::filmStrip -frames 6 -width 120 -height 90 -onSelect { puts \"Selected frame %i at time %t (%v)\" }\]\n\$fs configure -file \"video.mp4\""
    pixbuf "set pix \[gcl::pixbuf -width 200 -height 200\]\n# Draw a blue rectangle on it\n\$pix draw {\n  set_source_rgb 0 0 1\n  rectangle 10 10 180 180\n  fill\n}\n# Save to disk\n\$pix save \"output.png\""
    aboutDialog "set about \[gcl::aboutDialog -programName \"Gtk4Tcl App\" -version \"1.1.0\" -copyright \"Copyright (C) 2026 by William Giddings\" -website \"https://github.com/wjgiddings/Gtk4Tcl\"\]\n\$about show"
    actionBar "set bar \[gcl::actionBar\]\n\$bar add \[gcl::button -text \"Cancel\"\]\n\$bar addEnd \[gcl::button -text \"Save\"\]"
    aspectFrame "set frame \[gcl::aspectFrame -ratio 1.77 -obeyChild 0\]\n\$frame configure -child \[gcl::image -file \"video.png\"\]"
    calendar "set cal \[gcl::calendar -showHeading 1 -showDayNames 1 -onDaySelected { puts \"Day selected: %d\" }\]"
    colorButton "set btn \[gcl::colorButton -title \"Choose Theme Color\" -rgba \"#3498dbff\"\]"
    colorDialog "set dlg \[gcl::colorDialog -withAlpha 1\]"
    colorDialogButton "set dlg \[gcl::colorDialog\]\nset btn \[gcl::colorDialogButton -dialog \$dlg -rgba \"#e74c3cff\"\]"
    columnViewColumn "set col \[\$columnView addColumn \"First Name\" -setup { gcl::label } -bind { %W configure -text \[lindex %v 0\] }\]"
    comboBox "set cb \[gcl::comboBox -active 0\]"
    dragSource "set src \[gcl::dragSource -actions copy\]\n\$src attach \$my_widget"
    fileDialog "set path \[gcl::fileDialog -title \"Open File\" -action open -parent \$main_win\]\n# Or select a folder:\nset folder \[gcl::fileDialog -title \"Select Folder\" -action selectFolder -parent \$main_win\]"
    dialog "set r \[gcl::dialog -title \"Confirm Delete\" -text \"Are you sure you want to delete this?\" -buttons {\"Cancel\" -6 \"Delete\" -5} -defaultResponse -6\]\nif {\$r == -5} { puts \"Item deleted.\" }"
    flowBox "set fb \[gcl::flowBox -spacing 10 -minChildrenPerLine 2 -maxChildrenPerLine 6\]\n\$fb add \[gcl::button -text \"Item\"\]"
    fontButton "set btn \[gcl::fontButton -title \"Select Source Font\" -font \"Noto Sans CJK HK 13\" -language \"zh-cn\" -previewText \"觀自在菩薩 行深般若波羅蜜多時\" -showPreviewEntry 1 -useFont 1 -useSize 1\]\n# Query font:\nputs \"Font: \[\$btn get\]\"\n# Query language:\nputs \"Language: \[\$btn cget -language\]\"\n# Query preview text:\nputs \"Preview: \[\$btn cget -previewText\]\""
    frame "set fr \[gcl::frame -label \"Settings\"\]\n\$fr configure -child \[gcl::vBox\]"
    headerBar "set hb \[gcl::headerBar -title \"My Application\" -showTitleButtons 1\]\n\$hb add \[gcl::button -iconName \"document-new-symbolic\"\]"
    infoBar "set ib \[gcl::infoBar -messageType warning -showCloseButton 1\]\n\$ib add \[gcl::label -text \"System load is high!\"\]"
    levelBar "set lb \[gcl::levelBar -minValue 0.0 -maxValue 100.0 -value 75.0\]"
    linkButton "set link \[gcl::linkButton -uri \"https://www.tcl.tk\" -label \"Visit Tcl Home\"\]"
    listItem "set factory \[gcl::signal_connect setup {} { %W configure -child \[gcl::label\] }\]"
    tree "set tree \[gcl::tree -autoexpand 1 -onSelected { puts \"Selected node: %v\" }\]\n# Add root node\nset p1 \[\$tree add \"1. Heading\"\]\n# Add sub-node\nset s1 \[\$tree add -under \$p1 \"1.1 Sub-heading\"\]\n# Attach to view\n\$tree attach \$columnView"
    managedTree "set tree \[gcl::managedTree -autoexpand 1 -onSelected { puts \"Selected node: %v\" }\]\n# Add root node\nset p1 \[\$tree add \"1. Heading\"\]\n# Add sub-node\nset s1 \[\$tree add -under \$p1 \"1.1 Sub-heading\"\]\n# Attach to view\n\$tree attach \$columnView"
    menu "set m \[gcl::menu\]\nset grp1 \[gcl::menu\]\n\$grp1 add \[gcl::menuItem -label \"Open\" -action win.open\]\n\$m add \$grp1 -type section"
    menuBar "set mb \[gcl::menuBar\]\n\$mb add \[gcl::menuItem -label \"File\"\]"
    menuButton "set btn \[gcl::menuButton -label \"Options\" -direction down -popover \$pop\]"
    menuItem "set item \[gcl::menuItem -label \"New Window\" -action \"gcl::window\"\]"
    overlay "set ov \[gcl::overlay -child \$background_img\]\n\$ov addOverlay \$floating_button"
    paned "set pane \[gcl::paned -orientation horizontal\]\n\$pane add \$sidebar_widget\n\$pane add \$main_content_widget"
    passwordEntry "set pass \[gcl::passwordEntry -showPeekIcon 1 -placeholder \"Enter Secret...\"\]"
    progressBar "set pb \[gcl::progressBar -fraction 0.45 -showText 1 -text \"Downloading...\"\]"
    revealer "set rev \[gcl::revealer -transitionType slide-down -transitionDuration 500\]\n\$rev configure -child \$panel"
    scrolledWindow "set sw \[gcl::scrolledWindow -hPolicy automatic -vPolicy always\]\n\$sw configure -child \$large_text_widget"
    searchBar "set sb \[gcl::searchBar\]\n\$sb configure -child \$entry_widget\n\$sb connect \$target_widget"
    searchEntry "set se \[gcl::searchEntry -placeholder \"Filter records...\" -onSearchChanged { puts \"Filter: %v\" }\]"
    separator "set sep \[gcl::separator -orientation horizontal\]"
    spinButton "set sb \[gcl::spinButton -from 1.0 -to 100.0 -value 10.0 -digits 0\]"
    stack "set st \[gcl::stack -transitionType crossfade -transitionDuration 300\]\n\$st add \$page1 -name \"home\" -title \"Home\""
    stackSwitcher "set sw \[gcl::stackSwitcher -stack \$my_stack\]"
    textMark "set mark \[gcl::textMark create \"my_bookmark\" \"insert\"\]"
    toggleButton "set tb \[gcl::toggleButton -text \"Enable Sound\" -active 1\]"
    webView "set wv \[gcl::webView -uri \"about:blank\" -backgroundColor \"rgba(0,0,0,0)\" -developerExtras 1\]\n\$wv configure -onConsoleMessage \[list apply {{level msg line src} {\n    puts \"\[JS \$level\]: \$msg (\$src:\$line)\"\n}}\]\n\$wv loadHtml \"<html><head><title>Dynamic Web View</title></head><body><h1>Hello</h1></body></html>\"\nset title \[\$wv evaluateWithResult \"document.title\"\]"
    fixed "set fxd \[gcl::fixed\]\nset btn \[gcl::button -text \"Fixed Button\"\]\n\$fxd put \$btn 50 100\n\$fxd move \$btn 80 120"
    stackSidebar "set ssb \[gcl::stackSidebar -stack \$stack_widget\]"
    scrollbar "set scb \[gcl::scrollbar -orientation vertical -adjustment \$adj_object\]"
    viewport "set vpt \[gcl::viewport -scroll-to-focus 1\]\n\$vpt configure -child \$my_scrolled_content"
    shortcutLabel "set scl \[gcl::shortcutLabel -accelerator \"&lt;Control&gt;&lt;Alt&gt;t\"\]"
    windowControls "set wct \[gcl::windowControls -decoration \"menu:minimize,maximize,close\"\]"
    windowHandle "set wwh \[gcl::windowHandle -child \$titlebar_custom_box\]"
    fontDialog "set fnd \[gcl::fontDialog -title \"Choose Text Font\" -modal 1 -language \"zh-cn\" -filter {item {\n    # Filter only monospace font families\n    set type \[gtk_ffi::get_type_name \$item\]\n    if {\[string match \"*Family*\" \$type\]} {\n        return \[gtk_ffi::call pango_font_family_is_monospace bool pointer \$item\]\n    }\n    return 1\n}}\]"
    fontDialogButton "set fnd \[gcl::fontDialog -title \"Choose Text Font\" -language \"zh-cn\"\]\nset fdb \[gcl::fontDialogButton -dialog \$fnd -font \"Noto Serif CJK SC 11\" -features \"liga 1\" -useFont 1 -useSize 1\]\n# Query font:\nputs \"Font: \[\$fdb get\]\""
    mediaControls "set mct \[gcl::mediaControls -mediaStream \$gstreamer_media_stream\]"
    lockButton "set lkb \[gcl::lockButton -permission \$policykit_permission\]"
    graphicsOffload "set gof \[gcl::graphicsOffload -enabled 1\]\n\$gof configure -child \$video_widget"
}

# Reference Page
set ref_html [generate_header "Commands Reference - Gtk4Tcl"]
append ref_html [generate_sidebar $widgets "reference"]
append ref_html "<main>
    <h1>Commands Reference</h1>
    <p>This page provides a comprehensive list of all implemented widgets and global utility commands available in Gtk4Tcl.</p>
    
    <div class='widget-card'>
        <h2>Global Commands</h2>
        <ul class='command-list'>
"
foreach k [lsort [array names gcl::descriptions "global,*"]] {
    set cmd [lindex [split $k ","] 1]
    set desc $gcl::descriptions($k)
    
    set syntax ""
    set example ""
    set details ""
    set args_list {}
    
    if {[dict exists $cmd_details $cmd]} {
        set spec [dict get $cmd_details $cmd]
        set syntax [dict get $spec syntax]
        set example [dict get $spec example]
        set details [dict get $spec details]
        if {[dict exists $spec args]} {
            set args_list [dict get $spec args]
        }
    } else {
        set syntax "gcl::$cmd"
        set details $desc
    }
    
    # Escape HTML special characters to prevent parsing issues (e.g. <script>, <string>)
    set safe_details [html_escape $details]
    set safe_syntax [string map {& &amp; < &lt; > &gt; \" &quot; ' &#39;} $syntax]
    
    append ref_html "            <li id='$cmd' style='margin-bottom: 2rem; border-bottom: 1px solid var(--border); padding-bottom: 1.5rem; list-style-type: none;'>"
    append ref_html "                <code style='font-size: 1.05rem; color: var(--accent); background: var(--code-bg); padding: 0.2rem 0.4rem; border-radius: 4px; font-family: \"Fira Code\", monospace;'>gcl::$cmd</code> - <span style='font-size: 1.05rem;'>$safe_details</span>"
    append ref_html "                <ul style='list-style-type: disc; padding-left: 1.5rem; margin-top: 0.75rem; line-height: 1.7; color: var(--text-main);'>"
    append ref_html "                    <li><strong>Syntax:</strong> <code style='background: var(--code-bg); color: var(--code-text); padding: 2px 6px; border-radius: 4px; font-family: \"Fira Code\", monospace;'>$safe_syntax</code></li>"
    
    if {[llength $args_list] > 0} {
        set param_title "Arguments &amp; Options"
        if {[lsearch -exact {clipboard selection assets css timer} $cmd] != -1} {
            set param_title "Subcommands"
        }
        append ref_html "                    <li><strong>$param_title:</strong>"
        append ref_html "                        <ul style='list-style-type: circle; padding-left: 1.5rem; margin-top: 0.25rem; margin-bottom: 0.25rem; line-height: 1.6;'>"
        foreach arg_pair $args_list {
            set name [lindex $arg_pair 0]
            set d [lindex $arg_pair 1]
            set safe_name [string map {& &amp; < &lt; > &gt; \" &quot; ' &#39;} $name]
            set safe_d [html_escape $d]
            append ref_html "                            <li><code style='background: var(--code-bg); color: var(--code-text); padding: 1px 4px; border-radius: 3px; font-family: \"Fira Code\", monospace;'>$safe_name</code> : $safe_d</li>"
        }
        append ref_html "                        </ul></li>"
    }
    
    if {$example ne ""} {
        set safe_example [string map {& &amp; < &lt; > &gt; \" &quot; ' &#39;} $example]
        append ref_html "                    <li style='margin-top: 0.5rem;'><strong>Example:</strong>"
        append ref_html "                        <pre style='margin-top: 0.5rem; border-radius: 6px; padding: 0.75rem; background: var(--code-bg);'><code class='language-tcl'>$safe_example</code></pre></li>"
    }
    
    append ref_html "                </ul>"
    append ref_html "            </li>\n"
}
append ref_html "        </ul>
    </div>

    <div class='widget-card'>
        <h2>Widget Constructors</h2>
        <p>Click on a widget name to see its specific options and sub-commands.</p>
        <div style='display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 0.5rem;'>
"
foreach w [lsort $widgets] {
    append ref_html "        <a href='widget_$w.html' style='color:var(--accent); text-decoration:none;'><code>[string totitle $w]</code></a>\n"
}
append ref_html "        </div>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "reference.html"] w]
puts $f $ref_html
close $f

# Individual Widget Pages
foreach w $widgets {
    if {$w in {gutterRendererText gutterRendererPixbuf}} { continue }
    set widget_page_html [generate_header "[string totitle $w] - Gtk4Tcl"]
    append widget_page_html [generate_sidebar $widgets "widget_$w"]
    
    set desc "No description available."
    if {[info exists gcl::descriptions($w)]} { set desc [html_escape $gcl::descriptions($w)] }

    append widget_page_html "<main><h1>[string totitle $w]</h1>"
    append widget_page_html "<p class='widget-description'>$desc</p>"

    if {$w eq "managedTree"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>⚠️ <strong>Deprecated Command</strong></p>
            <p>The <code>gcl::managedTree</code> constructor is deprecated. Use the unified <a href='widget_tree.html'><code>gcl::tree</code></a> instead.</p>
        </div>"
    }

    set css_node [::gcl::css node_class $w]
    if {$css_node ne ""} {
        append widget_page_html "<div class='widget-card'><strong>Default CSS Node Selector:</strong> <code style='font-size: 1.05rem; color: var(--accent); background: var(--code-bg); padding: 0.2rem 0.4rem; border-radius: 4px; font-family: \"Fira Code\", monospace;'>$css_node</code></div>"
    }

    if {$w eq "actionButton"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>Split-Action Megawidget Architecture &amp; Styling</strong></p>
            <p>The <code>gcl::actionButton</code> megawidget provides a split-action button linked to a popover dropdown action selector. It supports semantic CSS classes, flexible layout options, native text-only actions, and internal component introspection.</p>

            <h3>Semantic CSS Selectors</h3>
            <p>The megawidget applies semantic CSS classes to its sub-components, enabling granular styling via <code>gcl::apply_global_css</code> or widget stylesheets:</p>
            <table>
                <tr><th>CSS Class</th><th>Widget Type</th><th>Description</th></tr>
                <tr><td><code>.action-button</code></td><td><code>GtkBox</code></td><td>Root horizontal container wrapping both buttons.</td></tr>
                <tr><td><code>.action-button-main</code></td><td><code>GtkButton</code></td><td>Primary action button that invokes the active action.</td></tr>
                <tr><td><code>.action-button-dropdown</code></td><td><code>GtkMenuButton</code></td><td>Indicator dropdown button opening the selection popover.</td></tr>
                <tr><td><code>.action-button-popover</code></td><td><code>GtkPopover</code></td><td>Popover containing the selectable action items list.</td></tr>
            </table>

            <h3>Layout &amp; Styling Options</h3>
            <table>
                <tr><th>Option</th><th>Type</th><th>Default</th><th>Description</th></tr>
                <tr><td><code>-spacing</code></td><td>int</td><td><code>1</code></td><td>Pixel spacing between the primary action button and dropdown button.</td></tr>
                <tr><td><code>-flat</code></td><td>bool</td><td><code>0</code></td><td>When 1, applies the <code>flat</code> style class to both the primary and dropdown buttons.</td></tr>
                <tr><td><code>-dropdownHasFrame</code></td><td>bool</td><td><code>0</code></td><td>Whether the dropdown menu button renders a visible border/frame.</td></tr>
                <tr><td><code>-buttonStyleClass</code></td><td>string</td><td><code>\"\"</code></td><td>Additional CSS style class added specifically to the primary button (e.g. <code>suggested-action</code>).</td></tr>
                <tr><td><code>-dropdownStyleClass</code></td><td>string</td><td><code>\"\"</code></td><td>Additional CSS style class added specifically to the dropdown button.</td></tr>
                <tr><td><code>-popoverStyleClass</code></td><td>string</td><td><code>\"\"</code></td><td>Additional CSS style class added to the popover contents container.</td></tr>
                <tr><td><code>-styleClass</code> / <code>-cssClasses</code></td><td>list</td><td><code>{}</code></td><td>CSS style class(es) added to the root container box.</td></tr>
            </table>

            <h3>Native Text-Only Actions Support</h3>
            <p>Action items defined in the <code>-actionMap</code> dictionary do not require an <code>icon</code> key. When <code>icon</code> is omitted or empty, both the main button and the popover list items render cleanly without reserving icon spacing.</p>

            <h3>Internal Component Introspection</h3>
            <p>Access the underlying native GTK child widgets using the <code>component</code> subcommand:</p>
            <ul>
                <li><code>\$actBtn component root</code> — Root <code>GtkBox</code> container</li>
                <li><code>\$actBtn component actionBtn</code> — Primary <code>GtkButton</code></li>
                <li><code>\$actBtn component dropdownBtn</code> — Dropdown indicator <code>GtkMenuButton</code></li>
                <li><code>\$actBtn component popover</code> — <code>GtkPopover</code> dropdown</li>
                <li><code>\$actBtn component popoverBox</code> — Internal <code>GtkBox</code> holding action menu items</li>
            </ul>
        </div>"
    }

    if {$w eq "preferencesDialog"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <h2>Simple Construction Example</h2>
            <p>Create a modal preferences dialog, add one or more schema-driven pages with <code>addPage</code>, and call <code>show</code>:</p>
            <pre><code class='language-tcl'>package require Gtk4Tcl

set ::prefs \[dict create autosave 1 interval 60 theme \"system\"\]

set dlg \[gcl::preferencesDialog \\
    -title \"MyApp Preferences\" \\
    -parent \$mainWin \\
    -prefs \$::prefs \\
    -onApply \[list apply {{newPrefs} {
        set ::prefs \$newPrefs
        puts \"Applied: \$newPrefs\"
    }}\]\]

\$dlg addPage general \"General\" \\
    -subtitle \"Core workspace settings.\" \\
    -rows {
        {key autosave type switch label \"Auto-save:\"      default 1}
        {key interval type spin   label \"Interval (sec):\" default 60 min 10 max 600 step 10}
        {key theme    type choice label \"Theme:\"          default \"system\" values {\"System\" system \"Light\" light \"Dark\" dark}}
    }

\$dlg show</code></pre>
            <p>Supported row types: <code>switch</code>, <code>entry</code>, <code>password</code>, <code>spin</code>, <code>choice</code>, <code>font</code>, <code>color</code>, <code>file</code>, <code>dir</code>, <code>heading</code>, <code>separator</code>, and <code>custom</code>. See <code>demos/widgets/preferences_dialog_demo.tcl</code> and <code>docs/preferencesDialog.md</code> for full details.</p>
        </div>"
    }

    if {$w eq "window"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent);'>
            <p><strong>Note on Window Positioning:</strong> GTK4 does not natively support direct window positioning (moving a window to specific x,y coordinates) on modern backends like Wayland. For applications that require precise window placement (e.g., using <code>-x</code>, <code>-y</code>, <code>-geometry</code>, or <code>center</code>), you must enable the X11 backend by setting the environment variable:</p>
            <code>export GDK_BACKEND=x11</code>
        </div>"
    }

    if {$w eq "notebook"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p><strong>Note on Notebook Styling:</strong> In GTK4, applying CSS via the <code>-style</code> option only styles the root <code>notebook</code> node and does not cascade to child elements like <code>tabs</code> or <code>label</code>. To style individual notebook tabs, you must apply the CSS globally using <code>gcl::apply_global_css</code>. You can scope your CSS to a specific notebook by giving it a custom class using the <code>-cssClasses</code> option.</p>
        </div>"
    }

    if {$w eq "sourceView"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>GtkSourceView Gutter Management Subcommand</strong></p>
            <p>The <code>gutter</code> subcommand allows you to directly create, insert, reorder, and remove gutter renderers (text or icon/pixbuf). Renderers are drawn on a per-line basis and are highly customizable.</p>
            
            <h3>Gutter Renderers Syntax</h3>
            <ul>
                <li><strong>Create and Insert Gutter Renderer Inline:</strong><br/>
                    <code>\$view gutter &lt;left|right&gt; insert &lt;text|pixbuf&gt; ?priority? ?options?</code><br/>
                    Creates a renderer of the specified type (<code>text</code> or <code>pixbuf</code>), applies the provided options, inserts it into the gutter, and returns the newly created renderer's command name (e.g. <code>grt1</code> or <code>grp1</code>).
                </li>
                <li><strong>Insert Existing Renderer:</strong><br/>
                    <code>\$view gutter &lt;left|right&gt; insert &lt;renderer_cmd&gt; ?priority?</code>
                </li>
                <li><strong>Remove / Reorder Renderer:</strong><br/>
                    <code>\$view gutter &lt;left|right&gt; remove &lt;renderer_cmd&gt;</code><br/>
                    <code>\$view gutter &lt;left|right&gt; reorder &lt;renderer_cmd&gt; &lt;priority&gt;</code>
                </li>
            </ul>

            <h3>Supported Options for inline creation:</h3>
            <table>
                <tr><th>Option</th><th>Type</th><th>Description</th></tr>
                <tr><td><code>-onQueryData</code></td><td>script</td><td>Callback run once per visible line. Substitutions: <code>%L</code> (line number, 0-indexed), <code>%R</code> (renderer command name). Within the script, configure the renderer with the content to display.</td></tr>
                <tr><td><code>-text</code></td><td>string</td><td>(text only) Static text to show next to all lines.</td></tr>
                <tr><td><code>-markup</code></td><td>string</td><td>(text only) Static Pango markup to show next to all lines.</td></tr>
                <tr><td><code>-iconName</code></td><td>string</td><td>(pixbuf only) Static named icon to show next to all lines.</td></tr>
                <tr><td><code>-xpad / -ypad</code></td><td>int</td><td>Horizontal/vertical padding in pixels.</td></tr>
                <tr><td><code>-xalign / -yalign</code></td><td>float</td><td>Horizontal/vertical alignment of the content within the cell (0.0 to 1.0).</td></tr>
                <tr><td><code>-alignmentMode</code></td><td>string</td><td>Alignment mode: <code>cell</code>, <code>first</code>, or <code>last</code>.</td></tr>
            </table>

            <h3>Dynamic Gutter Renderer Callback Example</h3>
            <pre><code class='language-tcl'># 1. Create a sourceView and add a text renderer to its left gutter:
set tv \[gcl::sourceView -wrapMode word\]
set grt \[\$tv gutter left insert text 10 -xpad 4 -onQueryData {query_cb %L %R}\]

# 2. In your callback, dynamically update the text/markup per line:
proc query_cb {line renderer} {
    # Highlight lines 0 and 5
    if {\$line == 0} {
        \$renderer configure -markup \"&lt;span color=&#39;red&#39;&gt;&lt;b&gt;START&lt;/b&gt;&lt;/span&gt;\"
    } elseif {\$line == 5} {
        \$renderer configure -text \"MARK 5\"
    } else {
        \$renderer configure -text \"\" ;# Clear for other lines
    }
}</code></pre>
        </div>"
    }

    if {$w eq "shortcutsSection" || $w eq "shortcutsGroup" || $w eq "shortcutsShortcut"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>Keyboard Shortcuts Component</strong></p>
            <p>This widget represents a component used within a <code>gcl::shortcutsWindow</code> dialog layout hierarchy to display structured keyboard shortcuts.</p>
        </div>"
    }

    if {$w eq "common"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>⚠️ <strong>Configuration Specification Only</strong></p>
            <p>This page documents the global configuration parameters shared across <strong>all Gtk4Tcl widgets</strong> (e.g., <code>-margin</code>, <code>-visible</code>, <code>-sensitive</code>, <code>-halign</code>). It is not a standalone widget constructor.</p>
        </div>"
    }

    if {$w eq "textTag"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>Text Buffer Object Model Only</strong></p>
            <p>These options represent the attributes configured on text tag objects. This is not a standalone widget constructor and is instead created, configured, and managed via the parent <code>gcl::text</code> widget's <code>tag</code> subcommand:</p>
            <pre><code class='language-tcl'># Example usage:
\$text tag create myTag -foreground \"red\" -weight \"bold\"
\$text tag configure myTag -background \"yellow\"
\$text tag add myTag 1.0 1.10

# Undo tag formatting (or redo):
\$text undo
\$text redo</code></pre>
        </div>"
    }

    if {$w eq "textMark"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>Text Buffer Object Model Only</strong></p>
            <p>These options represent the attributes configured on text mark objects. This is not a standalone widget constructor and is instead created, moved, and managed via the parent <code>gcl::text</code> widget's <code>mark</code> subcommand:</p>
            <pre><code class='language-tcl'># Example usage:
\$text mark create myMark \"insert\"
\$text mark move myMark 2.5
set pos \[\$text mark getIndex myMark\]</code></pre>
        </div>"
    }

    if {$w eq "timer"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>GLib Monotonic Clock Object</strong></p>
            <p>This is not a visual widget, but a high-precision monotonic clock object wrapping GLib's GTimer API. It is ideal for measuring time intervals accurately without event loop latency or blocking drift.</p>
            <pre><code class='language-tcl'># Example usage:
set t \[gcl::timer\]
\$t start
# ... do work ...
puts \"Elapsed: \[\$t elapsed\] seconds\"
\$t destroy</code></pre>
        </div>"
    }

    if {$w eq "assistant"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>Pure-Tcl Wizard Widget</strong></p>
            <p>The <code>gcl::assistant</code> widget is a composite widget providing a multi-page wizard interface. It replaces the native <code>GtkAssistant</code> which was removed in GTK4. It supports linear/wizard-style navigation, sidebar progress lists, custom headers, and per-page completion gating.</p>
        </div>"
    }

    if {$w eq "equalizer"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>Cairo Neon-Glow Equalizer Widget</strong></p>
            <p>The <code>gcl::equalizer</code> widget is a premium compound widget that renders interactive audio frequency faders using a Cairo canvas. It features a customizable list of frequency bands, preamp gain adjustment, preset curves selection (with linear interpolation mapping), bypass toggle, and an active neon/LED glow aesthetic.</p>
        </div>"
    }

    if {$w eq "webcam"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>Native GTK4 GStreamer Webcam Widget</strong></p>
            <p>The <code>gcl::webcam</code> widget is a premium compound widget that integrates real-time webcam video stream handling using GStreamer's <code>gtksink</code> native widget. It features hardware configuration options (device path, resolution, FPS), runtime controls (play, pause, stop, snapshot), and a modern overlay user interface (HUD) with interactive controls and a status indicator.</p>
        </div>"
    }

    if {$w eq "waveform"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>Native GTK4 Cairo + GStreamer Waveform Visualizer</strong></p>
            <p>The <code>gcl::waveform</code> widget is a custom visualization widget that renders interactive audio waveforms using Cairo drawing primitives. It features asynchronous GStreamer decoding for non-blocking peak extraction, progress highlighting, customizable rounded-cap bars, and seek gesture callbacks.</p>
        </div>"
    }

    if {$w eq "filmStrip"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>Native GTK4 GStreamer FilmStrip Widget</strong></p>
            <p>The <code>gcl::filmStrip</code> widget is a custom widget that extracts and displays a horizontal strip of video frame thumbnails from a local video file. It leverages GStreamer decoding and asynchronous pipe reads to generate image previews without blocking the user interface, supporting customizable frame count, width, height, and click callbacks mapping to specific timestamps.</p>
        </div>"
    }

    if {$w eq "pixbuf"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>GdkPixbuf Image Buffer Object</strong></p>
            <p>The <code>gcl::pixbuf</code> object is an off-screen image buffer wrapping GdkPixbuf and Cairo drawing APIs. It is ideal for loading, editing, filtering, and drawing graphics or text before displaying them or saving them to disk.</p>
            <pre><code class='language-tcl'># Example usage:
set pb \[gcl::pixbuf -width 200 -height 200\]
\$pb draw {
    set_source_rgb 0 0 1
    rectangle 20 20 160 160
    fill
}
\$pb save \"output.png\"
\$pb destroy</code></pre>
        </div>"
    }

    if {$w eq "gutterRendererText"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>GtkSourceView Gutter Text Renderer Component</strong></p>
            <p>The <code>gcl::gutterRendererText</code> is a helper object for <code>gcl::sourceView</code> to render custom text or Pango markup in the gutter per line. It is not a standalone widget and must be inserted into a side gutter of a <code>sourceView</code>.</p>
            <h3>Usage Context</h3>
            <ol>
                <li>Create the renderer object: <code>set r \[gcl::gutterRendererText -onQueryData {my_callback %L %R}\]</code></li>
                <li>Insert it into a view's gutter (left or right) at a given priority: <code>\$my_view gutter left insert \$r 10</code></li>
                <li>In your callback, query your backend data for the given line number <code>%L</code> (0-indexed) and configure the renderer <code>%R</code> with the text or Pango markup to display for that line:</li>
            </ol>
            <pre><code class='language-tcl'>proc my_callback {line renderer} {
    # e.g., show page numbers or custom line markers
    if {\$line == 10} {
        \$renderer configure -text \"PAGE 2\" -markup \"&lt;b&gt;&lt;span foreground=&#39;blue&#39;&gt;PAGE 2&lt;/span&gt;&lt;/b&gt;\"
    } else {
        \$renderer configure -text \"\"
    }
}</code></pre>
        </div>"
    }

    if {$w eq "gutterRendererPixbuf"} {
        append widget_page_html "
        <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
            <p>ℹ️ <strong>GtkSourceView Gutter Icon Renderer Component</strong></p>
            <p>The <code>gcl::gutterRendererPixbuf</code> is a helper object for <code>gcl::sourceView</code> to render custom icons or pixbufs in the gutter per line (e.g. for bookmarks, breakpoints, or errors). It is not a standalone widget and must be inserted into a side gutter of a <code>sourceView</code>.</p>
            <h3>Usage Context</h3>
            <ol>
                <li>Create the renderer object: <code>set r \[gcl::gutterRendererPixbuf -onQueryData {my_callback %L %R}\]</code></li>
                <li>Insert it into a view's gutter (left or right) at a given priority: <code>\$my_view gutter left insert \$r 10</code></li>
                <li>In your callback, query your backend data for the given line number <code>%L</code> (0-indexed) and configure the renderer <code>%R</code> with the icon name to display for that line (or empty string to hide):</li>
            </ol>
            <pre><code class='language-tcl'>proc my_callback {line renderer} {
    # e.g., display a bookmark icon on line 5
    if {\$line == 5} {
        \$renderer configure -iconName \"user-bookmarks-symbolic\"
    } else {
        \$renderer configure -iconName \"\"
    }
}</code></pre>
        </div>"
    }

    if {[lsearch -exact {common textTag textMark} $w] == -1} {
        if {$w eq "timer"} {
            append widget_page_html "<div class='widget-card'><h3>Constructor</h3><code>gcl::timer</code></div>"
        } else {
            append widget_page_html "<div class='widget-card'><h3>Constructor</h3><code>gcl::$w ?options?</code></div>"
        }
    }

    set universal_options {
        {-style {Raw CSS data to apply directly to the widget.} {string} {}}
        {-cssFile {Path to an external CSS file to load and apply.} {string} {}}
    }

    # Combine widget specific and common options
    set all_options {}
    
    # 1. Widget specific
    dict for {opt entry} $widget_data($w) {
        set mode [lindex $entry 0]
        set gtk_val [lindex $entry 1]
        set gtk_type [lindex $entry 2]
        set odesc ""
        set curr $w
        while {$curr ne ""} {
            if {[info exists gcl::descriptions($curr,$opt)]} {
                set odesc [html_escape $gcl::descriptions($curr,$opt)]
                break
            }
            set curr [gcl::get_parent_type $curr]
        }
        if {$odesc eq "" && [info exists gcl::descriptions(common,$opt)]} {
            set odesc [html_escape $gcl::descriptions(common,$opt)]
        }
        
        set values ""
        if {$mode eq "signal"} { 
            set gtk_type "callback" 
            set values "<code>([join $gtk_type ", "])</code>" ;# Wait, gtk_type is 'callback' now
            set values "<code>([join $gtk_val ", "])</code>"
        } elseif {$gtk_type eq "enum"} {
            # Try to find valid values
            if {$opt eq "-orientation"} { set values "horizontal, vertical"
            } elseif {$opt eq "-hPolicy" || $opt eq "-vPolicy"} { set values [join [dict keys $gcl::policy_map] ", "]
            } elseif {$gtk_val eq "wrap-mode"} { set values [join [dict keys $gcl::wrap_mode_map] ", "]
            } elseif {$gtk_val eq "selection-mode"} { set values [join [dict keys $gcl::selection_mode_map] ", "]
            } elseif {$gtk_val eq "justification" || $gtk_val eq "justify"} { set values [join [dict keys $gcl::justification_map] ", "]
            } elseif {$gtk_val eq "natural-wrap-mode"} { set values [join [dict keys $gcl::natural_wrap_mode_map] ", "]
            } elseif {$gtk_val eq "icon-size"} { set values [join [dict keys $gcl::icon_size_map] ", "]
            } elseif {$gtk_val eq "value-pos"} { set values [join [dict keys $gcl::position_type_map] ", "]
            } elseif {$gtk_val eq "input-purpose"} { set values [join [dict keys $gcl::input_purpose_map] ", "]
            }
        } elseif {$gtk_type eq "bool"} {
            set values "0, 1"
        }

        lappend all_options [list $opt $gtk_type $odesc $values "$mode: $gtk_val"]
    }
    
    # 2. Common options (if not already defined for widget)
    if {[gcl::is_widget_type $w]} {
        dict for {opt entry} $gcl::options(common) {
            if {[dict exists $widget_data($w) $opt]} continue
            set mode [lindex $entry 0]
            set gtk_val [lindex $entry 1]
            set gtk_type [lindex $entry 2]
            set odesc ""
            if {[info exists gcl::descriptions(common,$opt)]} {
                set odesc [html_escape $gcl::descriptions(common,$opt)]
            }
            
            set values ""
            if {$mode eq "signal"} { 
                set gtk_type "callback" 
                set values "<code>([join $gtk_val ", "])</code>"
            } elseif {$gtk_type eq "enum"} {
                 if {$opt eq "-halign" || $opt eq "-valign"} { set values "fill, start, end, center, baseline" }
            } elseif {$gtk_type eq "bool"} {
                set values "0, 1"
            }

            lappend all_options [list $opt $gtk_type $odesc $values "$mode: $gtk_val"]
        }

        # 3. Universal CSS/Style options
        foreach item $universal_options {
            set opt [lindex $item 0]
            set desc [lindex $item 1]
            set type [lindex $item 2]
            lappend all_options [list $opt $type $desc "" "special: css"]
        }
    }

    if {[llength $all_options] > 0} {
        append widget_page_html "<h2>Supported Options</h2>"
        append widget_page_html "<table><tr><th>Option</th><th>Type</th><th>Description</th><th>Values / Args</th><th>GTK Map</th></tr>"
        foreach item [lsort -index 0 $all_options] {
            lassign $item opt type odesc values map
            append widget_page_html "<tr><td><code>[html_escape $opt]</code></td><td>[html_escape $type]</td><td>$odesc</td><td><small>$values</small></td><td><small>[html_escape $map]</small></td></tr>"
        }
        append widget_page_html "</table>"
    }

    if {$w eq "text"} {
        append widget_page_html "<h2 id='offsets'>Offset Keywords</h2>"
        append widget_page_html "<p>The following keywords can be used in place of <code>line.char</code> indices for precise positioning:</p>"
        append widget_page_html "<table><tr><th>Keyword</th><th>Description</th></tr>"
        dict for {kw kdesc} $gcl::text_offsets {
            append widget_page_html "<tr><td><code>$kw</code></td><td>[html_escape $kdesc]</td></tr>"
        }
        append widget_page_html "</table>"
    }
    
    append widget_page_html "<h2>Supported Commands</h2>"
    append widget_page_html "<div class='widget-card'>"
    if {[gcl::is_widget_type $w]} {
        append widget_page_html "<h3>Universal Commands</h3>"
        append widget_page_html "<ul class='command-list'>"
        foreach item $universal_cmds { 
            set c [lindex $item 0]
            set opts [lindex $item 1]
            set opt_str [expr {[llength $opts] > 0 ? " <small style='opacity:0.7'>([html_escape [join $opts ", "]])</small>" : ""}]
            set cdesc ""
            set found 0
            set curr $w
            while {$curr ne ""} {
                if {[info exists gcl::descriptions($curr,$c)]} {
                    set cdesc " - [html_escape $gcl::descriptions($curr,$c)]"
                    set found 1
                    break
                }
                set curr [gcl::get_parent_type $curr]
            }
            if {!$found && [info exists gcl::descriptions(universal,$c)]} { 
                set cdesc " - [html_escape $gcl::descriptions(universal,$c)]" 
            }
            append widget_page_html "<li><code>[html_escape $c]</code>$opt_str$cdesc</li>" 
        }
        append widget_page_html "</ul>"
    }
    
    if {[dict exists $widget_cmds $w]} {
        append widget_page_html "<h3>$w Specific Commands</h3>"
        append widget_page_html "<ul class='command-list'>"
        foreach item [dict get $widget_cmds $w] { 
            set c [lindex $item 0]
            # Strip tags for lookup
            set pure_c [regsub -all {<[^>]+>} $c ""]
            set sub_cmds [lindex $item 1]
            set cdesc ""
            set curr $w
            while {$curr ne ""} {
                if {[info exists gcl::descriptions($curr,$pure_c)]} {
                    set cdesc " - [html_escape $gcl::descriptions($curr,$pure_c)]"
                    break
                }
                set curr [gcl::get_parent_type $curr]
            }
            
            append widget_page_html "<li><code>$c</code>$cdesc"
            if {[llength $sub_cmds] > 0} {
                append widget_page_html "<br/><small style='opacity:0.8'><strong>Sub-commands:</strong> [join $sub_cmds ", "]</small>"
                append widget_page_html "<ul class='sub-command-list'>"
                foreach sc [lsort $sub_cmds] {
                    if {$sc eq "cmds" || $sc eq "options"} continue
                    set scdesc ""
                    set curr $w
                    while {$curr ne ""} {
                        if {[info exists gcl::descriptions($curr,$pure_c,$sc)]} {
                            set scdesc " - [html_escape $gcl::descriptions($curr,$pure_c,$sc)]"
                            break
                        }
                        set curr [gcl::get_parent_type $curr]
                    }
                    append widget_page_html "<li><code>$sc</code>$scdesc</li>"
                }
                append widget_page_html "</ul>"
            }
            append widget_page_html "</li>"
        }
        append widget_page_html "</ul>"
    }
    
    if {$w eq "canvas"} {
        append widget_page_html "<h2>Item Properties (for itemConfigure)</h2>"
        append widget_page_html "<p>The following options can be used with <code>itemConfigure</code> and <code>create</code> to modify specific items:</p>"
        append widget_page_html "<table><tr><th>Option</th><th>Type</th><th>Description</th></tr>"
        foreach {opt type desc} {
            -fill {color|patternID} {Interior color or pattern.}
            -outline {color} {Border/stroke color.}
            -width {float} {Border thickness.}
            -tags {list} {Tags for grouping and binding.}
            -rotate {float} {Rotation in degrees (clockwise).}
            -scale {float|list} {Scale factor or {sx sy} list.}
            -pivot {list} {Center of transformation {x y} (alias: -origin).}
            -origin {list} {Alias for -pivot.}
            -translate {list} {Post-transform offset {dx dy}.}
            -dash {list} {Dash pattern (e.g. {4 4}).}
            -cap {string} {Line cap style: butt, round, square.}
            -join {string} {Line join style: miter, round, bevel.}
            -shadow {list} {Drop shadow: {dx dy color alpha}.}
            -clip {list} {Clipping path: {type coords}.}
            -text {string} {Text content (text items only).}
            -font {string} {Pango font description.}
            -image {id|path} {Image ID or file path.}
            -hidden {bool} {Whether the item is hidden.}
        } {
            append widget_page_html "<tr><td><code>$opt</code></td><td><code>$type</code></td><td>$desc</td></tr>"
        }
        append widget_page_html "</table>"

        append widget_page_html "<h2>Gradient & Pattern Options</h2>"
        append widget_page_html "<p>Options for <code>gradient create</code> and <code>pattern configure</code>:</p>"
        append widget_page_html "<table><tr><th>Option</th><th>Type</th><th>Description</th></tr>"
        foreach {opt type desc} {
            -stops {list} {A list of {offset color} pairs for linear/radial gradients.}
            -extend {string} {Extend mode: none, repeat, reflect, pad.}
            -scale {float|list} {Scale factor for the pattern matrix.}
        } {
            append widget_page_html "<tr><td><code>$opt</code></td><td><code>$type</code></td><td>$desc</td></tr>"
        }
        append widget_page_html "</table>"

        append widget_page_html "<h2>Image Creation</h2>"
        append widget_page_html "<p>Supported types for <code>image create</code>:</p>"
        append widget_page_html "<table><tr><th>Type</th><th>Arguments</th><th>Description</th></tr>"
        foreach {type args desc} {
            file {path} {Load a raster image (PNG, JPG, etc.) from disk.}
            svg {path} {Load and render an SVG file as a Cairo surface.}
            svg_data {string} {Render SVG data from a string.}
            empty {{w h}} {Create a blank transparent surface of size w x h.}
        } {
            append widget_page_html "<tr><td><code>$type</code></td><td><code>$args</code></td><td>$desc</td></tr>"
        }
        append widget_page_html "</table>"

        append widget_page_html "<h2>Export Formats</h2>"
        append widget_page_html "<p>Formats supported by the <code>save</code> command:</p>"
        append widget_page_html "<table><tr><th>Format</th><th>Extension</th><th>Description</th></tr>"
        foreach {fmt ext desc} {
            image {.png} {Standard PNG raster image.}
            svg {.svg} {Scalable Vector Graphics (native Cairo export).}
            pdf {.pdf} {Portable Document Format (native Cairo export).}
        } {
            append widget_page_html "<tr><td><code>$fmt</code></td><td><code>$ext</code></td><td>$desc</td></tr>"
        }
        append widget_page_html "</table>"
    }
    append widget_page_html "</div>"

    if {[dict exists $widget_samples $w]} {
        append widget_page_html "<h2>Usage Example</h2>"
        append widget_page_html "<div class='widget-card'><pre><code class='language-tcl'>[html_escape_code [dict get $widget_samples $w]]</code></pre></div>"
    }

    append widget_page_html "</main></div></body></html>"
    
    set f [open [file join $out_dir "widget_$w.html"] w]
    puts $f $widget_page_html
    close $f
}

# Index Page
set index_html [generate_header "Introduction - Gtk4Tcl"]
append index_html [generate_sidebar $widgets "index"]
append index_html "<main>
    <h1>Welcome to Gtk4Tcl</h1>
    <p>Gtk4Tcl is a modern, robust, and lightweight Tcl extension that provides high-performance bindings to the GTK 4 library using FFI (Foreign Function Interface).</p>
    
    <div class='widget-card'>
        <h2>Key Features</h2>
        <ul>
            <li><strong>Minimal Dependencies</strong>: No C compiler required for use; only Tcl and GTK4 libraries.</li>
            <li><strong>Fast & Light</strong>: Direct FFI calls ensure minimal overhead.</li>
            <li><strong>Tcl/Tk Methodology</strong>: Retains the native command and option-based workflow characteristic of the Tcl/Tk ecosystem.</li>
            <li><strong>Full GTK4 Power</strong>: Support for modern widgets, GProperty system, and CSS styling.</li>
        </ul>
    </div>

    <div class='widget-card' style='border-left: 4px solid var(--accent);'>
        <p><strong>Note on Window Positioning:</strong> GTK4 does not natively support direct window positioning (moving a window to specific x,y coordinates) on modern backends like Wayland. For applications that require precise window placement (e.g., using <code>-x</code>, <code>-y</code>, or <code>center</code>), you must enable the X11 backend by setting the environment variable:</p>
        <code>export GDK_BACKEND=x11</code>
    </div>

    <div class='widget-card'>
        <h2>Project Statistics</h2>
        <p>Gtk4Tcl is engineered for performance and minimal footprint.</p>
        <table>
            <tr><th>Metric</th><th>Value</th></tr>
            <tr><td><strong>Library Version</strong></td><td>$gcl::LIBRARY_VERSION</td></tr>
            <tr><td><strong>Tcl Version</strong></td><td>[info patchlevel]</td></tr>
            <tr><td><strong>GTK Runtime</strong></td><td>[gtk_ffi::call gtk_get_major_version uint].[gtk_ffi::call gtk_get_minor_version uint].[gtk_ffi::call gtk_get_micro_version uint]</td></tr>
            <tr><td><strong>Core Footprint</strong></td><td>~244 KB (Tcl logic + FFI bridge)</td></tr>
            <tr><td><strong>Max Verified Data Load</strong></td><td>10,000+ items (ColumnView)</td></tr>
            <tr><td><strong>Startup Latency</strong></td><td>~85ms (Dashboard)</td></tr>
            <tr><td><strong>Documentation Coverage</strong></td><td>100% of exposed gcl:: APIs</td></tr>
        </table>
    </div>

    <h2>Getting Started</h2>
    <p>Check out the <a href='tutorial.html' style='color:var(--accent);'>Beginner's Tutorial</a> to see how easy it is to build your first Gtk4Tcl application.</p>

    <div class='widget-card'>
        <h2>Demos and Examples</h2>
        <p>The library includes a comprehensive suite of interactive demonstrations:</p>
        <ul>
            <li><strong>Interactive Dashboard</strong>: Run <code>tclsh Gtk4Tcl_Dashboard.tcl</code> to explore all features.</li>
            <li><strong>Master Integration</strong>: See <code>demos/integration/list_tree_master_demo.tcl</code> for a complex real-world example.</li>
            <li><strong>Widget Samples</strong>: Dozens of scripts in the <code>demos/</code> directory showing individual widget usage.</li>
            <li><strong>Online Demos</strong>: View more examples in the <a href='https://github.com/wjgiddings/Gtk4Tcl/tree/main/demos' style='color:var(--accent);'>GitHub Demos Repository</a>.</li>
        </ul>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "index.html"] w]
puts $f $index_html
close $f

# Tutorial Page
set tutorial_html [generate_header "Beginner's Tutorial - Gtk4Tcl"]
append tutorial_html [generate_sidebar $widgets "tutorial"]
append tutorial_html "<main>
    <h1>Beginner's Tutorial</h1>
    <p>Building a Gtk4Tcl application is straightforward. Below is a simple \"Hello World\" example.</p>
    
    <div class='widget-card'>
        <pre><code class='language-tcl'>package require Gtk4Tcl\n\n# Initialize\ngcl::init\n\n# Create a window\nset win \[gcl::window -title \"Hello Gtk4Tcl\" -width 300 -height 200\]\n\n# Add a button\nset btn \[gcl::button -text \"Click Me!\" -onClicked { puts \"Hello, World!\" }\]\n\$win add \$btn\n\n# Show and run\n\$win show\ngcl::mainLoop</code></pre>
    </div>

    <h3>Step-by-Step Breakdown</h3>
    <ol>
        <li><strong>Initialize</strong>: <code>gcl::init</code> sets up the GTK environment.</li>
        <li><strong>Construct Widgets</strong>: <code>gcl::window</code> and <code>gcl::button</code> create the UI elements.</li>
        <li><strong>Configure</strong>: Options like <code>-title</code> and <code>-text</code> define look and feel.</li>
        <li><strong>Handle Events</strong>: Use signal options like <code>-onClicked</code> to respond to user actions.</li>
        <li><strong>Run</strong>: <code>gcl::mainLoop</code> starts the event-driven execution.</li>
    </ol>
</main></div></body></html>"

set f [open [file join $out_dir "tutorial.html"] w]
puts $f $tutorial_html
close $f

# Dependencies Page
set dep_html [generate_header "External Dependencies - Gtk4Tcl"]
append dep_html [generate_sidebar $widgets "dependencies"]
append dep_html "<main>
    <h1>External Dependencies</h1>
    <p>Gtk4Tcl relies on a few external command-line dependencies to provide various features. While Gtk4Tcl itself uses FFI and doesn't require C compilation, some widgets execute external tools.</p>
    
    <div class='widget-card'>
        <h2>LaTeX and Mathematics</h2>
        <ul>
            <li><strong><code>latex</code></strong>: Used to compile mathematical strings into DVI format.</li>
            <li><strong><code>dvipng</code></strong>: Used to convert the compiled DVI files into PNG images that can be loaded into widgets.</li>
            <li><strong><code>dvisvgm</code></strong>: Used to convert compiled DVI, PDF, and EPS files into scalable vector SVG graphics.</li>
        </ul>
        <p>These are utilized by the <code>insertLatex</code>, <code>pixbuf_fromLatex</code>, and <code>svg_fromLatex</code> functions.</p>
    </div>

    <div class='widget-card'>
        <h2>Graphviz and DOT Graphs</h2>
        <ul>
            <li><strong><code>dot</code>, <code>neato</code>, <code>fdp</code>, etc.</strong>: Graphviz tools used to render DOT graph strings into raster PNG images or scalable SVG vectors.</li>
        </ul>
        <p>These are utilized by the <code>insertDot</code>, <code>pixbuf_fromDot</code>, and <code>svg_fromDot</code> functions.</p>
    </div>

    <div class='widget-card'>
        <h2>System Utilities</h2>
        <ul>
            <li><strong><code>gst-discoverer-1.0</code></strong>: A GStreamer tool used by the <code>filmStrip</code> widget to extract metadata (like duration) from video files.</li>
            <li><strong><code>enchant-lsmod-2</code></strong>: Used by the <code>spell</code> checker integration to list the available spelling dictionaries on the system.</li>
            <li><strong><code>pkg-config</code></strong>: Used by the internal linting tool (<code>Gtk4Tcl_Lint.tcl</code>) to verify that the <code>gtk4</code> and <code>libadwaita-1</code> libraries are installed on the system.</li>
        </ul>
    </div>

    <div class='widget-card'>
        <h2>JSON Parsing</h2>
        <ul>
            <li><strong><code>jo</code></strong> &amp; <strong><code>jq</code></strong>: Used extensively in <code>json_shell_utils.tcl</code> to rapidly build and parse JSON data from the shell.</li>
            <li><strong><code>base64</code></strong>: Used alongside <code>jq</code> to decode embedded base64 data streams.</li>
        </ul>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "dependencies.html"] w]
puts $f $dep_html
close $f

# Markup Page
set markup_html [generate_header "Pango Markup Strings - Gtk4Tcl"]
append markup_html [generate_sidebar $widgets "markup"]
append markup_html "<main>
    <h1>Pango Markup Strings</h1>
    <p>Many Gtk4Tcl widgets support Pango markup, allowing you to style text using simple HTML-like tags.</p>
    
    <div class='widget-card'>
        <h3>Example Markup</h3>
        <pre><code class='language-tcl'>&lt;b&gt;bold&lt;/b&gt;\n&lt;i&gt;italic&lt;/i&gt;\n&lt;span color=\"red\"&gt;colored text&lt;/span&gt;</code></pre>
    </div>

    <h3>Supported Tags</h3>
    <div class='widget-card'>
        <h4>Headers</h4>
        <table>
            <tr><th>Tag</th><th>Description</th></tr>
            <tr><td><code>&lt;h1&gt;</code> to <code>&lt;h5&gt;</code></td><td>Header levels 1 to 5 with decreasing size and weight.</td></tr>
        </table>
        
        <h4>Basic Formatting</h4>
        <table>
            <tr><th>Tag</th><th>Description</th></tr>
            <tr><td><code>&lt;b&gt;</code></td><td>Bold text</td></tr>
            <tr><td><code>&lt;i&gt;</code></td><td>Italic text</td></tr>
            <tr><td><code>&lt;u&gt;</code></td><td>Underlined text</td></tr>
            <tr><td><code>&lt;s&gt;</code></td><td>Strikethrough text</td></tr>
            <tr><td><code>&lt;small&gt;</code></td><td>Smaller font size</td></tr>
            <tr><td><code>&lt;big&gt;</code></td><td>Larger font size</td></tr>
            <tr><td><code>&lt;tt&gt;</code></td><td>Monospace font</td></tr>
            <tr><td><code>&lt;sub&gt;</code></td><td>Subscript text</td></tr>
            <tr><td><code>&lt;sup&gt;</code></td><td>Superscript text</td></tr>
            <tr><td><code>&lt;note&gt;</code></td><td>Yellow background highlighting with black text</td></tr>
        </table>

        <h4>Advanced Styling (Span Attributes)</h4>
        <p>Gtk4Tcl supports several attributes within the <code>&lt;span&gt;</code> tag for precise control:</p>
        <table>
            <tr><th>Attribute</th><th>Examples / Values</th></tr>
            <tr><td><code>color</code>, <code>foreground</code></td><td>black, blue, cyan, gray, green, magenta, orange, red, white, yellow</td></tr>
            <tr><td><code>background</code></td><td>Sets the background color (same colors as above)</td></tr>
            <tr><td><code>size</code></td><td>xx-small, x-small, small, medium, large, x-large, xx-large</td></tr>
            <tr><td><code>weight</code></td><td>light, normal, bold, ultrabold, heavy</td></tr>
            <tr><td><code>stretch</code></td><td>ultracondensed to ultraexpanded</td></tr>
            <tr><td><code>variant</code></td><td>normal, smallcaps</td></tr>
            <tr><td><code>underline</code></td><td>none, single, double, low, error</td></tr>
            <tr><td><code>face</code></td><td>sans, serif, monospace</td></tr>
        </table>
        <p>Example: <code>&lt;span color='red' weight='bold'&gt;Attention!&lt;/span&gt;</code></p>
    </div>

    <p>To use markup in a widget, ensure the <code>-useMarkup</code> option is set to 1.</p>
</main></div></body></html>"

set f [open [file join $out_dir "markup.html"] w]
puts $f $markup_html
close $f

# Markdown Rendering Page
set markdown_html [generate_header "Markdown Rendering - Gtk4Tcl"]
append markdown_html [generate_sidebar $widgets "markdown"]
append markdown_html "<main>
    <h1>Markdown Rendering</h1>
    <p>Gtk4Tcl widgets including <code>gcl::text</code>, <code>gcl::sourceView</code>, and <code>gcl::label</code> feature native Markdown rendering support. This allows developers to load raw Markdown content directly into a widget and have it formatted automatically &mdash; including headings, bold, italic, inline code, and tables.</p>

    <div class='widget-card'>
        <h2>Use Cases: Why and When to Use</h2>
        <ul>
            <li><strong>Reading AI Responses:</strong> Most AI/LLM models return responses formatted in Markdown. By enabling Markdown rendering on your response view, you can immediately display headings, code blocks, bullet points, and tables in a clean, readable layout without writing custom text parsing logic.</li>
            <li><strong>Documentation Viewers:</strong> Build native help browsers, readme viewers, or technical manual readers by loading standard Markdown documents.</li>
            <li><strong>Hybrid Selection vs. Interactivity:</strong> Gtk4Tcl's dual-mode table rendering allows you to prioritize either user selection/copy-paste fidelity or interactive layouts.</li>
        </ul>
    </div>

    <div class='widget-card'>
        <h2>Enabling Markdown</h2>
        <p>To enable Markdown rendering, configure your text widget with <code>-useMarkdown 1</code>:</p>
        <pre><code class='language-tcl'>set txt \[gcl::text -useMarkdown 1\]
\$txt set \"# Heading 1\\nThis is **bold** and *italic* text.\"</code></pre>
    </div>

    <div class='widget-card'>
        <h2>Enabling Markdown on a Label</h2>
        <p><code>gcl::label</code> also supports <code>-useMarkdown 1</code>. Tables are always rendered using the Unicode box-drawing strategy, wrapped in a monospace Pango span. This is ideal for lightweight, read-only markdown display without the overhead of a full text view.</p>
        <pre><code class='language-tcl'>set lbl \[gcl::label -useMarkdown 1 -wrap 1\]
\$lbl set \"# Report\\n\\n| Col A | Col B |\\n| --- | --- |\\n| foo | bar |\"

gcl::window -child \$lbl -visible 1</code></pre>
        <p><strong>Note:</strong> <code>gcl::label</code> does not support <code>-dynamicMDTable</code>. All tables are rendered as Unicode box-drawing text. For interactive, resizable column tables, use <code>gcl::text -dynamicMDTable 1</code>.</p>
    </div>

    <div class='widget-card'>
        <h2>Example: Document with a Table</h2>
        <p>Below is a complete example showing how to load a multi-line Markdown string containing a table:</p>
        <pre><code class='language-tcl'># Define a Markdown string with a standard pipe table
set doc \"
# System Report

This is a status report of our core microservices:

| Service | Status | Version |
| :--- | :---: | ---: |
| Web Server | Running | 1.25.0 |
| Database | Running | 16.2 |
| API Gateway | Offline | 3.1.0 |
\"

# Create the text widget and load the document
set txt \[gcl::text -useMarkdown 1 -dynamicMDTable 0\]
\$txt set \$doc</code></pre>
    </div>

    <div class='widget-card'>
        <h2>Supported Markdown Syntax</h2>
        <table>
            <tr><th>Element</th><th>Syntax</th><th>Rendered Style</th></tr>
            <tr><td><strong>Headings</strong></td><td><code># Heading 1</code> to <code>###### Heading 6</code></td><td>Scaled headers (H1 to H6) with corresponding size and weight properties.</td></tr>
            <tr><td><strong>Bold</strong></td><td><code>**text**</code> or <code>__text__</code></td><td>Bold typeface.</td></tr>
            <tr><td><strong>Italics</strong></td><td><code>*text*</code> or <code>_text_</code></td><td>Italic typeface.</td></tr>
            <tr><td><strong>Inline Code</strong></td><td><code>`code`</code></td><td>Monospace font with custom inline padding.</td></tr>
            <tr><td><strong>Fenced Code Blocks</strong></td><td><code>```\\ncode\\n```</code></td><td>Monospace block-level text styled with border borders and padding.</td></tr>
            <tr><td><strong>Blockquotes</strong></td><td><code>&gt; quote</code></td><td>Indented quote block.</td></tr>
            <tr><td><strong>Tables</strong></td><td>Standard pipe-style tables</td><td>On <code>gcl::text</code>: rendered in one of two modes controlled by <code>-dynamicMDTable</code>. On <code>gcl::label</code>: always rendered as Unicode box-drawing grids in a monospace font.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Table Rendering Modes (<code>-dynamicMDTable</code>)</h2>
        <p>Gtk4Tcl supports two different methods for rendering Markdown tables, configurable on the text widget:</p>
        
        <h4>1. Styled Plain-Text Tables (Default: <code>-dynamicMDTable 0</code>)</h4>
        <p>Calculates column widths dynamically and draws clean Unicode box-drawing borders (e.g. ┌, ┬, ┐). Cell text is rendered using a monospace tag.</p>
        <ul>
            <li><strong>Pros:</strong> Full copy-paste support (users can easily drag and select table text to copy), minimal performance overhead, and lightweight rendering.</li>
            <li><strong>Cons:</strong> Columns do not automatically resize with the window; text length determines column sizes at render time.</li>
        </ul>

        <h4>2. Interactive ColumnView Tables (<code>-dynamicMDTable 1</code>)</h4>
        <p>Translates Markdown tables into native GTK4 <code>GtkColumnView</code> widgets embedded directly in the text layout stream.</p>
        <ul>
            <li><strong>Pros:</strong> Interactive column resizing, dynamic window scaling (columns auto-adjust when the text container changes size), and custom GTK cell widget styles.</li>
            <li><strong>Cons:</strong> Harder to copy-paste multiple cells like raw text; slightly higher widget hierarchy overhead.</li>
        </ul>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "markdown.html"] w]
puts $f $markdown_html
close $f

# Text Offsets Page
set offsets_html [generate_header "Offset Keywords - Gtk4Tcl"]
append offsets_html [generate_sidebar $widgets "text_offsets"]
append offsets_html "<main>
    <h1>Offset Keywords</h1>
    <p>The following keywords can be used in place of standard <code>line.char</code> indices inside Gtk4Tcl text widgets (e.g. <code>gcl::text</code> or <code>gcl::sourceView</code>) for precise positioning:</p>
    
    <div class='widget-card'>
        <h2>Available Index Keywords</h2>
        <table>
            <tr><th>Keyword</th><th>Description</th></tr>"
dict for {kw kdesc} $gcl::text_offsets {
    append offsets_html "            <tr><td><code>$kw</code></td><td>[html_escape $kdesc]</td></tr>"
}
append offsets_html "        </table>
    </div>
    
    <div class='widget-card'>
        <h2>Example Usage</h2>
        <pre><code class='language-tcl'># Insert text at the start
\$text insert start \"Hello World\\n\"

# Delete current selection
\$text erase selectionStart selectionEnd

# Move cursor to end of the line
\$text mark move cursor lineEnd</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "text_offsets.html"] w]
puts $f $offsets_html
close $f

# Callbacks Page
set cb_html [generate_header "Signal Callbacks - Gtk4Tcl"]
append cb_html [generate_sidebar $widgets "callbacks"]
append cb_html "<main>
    <h1>Signal Callbacks &amp; Substitutions</h1>
    <p>Gtk4Tcl maps GTK signals to Tcl scripts via options like <code>-onClicked</code> or <code>-onResponse</code>. The framework automatically parses your script and performs percent-based token substitution before evaluation.</p>
    
    <div class='widget-card'>
        <h2>Callback Substitutions</h2>
        <p>The following percent-prefixed strings are automatically substituted within signal handler scripts:</p>
        <table>
            <tr><th>Placeholder</th><th>Description</th></tr>
"
dict for {p desc} $gcl::percent_strings {
    append cb_html "            <tr><td><code>[html_escape $p]</code></td><td>[html_escape $desc]</td></tr>\n"
}
append cb_html "        </table>
        
        <h3 id='nested-callbacks' style='margin-top: 1.5rem;'>Nested Callback Escaping</h3>
        <p>If you are creating a nested widget inside an outer widget's signal handler (e.g., creating a <code>gcl::dialog</code> inside a <code>gcl::button</code>'s <code>-onClicked</code>), the outer widget will aggressively try to substitute tokens like <code>%v</code> or <code>%W</code> before the inner widget is even created.</p>
        <p>To prevent the outer widget from replacing a token meant for the inner widget, you can <strong>escape it</strong> by using two percent signs (<code>%%</code>). The outer widget will consume one percent sign and safely pass the single percent sign down to the inner widget.</p>
        <pre><code class='language-tcl'>gcl::button -onClicked {
    # The outer button substitutes %v with its own text label
    puts \"Outer button value: %v\"
    
    gcl::entry -onChanged {
        # Using %%v protects it from the button. The entry will correctly substitute it when typed in.
        puts \"Entry value: %%v\"
    }
}</code></pre>

        <h3 id='async-execution' style='margin-top: 1.5rem;'>Asynchronous Execution Patterns &amp; Block Guards</h3>
        <p>GTK's user interface runs on a single main loop. If you execute a long-running synchronous command (e.g. downloading a file, calling a slow FFI, or running an intensive mathematical loop) directly inside an event callback, the entire application window will freeze and become unresponsive.</p>
        
        <h4>Block Guard Warning Threshold</h4>
        <p>Gtk4Tcl automatically monitors the execution duration of all signal callbacks. If a callback execution takes longer than the threshold, a warning is printed to <code>stderr</code>:</p>
        <pre><code class='language-plain'>\[Gtk4Tcl Warning\] Callback execution exceeded threshold of 100ms (took 150ms):
  Script: ...
  This blocks the GTK main event loop. Consider running long-running operations asynchronously.</code></pre>
        <p>You can customize or disable this threshold (e.g., set to 0 to disable) by modifying the namespace variable:</p>
        <pre><code class='language-tcl'>set ::gcl::callback_warn_threshold 200 ;# Warning threshold set to 200ms</code></pre>

        <h4>Recommended Asynchronous Patterns</h4>
        <p>To keep the user interface smooth, use the following methods for long tasks:</p>
        <ol>
            <li><strong>Non-blocking Idle/Timer:</strong> Use Tcl's <code>after</code> command to defer execution or break tasks into small chunks:
                <pre><code class='language-tcl'>gcl::button -onClicked {
    # Yield control back to GTK immediately, then execute:
    after 0 {
        do_heavy_computation
    }
}</code></pre>
            </li>
            <li><strong>Background Threading:</strong> For long-running CPU calculations, leverage the Tcl <code>Thread</code> package and communicate results back using thread events.</li>
        </ol>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "callbacks.html"] w]
puts $f $cb_html
close $f

# DnD Page
set dnd_html [generate_header "Drag and Drop - Gtk4Tcl"]
append dnd_html [generate_sidebar $widgets "dnd"]
append dnd_html "<main>
    <h1>Drag and Drop (DnD)</h1>
    <p>Gtk4Tcl provides a high-level API for Drag and Drop operations, supporting both simple synchronous transfers and advanced asynchronous multi-MIME negotiation.</p>
    
    <div class='widget-card'>
        <h2>1. Basic Synchronous DnD</h2>
        <p>For simple use cases like dragging text between widgets, use <code>gcl::dnd::source</code> and <code>gcl::dnd::target</code>.</p>
        <pre><code class='language-tcl'># Source Widget
gcl::dnd::source \$src_btn -actions copy -onPrepare {
    return \[gtk_ffi::content_provider_new_for_string \"My Payload\"\]
}

# Target Widget
gcl::dnd::target \$dst_box -actions copy -onDrop {
    # %v contains the dropped string automatically
    puts \"Received: %v\"
    return 1
}</code></pre>
    </div>

    <div class='widget-card'>
        <h2>2. Asynchronous DnD</h2>
        <p>For complex multi-format data or slow data retrieval, use <code>dropTargetAsync</code> and <code>drop_read_value_async</code>.</p>
        <pre><code class='language-tcl'># Create the async controller
set target \[gcl::dropTargetAsync -formats {text/plain} -actions copy\]
\$target attach \$dst_box

# Handle the drop signal
\$target configure -onDrop {
    set drop %1 ;# GdkDrop pointer
    
    # Read data without blocking the UI
    gtk_ffi::drop_read_value_async \$drop \[gtk_ffi::gtype string\] {
        set data {%V} ;# %V is the async result
        puts \"Async Received: \$data\"
        
        # Must finish the drop operation
        gtk_ffi::call gdk_drop_finish void pointer \$drop int 1
    }
    return 1
}</code></pre>
    </div>

    <div class='widget-card'>
        <h2>3. Canvas Item-Based DnD</h2>
        <p>The <code>gcl::canvas</code> engine supports dragging from and dropping onto individual graphics items via high-level bindings.</p>
        <pre><code class='language-tcl'># Setup the canvas controllers
\$can dndTarget {text/plain} {copy}
\$can dndSource {copy}

# Bind to specific items
\$can bind \$rect &lt;Drag&gt; {
    return \[gtk_ffi::content_provider_new_for_string \"From Rect\"\]
}

\$can bind \$oval &lt;Drop&gt; {
    puts \"Dropped %v on Oval %id\"
    \$can itemconfigure %id -fill \"green\"
}</code></pre>
    </div>

    <div class='widget-card'>
        <h2>4. Placeholder Substitutions</h2>
        <table>
            <tr><th>Placeholder</th><th>Signal</th><th>Description</th></tr>
            <tr><td><code>%0</code></td><td>Any</td><td>The widget or controller ID.</td></tr>
            <tr><td><code>%1</code></td><td>onDrop</td><td>The <code>GdkDrop</code> pointer.</td></tr>
            <tr><td><code>%v</code></td><td>onDrop (Sync)</td><td>The automatically marshalled payload.</td></tr>
            <tr><td><code>%V</code></td><td>Async Read</td><td>The result of <code>drop_read_value_async</code>.</td></tr>
        </table>
    </div>

    <p>See the <code>demos/widgets/dnd_async_demo.tcl</code> for a complete working example.</p>
</main></div></body></html>"

set f [open [file join $out_dir "dnd.html"] w]
puts $f $dnd_html
close $f

# Aliases Page
set aliases_html [generate_header "Aliases & ID Mapping - Gtk4Tcl"]
append aliases_html [generate_sidebar $widgets "aliases"]
append aliases_html "<main>
    <h1>Aliases &amp; ID Mapping</h1>
    <p>Gtk4Tcl employs various aliasing mechanisms to provide a more intuitive API and to facilitate seamless integration with external UI definition files.</p>
    
    <div class='widget-card'>
        <h2>Widget Option Aliases</h2>
        <p>To accommodate common developer expectations and ensure compatibility with established Tcl/Tk patterns, some widget options are aliased to their underlying GTK properties.</p>
        <table>
            <tr><th>Widget</th><th>Alias Option</th><th>Primary Option / Property</th></tr>
            <tr><td><code>Button</code></td><td><code>-label</code></td><td><code>-text</code> (GTK label)</td></tr>
            <tr><td><code>Label</code></td><td><code>-label</code></td><td><code>-text</code> (GTK label)</td></tr>
            <tr><td><code>CheckButton</code></td><td><code>-text</code></td><td><code>-label</code> (GTK label)</td></tr>
        </table>
        <p>Note: The documentation for each widget lists all supported options, including aliases.</p>
    </div>

    <div class='widget-card'>
        <h2>Option Delegation (Megawidgets)</h2>
        <p>When defining custom widgets using <code>gcl::defineOOWidget</code>, option values are stored in the widget's internal state. You can override option setter methods (e.g. <code>setTitle</code> for a <code>-title</code> option) to delegate configuration changes to internal components.</p>
        <pre><code class='language-tcl'>gcl::defineOOWidget SearchBox {
    -text \"\"
} {
    set b \[gcl::box -orientation horizontal\]
    set e \[gcl::entry\]
    \$b add \$e
    my registerComponent entry \$e
    return \$b
}

oo::define ::gcl::oo::SearchBox {
    method setText {val} {
        \[my component entry\] configure -text \$val
    }
}</code></pre>
        <p>In this example, calling <code>\$searchBox configure -text \"hello\"</code> automatically delegates the value to the internal entry widget using the custom <code>setText</code> method.</p>
    </div>

    <div class='widget-card'>
        <h2>Convenience Command Aliases</h2>
        <p>Several specialized widget constructors are provided as shortcuts for common configuration patterns:</p>
        <ul>
            <li><code>gcl::vBox</code>: Equivalent to <code>gcl::box -orientation vertical</code></li>
            <li><code>gcl::hBox</code>: Equivalent to <code>gcl::box -orientation horizontal</code></li>
        </ul>
    </div>

    <div class='widget-card'>
        <h2>camelCase Command Aliases</h2>
        <p>To support modern, standard JavaScript/C++ casing conventions for widget subcommands while retaining backwards compatibility with legacy snake_case names, Gtk4Tcl aliases the following commands:</p>
        <table>
            <tr><th>Widget Category</th><th>Legacy snake_case</th><th>Modern camelCase</th></tr>
            <tr><td><code>Universal</code></td><td><code>add_css_class</code></td><td><code>addCssClass</code></td></tr>
            <tr><td><code>Universal</code></td><td><code>remove_css_class</code></td><td><code>removeCssClass</code></td></tr>
            <tr><td><code>Universal</code></td><td><code>signal_connect</code></td><td><code>signalConnect</code></td></tr>
            <tr><td><code>dropDown</code></td><td><code>get_selected_string</code></td><td><code>getSelectedString</code></td></tr>
            <tr><td><code>glArea</code></td><td><code>make_current</code></td><td><code>makeCurrent</code></td></tr>
            <tr><td><code>glArea</code></td><td><code>queue_render</code></td><td><code>queueRender</code></td></tr>
            <tr><td><code>glArea / entry / editableLabel</code></td><td><code>get_error / set_error</code></td><td><code>getError / setError</code></td></tr>
            <tr><td><code>headerBar / window</code></td><td><code>get_center_widget / set_center_widget</code></td><td><code>getCenterWidget / setCenterWidget</code></td></tr>
            <tr><td><code>paned</code></td><td><code>get_start_child / set_start_child</code></td><td><code>getStartChild / setStartChild</code></td></tr>
            <tr><td><code>paned</code></td><td><code>get_end_child / set_end_child</code></td><td><code>getEndChild / setEndChild</code></td></tr>
            <tr><td><code>paned</code></td><td><code>get_start_widget / set_start_widget</code></td><td><code>getStartWidget / setStartWidget</code></td></tr>
            <tr><td><code>paned</code></td><td><code>get_end_widget / set_end_widget</code></td><td><code>getEndWidget / setEndWidget</code></td></tr>
            <tr><td><code>paned</code></td><td><code>set_resize_start_child / set_resize_end_child</code></td><td><code>setResizeStartChild / setResizeEndChild</code></td></tr>
            <tr><td><code>paned</code></td><td><code>set_shrink_start_child / set_shrink_end_child</code></td><td><code>setShrinkStartChild / setShrinkEndChild</code></td></tr>
            <tr><td><code>paned</code></td><td><code>get_shrink_start_child / get_shrink_end_child</code></td><td><code>getShrinkStartChild / getShrinkEndChild</code></td></tr>
            <tr><td><code>notebook</code></td><td><code>get_current_page / set_current_page</code></td><td><code>getCurrentPage / setCurrentPage</code></td></tr>
            <tr><td><code>notebook</code></td><td><code>get_n_pages</code></td><td><code>getNPages</code></td></tr>
            <tr><td><code>notebook</code></td><td><code>get_nth_page</code></td><td><code>getNthPage</code></td></tr>
            <tr><td><code>notebook</code></td><td><code>set_action_widget</code></td><td><code>setActionWidget</code></td></tr>
            <tr><td><code>sourceSearchContext</code></td><td><code>replace_all</code></td><td><code>replaceAll</code></td></tr>
        </table>
        <p>Both legacy and modern aliases are fully functional and compile to the same underlying GTK API endpoints.</p>
    </div>

    <div class='widget-card'>
        <h2>GtkBuilder ID Exposure</h2>
        <p>When loading UI definitions from XML using <code>gcl::builder</code>, you can automatically map widget IDs defined in the XML to global Tcl commands using the <code>-expose</code> flag.</p>
        <pre><code class='language-tcl'># XML fragment: &lt;object class=\"GtkButton\" id=\"my_button\"&gt; ...
gcl::builder -file layout.ui -expose

# The widget can now be accessed directly as 'my_button'
my_button configure -text \"Updated!\"</code></pre>
        <p>Internally, Gtk4Tcl uses <code>interp alias</code> to link the human-readable ID to the unique internal widget command (e.g., <code>::btn12</code>).</p>
    </div>

    <div class='widget-card'>
        <h2>Automatic Signal Connection</h2>
        <p>By using the <code>-connect</code> flag with <code>gcl::builder</code>, Gtk4Tcl resolves signal handlers defined in your XML to Tcl procedures of the same name.</p>
        <pre><code class='language-tcl'># XML fragment: &lt;signal name=\"clicked\" handler=\"on_click\"/&gt;
proc on_click {args} { puts \"Button Clicked!\" }

gcl::builder -file layout.ui -connect</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "aliases.html"] w]
puts $f $aliases_html
close $f

# Binding Page
set binding_html [generate_header "MVC & Data Binding - Gtk4Tcl"]
append binding_html [generate_sidebar $widgets "binding"]
append binding_html "<main>
    <h1>MVC &amp; Data Binding</h1>
    <p>Gtk4Tcl provides a powerful <strong>Model-View-Controller (MVC)</strong> mechanism through the <code>gcl::bind</code> command. This allows you to link a Tcl variable (the Model) to a container widget (the View), ensuring the UI automatically updates whenever the data changes.</p>
    
    <div class='widget-card'>
        <h2>Simple List Binding</h2>
        <p>By default, binding a list of strings to a container (like a <code>listBox</code> or <code>box</code>) creates a series of <code>label</code> widgets.</p>
        <pre><code class='language-tcl'>"
append binding_html {set fruits {Apple Banana Cherry}
set lb [gcl::listBox]

# Link the variable to the listbox
gcl::bind fruits $lb

# Updating the variable automatically refreshes the UI
lappend fruits "Dragonfruit"}
append binding_html "</code></pre>
    </div>

    <div class='widget-card'>
        <h2>Template Binding (Custom Rows)</h2>
        <p>For more complex data, you can provide a <strong>template script</strong> (a Tcl lambda). This script is called for each item in the list and should return a widget command.</p>
        <pre><code class='language-tcl'>"
append binding_html {set users {
    {name "Alice" role "Admin"}
    {name "Bob" role "User"}
}

set vbox [gcl::vBox -spacing 10]

# Custom template to create a themed row for each user
gcl::bind users $vbox {{data} {
    set row [gcl::hBox -spacing 10]
    $row add [gcl::label -text [dict get $data name] -style "label { font-weight: bold; }"]
    $row add [gcl::label -text "([dict get $data role])" -opacity 0.6]
    return $row
}}}
append binding_html "</code></pre>
    </div>

    <div class='widget-card'>
        <h2>Supported Containers</h2>
        <p>The <code>gcl::bind</code> command can be used with any container widget that supports the <code>add</code> and <code>clear</code> commands, including:</p>
        <ul>
            <li><code>Box</code> (Horizontal and Vertical)</li>
            <li><code>ListBox</code></li>
            <li><code>FlowBox</code></li>
            <li><code>Stack</code></li>
            <li><code>ActionBar</code></li>
        </ul>
    </div>

    <div class='widget-card'>
        <h2>Virtualized Lists (ColumnView &amp; ListView)</h2>
        <p>For large datasets (10,000+ rows), standard binding can become slow. Gtk4Tcl provides virtualized widgets that only create UI elements for rows currently visible on screen.</p>
        <pre><code class='language-tcl'># 1. Create a data store
set store \[gcl::listStore\]
\$store append {Record 1}
\$store append {Record 2}

# 2. Wrap in a selection model
set sel \[gcl::selectionModel \$store single\]

# 3. Create the view
set cv \[gcl::columnView -model \$sel\]
\$cv addColumn \"Data\" -setup { gcl::label } -bind { %W configure -text \[lindex %v 0\] }</code></pre>
        <p>See the <strong>ColumnView</strong> and <strong>ListView</strong> reference pages for more details on optimized factories.</p>
    </div>

    <div class='widget-card'>
        <h2>Performance Considerations</h2>
        <p>While <code>gcl::bind</code> is convenient for small lists, it performs a full UI refresh when data changes. For high-performance needs, always prefer <strong>listStore</strong> with <strong>columnView</strong>.</p>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "binding.html"] w]
puts $f $binding_html
close $f

# Custom Megawidgets Page
set custom_html [generate_header "Custom Widgets - Gtk4Tcl"]
append custom_html [generate_sidebar $widgets "custom_widgets"]
append custom_html "<main>
    <h1>Custom Megawidgets</h1>
    <p>Gtk4Tcl allows you to create reusable, object-oriented composite widgets (megawidgets) using the TclOO-backed <code>gcl::defineOOWidget</code> command.</p>
    
    <div class='widget-card'>
        <h2>Why Megawidgets?</h2>
        <ul>
            <li><strong>State &amp; Object Encapsulation</strong>: Clean instance state without global namespace clutter.</li>
            <li><strong>Method dispatch</strong>: Define custom actions, setters, and getters as TclOO methods.</li>
            <li><strong>Lifecycle Management</strong>: Auto-cleanup of widgets and resources when destroyed.</li>
        </ul>
    </div>

    <h2>Anatomy of <code>defineOOWidget</code></h2>
    <p>The command takes three arguments: a unique name, a default option dictionary specification, and a construction body.</p>
    <pre><code class='language-tcl'>gcl::defineOOWidget Name Spec Body</code></pre>

    <div class='widget-card'>
        <h3>1. The Specification (Spec)</h3>
        <p>The <code>Spec</code> is a list of option names and their default values. These options are initialized for each instance and managed in the internal object state.</p>
        <pre><code class='language-tcl'>{
    -title \"Default Title\"
    -active 0
}</code></pre>
    </div>

    <div class='widget-card'>
        <h3>2. The Construction Body (Body)</h3>
        <p>The <code>Body</code> is evaluated in the context of the object. It constructs the widget layout, registers the key internal elements, and returns the root container widget.</p>
        <pre><code class='language-tcl'>"
append custom_html {{
    set root [gcl::box -orientation vertical]
    set lbl [gcl::label]
    $root add $lbl
    my registerComponent my_label $lbl
    return $root
}}
append custom_html "</code></pre>
    </div>

    <h2>Tutorial: Building a 'StatusPanel'</h2>
    <p>Let's create an object-oriented megawidget that couples a status label and an activity spinner.</p>

    <div class='widget-card'>
        <pre><code class='language-tcl'>"
append custom_html {# 1. Define the megawidget structure and constructor
gcl::defineOOWidget StatusPanel {
    -text "Waiting..."
    -active 0
} {
    set main [gcl::box -orientation horizontal -spacing 10]
    set lbl [gcl::label]
    set spin [gcl::spinner]
    
    $main add $lbl
    $main add $spin
    
    my registerComponent lbl $lbl
    my registerComponent spin $spin
    
    return $main
}

# 2. Define option setters and custom subcommands using standard TclOO
oo::define ::gcl::oo::StatusPanel {
    method setText {val} {
        [my component lbl] configure -text $val
    }
    method setActive {val} {
        [my component spin] configure -active $val
    }
    method toggle {} {
        set active [my cget -active]
        my configure -active [expr {!$active}]
    }
}

# 3. Use it like a native widget!
set panel [gcl::StatusPanel -text "Downloading..." -active 1]
$win add $panel
$panel toggle}
append custom_html "</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "custom_widgets.html"] w]
puts $f $custom_html
close $f

# List & Tree Tutorial Page
set list_tree_html [generate_header "ListView & TreeView - Gtk4Tcl"]
append list_tree_html [generate_sidebar $widgets "list_tree"]
append list_tree_html "<main>
    <h1>Modern List &amp; Tree Views</h1>
    <p>GTK 4 introduces a high-performance, virtualized architecture for lists and trees using <code>GtkColumnView</code> and <code>GtkTreeListModel</code>. This architecture separates data (the Model) from display (the View) using Factories.</p>
    
    <div class='widget-card'>
        <h2>1. Architecture Overview</h2>
        <ul>
            <li><strong>Model</strong>: A <code>gcl::listStore</code> containing your raw data records.</li>
            <li><strong>View</strong>: A <code>gcl::columnView</code> (for tables), <code>gcl::listView</code> (for single columns), or <code>gcl::gridView</code> (for 2D grids).</li>
            <li><strong>Factory</strong>: Scripts defined in <code>-setup</code> and <code>-bind</code> that create and populate row widgets on demand.</li>
        </ul>
    </div>

    <div class='widget-card'>
        <h2>2. Building a ColumnView (Table)</h2>
        <p>A <code>columnView</code> consists of multiple columns, each with its own setup and bind logic.</p>
        <pre><code class='language-tcl'>"
append list_tree_html {set store [gcl::listStore]
$store append {"Item 1" "Active"}
$store append {"Item 2" "Pending"}

set cv [gcl::columnView -model [gcl::selectionModel $store single]]

# Add a column with custom binding
$cv addColumn "Status" -expand 1 -setup {
    return [gcl::label -style "label { font-weight: bold; }"]
} -bind {
    # %W is the widget from -setup, $::gcl::v is the data list
    set status [lindex $::gcl::v 1]
    %W configure -text $status
}
}
append list_tree_html "</code></pre>
    </div>

    <div class='widget-card'>
        <h2>3. Hierarchical TreeViews</h2>
        <p>Under the hood, hierarchical model structures are created by wrapping a listStore in a <code>gcl::treeListModel</code> (an internalized FFI wrapper) and providing an expansion callback. However, for standard application development, using the high-level <code>gcl::tree</code> megawidget (see section 6) is the recommended canonical practice.</p>
        <pre><code class='language-tcl'>"
append list_tree_html {proc my_tree_cb {item} {
    set data [gcl::_cv_get_data $item]
    if {![lindex $data 2]} { return 0 } ;# Not a folder
    
    set children [gcl::listStore]
    # ... populate children ...
    return [$children pointer]
}

set treeModel [gcl::treeListModel $rootStore my_tree_cb]
set cv [gcl::columnView -model [gcl::selectionModel $treeModel single]]

# Use treeExpander to show expansion arrows
$cv addColumn "Name" -setup {
    set exp [gcl::treeExpander]
    set lbl [gcl::label]
    $exp configure -child $lbl
    gcl::assets set $exp [list lbl $lbl]
    return $exp
} -bind {
    %W setRow %I ;# Sync expander with row
    set lbl [lindex [gcl::assets %W] 1]
    $lbl configure -text [lindex $::gcl::v 0]
}
}
append list_tree_html "</code></pre>
    </div>

    <div class='widget-card'>
        <h2>4. Grid Views</h2>
        <p>A <code>gridView</code> displays data in a 2D grid, which is ideal for photo galleries or icon browsers.</p>
        <pre><code class='language-tcl'>"
append list_tree_html {set gdv [gcl::gridView -model $sel -maxColumns 5]
$gdv setFactory -setup {
    return [gcl::image -widthRequest 100 -heightRequest 100]
} -bind {
    %W configure -file [lindex $::gcl::v 0]
}
}
append list_tree_html "</code></pre>
    </div>

    <div class='widget-card'>
        <h2>5. Virtualization & Assets</h2>
        <p>Because widgets are reused (virtualized), you should <strong>never</strong> store data directly in widgets. Instead, use <code>gcl::assets</code> to store references to child widgets within a complex row template, allowing the <code>-bind</code> script to find them quickly.</p>
    </div>

    <div class='widget-card'>
        <h2>6. Trees (High-level Megawidget)</h2>
        <p>For most applications, building trees manually with <code>treeListModel</code>, <code>columnView</code>, and manual binder callbacks is verbose and complex. Gtk4Tcl provides a high-level megawidget called <code>gcl::tree</code> (with <code>gcl::managedTree</code> kept as a deprecated alias) that automates model management, reordering, node insertion/removal, and editing dialogs.</p>
        <p>The <code>tree</code> wraps a tree model and provides simple commands to interact with it, while automatically updating the bound view.</p>
        <pre><code class='language-tcl'>"
append list_tree_html {# Create the tree
set tree [gcl::tree -autoexpand 1 -onSelected { puts "Selected: %v" }]

# Add nodes
set p1 [$tree add "1. Heading"]
set s1 [$tree add -under $p1 "1.1 Sub-heading"]

# Attach to a ColumnView
$tree attach $columnView

# Prompt the user to edit a node with an auto-generated dialog
$tree prompt $s1}
append list_tree_html "</code></pre>
        <p>When using <code>prompt</code>, Gtk4Tcl inspects the current columns of the attached <code>ColumnView</code> and dynamically constructs input fields for each column. Newly added columns dynamically appear as input fields in the editing dialog.</p>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "list_tree.html"] w]
puts $f $list_tree_html
close $f

# Styling & CSS Page
set styling_html [generate_header "Styling & CSS - Gtk4Tcl"]
append styling_html [generate_sidebar $widgets "styling"]
append styling_html "<main>
    <h1>Styling &amp; CSS</h1>
    <p>Gtk4Tcl leverages GTK 4's native CSS engine for layout and aesthetics. You can apply styles directly to widgets or load external stylesheets.</p>
    
    <div class='widget-card'>
        <h2>1. Applying Styles</h2>
        <ul>
            <li><strong>-style</strong>: Apply a CSS string directly to a widget.
                <pre><code class='language-tcl'>gcl::button -text \"Blue Button\" -style \"button { background: #3498db; color: white; }\"</code></pre>
            </li>
            <li><strong>-cssFile</strong>: Load an external <code>.css</code> file for the widget.</li>
        </ul>
    </div>

    <div class='widget-card'>
        <h2>2. Common CSS Selectors</h2>
        <p>In GTK 4, you select widgets by their <strong>node names</strong> or <strong>class names</strong>.</p>
        <table>
            <tr><th>Widget</th><th>CSS Node / Selector</th></tr>
            <tr><td><code>gcl::button</code></td><td><code>button</code></td></tr>
            <tr><td><code>gcl::label</code></td><td><code>label</code></td></tr>
            <tr><td><code>gcl::entry</code></td><td><code>entry</code></td></tr>
            <tr><td><code>gcl::listBox</code></td><td><code>listbox</code> (rows are <code>row</code>)</td></tr>
            <tr><td><code>gcl::listView</code></td><td><code>listview</code> (items are <code>listitem</code>)</td></tr>
            <tr><td><code>gcl::columnView</code></td><td><code>columnview</code></td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>3. Troubleshooting Theme Parser Errors</h2>
        <p>If you see <code>Theme parser error</code> in your console, check for these common mistakes:</p>
        <ul>
            <li><strong>Missing Semicolons</strong>: Every property declaration must end with a <code>;</code>.</li>
            <li><strong>Invalid Pseudoclasses</strong>: Ensure you use valid GTK4 pseudoclasses like <code>:hover</code>, <code>:selected</code>, or <code>:checked</code>.</li>
            <li><strong>Modern Syntax</strong>: GTK 4 CSS is closer to standard web CSS than GTK 2/3, but it does not support all features (e.g., <code>z-index</code>).</li>
            <li><strong>Node Names</strong>: You can inspect widget nodes during runtime using <code>widget print_css_nodes</code> to see exactly what classes are applied.</li>
        </ul>
    </div>
    
    <div class='widget-card'>
        <h2>4. Live Demos</h2>
        <p>Check the <code>examples/</code> directory in the source repo for runnable CSS themes, including a dark-mode toggle implementation.</p>
    </div>
</main></div></body></html>"

    set f [open [file join $out_dir "styling.html"] w]
    puts $f $styling_html
    close $f

    # Accessibility Page
    set a11y_html [generate_header "Accessibility - Gtk4Tcl"]
    append a11y_html [generate_sidebar $widgets "accessibility"]
    append a11y_html "<main>
        <h1>Accessibility &amp; A11y</h1>
        <p>Gtk4Tcl 1.0.0 includes a comprehensive accessibility suite to ensure applications are usable by everyone, including those using screen readers and keyboard-only navigation.</p>
        
        <div class='widget-card'>
            <h2>1. ARIA &amp; ATK Metadata</h2>
            <p>Every widget supports universal accessibility options to provide context to Assistive Technologies (AT).</p>
            <ul>
                <li><strong>-accessibleLabel</strong>: A short, descriptive label for the widget (e.g., \"Close Window\").</li>
                <li><strong>-accessibleDescription</strong>: A more detailed explanation of the widget's purpose or state.</li>
            </ul>
            <pre><code class='language-tcl'>gcl::button -iconName \"window-close\" -accessibleLabel \"Close\" -accessibleDescription \"Closes the current document without saving.\"</code></pre>
        </div>

        <div class='widget-card'>
            <h2>2. Keyboard Navigation</h2>
            <p>Gtk4Tcl enforces logical focus order. You can manually control focusability using the <code>-focusable</code> option.</p>
            <pre><code class='language-tcl'># Ensure a custom canvas item can receive focus\nset cv \[gcl::canvas -focusable 1\]\n\n# Move focus programmatically\n\$win setFocus \$btn</code></pre>
        </div>

        <div class='widget-card'>
            <h2>3. High Contrast &amp; Theming</h2>
            <p>The CSS engine automatically respects system-level high contrast settings. When building custom widgets, always use named colors (e.g., <code>@theme_fg_color</code>) instead of hardcoded hex values to ensure they adapt to accessibility themes.</p>
        </div>
    </main></div></body></html>"
    
    set f [open [file join $out_dir "accessibility.html"] w]
    puts $f $a11y_html
    close $f

    # Property Mapping Page
    set prop_html [generate_header "Property Mapping - Gtk4Tcl"]
    append prop_html [generate_sidebar $widgets "properties"]
    append prop_html "<main>
        <h1>Property Mapping</h1>
        <p>Gtk4Tcl translates Tcl strings into the appropriate GTK internal types. While many properties accept integers or booleans, several high-level properties support human-readable string enums for convenience.</p>

        <div class='widget-card'>
            <h2>Text Tag Properties</h2>
            <p>Applied to <code>textTag</code> widgets via <code>configure</code>.</p>
            <table>
                <tr><th>Option</th><th>Supported Values</th></tr>
                <tr><td><code>-style</code></td><td><code>normal</code>, <code>oblique</code>, <code>italic</code></td></tr>
                <tr><td><code>-weight</code></td><td><code>thin</code> (100), <code>light</code> (300), <code>normal</code> (400), <code>medium</code> (500), <code>bold</code> (700), <code>heavy</code> (900)</td></tr>
            </table>
        </div>

        <div class='widget-card'>
            <h2>Stack &amp; Revealer Transitions</h2>
            <p>Defines the animation used when switching children.</p>
            <table>
                <tr><th>Option</th><th>Supported Values</th></tr>
                <tr><td><code>-transitionType</code></td><td><code>none</code>, <code>crossfade</code>, <code>slide-left</code>, <code>slide-right</code>, <code>slide-up</code>, <code>slide-down</code>, <code>slide-left-right</code>, <code>slide-up-down</code>, <code>over-up</code>, <code>under-down</code>, etc.</td></tr>
            </table>
            <p><small>Note: Underscores (<code>_</code>) are automatically mapped to hyphens (<code>-</code>) for compatibility with GTK property naming conventions.</small></p>
        </div>

        <div class='widget-card'>
            <h2>Common Enums</h2>
            <table>
                <tr><th>Type</th><th>Values</th></tr>
                <tr><td>Orientation</td><td><code>horizontal</code>, <code>vertical</code></td></tr>
                <tr><td>Alignment</td><td><code>left</code>, <code>right</code>, <code>center</code>, <code>fill</code></td></tr>
                <tr><td>Selection Mode</td><td><code>none</code>, <code>single</code>, <code>browse</code>, <code>multiple</code></td></tr>
                <tr><td>Scroll Policy</td><td><code>always</code>, <code>automatic</code>, <code>never</code></td></tr>
            </table>
        </div>
    </main></div></body></html>"
    
    set f [open [file join $out_dir "properties.html"] w]
    puts $f $prop_html
    close $f


    # Lint Page
    set lint_html [generate_header "Linting & Debugging - Gtk4Tcl"]
    append lint_html [generate_sidebar $widgets "lint"]
    append lint_html "<main>
        <h1>Linting &amp; Debugging</h1>
        <p>To assist in the transition from GTK 2/3 and to ensure code quality, Gtk4Tcl includes a built-in static analysis engine and diagnostic tools.</p>
        
        <div class='widget-card'>
            <h2>1. gcl::lint</h2>
            <p>The linter scans your active application state or a specific script for deprecated patterns, such as absolute window positioning on Wayland or legacy Gcl command usage.</p>
            <pre><code class='language-tcl'># Run a full system audit\ngcl::lint all\n\n# Check a specific widget\ngcl::lint \$myWidget</code></pre>
        </div>

        <div class='widget-card'>
            <h2>2. GCL_BIND_ERROR Diagnostics</h2>
            <p>If a factory binding (in ColumnView or ListView) fails, Gtk4Tcl generates a detailed traceback in the console, including the exact substituted script that failed. This is essential for debugging malformed <code>%W</code> or <code>%v</code> substitutions.</p>
        </div>

        <div class='widget-card'>
            <h2>3. Widget Profiling</h2>
            <p>Use <code>gcl::profile</code> to measure the creation and realization time of complex widget trees. This is helpful for identifying bottlenecks in large GtkBuilder XML files.</p>
        </div>

        <div class='widget-card'>
            <h2>4. Runtime Introspection &amp; Pointer Safety (Gtk4Tcl::Debug)</h2>
            <p>For dynamic runtime safety and pointer validation, Gtk4Tcl provides the <code>Gtk4Tcl::Debug</code> package. It enables developers to inspect GObject properties, signals, and structures without risking Segmentation Faults on invalid memory addresses.</p>
            <pre><code class='language-tcl'>package require Gtk4Tcl::Debug\n\n# Safely check if a pointer is a valid, readable GObject\nif {\[gtk4tcl::debug::is_valid \$win\]} {\n    puts \"Widget is a: \[gtk4tcl::debug::typeof \$win\]\"\n}\n\n# Programmatically open the GTK Inspector (Interactive Debugger)\ngtk4tcl::debug::interactive 1\n\n# Dynamic FFI call tracing to stdout\nset ::gtk4tcl::debug::verbose 1</code></pre>
            
            <h3>Procedures</h3>
            <ul style='list-style-type: disc; padding-left: 1.5rem; line-height: 1.6;'>
                <li><code>gtk4tcl::debug::is_valid handle</code> : Returns <code>1</code> if the handle is a valid, readable GObject pointer in memory; <code>0</code> otherwise. Uses safe pipe-writing to verify read permissions.</li>
                <li><code>gtk4tcl::debug::typeof handle</code> : Returns the GObject class name (e.g., <code>GtkWindow</code>).</li>
                <li><code>gtk4tcl::debug::properties handle</code> : Returns a dictionary listing GObject property names, types, flags, and current values.</li>
                <li><code>gtk4tcl::debug::signals handle</code> : Returns a list of signals supported by the GObject.</li>
                <li><code>gtk4tcl::debug::inspect_struct pointer struct_type</code> : Decodes a C structure (e.g. <code>GdkRGBA</code>, <code>GtkAllocation</code>) into a Tcl key-value list.</li>
                <li><code>gtk4tcl::debug::interactive ?enable?</code> : Programmatically opens (1/true) or closes (0/false) the GTK Interactive Debugger (Inspector). Defaults to <code>1</code>.</li>
            </ul>
        </div>
    </main></div></body></html>"
    
    set f [open [file join $out_dir "lint.html"] w]
    puts $f $lint_html
    close $f

# Multimedia Page
set mm_html [generate_header "Multimedia & Graphics - Gtk4Tcl"]
append mm_html [generate_sidebar $widgets "multimedia"]
append mm_html "<main>
    <h1>Multimedia &amp; 3D Graphics</h1>
    <p>Gtk4Tcl provides powerful tools for integrating high-performance graphics and multimedia into your Tcl applications. This page covers video playback, hardware-accelerated 3D rendering with OpenGL, and the built-in 3D math library.</p>
    
    <div class='widget-card'>
        <h2>1. Video and Audio Playback</h2>
        <p>Gtk4Tcl uses the native <code>GtkVideo</code> and <code>GtkMediaStream</code> systems powered by GStreamer.</p>
        <pre><code class='language-tcl'># Create an autoplaying video widget\nset vid \[gcl::video -autoplay 1 -loop 1\]\n\$vid configure -file \"assets/intro_video.mp4\"\n\n# Controls\n\$vid play\n\$vid pause\n\$vid seek 5000000 ;# Seek to 5 seconds (in microseconds)</code></pre>
        
        <h3>Audio Playback</h3>
        <p>For background music or sound effects, use <code>gcl::audio</code>:</p>
        <pre><code class='language-tcl'>set aud \[gcl::audio -file \"assets/background.mp3\" -autoplay 1\]</code></pre>
    </div>

    <div class='widget-card'>
        <h2>2. 3D Graphics with GtkGLArea</h2>
        <p>The <code>gcl::glArea</code> widget provides a dedicated OpenGL rendering context.</p>
        <pre><code class='language-tcl'>set gla \[gcl::glArea -onRender on_render -hasDepthBuffer 1\]\n\nproc on_render {context} {\n    # 1. Initialize context if needed\n    gcl::glClearColor 0.1 0.1 0.2 1.0\n    gcl::glClear 0x4100 ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT\n    \n    # 2. Draw your geometry here...\n    \n    return 1 ;# Return 1 to indicate rendering was handled\n}</code></pre>
    </div>

    <div class='widget-card'>
        <h2>3. High-Performance 3D Math</h2>
        <p>Gtk4Tcl includes a high-speed Tcl-based 3D math library for managing vectors, matrices, and quaternions.</p>
        <pre><code class='language-tcl'># Create a perspective projection matrix\nset projection \[gcl::math::perspective 45.0 \[expr {640.0/480.0}\] 0.1 100.0\]\n\n# Create a camera (View) matrix\nset view \[gcl::math::lookAt {0 0 5} {0 0 0} {0 1 0}\]\n\n# Multiply matrices\nset mvp \[gcl::math::mat4_mult \$projection \$view\]</code></pre>
    </div>

    <div class='widget-card'>
        <h2>4. Shaders and Buffers (FFI Integration)</h2>
        <p>For advanced usage, you can interact directly with the GL state using the FFI bridge.</p>
        <pre><code class='language-tcl'># Example: Creating a Vertex Buffer Object (VBO)\nset vertices { -0.5 -0.5 0.0  0.5 -0.5 0.0  0.0 0.5 0.0 }\nset vbo \[gcl::glGenBuffers 1\]\ngcl::glBindBuffer 0x8892 \$vbo ;# GL_ARRAY_BUFFER\ngcl::glBufferData 0x8892 \$vertices 0x88E4 ;# GL_STATIC_DRAW</code></pre>
    </div>

    <div class='widget-card'>
        <h2>5. Optimization: Shared Memory Visualizers</h2>
        <p>For high-frequency UI updates (e.g., audio oscilloscopes), avoid disk I/O by using <code>/dev/shm</code>:</p>
        <ol>
            <li>Generate an SVG or Bitmap in Tcl.</li>
            <li>Write it to a file in <code>/dev/shm/</code>.</li>
            <li>Point your <code>gcl::image</code> or <code>gcl::picture</code> to that file.</li>
        </ol>
        <p>This technique allows for 60fps+ updates with minimal overhead.</p>
    </div>

    <div class='widget-card'>
        <h2>6. Vector Exports \u0026 Printing</h2>
        <p>The <code>gcl::canvas</code> widget supports high-fidelity export to vector formats and native printers.</p>
        <pre><code class='language-tcl'># Export to high-quality vector formats\n\$can save \"drawing.svg\"\n\$can save \"drawing.pdf\"\n\n# Or use the native print dialog\nset op \[gcl::printOperation -jobName \"My Drawing\"\]\n\$can print \$op\n\$op run print_dialog \$win</code></pre>
    </div>

    <div class='widget-card'>
        <h2>9. Serialization Format</h2>
        <p>The <code>dump</code> command generates a Tcl dictionary representing the complete state of the canvas. This format is designed for both readability and efficient restoration via <code>load</code>.</p>
        <div class='widget-card' style='background: var(--bg-secondary);'>
            <h3>Dictionary Structure:</h3>
            <ul>
                <li><strong>items</strong>: A list of <code>{id {properties}}</code> pairs.</li>
                <li><strong>bindings</strong>: A dictionary mapping <code>id,event</code> strings to Tcl scripts.</li>
                <li><strong>config</strong>: A list of widget-level options (e.g., <code>-grid</code>, <code>-snap</code>).</li>
                <li><strong>patterns</strong>: Definitions for linear/radial gradients and Cairo patterns.</li>
                <li><strong>images</strong>: Definitions for loaded surfaces (raster or SVG).</li>
            </ul>
        </div>
        <p>Because the format is a standard Tcl list, it can be easily saved to a file, transmitted over a network, or modified programmatically before being re-loaded.</p>
        
        <h3>Representative Example:</h3>
        <pre><code class='language-tcl'># The output of \[\$can dump\] looks like this:
items {
  1 {type rect coords {10 10 60 60} fill \"red\" outline \"black\" tags {all shape1}}
  2 {type group coords {} translate {100 100} rotate 45.0 items {1} tags {all grp}}
}
bindings {
  1,button-press {puts \"Clicked item 1\"}
  all,motion {puts \"Moving at %x %y\"}
}
config {
  -grid 50 -snap 10 -width 400 -height 300 -background \"#ffffff\"
}
patterns {}
images {}</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "multimedia.html"] w]
puts $f $mm_html
close $f

# Builder Page
set bld_html [generate_header "GtkBuilder (XML) - Gtk4Tcl"]
append bld_html [generate_sidebar $widgets "builder"]
append bld_html "<main>
    <h1>UI Design with GtkBuilder</h1>
    <p>Gtk4Tcl integrates with <code>GtkBuilder</code> XML files, allowing you to separate UI layout from application logic. It also features a unique <strong>Live UI Export</strong> capability.</p>
    
    <div class='widget-card'>
        <h2>1. Loading UI Files</h2>
        <p>The <code>gcl::builder</code> command parses GTK XML files and instantiates the defined widgets.</p>
        <pre><code class='language-tcl'># Load a UI file\nset objects \[gcl::builder -file \"main.ui\"\]\n\n# Get a widget reference by its XML 'id'\nset win \[dict get \$objects \"main_window\"\]\n\$win show</code></pre>
    </div>

    <div class='widget-card'>
        <h2>2. Exposing IDs as Global Commands</h2>
        <p>To avoid dictionary lookups, use the <code>-expose</code> flag to create Tcl command aliases matching the XML IDs.</p>
        <pre><code class='language-tcl'>gcl::builder -file \"layout.ui\" -expose\n\n# Now you can use the ID directly as a command\nbtn_save configure -text \"Submit\"\nentry_name get</code></pre>
    </div>

    <div class='widget-card'>
        <h2>3. Connecting Signals Automatically</h2>
        <p>Use the <code>-connect</code> flag to link XML-defined signal handlers to Tcl procedures.</p>
        <pre><code class='language-tcl'>proc on_save_clicked {args} {\n    puts \"Save button was clicked!\"\n}\n\ngcl::builder -file \"layout.ui\" -connect</code></pre>
    </div>

    <div class='widget-card'>
        <h2>4. UI Serialization (Live Export)</h2>
        <p>Export a live widget tree back into a GtkBuilder XML file for prototyping or dynamic layout persistence.</p>
        <pre><code class='language-tcl'># Create layout in Tcl\nset b \[gcl::box -orientation vertical\]\n\$b add \[gcl::label -text \"Dynamic UI\"\]\n\n# Export to XML\nset xml \[gcl::export_xml \$b\]\n\n# Save to file\nset f \[open \"exported.ui\" w\]; puts \$f \$xml; close \$f</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "builder.html"] w]
puts $f $bld_html
close $f

# AI Assisted Development Page
set ai_html [generate_header "AI Assisted Development - Gtk4Tcl"]
append ai_html [generate_sidebar $widgets "ai"]
append ai_html "<main>
    <h1>AI Assisted Development</h1>
    <p>Using AI-assisted coding applications like Google Gemini, Claude, or GitHub Copilot can greatly accelerate your workflow. However, standard models often hallucinate signatures for niche or dynamic libraries like Gtk4Tcl. To eliminate hallucinations, Gtk4Tcl includes an automated API stub definition generator.</p>

    <div class='widget-card'>
        <h2>The Core Strategy: Context Seeding</h2>
        <p>By presenting the API stub file (<code>Gtk4Tcl_Stubs.tcl</code>) to your AI assistant, you teach the model the exact namespaces, procedure signatures, FFI bindings, and constants. Since the stub file contains zero business logic, it has zero execution overhead and fits easily inside the AI context window.</p>
    </div>

    <div class='widget-card'>
        <h2>How to Generate Stubs</h2>
        <p>The stub file is automatically updated as part of the project build process. You can rebuild it at any time by running:</p>
        <pre><code class='language-bash'>make stubs</code></pre>
        <p>This runs the introspection script and outputs a clean <code>Gtk4Tcl_Stubs.tcl</code> file at the project root.</p>
    </div>

    <div class='widget-card'>
        <h2>AI Integration Workflows</h2>
        
        <h3>1. IDE Chat (VS Code Gemini / Copilot)</h3>
        <p>Reference the stub file directly in your chat prompt using the <code>@</code> command:</p>
        <pre><code class='language-tcl'># Prompt example:
Using @Gtk4Tcl_Stubs.tcl as reference, write a script that opens a window with a button and a text field.</code></pre>

        <h3>2. Web Interface Upload</h3>
        <p>If using the Gemini Advanced web interface, click the attachment icon and upload <code>Gtk4Tcl_Stubs.tcl</code>. Seed the session with:</p>
        <pre><code>Attached is the Gtk4Tcl API Stub file. Adhere strictly to these namespaces (::gcl, ::gtk, ::gcl::const, ::gtk_ffi) and command signatures. Do not invent procedures or arguments.</code></pre>

        <h3>3. Cursor Rules Configuration</h3>
        <p>Add a <code>.cursorrules</code> file in your project root with these instructions:</p>
        <pre><code>Always refer to the API footprints in Gtk4Tcl_Stubs.tcl to validate all ::gcl::, ::gtk::, ::gcl::math::, and ::gtk_ffi:: calls. Do not hallucinate arguments.</code></pre>
    </div>

    <div class='widget-card'>
        <h2>Example Prompts for Flawless Generation</h2>
        <ul>
            <li><strong>Widget UI</strong>: <i>\"Based on the API footprints in @Gtk4Tcl_Stubs.tcl, generate a three-tabbed notebook using ::gtk::notebook with a scrollable listView in the first tab.\"</i></li>
            <li><strong>OpenGL Context</strong>: <i>\"Use @Gtk4Tcl_Stubs.tcl to build an OpenGL viewport utilizing ::gtk::glArea and the ::gcl::const constants for clear colors and depth buffers.\"</i></li>
        </ul>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "ai.html"] w]
puts $f $ai_html
close $f

# Canvas Items Page
set canvas_items_html [generate_header "Canvas Items Reference - Gtk4Tcl"]
append canvas_items_html [generate_sidebar $widgets "canvas_items"]
append canvas_items_html "<main>
    <h1>Canvas Graphics Items</h1>
    <p>Gtk4Tcl's high-performance <code>gcl::canvas</code> engine supports rich vector graphics shapes, texts, groups, and images rendered via Cairo.</p>
    
    <div class='widget-card'>
        <h2>Supported Item Types</h2>
        <p>Items are created using the canvas <code>create</code> command:</p>
        <table>
            <tr><th>Item Type</th><th>Coordinates Structure</th><th>Description</th></tr>
            <tr><td><code>rect</code></td><td><code>x1 y1 x2 y2</code></td><td>Standard rectangle path.</td></tr>
            <tr><td><code>rounded_rect</code></td><td><code>x1 y1 x2 y2 -radius r</code></td><td>Rectangle with rounded corners.</td></tr>
            <tr><td><code>oval</code></td><td><code>x1 y1 x2 y2</code></td><td>Ellipse or circle inscribed inside the bounding box.</td></tr>
            <tr><td><code>line</code></td><td><code>x1 y1 x2 y2 ...</code></td><td>Open multi-segment polyline path.</td></tr>
            <tr><td><code>polygon</code></td><td><code>x1 y1 x2 y2 ...</code></td><td>Closed polygon shape.</td></tr>
            <tr><td><code>curve</code></td><td><code>x1 y1 x2 y2 x3 y3 x4 y4 ...</code></td><td>Bezier curve sequence.</td></tr>
            <tr><td><code>bspline</code></td><td><code>x1 y1 x2 y2 ...</code></td><td>High-order B-Spline curve.</td></tr>
            <tr><td><code>text</code></td><td><code>x y -text \"Content\" -font \"Font\" -align \"center\"</code></td><td>Pango-rendered text item with alignment support (topLeft, left, bottomLeft, top, center, bottom, topRight, right, bottomRight).</td></tr>
            <tr><td><code>image</code></td><td><code>x y -image \"ImageID\"</code></td><td>Embedded Cairo raster or SVG image.</td></tr>
            <tr><td><code>group</code></td><td><code>No coords</code></td><td>A conceptual node for grouping children. Supports group transformations.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Common Configure Options</h2>
        <p>These options can be passed during item creation or set subsequently via <code>itemConfigure</code>:</p>
        <table>
            <tr><th>Option</th><th>Type</th><th>Description</th></tr>"
foreach {opt type desc} {
    -fill {color|patternID} {Interior color or pattern (e.g. linear/radial gradient).}
    -outline {color} {Stroke/border color.}
    -width {float} {Border thickness.}
    -tags {list} {Tags for canvas-wide grouping, bindings, and event propagation.}
    -rotate {float} {Rotation angle in degrees (clockwise rotation).}
    -scale {float|list} {Scale factor or two-element {sx sy} list.}
    -translate {list} {Post-transform offset {dx dy} translation.}
    -pivot {list} {Origin/center of rotation and scaling {x y} (alias: -origin).}
    -dash {list} {Dash pattern list (e.g. {4 4}).}
    -cap {string} {Line cap style: butt, round, square.}
    -join {string} {Line join style: miter, round, bevel.}
    -shadow {list} {Drop shadow offset and color: {dx dy color alpha}.}
    -align {string} {Text alignment relative to coordinate point: topLeft, left, bottomLeft, top, center, bottom, topRight, right, bottomRight (text items only).}
    -hidden {bool} {Whether the item is hidden from rendering and hit-testing.}
} {
    append canvas_items_html "            <tr><td><code>$opt</code></td><td><code>$type</code></td><td>$desc</td></tr>"
}
append canvas_items_html "        </table>
    </div>

    <div class='widget-card'>
        <h2>Example Usage</h2>
        <pre><code class='language-tcl'># Create a canvas
set cv \[gcl::canvas -width 500 -height 400\]

# Draw a rounded rectangle with drop shadow
set item1 \[\$cv create rounded_rect 50 50 150 150 -radius 10 -fill \"#3498db\" -shadow {4 4 \"#000000\" 0.3}\]

# Draw a text label left-aligned to the coordinate point
set lbl \[\$cv create text 100 100 -text \"Vector Item\" -font \"Outfit 12 bold\" -fill \"#ffffff\" -align \"left\"\]

# Rotate the rectangle programmatically
\$cv itemConfigure \$item1 -rotate 45 -pivot {100 100}</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "canvas_items.html"] w]
puts $f $canvas_items_html
close $f

# Canvas Gradients Page
set canvas_gradients_html [generate_header "Canvas Gradients Reference - Gtk4Tcl"]
append canvas_gradients_html [generate_sidebar $widgets "canvas_gradients"]
append canvas_gradients_html "<main>
    <h1>Canvas Gradients Reference</h1>
    <p>Gtk4Tcl allows you to create high-fidelity linear and radial cairo gradients for canvas shape fills.</p>
    
    <div class='widget-card'>
        <h2>Gradient Creation Forms</h2>
        <p>Gradients are created using the canvas <code>gradient create</code> command:</p>
        <table>
            <tr><th>Command Form</th><th>Description</th></tr>
            <tr><td><code>gradient create linear x1 y1 x2 y2 ?options?</code></td><td>Creates a linear gradient starting at {x1 y1} and ending at {x2 y2}.</td></tr>
            <tr><td><code>gradient create radial cx1 cy1 r1 cx2 cy2 r2 ?options?</code></td><td>Creates a radial gradient between two circles defined by centers and radii.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Gradient Options</h2>
        <table>
            <tr><th>Option</th><th>Type</th><th>Description</th></tr>"
foreach {opt type desc} {
    -stops {list} {A list of offset-color pairs. Offsets range from 0.0 to 1.0 (e.g. {{0.0 \"#3498db\"} {1.0 \"#2c3e50\"}}).}
    -extend {string} {Extend mode for pattern boundaries: none, repeat, reflect, pad.}
} {
    append canvas_gradients_html "            <tr><td><code>$opt</code></td><td><code>$type</code></td><td>$desc</td></tr>"
}
append canvas_gradients_html "        </table>
    </div>

    <div class='widget-card'>
        <h2>Example Usage</h2>
        <pre><code class='language-tcl'>set cv \[gcl::canvas -width 400 -height 300\]

# Define a linear gradient
set grad \[\$cv gradient create linear 0 0 400 0 -stops {
    {0.0 \"#3498db\"}
    {0.5 \"#9b59b6\"}
    {1.0 \"#e74c3c\"}
}\]

# Fill a rectangle with the linear gradient
\$cv create rect 50 50 350 250 -fill \$grad</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "canvas_gradients.html"] w]
puts $f $canvas_gradients_html
close $f

# Canvas Patterns Page
set canvas_patterns_html [generate_header "Canvas Patterns Reference - Gtk4Tcl"]
append canvas_patterns_html [generate_sidebar $widgets "canvas_patterns"]
append canvas_patterns_html "<main>
    <h1>Canvas Patterns Reference</h1>
    <p>Gtk4Tcl supports surface patterns (source image surfaces) that can be tiled or scaled inside vector paths.</p>
    
    <div class='widget-card'>
        <h2>Pattern Creation Forms</h2>
        <p>Patterns are created using the canvas <code>gradient create</code> or <code>image create</code> wrappers for cairo surfaces:</p>
        <table>
            <tr><th>Command Form</th><th>Description</th></tr>
            <tr><td><code>gradient create image imageID ?options?</code></td><td>Creates a pattern using a registered canvas image asset.</td></tr>
            <tr><td><code>gradient create surface surfaceID ?options?</code></td><td>Creates a pattern using an existing Cairo surface.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Pattern Options</h2>
        <table>
            <tr><th>Option</th><th>Type</th><th>Description</th></tr>"
foreach {opt type desc} {
    -scale {float|list} {Scale factor or two-element {sx sy} list to scale the pattern matrix.}
    -extend {string} {Extend mode for pattern tiling: repeat, reflect, pad, none.}
} {
    append canvas_patterns_html "            <tr><td><code>$opt</code></td><td><code>$type</code></td><td>$desc</td></tr>"
}
append canvas_patterns_html "        </table>
    </div>

    <div class='widget-card'>
        <h2>Example Usage</h2>
        <pre><code class='language-tcl'>set cv \[gcl::canvas -width 400 -height 300\]

# 1. Load an image into the canvas asset registry
set img \[\$cv image create file \"tile.png\"\]

# 2. Turn the image into a repeatable pattern
set pat \[\$cv gradient create image \$img -extend repeat -scale 0.5\]

# 3. Fill a shape with the pattern
\$cv create polygon 100 50 300 50 350 250 50 250 -fill \$pat</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "canvas_patterns.html"] w]
puts $f $canvas_patterns_html
close $f

# GActions Page
set actions_html [generate_header "GActions & Menus - Gtk4Tcl"]
append actions_html [generate_sidebar $widgets "actions"]
append actions_html "<main>
    <h1>GActions &amp; Menus</h1>
    <p>Gtk4Tcl implements GTK 4's powerful action system, allowing you to decouple your logic from your UI elements. This makes it incredibly easy to wire up menus, keyboard shortcuts, and toolbar buttons to the exact same logic.</p>
    
    <div class='widget-card'>
        <h2>1. The Action Group Scope</h2>
        <p>In GTK, actions are scoped into <strong>Action Groups</strong> to prevent naming collisions. Gtk4Tcl automatically creates a <code>GSimpleActionGroup</code> for every <code>gcl::window</code> and attaches it using the standard prefix <code>win</code>.</p>
        <p>This means any action registered to a window will be addressable using the <code>win.</code> prefix.</p>
    </div>

    <div class='widget-card'>
        <h2>2. Understanding Tcl Variables vs. GTK Scopes</h2>
        <p>It is very common to name your Tcl window variable <code>\$win</code>, which can cause confusion when referencing actions. Let's break it down:</p>
        <ul>
            <li><code>\$topLevel</code> : Your Tcl variable that points to the physical window in memory.</li>
            <li><code>win</code> : The hardcoded GTK string that identifies the window's action group.</li>
        </ul>
        <pre><code class='language-tcl'># Create the window
set topLevel \[gcl::window\]

# Register the action
# We pass \$topLevel so the framework knows WHICH window to store the action in.
gcl::registerAction \$topLevel \"open\" \[list puts \"Opened!\"\]

# Wire a menu item
# We use the string 'win.open' so the menu knows to search for the 'win' group.
\$menu add \[gcl::menuItem -label \"Open\" -action win.open\]</code></pre>
        <p>When the menu item is clicked, it searches upwards through its parents (MenuBar &rarr; Box &rarr; Window) until it finds the action group named <code>win</code>, and then triggers the <code>open</code> action inside it.</p>
    </div>

    <div class='widget-card'>
        <h2>3. Tcl Variable Substitution in Callbacks</h2>
        <p>When registering actions inside a loop, be careful with Tcl curly braces <code>{}</code> vs. double quotes <code>\"\"</code> or <code>\[list\]</code>.</p>
        <pre><code class='language-tcl'>foreach i {new open save} {
    # INCORRECT: Curly braces prevent substitution. All actions will print \"Action: \$i\"
    gcl::registerAction \$topLevel \$i { puts \"Action: \$i\" }
    
    # CORRECT: Using [list] safely substitutes the variable immediately.
    gcl::registerAction \$topLevel \$i \[list puts \"Action: \$i\"\]
}</code></pre>
    </div>

    <div class='widget-card'>
        <h2>4. Dictionary-Based Menu Generation</h2>
        <p>Instead of manually registering actions, binding shortcuts, and inserting items one by one, Gtk4Tcl provides a high-level command to automatically build an entire menu structure from a nested Tcl dictionary: <code>gcl::buildMenuModel</code>.</p>
        <p>This command correctly parses submenus, registers <code>win.</code> actions, binds keyboard shortcuts to the window, and automatically handles visual separators.</p>
        <pre><code class='language-tcl'># Define the menu structure
set menu_def {
    File {
        new  { label \"New File\" accel \"&lt;Control&gt;n\" script { puts \"New!\" } }
        open { label \"Open...\"  accel \"&lt;Control&gt;o\" script { puts \"Open!\" } }
        sep1 { type \"separator\" }
        quit { label \"Quit\"     accel \"&lt;Control&gt;q\" script { exit } }
    }
}

# Automatically build the menu model and bind actions to the top level window
set main_menu \[gcl::buildMenuModel \$topLevel \$menu_def\]

# Attach it to a menu bar
set menu_bar \[gcl::menuBar -model \$main_menu\]</code></pre>
    </div>

    <div class='widget-card'>
        <h2>5. Supported Menu Item Types</h2>
        <p>Inside the dictionary structure passed to <code>gcl::buildMenuModel</code>, you can define four types of menu items by setting the <code>type</code> property:</p>
        
        <h3>A. Standard Command Items (Default)</h3>
        <p>A basic clickable menu item. If <code>type</code> is omitted, it defaults to a standard item.</p>
        <pre><code class='language-tcl'>open { label \"Open...\" accel \"&lt;Control&gt;o\" script { puts \"Open file!\" } }</code></pre>

        <h3>B. Separator Items</h3>
        <p>A visual line separator separating menu options.</p>
        <pre><code class='language-tcl'>sep1 { type \"separator\" }</code></pre>

        <h3>C. Toggle (Checkbox) Items</h3>
        <p>A stateful checkbox menu item. The callback script has access to the local variable <code>\$state_bool</code> (0 or 1) indicating the new toggled state.</p>
        <pre><code class='language-tcl'>toggleSidebar { type \"toggle\" state 1 label \"Show Sidebar\" script {
    if {\$state_bool} {
        \$sidebar show
    } else {
        \$sidebar hide
    }
} }</code></pre>

        <h3>D. Radio (Single selection) Items</h3>
        <p>Mutually-exclusive radio items in a named group. Selecting one automatically deselects the others. The callback script has access to the local variable <code>\$state_val</code> containing the newly selected item's target string.</p>
        <pre><code class='language-tcl'>layoutCont { type \"radio\" group \"layoutMode\" target \"continuous\" state 1 label \"Continuous Layout\" script {
    # \$state_val is \"continuous\"
    \$editor configure -layoutMode \$state_val
} }
layoutSing { type \"radio\" group \"layoutMode\" target \"single\" state 0 label \"Single Page Layout\" script {
    # \$state_val is \"single\"
    \$editor configure -layoutMode \$state_val
} }</code></pre>
    </div>
</main></div></body></html>"

# Pixbuf Actions Page
set pixbuf_actions_html [generate_header "Pixbuf Drawing Actions Reference - Gtk4Tcl"]
append pixbuf_actions_html [generate_sidebar $widgets "pixbuf_actions"]
append pixbuf_actions_html "<main>
    <h1>Pixbuf Drawing Actions Reference</h1>
    <p>The <code>gcl::pixbuf</code> object provides high-performance off-screen vector drawing capabilities using the <strong>Cairo</strong> 2D graphics library. Drawing actions are executed within a script block passed to the <code>draw</code> or <code>actions</code> subcommands.</p>
    
    <div class='widget-card'>
        <h2>Drawing and Path Commands</h2>
        <p>The following procedures can be called within the drawing block. All coordinates and sizes are floating-point values.</p>
        <table>
            <tr><th>Command &amp; Syntax</th><th>Description</th></tr>
            <tr><td><code>rectangle x y width height</code></td><td>Adds a closed rectangle path at the specified coordinates.</td></tr>
            <tr><td><code>arc xc yc radius angle1 angle2</code></td><td>Adds an arc path centered at <code>xc, yc</code> with <code>radius</code>. Angles are specified in degrees (e.g. 0 to 360).</td></tr>
            <tr><td><code>arc_negative xc yc radius angle1 angle2</code></td><td>Similar to <code>arc</code>, but draws counter-clockwise.</td></tr>
            <tr><td><code>move_to x y</code></td><td>Begins a new sub-path at the coordinates <code>x, y</code>.</td></tr>
            <tr><td><code>line_to x y</code></td><td>Draws a straight line from the current point to <code>x, y</code>.</td></tr>
            <tr><td><code>rel_line_to dx dy</code></td><td>Draws a straight line relative to the current position by offset <code>dx, dy</code>.</td></tr>
            <tr><td><code>curve_to x1 y1 x2 y2 x3 y3</code></td><td>Adds a cubic Bézier spline to the path from the current point to <code>x3, y3</code> using <code>x1, y1</code> and <code>x2, y2</code> as control points.</td></tr>
            <tr><td><code>new_path</code></td><td>Clears the current path, leaving it empty.</td></tr>
            <tr><td><code>new_sub_path</code></td><td>Starts a new sub-path without closing the current one.</td></tr>
            <tr><td><code>close_path</code></td><td>Closes the current sub-path by drawing a straight line back to its starting point.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Rendering &amp; Styling Commands</h2>
        <table>
            <tr><th>Command &amp; Syntax</th><th>Description</th></tr>
            <tr><td><code>set_source_rgb r g b</code></td><td>Sets the drawing color using red, green, and blue values from 0.0 to 1.0.</td></tr>
            <tr><td><code>set_source_rgba r g b a</code></td><td>Sets the drawing color with transparency (alpha from 0.0 to 1.0).</td></tr>
            <tr><td><code>set_line_width width</code></td><td>Sets the stroke thickness.</td></tr>
            <tr><td><code>set_line_cap cap</code></td><td>Sets the line end cap style: <code>butt</code>, <code>round</code>, or <code>square</code>.</td></tr>
            <tr><td><code>set_line_join join</code></td><td>Sets the line segment join style: <code>miter</code>, <code>round</code>, or <code>bevel</code>.</td></tr>
            <tr><td><code>set_fill_rule rule</code></td><td>Sets the path filling algorithm: <code>winding</code> or <code>even-odd</code>.</td></tr>
            <tr><td><code>fill</code></td><td>Fills the current path with the active source color or pattern, then clears the path.</td></tr>
            <tr><td><code>fill_preserve</code></td><td>Fills the path but preserves it for a subsequent operation (e.g. stroking the outline).</td></tr>
            <tr><td><code>stroke</code></td><td>Strokes the outline of the current path, then clears the path.</td></tr>
            <tr><td><code>stroke_preserve</code></td><td>Strokes the outline but preserves the path.</td></tr>
            <tr><td><code>paint</code></td><td>Paints the current source color/pattern everywhere within the current clip region.</td></tr>
            <tr><td><code>clip</code></td><td>Establishes a clipping region by intersecting the current clipping path with the current path.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Transforms &amp; Coordinates</h2>
        <table>
            <tr><th>Command &amp; Syntax</th><th>Description</th></tr>
            <tr><td><code>translate tx ty</code></td><td>Translates the user-space origin by <code>tx, ty</code>.</td></tr>
            <tr><td><code>scale sx sy</code></td><td>Scales the coordinate system by <code>sx</code> and <code>sy</code>.</td></tr>
            <tr><td><code>rotate angle</code></td><td>Rotates the user-space coordinates by <code>angle</code> specified in degrees.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Text Rendering</h2>
        <table>
            <tr><th>Command &amp; Syntax</th><th>Description</th></tr>
            <tr><td><code>select_font_face family slant weight</code></td><td>Selects a font family. Slant is <code>0</code> (normal) or <code>1</code> (italic). Weight is <code>0</code> (normal) or <code>1</code> (bold).</td></tr>
            <tr><td><code>set_font_size size</code></td><td>Sets the font size in user-space units.</td></tr>
            <tr><td><code>show_text text</code></td><td>Draws the text string at the current position.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Gradients &amp; Surface Patterns</h2>
        <table>
            <tr><th>Command &amp; Syntax</th><th>Description</th></tr>
            <tr><td><code>pattern_create_linear x0 y0 x1 y1</code></td><td>Creates a linear gradient pattern between points <code>x0,y0</code> and <code>x1,y1</code>.</td></tr>
            <tr><td><code>pattern_create_radial cx0 cy0 r0 cx1 cy1 r1</code></td><td>Creates a radial gradient pattern between two circles.</td></tr>
            <tr><td><code>pattern_add_color_stop_rgba offset r g b alpha</code></td><td>Adds a color stop to the active gradient pattern. Offset ranges from 0.0 to 1.0.</td></tr>
            <tr><td><code>set_source pattern</code></td><td>Sets the active gradient or surface pattern as the current drawing source.</td></tr>
            <tr><td><code>pattern_destroy</code></td><td>Releases resources of the active gradient pattern.</td></tr>
            <tr><td><code>image_surface_create_from_png path</code></td><td>Loads a PNG image file as an off-screen surface for source painting.</td></tr>
            <tr><td><code>set_source_surface x y</code></td><td>Sets the loaded image surface as the source at offset <code>x, y</code>.</td></tr>
            <tr><td><code>pattern_create_for_surface</code></td><td>Creates a repeatable pattern from the loaded image surface.</td></tr>
            <tr><td><code>pattern_set_extend mode</code></td><td>Sets the tiling mode for a surface pattern: <code>none</code>, <code>repeat</code>, <code>reflect</code>, or <code>pad</code>.</td></tr>
            <tr><td><code>matrix_init_scale sx sy</code></td><td>Initializes a scale matrix to transform a surface pattern.</td></tr>
            <tr><td><code>pattern_set_matrix</code></td><td>Applies the scale matrix to the active surface pattern.</td></tr>
            <tr><td><code>surface_destroy</code></td><td>Releases the cached image surface.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Example Usage</h2>
        <pre><code class='language-tcl'># Initialize a blank pixbuf with alpha channel
set pb \[gcl::pixbuf -width 300 -height 300 -hasAlpha 1\]

# Perform vector drawing on it
\$pb draw {
    # Clear background to light grey
    set_source_rgb 0.95 0.95 0.95
    rectangle 0 0 300 300
    fill

    # Draw a blue circle with a thick red outline
    set_source_rgb 0.2 0.4 0.8
    arc 150 150 80 0 360
    fill_preserve
    
    set_source_rgba 0.8 0.1 0.1 0.7
    set_line_width 8.0
    stroke

    # Draw rotated text at the center
    set_source_rgb 1.0 1.0 1.0
    select_font_face \"Outfit\" 0 1
    set_font_size 20
    
    translate 150 150
    rotate 45
    move_to -50 7
    show_text \"Gtk4Tcl\"
    stroke
}

# Save the drawing to disk and clean up
\$pb save \"vector_drawing.png\"
\$pb destroy</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "pixbuf_actions.html"] w]
puts $f $pixbuf_actions_html
close $f


# Pixbuf Filters Page
set pixbuf_filters_html [generate_header "Pixbuf Filters Reference - Gtk4Tcl"]
append pixbuf_filters_html [generate_sidebar $widgets "pixbuf_filters"]
append pixbuf_filters_html "<main>
    <h1>Pixbuf Filters Reference</h1>
    <p>The <code>filter</code> subcommand allows you to run optimized, hardware-friendly pixel manipulation algorithms directly on a <code>gcl::pixbuf</code> instance. You can apply filters to the entire image or isolate specific regions using sub-pixbuf boundaries.</p>
    
    <div class='widget-card'>
        <h2>Common Sub-Region Options</h2>
        <p>All filters accept optional bounding options to apply the effect to a subset of the image without modifying the rest of the canvas:</p>
        <table>
            <tr><th>Option</th><th>Type</th><th>Description</th></tr>
            <tr><td><code>-x</code></td><td>int</td><td>The x-coordinate of the upper-left corner of the sub-region (default: 0).</td></tr>
            <tr><td><code>-y</code></td><td>int</td><td>The y-coordinate of the upper-left corner of the sub-region (default: 0).</td></tr>
            <tr><td><code>-width</code></td><td>int</td><td>The width of the sub-region (default: full width).</td></tr>
            <tr><td><code>-height</code></td><td>int</td><td>The height of the sub-region (default: full height).</td></tr>
            <tr><td><code>-value</code></td><td>list/double</td><td>Optional inline parameter data (shorthand alternative to filter-specific arguments).</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Filter Gallery</h2>
        <table>
            <tr><th>Filter Name &amp; Syntax</th><th>Arguments</th><th>Description</th></tr>
            <tr><td><code>invert</code></td><td>None</td><td>Inverts all color channels of the pixels.</td></tr>
            <tr><td><code>grayscale</code> / <code>greyscale</code></td><td>None</td><td>Converts the image region to grayscale using standard luminance weights.</td></tr>
            <tr><td><code>brightness</code></td><td><code>double val</code></td><td>Adjusts brightness. <code>val</code> ranges from -1.0 (black) to 1.0 (white).</td></tr>
            <tr><td><code>contrast</code></td><td><code>double val</code></td><td>Adjusts contrast. <code>val</code> ranges from -1.0 to 1.0.</td></tr>
            <tr><td><code>gamma</code></td><td><code>double val</code></td><td>Performs gamma correction. <code>val</code> must be greater than 0.0 (default is 1.0).</td></tr>
            <tr><td><code>posterize</code></td><td><code>int levels</code></td><td>Reduces the number of color levels (typically between 2 and 256).</td></tr>
            <tr><td><code>colorize</code></td><td><code>list {r g b}</code> or <code>r g b</code></td><td>Multiplies pixels by color factors (scale from 0.0 to 1.0).</td></tr>
            <tr><td><code>saturation</code></td><td><code>double val</code></td><td>Adjusts saturation. <code>val >= 0.0</code> (0.0 for black/white, 1.0 for original).</td></tr>
            <tr><td><code>blur</code></td><td>None</td><td>Applies a standard box blur kernel.</td></tr>
            <tr><td><code>emboss</code></td><td><code>double dx dy</code></td><td>Applies an embossing filter with directional pixel offsets.</td></tr>
            <tr><td><code>pixelate</code></td><td><code>double size</code> or <code>double sx sy</code></td><td>Groups pixels into larger blocks of size <code>size</code>.</td></tr>
            <tr><td><code>sepia</code></td><td>None</td><td>Applies a classic warm sepia tone.</td></tr>
            <tr><td><code>vignette</code></td><td><code>double radius intensity</code></td><td>Darkens the corners of the image using a radial shading factor.</td></tr>
            <tr><td><code>threshold</code></td><td><code>double val</code></td><td>Converts pixels to binary black and white based on threshold <code>val</code> (0.0 to 255.0).</td></tr>
            <tr><td><code>sobel</code></td><td>None</td><td>Runs Sobel edge detection, highlighting high-frequency boundaries.</td></tr>
            <tr><td><code>enhance</code></td><td>None</td><td>Applies auto-contrast stretching and saturation enhancement.</td></tr>
            <tr><td><code>convolve</code></td><td><code>list {kernel} ?divisor? ?offset?</code></td><td>Applies a custom 3x3 convolution kernel (9 float values), divided by <code>divisor</code>, with brightness <code>offset</code>.</td></tr>
            <tr><td><code>blend</code></td><td><code>source_pb alpha ?mask_pb?</code></td><td>Blends a source pixbuf into the destination with transparency <code>alpha</code>, optionally guided by a grayscale <code>mask_pb</code>.</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>Example: Sharpening and Sobel Filtering</h2>
        <pre><code class='language-tcl'># Load image
set pb \[gcl::pixbuf -file \"photo.png\"\]

# 1. Apply high-pass sharpening using convolve
# Kernel is a list of 9 elements:
#   0  -1   0
#  -1   5  -1
#   0  -1   0
\$pb filter convolve -value { {0.0 -1.0 0.0 -1.0 5.0 -1.0 0.0 -1.0 0.0} 1.0 0.0 }

# 2. Run edge detection only on the right half of the image
set w \[\$pb geometry -width\]
set h \[\$pb geometry -height\]
set half_w \[expr {\$w / 2}\]

\$pb filter sobel -x \$half_w -y 0 -width \$half_w -height \$h</code></pre>
    </div>

    <div class='widget-card'>
        <h2>Example: Image Blending with Radial Mask</h2>
        <pre><code class='language-tcl'>set pb1 \[gcl::pixbuf -file \"sunset.jpg\"\]
set pb2 \[gcl::pixbuf -file \"texture.png\"\]
set mask \[gcl::pixbuf -width 400 -height 300 -hasAlpha 1\]

# Draw a radial gradient on the mask (white center, black edges)
\$mask actions {
    set_source_rgb 0.0 0.0 0.0
    rectangle 0 0 400 300
    fill
    
    pattern_create_radial 200 150 0 200 150 150
    pattern_add_color_stop_rgba 0.0 1.0 1.0 1.0 1.0
    pattern_add_color_stop_rgba 1.0 0.0 0.0 0.0 1.0
    set_source pattern
    arc 200 150 150 0 360
    fill
    pattern_destroy
}

# Blend pb2 onto pb1 using the radial mask at 60% opacity
\$pb1 filter blend \$pb2 0.6 \$mask</code></pre>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "pixbuf_filters.html"] w]
puts $f $pixbuf_filters_html
close $f


# Pixbuf Deskew Page
set pixbuf_deskew_html [generate_header "Document Image Deskewing - Gtk4Tcl"]
append pixbuf_deskew_html [generate_sidebar $widgets "pixbuf_deskew"]
append pixbuf_deskew_html "<main>
    <h1>Document Image Deskewing</h1>
    <p>Scanned documents and mobile photos of physical papers often suffer from minor rotation offsets (skew). Detecting and correcting this skew is a crucial preprocessing step for Optical Character Recognition (OCR) engines, layout analysis, and document archival pipelines.</p>
    
    <div class='widget-card' style='border-left: 4px solid var(--accent); background: var(--code-bg);'>
        <p>ℹ️ <strong>How Skew Detection Works</strong></p>
        <p>Gtk4Tcl implements a high-performance <strong>Hough Transform</strong> algorithm in native C. The algorithm works by:</p>
        <ol>
            <li>Analyzing the distribution of text pixel coordinates across various angles.</li>
            <li>Locating parallel alignments (text lines) that correspond to the dominant baseline angle.</li>
            <li>Returning the detected orientation angle with high sub-degree precision.</li>
        </ol>
    </div>

    <div class='widget-card'>
        <h2>The <code>deskewAngle</code> API</h2>
        <p>To detect the skew angle of an image, invoke the <code>deskewAngle</code> subcommand on a loaded pixbuf instance.</p>
        <h3>Syntax</h3>
        <pre><code class='language-tcl'>set angle \[\$pb deskewAngle\]</code></pre>
        <h3>Returns</h3>
        <p>A floating-point number representing the detected skew angle in degrees. A negative angle indicates counter-clockwise rotation, while a positive angle indicates clockwise rotation.</p>
    </div>

    <div class='widget-card'>
        <h2>Complete Preprocessing Example</h2>
        <p>The following example demonstrates how to load a skewed document image, calculate its tilt angle, and generate a corrected (deskewed) version of the page using vector transforms:</p>
        <pre><code class='language-tcl'>package require Gtk4Tcl
gcl::init

# 1. Load the skewed document
set skewed_pb \[gcl::pixbuf -file \"scanned_page_tilted.png\"\]

# 2. Query skew angle
set angle \[\$skewed_pb deskewAngle\]
puts \"Detected skew angle: \[format {%.2f°} \$angle\]\"

# Threshold for rotation correction (e.g. ignore angles smaller than 0.1 degree)
if {\[expr {abs(\$angle) > 0.1}\]} {
    set w \[\$skewed_pb geometry -width\]
    set h \[\$skewed_pb geometry -height\]
    
    # 3. Create a clean destination buffer with a white background
    set corrected_pb \[gcl::pixbuf -width \$w -height \$h -hasAlpha 0\]
    
    \$corrected_pb draw \[list {
        # Fill white background
        set_source_rgb 1.0 1.0 1.0
        rectangle 0 0 \$w \$h
        fill
        
        # Apply deskew rotation around the center of the page
        translate \[expr {\$w / 2.0}\] \[expr {\$h / 2.0}\]
        # Subtract the skew angle to rotate it back to upright position
        rotate \[expr {-\$angle}\]
        translate \[expr {-\$w / 2.0}\] \[expr {-\$h / 2.0}\]
        
        # Draw the original skewed surface onto the corrected canvas
        image_surface_create_from_png \"scanned_page_tilted.png\"
        set_source_surface 0 0
        paint
        surface_destroy
    }\]
    
    # Save the upright document
    \$corrected_pb save \"scanned_page_corrected.png\"
    \$corrected_pb destroy
    puts \"Successfully deskewed and saved scanned_page_corrected.png\"
} else {
    puts \"Document is already straight.\"
}

\$skewed_pb destroy</code></pre>
    </div>

    <div class='widget-card'>
        <h2>Interactive Deskew Analysis Workspace</h2>
        <p>Gtk4Tcl includes an interactive deskew simulator inside the dashboard's <strong>Pixbuf</strong> demo (under the <strong>3) Deskew Analysis</strong> tab). This workspace allows you to interactively verify the skew detection and correction pipeline:</p>
        <ul style='list-style-type: disc; padding-left: 1.5rem; line-height: 1.6;'>
            <li><strong>Simulated Skew Slider</strong>: Set a target rotation angle between -15° and +15° in steps of 0.5°.</li>
            <li><strong>Generate Skewed Page</strong>: Generates a mock document page containing parallel horizontal line blocks (simulating paragraphs) and a header block, tilted by the selected angle.</li>
            <li><strong>Run Hough Analysis</strong>: Executes the C-based Hough line detection algorithm on the rendered pixbuf, outputting the computed angle with high precision.</li>
            <li><strong>Apply Deskew Correction</strong>: Dynamically rotates the simulated page back by the detected angle to yield a perfectly aligned, upright document.</li>
        </ul>
    </div>
</main></div></body></html>"

set f [open [file join $out_dir "pixbuf_deskew.html"] w]
puts $f $pixbuf_deskew_html
close $f


set f [open [file join $out_dir "actions.html"] w]
puts $f $actions_html
close $f

# SourceView Colour Schemes Guide
set schemes_html [generate_header "SourceView Colour Schemes - Gtk4Tcl"]
append schemes_html [generate_sidebar $widgets "guide_sourceview_schemes"]
append schemes_html {<main>
    <h1>SourceView Colour Schemes</h1>
    <p><code>gcl::sourceView</code> uses the <strong>GtkSourceView Style Scheme</strong> system for syntax highlighting colours. A scheme is an XML file that maps logical style names (e.g. <code>def:keyword</code>, <code>def:string</code>) to foreground/background colours, font weight, and text decoration.</p>

    <div class='widget-card'>
        <h2>1. Built-in Schemes</h2>
        <p>The following schemes ship with GtkSourceView 5 and are available without any extra files:</p>
        <pre><code class='language-tcl'>$src loadScheme "oblivion"
$src loadScheme "solarized-dark"</code></pre>
        <table>
            <tr><th>ID</th><th>Display Name</th><th>Variant</th></tr>
            <tr><td><code>Adwaita</code></td><td>Adwaita</td><td>light</td></tr>
            <tr><td><code>Adwaita-dark</code></td><td>Adwaita Dark</td><td>dark</td></tr>
            <tr><td><code>classic</code></td><td>Classic</td><td>light</td></tr>
            <tr><td><code>classic-dark</code></td><td>Classic Dark</td><td>dark</td></tr>
            <tr><td><code>cobalt</code></td><td>Cobalt</td><td>dark</td></tr>
            <tr><td><code>cobalt-light</code></td><td>Cobalt Light</td><td>light</td></tr>
            <tr><td><code>kate</code></td><td>Kate</td><td>light</td></tr>
            <tr><td><code>kate-dark</code></td><td>Kate Dark</td><td>dark</td></tr>
            <tr><td><code>oblivion</code></td><td>Oblivion</td><td>dark</td></tr>
            <tr><td><code>solarized-dark</code></td><td>Solarized Dark</td><td>dark</td></tr>
            <tr><td><code>solarized-light</code></td><td>Solarized Light</td><td>light</td></tr>
            <tr><td><code>tango</code></td><td>Tango</td><td>light</td></tr>
            <tr><td><code>Yaru</code></td><td>Yaru</td><td>light</td></tr>
            <tr><td><code>Yaru-dark</code></td><td>Yaru Dark</td><td>dark</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>2. Creating a Custom Scheme</h2>
        <p>A custom scheme is an <code>.xml</code> file placed in a directory you register with the style-scheme manager.</p>
        <h3>Step 1 — Write the XML File</h3>
        <pre><code class='language-markup'>&lt;?xml version="1.0" encoding="UTF-8"?&gt;
&lt;style-scheme id="my-scheme" _name="My Scheme" version="1.0"&gt;
  &lt;author&gt;Your Name&lt;/author&gt;
  &lt;_description&gt;Short description&lt;/_description&gt;
  &lt;metadata&gt;
    &lt;property name="variant"&gt;dark&lt;/property&gt;
  &lt;/metadata&gt;
  &lt;color name="bg"      value="#0d1117"/&gt;
  &lt;color name="fg"      value="#c9d1d9"/&gt;
  &lt;color name="keyword" value="#ff7b72"/&gt;
  &lt;style name="text"        foreground="fg" background="bg"/&gt;
  &lt;style name="cursor"      foreground="#58a6ff"/&gt;
  &lt;style name="line-numbers" foreground="#8b949e" background="#161b22"/&gt;
  &lt;style name="def:keyword" foreground="keyword" bold="true"/&gt;
  &lt;style name="def:string"  foreground="#7ee787"/&gt;
  &lt;style name="def:comment" foreground="#8b949e" italic="true"/&gt;
&lt;/style-scheme&gt;</code></pre>
        <h3>Step 2 — Register the Directory</h3>
        <pre><code class='language-tcl'>set sm [gtk_ffi::call gtk_source_style_scheme_manager_get_default pointer]
gtk_ffi::call gtk_source_style_scheme_manager_append_search_path \
    void pointer $sm string "/path/to/my/schemes"</code></pre>
        <p>Relative to your script:</p>
        <pre><code class='language-tcl'>set scheme_dir [file normalize [file join [file dirname [info script]] schemes]]
set sm [gtk_ffi::call gtk_source_style_scheme_manager_get_default pointer]
gtk_ffi::call gtk_source_style_scheme_manager_append_search_path \
    void pointer $sm string $scheme_dir</code></pre>
        <h3>Step 3 — Load It</h3>
        <pre><code class='language-tcl'>$src loadScheme "my-scheme"</code></pre>
    </div>

    <div class='widget-card'>
        <h2>3. Scheme XML Reference</h2>
        <h3><code>&lt;style&gt;</code> Attributes</h3>
        <table>
            <tr><th>Attribute</th><th>Values</th><th>Meaning</th></tr>
            <tr><td><code>foreground</code></td><td>colour name / <code>#rrggbb</code></td><td>Text colour</td></tr>
            <tr><td><code>background</code></td><td>colour name / <code>#rrggbb</code></td><td>Background fill</td></tr>
            <tr><td><code>bold</code></td><td><code>"true"</code> / <code>"false"</code></td><td>Bold weight</td></tr>
            <tr><td><code>italic</code></td><td><code>"true"</code> / <code>"false"</code></td><td>Italic style</td></tr>
            <tr><td><code>underline</code></td><td><code>"none"</code>, <code>"single"</code>, <code>"double"</code>, <code>"error"</code></td><td>Underline decoration</td></tr>
            <tr><td><code>strikethrough</code></td><td><code>"true"</code> / <code>"false"</code></td><td>Strike-through</td></tr>
            <tr><td><code>scale</code></td><td>float e.g. <code>"1.5"</code></td><td>Font size multiplier</td></tr>
            <tr><td><code>use-style</code></td><td>style ID</td><td>Inherit all attributes from another style</td></tr>
        </table>
        <h3>Core Editor Style Names</h3>
        <table>
            <tr><th>Name</th><th>Description</th></tr>
            <tr><td><code>text</code></td><td>Default editor text and background</td></tr>
            <tr><td><code>selection</code></td><td>Selected text highlight</td></tr>
            <tr><td><code>cursor</code></td><td>Insertion cursor colour</td></tr>
            <tr><td><code>line-numbers</code></td><td>Gutter line-number text &amp; background</td></tr>
            <tr><td><code>current-line</code></td><td>Active line highlight</td></tr>
            <tr><td><code>bracket-match</code></td><td>Matching bracket pair</td></tr>
            <tr><td><code>bracket-mismatch</code></td><td>Mismatched bracket</td></tr>
            <tr><td><code>search-match</code></td><td>Search result highlight</td></tr>
            <tr><td><code>right-margin</code></td><td>Right-margin column guide</td></tr>
        </table>
        <h3>Common <code>def:</code> Language-Neutral Styles</h3>
        <table>
            <tr><th>Name</th><th>Used for</th></tr>
            <tr><td><code>def:comment</code></td><td>Comments</td></tr>
            <tr><td><code>def:string</code></td><td>String literals</td></tr>
            <tr><td><code>def:keyword</code></td><td>Language keywords</td></tr>
            <tr><td><code>def:statement</code></td><td>Statements / control flow</td></tr>
            <tr><td><code>def:constant</code></td><td>Named constants</td></tr>
            <tr><td><code>def:number</code></td><td>Numeric literals</td></tr>
            <tr><td><code>def:identifier</code></td><td>Identifiers / variable names</td></tr>
            <tr><td><code>def:type</code></td><td>Type names</td></tr>
            <tr><td><code>def:preprocessor</code></td><td>Preprocessor directives</td></tr>
            <tr><td><code>def:error</code></td><td>Syntax errors</td></tr>
            <tr><td><code>def:warning</code></td><td>Warnings</td></tr>
            <tr><td><code>def:net-address</code></td><td>URLs and network addresses</td></tr>
        </table>
    </div>

    <div class='widget-card'>
        <h2>4. Sample Scheme — "Midnight (Tcl)"</h2>
        <p>A fully annotated example is bundled at <code>demos/assets/schemes/midnight-tcl.xml</code> — a cool-dark palette inspired by GitHub's dark theme.</p>
        <table>
            <tr><th>Role</th><th>Colour</th><th>Hex</th></tr>
            <tr><td>Background</td><td><span style='display:inline-block;width:14px;height:14px;background:#0d1117;border:1px solid #555;vertical-align:middle;margin-right:6px'></span>Near-black</td><td><code>#0d1117</code></td></tr>
            <tr><td>Default text</td><td><span style='display:inline-block;width:14px;height:14px;background:#c9d1d9;border:1px solid #555;vertical-align:middle;margin-right:6px'></span>Soft white</td><td><code>#c9d1d9</code></td></tr>
            <tr><td>Keywords</td><td><span style='display:inline-block;width:14px;height:14px;background:#ff7b72;border:1px solid #555;vertical-align:middle;margin-right:6px'></span>Coral red</td><td><code>#ff7b72</code></td></tr>
            <tr><td>Strings</td><td><span style='display:inline-block;width:14px;height:14px;background:#7ee787;border:1px solid #555;vertical-align:middle;margin-right:6px'></span>Mint green</td><td><code>#7ee787</code></td></tr>
            <tr><td>Identifiers</td><td><span style='display:inline-block;width:14px;height:14px;background:#79c0ff;border:1px solid #555;vertical-align:middle;margin-right:6px'></span>Sky blue</td><td><code>#79c0ff</code></td></tr>
            <tr><td>Numbers</td><td><span style='display:inline-block;width:14px;height:14px;background:#e3b341;border:1px solid #555;vertical-align:middle;margin-right:6px'></span>Amber</td><td><code>#e3b341</code></td></tr>
            <tr><td>Types</td><td><span style='display:inline-block;width:14px;height:14px;background:#d2a8ff;border:1px solid #555;vertical-align:middle;margin-right:6px'></span>Lavender</td><td><code>#d2a8ff</code></td></tr>
        </table>
        <pre><code class='language-tcl'>set sm [gtk_ffi::call gtk_source_style_scheme_manager_get_default pointer]
set scheme_dir [file normalize \
    [file join [file dirname [info script]] demos/assets/schemes]]
gtk_ffi::call gtk_source_style_scheme_manager_append_search_path \
    void pointer $sm string $scheme_dir
$src loadScheme "midnight-tcl"</code></pre>
    </div>

    <div class='widget-card'>
        <h2>5. Tips &amp; Best Practices</h2>
        <ul>
            <li><strong>Register early.</strong> Register scheme directories before creating <code>sourceView</code> widgets.</li>
            <li><strong>Use <code>&lt;color&gt;</code> aliases.</strong> Define your palette as named colours and reference them throughout — easy to tweak globally.</li>
            <li><strong>Set the <code>variant</code> metadata.</strong> <code>"light"</code> or <code>"dark"</code> lets GTK adaptive themes apply the correct counterpart automatically.</li>
            <li><strong>Override only what you need.</strong> Omitted styles fall back to the GTK default — a minimal scheme that changes only a few colours is perfectly valid.</li>
            <li><strong>Use <code>use-style</code> for DRY schemes.</strong> <code>&lt;style name="sh:variable" use-style="def:identifier"/&gt;</code> inherits all attributes from another style.</li>
            <li><strong>Validate with <code>styles.rng</code>.</strong> Use <code>xmllint --relaxng /usr/share/gtksourceview-5/styles/styles.rng my-scheme.xml</code> to check for errors.</li>
        </ul>
    </div>
</main></div></body></html>}

set f [open [file join $out_dir "guide_sourceview_schemes.html"] w]
puts $f $schemes_html
close $f

puts "Documentation generated in [file normalize $out_dir]"
exit
