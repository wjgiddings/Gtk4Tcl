namespace eval graphene3d {
    proc translate {x y z} {
        return [list \
            1.0 0.0 0.0 0.0 \
            0.0 1.0 0.0 0.0 \
            0.0 0.0 1.0 0.0 \
            $x $y $z 1.0 \
        ]
    }
    proc rotate {angle x y z} {
        set rad [expr {$angle * 0.01745329}]
        set c [expr {cos($rad)}]
        set s [expr {sin($rad)}]
        set invc [expr {1.0 - $c}]
        return [list \
            [expr {$x*$x*$invc + $c}] [expr {$y*$x*$invc + $z*$s}] [expr {$x*$z*$invc - $y*$s}] 0.0 \
            [expr {$x*$y*$invc - $z*$s}] [expr {$y*$y*$invc + $c}] [expr {$y*$z*$invc + $x*$s}] 0.0 \
            [expr {$x*$z*$invc + $y*$s}] [expr {$y*$z*$invc - $x*$s}] [expr {$z*$z*$invc + $c}] 0.0 \
            0.0 0.0 0.0 1.0 \
        ]
    }
    proc multiply {a b} {
        set res {0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0}
        for {set i 0} {$i < 4} {incr i} {
            for {set j 0} {$j < 4} {incr j} {
                set sum 0.0
                for {set k 0} {$k < 4} {incr k} {
                    set va [lindex $a [expr {$k*4 + $j}]]
                    set vb [lindex $b [expr {$i*4 + $k}]]
                    set sum [expr {$sum + $va * $vb}]
                }
                lset res [expr {$i*4 + $j}] $sum
            }
        }
        return $res
    }
}

set tMat [graphene3d::translate 0.0 0.0 -5.0]
set rxMat [graphene3d::rotate 90.0 1.0 0.0 0.0]
set ryMat [graphene3d::rotate 0.0 0.0 1.0 0.0]
set rzMat [graphene3d::rotate 0.0 0.0 0.0 1.0]

set rMat1 [graphene3d::multiply $rxMat $ryMat]
set rMat [graphene3d::multiply $rMat1 $rzMat]

set mvCube [graphene3d::multiply $tMat $rMat]

puts "tMat: $tMat"
puts "rMat: $rMat"
puts "mvCube: $mvCube"

set x [expr {[lindex $mvCube 0]*0 + [lindex $mvCube 4]*0 + [lindex $mvCube 8]*0 + [lindex $mvCube 12]*1}]
set y [expr {[lindex $mvCube 1]*0 + [lindex $mvCube 5]*0 + [lindex $mvCube 9]*0 + [lindex $mvCube 13]*1}]
set z [expr {[lindex $mvCube 2]*0 + [lindex $mvCube 6]*0 + [lindex $mvCube 10]*0 + [lindex $mvCube 14]*1}]
set w [expr {[lindex $mvCube 3]*0 + [lindex $mvCube 7]*0 + [lindex $mvCube 11]*0 + [lindex $mvCube 15]*1}]

puts "Transformed (0,0,0,1) -> ($x, $y, $z, $w)"

set mvCube2 [graphene3d::multiply $rMat $tMat]
set x2 [expr {[lindex $mvCube2 0]*0 + [lindex $mvCube2 4]*0 + [lindex $mvCube2 8]*0 + [lindex $mvCube2 12]*1}]
set y2 [expr {[lindex $mvCube2 1]*0 + [lindex $mvCube2 5]*0 + [lindex $mvCube2 9]*0 + [lindex $mvCube2 13]*1}]
set z2 [expr {[lindex $mvCube2 2]*0 + [lindex $mvCube2 6]*0 + [lindex $mvCube2 10]*0 + [lindex $mvCube2 14]*1}]
set w2 [expr {[lindex $mvCube2 3]*0 + [lindex $mvCube2 7]*0 + [lindex $mvCube2 11]*0 + [lindex $mvCube2 15]*1}]

puts "Transformed by rMat*tMat -> ($x2, $y2, $z2, $w2)"

