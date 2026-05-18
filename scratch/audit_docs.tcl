
set config_file "src/Gtk4Tcl_Config.tcl"
set fp [open $config_file r]
set content [read $fp]
close $fp

# Find all widget types defined in options() or commands()
set widget_types {}
foreach line [split $content "\n"] {
    if {[regexp {set options\(([^)]+)\)} $line -> type]} {
        lappend widget_types $type
    }
    if {[regexp {set commands\(([^)]+)\)} $line -> type]} {
        lappend widget_types $type
    }
}
set widget_types [lsort -unique $widget_types]

# Find all defined descriptions
set defined_descriptions {}
set defined_command_descriptions {}

# Parse array set descriptions
if {[regexp -nocase -- {(?s)array set descriptions \{(.*)\}\s+# --- End of Module ---} $content -> desc_block]} {
    foreach line [split [string map {"\r" ""} $desc_block] "\n"] {
        set line [string trim $line]
        if {$line eq ""} continue
        if {[regexp {^([^, ]+),([^, ]+)\s+"(.*)"$} $line -> type cmd text]} {
            lappend defined_command_descriptions "$type,$cmd"
        } elseif {[regexp {^([^, ]+)\s+"(.*)"$} $line -> type text]} {
            lappend defined_descriptions $type
        }
    }
}

puts "WIDGETS MISSING DESCRIPTIONS:"
foreach type $widget_types {
    if {$type eq "universal" || $type eq "common"} continue
    if {[lsearch -exact $defined_descriptions $type] == -1} {
        puts "  - $type"
    }
}

puts "\nCOMMANDS MISSING DESCRIPTIONS:"
foreach type $widget_types {
    if {$type eq "universal"} continue
    if {[regexp "set commands\\($type\\) \{(.*?)\}" $content -> cmds]} {
        foreach cmd $cmds {
            if {$cmd eq ""} continue
            if {[lsearch -exact $defined_command_descriptions "$type,$cmd"] == -1 && [lsearch -exact $defined_command_descriptions "universal,$cmd"] == -1} {
                puts "  - $type,$cmd"
            }
        }
    }
}

puts "\nOPTIONS MISSING DESCRIPTIONS:"
foreach type $widget_types {
    if {$type eq "universal"} continue
    if {[regexp "set options\\($type\\) \{(.*?)\}" $content -> opts_block]} {
        set opts [regexp -all -inline -- {-([a-zA-Z0-9]+)} $opts_block]
        foreach {match opt_name} $opts {
            set opt "-$opt_name"
            if {[lsearch -exact $defined_command_descriptions "$type,$opt"] == -1 && [lsearch -exact $defined_command_descriptions "common,$opt"] == -1} {
                puts "  - $type,$opt"
            }
        }
    }
}
