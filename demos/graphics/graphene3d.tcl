namespace eval graphene3d {

    # Helper to allocate 64 bytes for a matrix
    proc alloc_matrix {} {
        return [gcl::malloc 64]
    }
    
    # Helper to allocate 16 bytes for a vec3
    proc alloc_vec3 {x y z} {
        return [gcl::carray::float [list $x $y $z]]
    }

    # Helper to allocate 12 bytes for point3d
    proc alloc_point3d {x y z} {
        return [gcl::carray::float [list $x $y $z]]
    }

    proc perspective {fovy aspect zNear zFar} {
        set mat [alloc_matrix]
        gtk_ffi::call graphene_matrix_init_perspective void pointer $mat float $fovy float $aspect float $zNear float $zFar
        return $mat
    }

    proc translate {x y z} {
        set mat [alloc_matrix]
        set pt [alloc_point3d $x $y $z]
        gtk_ffi::call graphene_matrix_init_translate void pointer $mat pointer $pt
        gcl::carray::free $pt
        return $mat
    }

    proc rotate {angle x y z} {
        set mat [alloc_matrix]
        set vec [alloc_vec3 $x $y $z]
        gtk_ffi::call graphene_matrix_init_rotate void pointer $mat float $angle pointer $vec
        gcl::carray::free $vec
        return $mat
    }

    proc scale {x y z} {
        set mat [alloc_matrix]
        gtk_ffi::call graphene_matrix_init_scale void pointer $mat float $x float $y float $z
        return $mat
    }

    proc ortho {left right bottom top zNear zFar} {
        set mat [alloc_matrix]
        gtk_ffi::call graphene_matrix_init_ortho void pointer $mat float $left float $right float $bottom float $top float $zNear float $zFar
        return $mat
    }

    proc multiply {matA matB} {
        set matRes [alloc_matrix]
        gtk_ffi::call graphene_matrix_multiply void pointer $matA pointer $matB pointer $matRes
        return $matRes
    }

    proc to_float {mat} {
        # graphene_matrix_to_float writes 16 floats to a flat array
        set floatArray [gcl::malloc 64]
        gtk_ffi::call graphene_matrix_to_float void pointer $mat pointer $floatArray
        return $floatArray
    }
    
    proc free_matrix {mat} {
        gcl::free $mat
    }
}
