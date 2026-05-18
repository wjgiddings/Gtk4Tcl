namespace eval gcl {
    proc stub {args} {
        puts "STUB CALLED"
        proc stub {args} { puts "REAL CALLED" }
        return [stub {*}$args]
    }
}

puts "INFO BEFORE: [info commands gcl::stub]"
gcl::stub
puts "INFO AFTER: [info commands gcl::stub]"
