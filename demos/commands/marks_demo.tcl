set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ../..]]]
package require Gtk4Tcl
gcl::init

set win [gcl::window -title "Marks Demo" -width 800 -height 600]
set sw [gcl::scrolledWindow -hexpand 1 -vexpand 1]

set src [gcl::sourceView -language "tcl" -showLineNumbers 1 -autoIndent 1 -monospace 1]
$sw configure -child $src
$win configure -child $sw

$src fold enable

set demo_code {proc my_example {} {
    puts "Starting example"
    
    if {1} {
        puts "Inside if"
        foreach i {1 2 3} {
            puts $i
        }
    }
    
    puts "End of example"
}
}
$src configure -text $demo_code
$src loadScheme "oblivion"

# Add some custom markers!
$src mark add 3 "bookmark" "bookmark-new-symbolic"
$src mark add 5 "error" "dialog-error-symbolic"

$win signal_connect destroy { gcl::mainQuit }
$win show
gcl::mainLoop
