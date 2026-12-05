#!/usr/bin/env tclsh
# ----------------------------------------------------------------------
# Metaballs (Iso-Surfaces) via Marching Cubes
# ----------------------------------------------------------------------
package require Gtk4Tcl
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_Source.tcl]
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_GL.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] mctables.tcl]

# State Variables
set ::xrot   20.0
set ::yrot   30.0
set ::zrot   0.0
set ::zoom   -8.0

set ::winWidth 640
set ::winHeight 480

set ::prog 0
set ::vao 0
set ::vbo 0

# Metaballs [x y z vx vy vz radius]
set ::balls {
    { 0.0  0.0  0.0  0.05  0.07  0.03  0.8}
    { 1.0 -1.0  0.5 -0.04  0.03  0.08  0.6}
    {-1.0  1.0 -0.5  0.06 -0.05 -0.02  1.0}
    { 0.5  1.0  1.0 -0.03 -0.06  0.05  0.7}
}

set ::gridSize 18
set ::gridStep 0.35
set ::gridMin [expr {-$::gridSize * $::gridStep / 2.0}]
set ::maxVerts 30000

# ----------------------------------------------------------------------
# Math
# ----------------------------------------------------------------------
proc density {x y z} {
    set d 0.0
    foreach b $::balls {
        set dx [expr {$x - [lindex $b 0]}]
        set dy [expr {$y - [lindex $b 1]}]
        set dz [expr {$z - [lindex $b 2]}]
        set dist2 [expr {$dx*$dx + $dy*$dy + $dz*$dz}]
        if {$dist2 < 0.001} { set dist2 0.001 }
        # Metabal equation: r^2 / d^2
        set r [lindex $b 6]
        set d [expr {$d + ($r*$r) / $dist2}]
    }
    return $d
}

proc get_normal {x y z} {
    set e 0.01
    set nx [expr {[density [expr {$x+$e}] $y $z] - [density [expr {$x-$e}] $y $z]}]
    set ny [expr {[density $x [expr {$y+$e}] $z] - [density $x [expr {$y-$e}] $z]}]
    set nz [expr {[density $x $y [expr {$z+$e}]] - [density $x $y [expr {$z-$e}]]}]
    set len [expr {sqrt($nx*$nx + $ny*$ny + $nz*$nz)}]
    if {$len == 0} { return {0 0 1} }
    # Normal points opposite to the density gradient
    return [list [expr {-$nx/$len}] [expr {-$ny/$len}] [expr {-$nz/$len}]]
}

proc interpolate {val1 val2 p1 p2 iso} {
    if {abs($iso - $val1) < 0.00001} { return $p1 }
    if {abs($iso - $val2) < 0.00001} { return $p2 }
    if {abs($val1 - $val2) < 0.00001} { return $p1 }
    set mu [expr {($iso - $val1) / ($val2 - $val1)}]
    set x [expr {[lindex $p1 0] + $mu * ([lindex $p2 0] - [lindex $p1 0])}]
    set y [expr {[lindex $p1 1] + $mu * ([lindex $p2 1] - [lindex $p1 1])}]
    set z [expr {[lindex $p1 2] + $mu * ([lindex $p2 2] - [lindex $p1 2])}]
    return [list $x $y $z]
}

# ----------------------------------------------------------------------
# Shaders
# ----------------------------------------------------------------------
set ::vs_src "
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec3 aNormal;
uniform mat4 modelview;
uniform mat4 projection;
out vec3 FragPos;
out vec3 Normal;
void main() {
    vec4 viewPos = modelview * vec4(aPos, 1.0);
    FragPos = viewPos.xyz;
    Normal = mat3(modelview) * aNormal;
    gl_Position = projection * viewPos;
}
"

