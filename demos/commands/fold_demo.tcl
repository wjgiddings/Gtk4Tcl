set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ../..]]]
package require Gtk4Tcl

gcl::init

set win [gcl::window -title "Code Folding Demo" -width 800 -height 600]
set sw [gcl::scrolledWindow -hexpand 1 -vexpand 1]

set src [gcl::sourceView -language "tcl" -showLineNumbers 1 -autoIndent 1 -monospace 1]
$sw configure -child $src
$win configure -child $sw

$src fold enable

set demo_code {proc my_example {t} {
    puts "Starting example"
    
    if {1} {
        puts "Inside if"
        foreach i {1 2 3} {
            puts $i
        }
    }
    
    puts "End of example"
}

proc another_example {} {t
    puts "Hello"
}
}

$src configure -text $demo_code

$src loadScheme "oblivion"

$win signal_connect destroy { gcl::mainQuit }
$win show
gcl::mainLoop
