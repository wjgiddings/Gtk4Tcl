namespace eval foo {
    proc _unknown {args} {
        puts "GHOST: $args"
        proc bar {} { puts "BAR DEFINED" }
        return [bar]
    }
    namespace unknown _unknown
}

puts "Calling foo::bar..."
catch {foo::bar} err
puts "Error: $err"

namespace eval test {
    puts "Calling foo::bar from test..."
    catch {foo::bar} err
    puts "Error: $err"
}

namespace eval foo {
    puts "Calling bar from foo..."
    bar
}
