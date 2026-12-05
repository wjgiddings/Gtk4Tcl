#!/usr/bin/env tclsh
# Star: Generating a 3D stellation star polyhedron for Ammeraal's D3D viewer.

set pi [expr {4.0 * atan(1.0)}]

proc prompt_val {prompt default_val} {
    puts -nonewline "$prompt "
    flush stdout
    if {[gets stdin val] >= 0 && [string trim $val] ne ""} {
        return [string trim $val]
    }
    return $default_val
}

set diam     [prompt_val "Diameter of base circle?" 10.0]
set diam2    [prompt_val "Diameter of inner circle?" 4.0]
set h_input  [prompt_val "Depth?" 4.0]
set n_stell  [prompt_val "Number of Stellations?" 5]
set filename [prompt_val "Name of output file?" "star.dat"]

set r  [expr {$diam / 2.0}]
set r2 [expr {$diam2 / 2.0}]
set h  [expr {$h_input / 2.0}]

# Total rim points = 2 * number of stellations
set n [expr {2 * int($n_stell)}]
set delta [expr {2.0 * $pi / $n}]

set vertices ""
set faces "Faces:\n"

# Vertex 1: Top apex (+h)
# Vertex 2: Bottom apex (-h)
append vertices [format "%2d %f %f %f\n" 1 0.0 0.0 $h]
append vertices [format "%2d %f %f %f\n" 2 0.0 0.0 -$h]

# Rim vertices: IDs 3 to n+2
for {set i 1} {$i <= $n} {incr i} {
    set alpha [expr {($i - 1) * $delta}]
    # Alternate between outer radius (r) and inner radius (r2)
    if {$i % 2 != 0} {
        set radius $r
    } else {
        set radius $r2
    }
    set x [expr {$radius * cos($alpha)}]
    set y [expr {$radius * sin($alpha)}]
    set v [expr {$i + 2}]
    append vertices [format "%2d %f %f %f\n" $v $x $y 0.0]

    # Next rim vertex ID with wrap-around
    set next_v [expr {$i == $n ? 3 : $v + 1}]

    # Top face (apex 1, v, next_v)
    append faces [format "%d %d %d.\n" 1 $v $next_v]

    # Bottom face (apex 2, next_v, v for outward normal)
    append faces [format "%d %d %d.\n" 2 $next_v $v]
}

# Write file
set fp [open $filename w]
puts $fp $vertices
puts -nonewline $fp $faces
close $fp

puts "Generated $filename with [expr {$n + 2}] vertices and [expr {2 * $n}] faces."
