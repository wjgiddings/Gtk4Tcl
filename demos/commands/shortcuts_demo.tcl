#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file join [file dirname [info script]] ../../src]]
package require Gtk4Tcl
gcl::init

set win [gcl::window -title "Shortcut Demo" -defaultSize {400 300}]

set box [gcl::box -orientation vertical -spacing 10 -margin 20]
$win add $box

set lbl [gcl::label -text "Press Ctrl+S to save, Ctrl+Q to quit, or Ctrl+N for new."]
$box add $lbl

gcl::registerAction $win "save" { puts "Saving document..." }
gcl::registerAction $win "quit" { puts "Quitting..."; gcl::exit }
gcl::registerAction $win "new" { puts "Creating new document..." }
gcl::registerAction $win "help" { gcl::showShortcutsDialog $::win }

gcl::bindShortcut $win "<Control>s" "save" "Save Document"
gcl::bindShortcut $win "<Control>q" "quit" "Quit Application"
gcl::bindShortcut $win "<Control>n" "new" "New Document"
gcl::bindShortcut $win "<Control>question" "help" "Keyboard Shortcuts"

set btn [gcl::button -text "Show Keyboard Shortcuts" -onClicked "gcl::showShortcutsDialog \$win"]
$box add $btn

$win show
gcl::mainLoop