set ::fs_src "
in vec3 FragPos;
in vec3 Normal;
out vec4 FragColor;
void main() {
    vec3 norm = normalize(Normal);
    vec3 lightDir = normalize(vec3(5.0, 10.0, 10.0) - FragPos);
    vec3 viewDir = normalize(-FragPos);
    vec3 reflectDir = reflect(-lightDir, norm);
    
    float diff = max(dot(norm, lightDir), 0.0);
    float spec = pow(max(dot(viewDir, reflectDir), 0.0), 64.0);
    
    vec3 objectColor = vec3(1.0, 0.2, 0.5); // Pink/Red Metaball
    vec3 ambient = 0.2 * objectColor;
    vec3 diffuse = diff * objectColor;
    vec3 specular = 0.8 * spec * vec3(1.0);
    
    FragColor = vec4(ambient + diffuse + specular, 1.0);
}
"

# ----------------------------------------------------------------------
# Engine
# ----------------------------------------------------------------------
proc compile_shader {vs_src fs_src} {
    set version [gcl::glGetString 0x1F02]
    set glsl_prefix [expr {[string match "*ES*" $version] ? "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]
    set vs [gcl::glCreateShader 0x8B31]
    gcl::glShaderSource $vs "${glsl_prefix}${vs_src}"
    gcl::glCompileShader $vs
    set fs [gcl::glCreateShader 0x8B30]
    gcl::glShaderSource $fs "${glsl_prefix}${fs_src}"
    gcl::glCompileShader $fs
    set prog [gcl::glCreateProgram]
    gcl::glAttachShader $prog $vs
    gcl::glAttachShader $prog $fs
    gcl::glLinkProgram $prog
    return $prog
}

proc on_realize {area} {
    .gla make_current
    set ::prog [compile_shader $::vs_src $::fs_src]
    
    set pPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $pPtr
    set ::vao [gcl::peek $pPtr 0 int]
    gcl::glGenBuffers 1 $pPtr
    set ::vbo [gcl::peek $pPtr 0 int]
    gcl::free $pPtr

    gcl::glBindVertexArray $::vao
    gcl::glBindBuffer 0x8892 $::vbo
    set maxSize [expr {$::maxVerts * 6 * 4}]
    gtk_ffi::call glBufferData void uint 0x8892 int $maxSize pointer 0 uint 0x88E8
    
    gcl::glVertexAttribPointer 0 3 0x1406 0 24 0
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 0x1406 0 24 12
    gcl::glEnableVertexAttribArray 1
}

proc on_resize {area width height} {
    .gla make_current
    set ::winWidth [expr {$width > 0 ? $width : 1}]
    set ::winHeight [expr {$height > 0 ? $height : 1}]
    if {[info exists ::projMat]} { graphene3d::free_matrix $::projMat }
    set aspect [expr {double($::winWidth) / double($::winHeight)}]
    set ::projMat [graphene3d::perspective 45.0 $aspect 0.1 100.0]
}

proc generate_mesh {} {
    set SIZE [expr {$::gridSize + 1}]
    set field {}
    set points {}
    
    # 1. Precompute Grid
    for {set z 0} {$z < $SIZE} {incr z} {
        set pz [expr {$::gridMin + $z * $::gridStep}]
        for {set y 0} {$y < $SIZE} {incr y} {
            set py [expr {$::gridMin + $y * $::gridStep}]
            for {set x 0} {$x < $SIZE} {incr x} {
                set px [expr {$::gridMin + $x * $::gridStep}]
                lappend points [list $px $py $pz]
                lappend field [density $px $py $pz]
            }
        }
    }
    
    # 2. Marching Cubes
    set triList {}
    set numTris 0
    set iso 1.0
    
    for {set z 0} {$z < $::gridSize} {incr z} {
        for {set y 0} {$y < $::gridSize} {incr y} {
            for {set x 0} {$x < $::gridSize} {incr x} {
                
                # Corner indices
                set i0 [expr {($z * $SIZE * $SIZE) + ($y * $SIZE) + $x}]
                set i1 [expr {$i0 + 1}]
                set i2 [expr {$i1 + $SIZE}]
                set i3 [expr {$i0 + $SIZE}]
                set i4 [expr {$i0 + ($SIZE * $SIZE)}]
                set i5 [expr {$i1 + ($SIZE * $SIZE)}]
                set i6 [expr {$i2 + ($SIZE * $SIZE)}]
                set i7 [expr {$i3 + ($SIZE * $SIZE)}]
                
                set val0 [lindex $field $i0]
                set val1 [lindex $field $i1]
                set val2 [lindex $field $i2]
                set val3 [lindex $field $i3]
                set val4 [lindex $field $i4]
                set val5 [lindex $field $i5]
                set val6 [lindex $field $i6]
                set val7 [lindex $field $i7]
                
                set cubeindex 0
                if {$val0 < $iso} { set cubeindex [expr {$cubeindex | 1}] }
                if {$val1 < $iso} { set cubeindex [expr {$cubeindex | 2}] }
                if {$val2 < $iso} { set cubeindex [expr {$cubeindex | 4}] }
                if {$val3 < $iso} { set cubeindex [expr {$cubeindex | 8}] }
                if {$val4 < $iso} { set cubeindex [expr {$cubeindex | 16}] }
                if {$val5 < $iso} { set cubeindex [expr {$cubeindex | 32}] }
                if {$val6 < $iso} { set cubeindex [expr {$cubeindex | 64}] }
                if {$val7 < $iso} { set cubeindex [expr {$cubeindex | 128}] }
                
                set edgeBits [lindex $::edgeTable $cubeindex]
                if {$edgeBits == 0} { continue }
                if {$edgeBits == 255} { continue }
                
                set p0 [lindex $points $i0]; set p1 [lindex $points $i1]
                set p2 [lindex $points $i2]; set p3 [lindex $points $i3]
                set p4 [lindex $points $i4]; set p5 [lindex $points $i5]
                set p6 [lindex $points $i6]; set p7 [lindex $points $i7]
                
                set vertList {0 0 0  0 0 0  0 0 0  0 0 0  0 0 0  0 0 0  0 0 0  0 0 0  0 0 0  0 0 0  0 0 0  0 0 0}
                if {$edgeBits & 1}    { lset vertList 0 [interpolate $val0 $val1 $p0 $p1 $iso] }
                if {$edgeBits & 2}    { lset vertList 1 [interpolate $val1 $val2 $p1 $p2 $iso] }
                if {$edgeBits & 4}    { lset vertList 2 [interpolate $val2 $val3 $p2 $p3 $iso] }
                if {$edgeBits & 8}    { lset vertList 3 [interpolate $val3 $val0 $p3 $p0 $iso] }
                if {$edgeBits & 16}   { lset vertList 4 [interpolate $val4 $val5 $p4 $p5 $iso] }
                if {$edgeBits & 32}   { lset vertList 5 [interpolate $val5 $val6 $p5 $p6 $iso] }
                if {$edgeBits & 64}   { lset vertList 6 [interpolate $val6 $val7 $p6 $p7 $iso] }
                if {$edgeBits & 128}  { lset vertList 7 [interpolate $val7 $val4 $p7 $p4 $iso] }
                if {$edgeBits & 256}  { lset vertList 8 [interpolate $val0 $val4 $p0 $p4 $iso] }
                if {$edgeBits & 512}  { lset vertList 9 [interpolate $val1 $val5 $p1 $p5 $iso] }
                if {$edgeBits & 1024} { lset vertList 10 [interpolate $val2 $val6 $p2 $p6 $iso] }
                if {$edgeBits & 2048} { lset vertList 11 [interpolate $val3 $val7 $p3 $p7 $iso] }
                
                set tIdx [expr {$cubeindex * 16}]
                for {set i 0} {[lindex $::triTable [expr {$tIdx + $i}]] != -1} {incr i 3} {
                    set v0 [lindex $vertList [lindex $::triTable [expr {$tIdx + $i}]]]
                    set v1 [lindex $vertList [lindex $::triTable [expr {$tIdx + $i + 1}]]]
                    set v2 [lindex $vertList [lindex $::triTable [expr {$tIdx + $i + 2}]]]
                    
                    set n0 [get_normal [lindex $v0 0] [lindex $v0 1] [lindex $v0 2]]
                    set n1 [get_normal [lindex $v1 0] [lindex $v1 1] [lindex $v1 2]]
                    set n2 [get_normal [lindex $v2 0] [lindex $v2 1] [lindex $v2 2]]
                    
                    eval lappend triList $v0 $n0  $v1 $n1  $v2 $n2
                    incr numTris
                }
            }
        }
    }
    
    if {$numTris > 0} {
        gcl::glBindBuffer 0x8892 $::vbo
        set vData [gcl::carray::float $triList]
        set dataSize [expr {$numTris * 3 * 6 * 4}]
        gtk_ffi::call glBufferSubData void uint 0x8892 int 0 int $dataSize pointer $vData
        gcl::carray::free $vData
    }
    return $numTris
}

proc on_render {area context} {
    gcl::glClearColor 0.1 0.1 0.1 1.0
    gcl::glClear [expr {0x4000 | 0x0100}] ;# GL_COLOR | GL_DEPTH
    gcl::glEnable 0x0B71 ;# GL_DEPTH_TEST
    
    set numTris [generate_mesh]
    if {$numTris == 0} { return 1 }
    
    gcl::glUseProgram $::prog
    set pFloat [gcl::malloc 64]
    
    set loc_proj [gcl::glGetUniformLocation $::prog "projection"]
    gtk_ffi::call graphene_matrix_to_float void pointer $::projMat pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_proj int 1 uint 0 pointer $pFloat
    
    set loc_mv [gcl::glGetUniformLocation $::prog "modelview"]
    set mCam [graphene3d::translate 0.0 0.0 $::zoom]
    set mRotX [graphene3d::rotate $::xrot 1 0 0]
    set mRotY [graphene3d::rotate $::yrot 0 1 0]
    
    set t1 [graphene3d::multiply $mRotY $mRotX]
    set mMv [graphene3d::multiply $t1 $mCam]
    
    gtk_ffi::call graphene_matrix_to_float void pointer $mMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    
    gcl::glBindVertexArray $::vao
    gcl::glDrawArrays 0x0004 0 [expr {$numTris * 3}]
    
    graphene3d::free_matrix $mCam; graphene3d::free_matrix $mRotX; graphene3d::free_matrix $mRotY
    graphene3d::free_matrix $t1; graphene3d::free_matrix $mMv
    gcl::free $pFloat
    
    return 1
}

proc on_tick {} {
    set ::yrot [expr {$::yrot + 0.5}]
    
    # Physics (Bounce)
    set bound 2.5
    for {set i 0} {$i < [llength $::balls]} {incr i} {
        set b [lindex $::balls $i]
        set x [expr {[lindex $b 0] + [lindex $b 3]}]
        set y [expr {[lindex $b 1] + [lindex $b 4]}]
        set z [expr {[lindex $b 2] + [lindex $b 5]}]
        set vx [lindex $b 3]
        set vy [lindex $b 4]
        set vz [lindex $b 5]
        
        if {$x > $bound || $x < -$bound} { set vx [expr {-$vx}] }
        if {$y > $bound || $y < -$bound} { set vy [expr {-$vy}] }
        if {$z > $bound || $z < -$bound} { set vz [expr {-$vz}] }
        
        lset ::balls $i [list $x $y $z $vx $vy $vz [lindex $b 6]]
    }
    
    if {[info commands .gla] ne ""} { .gla queue_render }
    return 1
}

# ----------------------------------------------------------------------
# Application Setup
# ----------------------------------------------------------------------
set win [gcl::window -title "Metaballs (Marching Cubes)" -width 800 -height 600]

set header [gtk_ffi::call gtk_header_bar_new pointer]
gtk_ffi::call gtk_window_set_titlebar void pointer [gcl::get_ptr $win] pointer $header

set gla [gcl::glArea]
rename $gla .gla
.gla configure -onRealize "on_realize %W"
.gla configure -onResize  "on_resize %W %1 %2"
.gla configure -onRender  "on_render %W %0"
.gla configure -hasDepthBuffer 1

$win configure -child .gla
$win show
$win tick "on_tick"

vwait forever
