#!/usr/bin/tclsh
# Gtk4Tcl: Rich Text Editor Demo
# Demonstrates an interactive toolbar to apply Pango tags to text selections.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl

gcl::init

set css {
    .toolbar {
        background: #f8f9fa;
        padding: 5px;
        border-bottom: 1px solid #dee2e6;
    }
    .editor {
        font-family: 'Inter', 'Outfit', sans-serif;
        font-size: 15px;
        background: white;
        color: #212529;
    }
    .btn-tool {
        padding: 5px 10px;
        margin: 0 2px;
        border-radius: 4px;
    }
}

set win [gcl::window -title "Gtk4Tcl Rich Text Editor" -width 700 -height 500 -style $css]
set main_box [gcl::box -orientation vertical]
$win add $main_box

# Toolbar
set toolbar [gcl::box -orientation horizontal -spacing 2 -styleClass "toolbar"]
$main_box add $toolbar

# Helper to apply/remove tags
proc toggle_tag {tag_name} {
    global tv
    set range [$tv selection range]
    if {$range eq ""} { return }
    set start [lindex $range 0]
    set end [lindex $range 1]
    
    # Simple logic: If we already have the tag, remove it. Otherwise add it.
    # We apply it to the whole selection.
    $tv tag add $tag_name $start $end
}

# Add buttons
foreach {label tag icon} {
    "<b>B</b>" "bold" "format-text-bold-symbolic"
    "<i>I</i>" "italic" "format-text-italic-symbolic"
    "<u>U</u>" "underline" "format-text-underline-symbolic"
    "<s>S</s>" "strike" "format-text-strikethrough-symbolic"
} {
    set btn [gcl::button -iconName $icon -tooltip "Apply $tag" -styleClass "btn-tool" -onClicked "toggle_tag $tag"]
    $toolbar add $btn
}

$toolbar add [gcl::separator -orientation vertical -margin 5]

set clear_btn [gcl::button -text "Clear All Tags" -styleClass "btn-tool" -onClicked {
    set range [$tv selection range]
    if {$range ne ""} {
        foreach t {bold italic underline strike} {
            $tv tag remove $t [lindex $range 0] [lindex $range 1]
        }
    }
}]
$toolbar add $clear_btn

$toolbar add [gcl::separator -orientation vertical -margin 5]

set spell_btn [gcl::toggleButton -iconName "tools-check-spelling-symbolic" -tooltip "Toggle Spellchecker" -styleClass "btn-tool" -onToggled {
    global tv
    catch { $tv spell check %v }
}]
$toolbar add $spell_btn

# Editor
set sw [gcl::scrolledWindow -hexpand 1 -vexpand 1]
set tv [gcl::text -wrapMode word -useMarkup 1 -leftMargin 20 -rightMargin 20 -pixelsAboveLines 5 -styleClass "editor"]
$sw add $tv
$main_box add $sw -expand 1

# Define Tags
$tv tag create bold -weight bold
$tv tag create italic -style italic
$tv tag create underline -underline 1
$tv tag create strike -strikethrough 1

# Initial Content
$tv insert "Select some text and use the toolbar buttons to apply formatting!\n\n"
$tv insert "This editor uses the new 'selection range' command to identify where to apply tags.\n\n"
$tv insert "Supports:\n"
$tv insert "- Bold text\n"
$tv insert "- Italicized emphasis\n"
$tv insert "- Underlined passages\n"
$tv insert "- Strikethrough for deletions\n"
$tv insert "- Spellchecking (toggle via toolbar)\n"

$win show
gcl::mainLoop
