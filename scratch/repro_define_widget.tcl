#!/usr/bin/tclsh
namespace eval gcl {
    proc defineWidget {name spec body} { 
        proc ::gcl::$name $spec $body
    }
}

set id 0
proc gcl::box {} { global id; return "box[incr id]" }

gcl::defineWidget testRow {} {
    set b [gcl::box]
    return [list $b [dict create foo 1]]
}

proc run_test {script} {
    set res [uplevel #0 $script]
    puts "Result: '$res' len=[llength $res]"
}

run_test { gcl::testRow }
exit
