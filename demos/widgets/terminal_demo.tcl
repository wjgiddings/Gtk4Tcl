package require Gtk4Tcl

# Create main window
set win [gcl::window -title "Gtk4Tcl Terminal Demo" -defaultSize {800 600}]

# Create a box to hold the terminal and some buttons
set vbox [gcl::vBox -spacing 5]
$win add $vbox

# Create the terminal widget
set term [gcl::terminal -font "Monospace 12" -scrollback 10000 -inputEnabled 1]
$vbox add $term -expand 1 -fill 1

# Add some control buttons
set hbox [gcl::hBox -spacing 10 -margin 5]
$vbox add $hbox

# Helper to create and add buttons
proc addButton {parent label script} {
    set b [gcl::button -label $label -onClicked $script]
    $parent add $b
    return $b
}

addButton $hbox "Spawn Shell" {
    $term spawn "" "/bin/bash"
}

addButton $hbox "Send 'ls -l'" {
    $term feed "ls -l\r"
}

addButton $hbox "Clear" {
    $term feed "\033\[2J\033\[H"
}

addButton $hbox "Copy" { $term copy }
addButton $hbox "Paste" { $term paste }

# Display the window
$win show

# Auto-spawn a shell and focus
after 500 {
    $term spawn "" "/bin/bash"
    $win setFocus $term
}

gcl::mainLoop
