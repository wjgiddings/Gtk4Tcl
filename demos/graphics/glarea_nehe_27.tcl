#!/usr/bin/env tclsh
# ----------------------------------------------------------------------
# NeHe Lesson 27 - Stencil Shadow Volumes
# Converted to Gtk4Tcl Core Profile by Antigravity
# ----------------------------------------------------------------------
package require Gtk4Tcl
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_Source.tcl]
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_GL.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

# State Variables
set ::xrot   0.0; set ::xspeed 0.0
set ::yrot   0.0; set ::yspeed 0.5

set ::LightPos  { 0.0  5.0 -4.0 1.0}
set ::ObjPos    {-2.0 -2.0 -5.0}
set ::SpherePos {-4.0 -5.0 -6.0}

set ::winWidth 640
set ::winHeight 480

set ::progColor 0
set ::progShadowVol 0
set ::progQuad 0

set ::vaoRoom 0; set ::numTrisRoom 0
array set ::vaoObj {}; array set ::numTrisObj {}
set ::vaoSphere 0; set ::numTrisSphere 0
set ::vaoQuad 0; set ::numTrisQuad 2
set ::vaoShadow 0; set ::vboShadow 0; set ::maxShadowVerts 500

array set ::gObjs {}
set ::currentObjIndex 2
set ::objNames {obj0 obj1 obj2}
set ::objFiles {Object.txt Object1.txt Object2.txt}

# ----------------------------------------------------------------------
# Object Reading and Connectivity (from Original Demo)
# ----------------------------------------------------------------------
proc readstr { fp } {
    while { 1 } {
        gets $fp line
        if { ($line eq "") || ([string index $line 0] eq "/") } {
            continue
        } else {
            break
        }
    }
    return $line
}

proc ReadObject { name o } {
    global gObjs
    set fileName [file join [file dirname [info script]] "Data" $name]
    set filein [open $fileName r]

    set line [readstr $filein]
    scan $line "%d" nPoints
    set gObjs($o,nPoints) $nPoints
    for { set i 1 } { $i <= $nPoints } { incr i } {
        set line [readstr $filein]
        scan $line "%f %f %f" x y z
        set gObjs($o,points,$i) [list $x $y $z]
    }
    set line [readstr $filein]
    scan $line "%d" nPlanes
    set gObjs($o,nPlanes) $nPlanes
    for { set i 0 } { $i < $nPlanes } { incr i } {
        set line [readstr $filein]
        scan $line "%d %d %d  %f %f %f  %f %f %f  %f %f %f" \
                    p0 p1 p2  x0 y0 z0  x1 y1 z1  x2 y2 z2
        set gObjs($o,planes,$i,p,0) $p0
        set gObjs($o,planes,$i,p,1) $p1
        set gObjs($o,planes,$i,p,2) $p2
        set gObjs($o,planes,$i,normals,0) [list $x0 $y0 $z0]
        set gObjs($o,planes,$i,normals,1) [list $x1 $y1 $z1]
        set gObjs($o,planes,$i,normals,2) [list $x2 $y2 $z2]
    }
    close $filein
}

proc SetConnectivity { o } {
    global gObjs
    set nPlanes $gObjs($o,nPlanes)
    set nPlanes1 [expr $nPlanes-1]

    for { set i 0 } { $i < $nPlanes } { incr i } {
        for { set ki 0 } { $ki < 3 } { incr ki } {
            set gObjs($o,planes,$i,neigh,$ki) 0
        }
    }

    for { set i 0 } { $i < $nPlanes1 } { incr i } {
        for { set j [expr {$i+1}] } { $j < $nPlanes } { incr j } {
            for { set ki 0 } { $ki < 3 } { incr ki } {
                if { ! $gObjs($o,planes,$i,neigh,$ki) } {
                    for { set kj 0 } { $kj < 3 } { incr kj } {
                        set p1i $gObjs($o,planes,$i,p,$ki)
                        set p2i $gObjs($o,planes,$i,p,[expr {($ki+1)%3}])
                        set p1j $gObjs($o,planes,$j,p,$kj)
                        set p2j $gObjs($o,planes,$j,p,[expr {($kj+1)%3}])

                        set P1i [expr {(($p1i+$p2i)-abs($p1i-$p2i))/2}]
                        set P2i [expr {(($p1i+$p2i)+abs($p1i-$p2i))/2}]
                        set P1j [expr {(($p1j+$p2j)-abs($p1j-$p2j))/2}]
                        set P2j [expr {(($p1j+$p2j)+abs($p1j-$p2j))/2}]

                        if { ($P1i==$P1j) && ($P2i==$P2j) } {
                            set gObjs($o,planes,$i,neigh,$ki) [expr {$j+1}]
                            set gObjs($o,planes,$j,neigh,$kj) [expr {$i+1}]
                        }
                    }
                }
            }
        }
    }
}

proc CalcPlane { o plane } {
    global gObjs
    for { set i 0 } { $i < 3 } { incr i } {
        set pInd $gObjs($o,planes,$plane,p,$i)
        set v([expr {$i + 1}]) $gObjs($o,points,$pInd)
    }
    set gObjs($o,planes,$plane,PlaneEq,a) [expr { \
        [lindex $v(1) 1] * ([lindex $v(2) 2] - [lindex $v(3) 2]) + \
        [lindex $v(2) 1] * ([lindex $v(3) 2] - [lindex $v(1) 2]) + \
        [lindex $v(3) 1] * ([lindex $v(1) 2] - [lindex $v(2) 2]) }]
    set gObjs($o,planes,$plane,PlaneEq,b) [expr { \
        [lindex $v(1) 2] * ([lindex $v(2) 0] - [lindex $v(3) 0]) + \
        [lindex $v(2) 2] * ([lindex $v(3) 0] - [lindex $v(1) 0]) + \
        [lindex $v(3) 2] * ([lindex $v(1) 0] - [lindex $v(2) 0]) }]
    set gObjs($o,planes,$plane,PlaneEq,c) [expr { \
        [lindex $v(1) 0] * ([lindex $v(2) 1] - [lindex $v(3) 1]) + \
        [lindex $v(2) 0] * ([lindex $v(3) 1] - [lindex $v(1) 1]) + \
        [lindex $v(3) 0] * ([lindex $v(1) 1] - [lindex $v(2) 1]) }]
    set gObjs($o,planes,$plane,PlaneEq,d) [expr { \
        -1.0 * ( [lindex $v(1) 0] * ([lindex $v(2) 1]*[lindex $v(3) 2] - [lindex $v(3) 1]*[lindex $v(2) 2]) +
                 [lindex $v(2) 0] * ([lindex $v(3) 1]*[lindex $v(1) 2] - [lindex $v(1) 1]*[lindex $v(3) 2]) +
                 [lindex $v(3) 0] * ([lindex $v(1) 1]*[lindex $v(2) 2] - [lindex $v(2) 1]*[lindex $v(1) 2]) ) }]
}

# ----------------------------------------------------------------------
# Geometry VBO Generation
# ----------------------------------------------------------------------
proc upload_vbo {triList numTris floatsPerVert vao_var} {
    set vData [gcl::carray::float $triList]
    set dataSize [expr {$numTris * 3 * $floatsPerVert * 4}]
    
    set pPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $pPtr
    set vao [gcl::peek $pPtr 0 int]
    set $vao_var $vao
    
    gcl::glGenBuffers 1 $pPtr
    set vbo [gcl::peek $pPtr 0 int]
    gcl::free $pPtr

    gcl::glBindVertexArray $vao
    gcl::glBindBuffer 0x8892 $vbo
    gcl::glBufferData 0x8892 $dataSize $vData 0x88E4
    gcl::carray::free $vData
    
    # Position
    gcl::glVertexAttribPointer 0 3 0x1406 0 [expr {$floatsPerVert * 4}] 0
    gcl::glEnableVertexAttribArray 0
    if {$floatsPerVert >= 6} {
        # Normal
        gcl::glVertexAttribPointer 1 3 0x1406 0 [expr {$floatsPerVert * 4}] 12
        gcl::glEnableVertexAttribArray 1
    }
}

proc build_room {} {
    set triList {}
    set numTris 0
    # Front Wall (Z=-20), Back Wall (Z=20), Floor (Y=-10), Ceiling (Y=10), Left (X=-10), Right (X=10)
    set faces {
        { {0.0 1.0 0.0} {-10 -10 -20} {-10 -10 20} {10 -10 20} {10 -10 -20} }
        { {0.0 -1.0 0.0} {-10 10 20} {-10 10 -20} {10 10 -20} {10 10 20} }
        { {0.0 0.0 1.0} {-10 10 -20} {-10 -10 -20} {10 -10 -20} {10 10 -20} }
        { {0.0 0.0 -1.0} {10 10 20} {10 -10 20} {-10 -10 20} {-10 10 20} }
        { {1.0 0.0 0.0} {-10 10 20} {-10 -10 20} {-10 -10 -20} {-10 10 -20} }
        { {-1.0 0.0 0.0} {10 10 -20} {10 -10 -20} {10 -10 20} {10 10 20} }
    }
    
    foreach f $faces {
        lassign $f n v0 v1 v2 v3
        eval lappend triList $v0 $n  $v1 $n  $v2 $n
        eval lappend triList $v0 $n  $v2 $n  $v3 $n
        incr numTris 2
    }
    upload_vbo $triList $numTris 6 ::vaoRoom
    set ::numTrisRoom $numTris
}

proc build_object {o} {
    global gObjs
    set triList {}
    set numTris 0
    for { set i 0 } { $i < $gObjs($o,nPlanes) } { incr i } {
        for { set j 0 } { $j < 3 } { incr j } {
            set ind $gObjs($o,planes,$i,p,$j)
            eval lappend triList $gObjs($o,points,$ind) $gObjs($o,planes,$i,normals,$j)
        }
        incr numTris 1
    }
    upload_vbo $triList $numTris 6 ::vaoObj($o)
    set ::numTrisObj($o) $numTris
}

proc build_sphere {radius slices stacks} {
    set triList {}
    set numTris 0
    set pi 3.1415926535
    for {set i 0} {$i < $stacks} {incr i} {
        set lat0 [expr {$pi * (-0.5 + double($i) / $stacks)}]; set z0 [expr {sin($lat0)}]; set zr0 [expr {cos($lat0)}]
        set lat1 [expr {$pi * (-0.5 + double($i+1) / $stacks)}]; set z1 [expr {sin($lat1)}]; set zr1 [expr {cos($lat1)}]
        for {set j 0} {$j < $slices} {incr j} {
            set lng0 [expr {2.0 * $pi * double($j) / $slices}]; set x0 [expr {cos($lng0)}]; set y0 [expr {sin($lng0)}]
            set lng1 [expr {2.0 * $pi * double($j+1) / $slices}]; set x1 [expr {cos($lng1)}]; set y1 [expr {sin($lng1)}]
            
            set p00 [list [expr {$x0*$zr0*$radius}] [expr {$y0*$zr0*$radius}] [expr {$z0*$radius}]]
            set p10 [list [expr {$x1*$zr0*$radius}] [expr {$y1*$zr0*$radius}] [expr {$z0*$radius}]]
            set p01 [list [expr {$x0*$zr1*$radius}] [expr {$y0*$zr1*$radius}] [expr {$z1*$radius}]]
            set p11 [list [expr {$x1*$zr1*$radius}] [expr {$y1*$zr1*$radius}] [expr {$z1*$radius}]]
            
            # For a sphere centered at origin, normal = normalize(pos)
            proc norm {p} { return [list [expr {[lindex $p 0]/1.5}] [expr {[lindex $p 1]/1.5}] [expr {[lindex $p 2]/1.5}]] }
            
            eval lappend triList $p00 [norm $p00]  $p10 [norm $p10]  $p11 [norm $p11]
            eval lappend triList $p00 [norm $p00]  $p11 [norm $p11]  $p01 [norm $p01]
            incr numTris 2
        }
    }
    upload_vbo $triList $numTris 6 ::vaoSphere
    set ::numTrisSphere $numTris
}

proc build_quad {} {
    set triList {
        -1.0 -1.0 0.0   1.0 -1.0 0.0   -1.0 1.0 0.0
        1.0 -1.0 0.0    1.0 1.0 0.0    -1.0 1.0 0.0
    }
    upload_vbo $triList 2 3 ::vaoQuad
}

proc init_shadow_vbo {} {
    set pPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $pPtr
    set ::vaoShadow [gcl::peek $pPtr 0 int]
    
    gcl::glGenBuffers 1 $pPtr
    set ::vboShadow [gcl::peek $pPtr 0 int]
    gcl::free $pPtr

    gcl::glBindVertexArray $::vaoShadow
    gcl::glBindBuffer 0x8892 $::vboShadow
    # Allocate empty space for up to maxShadowVerts (3 floats per vert)
    set maxSize [expr {$::maxShadowVerts * 3 * 4}]
    gtk_ffi::call glBufferData void uint 0x8892 int $maxSize pointer 0 uint 0x88E8 ;# GL_DYNAMIC_DRAW
    
    gcl::glVertexAttribPointer 0 3 0x1406 0 12 0
    gcl::glEnableVertexAttribArray 0
}

# ----------------------------------------------------------------------
# Shaders
# ----------------------------------------------------------------------
set ::vs_color "
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec3 aNormal;
uniform mat4 modelview;
uniform mat4 projection;
uniform vec3 lightPos; // in view space
out vec3 FragPos;
out vec3 Normal;
void main() {
    vec4 viewPos = modelview * vec4(aPos, 1.0);
    FragPos = viewPos.xyz;
    Normal = mat3(modelview) * aNormal;
    gl_Position = projection * viewPos;
}
"

set ::fs_color "
in vec3 FragPos;
in vec3 Normal;
out vec4 FragColor;
uniform vec3 objectColor;
uniform vec3 lightPos;
void main() {
    vec3 norm = normalize(Normal);
    vec3 lightDir = normalize(lightPos - FragPos);
    float diff = max(dot(norm, lightDir), 0.0);
    vec3 ambient = 0.2 * objectColor;
    vec3 diffuse = diff * objectColor;
    FragColor = vec4(ambient + diffuse, 1.0);
}
"

set ::vs_shadow "
layout (location = 0) in vec3 aPos;
uniform mat4 modelview;
uniform mat4 projection;
void main() {
    gl_Position = projection * modelview * vec4(aPos, 1.0);
}
"

set ::fs_shadow "
out vec4 FragColor;
void main() { FragColor = vec4(1.0); }
"

set ::vs_quad "
layout (location = 0) in vec3 aPos;
void main() { gl_Position = vec4(aPos, 1.0); }
"

set ::fs_quad "
out vec4 FragColor;
void main() { FragColor = vec4(0.0, 0.0, 0.0, 0.4); }
"

# ----------------------------------------------------------------------
# GtkGLArea Callbacks
# ----------------------------------------------------------------------
proc compile_shader {vs_src fs_src} {
    set version [gcl::glGetString 0x1F02]
    set glsl_prefix [expr {[string match "*ES*" $version] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]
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

    set ::progColor [compile_shader $::vs_color $::fs_color]
    set ::progShadowVol [compile_shader $::vs_shadow $::fs_shadow]
    set ::progQuad [compile_shader $::vs_quad $::fs_quad]

    foreach name $::objNames file $::objFiles {
        ReadObject $file $name
        SetConnectivity $name
        for { set i 0 } { $i < $::gObjs($name,nPlanes) } { incr i } { CalcPlane $name $i }
        build_object $name
    }

    build_room
    build_sphere 0.4 32 16
    build_quad
    init_shadow_vbo
}

proc on_resize {area width height} {
    .gla make_current
    set ::winWidth [expr {$width > 0 ? $width : 1}]
    set ::winHeight [expr {$height > 0 ? $height : 1}]
    if {[info exists ::projMat]} { graphene3d::free_matrix $::projMat }
    set aspect [expr {double($::winWidth) / double($::winHeight)}]
    set ::projMat [graphene3d::perspective 45.0 $aspect 0.1 100.0]
}

proc calculate_shadow_volume {lpList} {
    global gObjs
    set o [lindex $::objNames $::currentObjIndex]
    
    # 1. Determine facing planes
    for { set i 0 } { $i < $gObjs($o,nPlanes) } { incr i } {
        set side [expr { \
                 $gObjs($o,planes,$i,PlaneEq,a) * [lindex $lpList 0] + \
                 $gObjs($o,planes,$i,PlaneEq,b) * [lindex $lpList 1] + \
                 $gObjs($o,planes,$i,PlaneEq,c) * [lindex $lpList 2] + \
                 $gObjs($o,planes,$i,PlaneEq,d) * [lindex $lpList 3] }]
        set gObjs($o,planes,$i,visible) [expr {$side > 0.0}]
    }
    
    # 2. Extract silhouette edges and build extruded quads
    set triList {}
    set numTris 0
    for { set i 0 } { $i < $gObjs($o,nPlanes) } { incr i } {
        if { $gObjs($o,planes,$i,visible) } {
            for { set j 0 } { $j < 3 } { incr j } {
                set k $gObjs($o,planes,$i,neigh,$j)
                set k1 [expr { $k - 1 }]
                if { (!$k) || (! $gObjs($o,planes,$k1,visible)) } {
                    set p1 $gObjs($o,planes,$i,p,$j)
                    set p2 $gObjs($o,planes,$i,p,[expr { ($j+1)%3 }])

                    set p1v $gObjs($o,points,$p1)
                    set p2v $gObjs($o,points,$p2)

                    set v1_x [expr { ([lindex $p1v 0] - [lindex $lpList 0])*100 }]
                    set v1_y [expr { ([lindex $p1v 1] - [lindex $lpList 1])*100 }]
                    set v1_z [expr { ([lindex $p1v 2] - [lindex $lpList 2])*100 }]

                    set v2_x [expr { ([lindex $p2v 0] - [lindex $lpList 0])*100 }]
                    set v2_y [expr { ([lindex $p2v 1] - [lindex $lpList 1])*100 }]
                    set v2_z [expr { ([lindex $p2v 2] - [lindex $lpList 2])*100 }]

                    set A $p1v
                    set B [list [expr {[lindex $p1v 0] + $v1_x}] [expr {[lindex $p1v 1] + $v1_y}] [expr {[lindex $p1v 2] + $v1_z}]]
                    set C $p2v
                    set D [list [expr {[lindex $p2v 0] + $v2_x}] [expr {[lindex $p2v 1] + $v2_y}] [expr {[lindex $p2v 2] + $v2_z}]]

                    # Quad A, B, C, D -> Triangles (A, B, C) and (B, D, C)
                    eval lappend triList $A $B $C
                    eval lappend triList $B $D $C
                    incr numTris 2
                }
            }
        }
    }
    
    if {$numTris > 0} {
        gcl::glBindBuffer 0x8892 $::vboShadow
        set vData [gcl::carray::float $triList]
        set dataSize [expr {$numTris * 3 * 3 * 4}]
        gtk_ffi::call glBufferSubData void uint 0x8892 int 0 int $dataSize pointer $vData
        gcl::carray::free $vData
    }
    return $numTris
}

proc on_render {area context} {
    gcl::glClearColor 0.0 0.0 0.0 0.5
    gcl::glClear [expr {0x4000 | 0x0100 | 0x0400}] ;# GL_COLOR_BUFFER_BIT | DEPTH | STENCIL
    
    gcl::glEnable 0x0B71 ;# GL_DEPTH_TEST
    gcl::glDepthFunc 0x0203 ;# GL_LEQUAL
    gcl::glEnable 0x0B44 ;# GL_CULL_FACE
    gcl::glCullFace 0x0405 ;# GL_BACK
    gcl::glDisable 0x0B90 ;# GL_STENCIL_TEST
    
    set pFloat [gcl::malloc 64]
    
    # --------------------------------
    # 1. Base Pass (Draw Room & Object)
    # --------------------------------
    gcl::glUseProgram $::progColor
    set loc_proj [gcl::glGetUniformLocation $::progColor "projection"]
    gtk_ffi::call graphene_matrix_to_float void pointer $::projMat pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_proj int 1 uint 0 pointer $pFloat
    
    set loc_mv [gcl::glGetUniformLocation $::progColor "modelview"]
    set loc_col [gcl::glGetUniformLocation $::progColor "objectColor"]
    set loc_lp [gcl::glGetUniformLocation $::progColor "lightPos"]
    
    # Camera Base
    set mCam [graphene3d::translate 0.0 0.0 -20.0]
    
    # Calculate Light Position in View Space
    set pLight [graphene3d::alloc_point3d [lindex $::LightPos 0] [lindex $::LightPos 1] [lindex $::LightPos 2]]
    set pLightView [graphene3d::alloc_point3d 0 0 0]
    gtk_ffi::call graphene_matrix_transform_point void pointer $mCam pointer $pLight pointer $pLightView
    set lx [gtk_ffi::peek $pLightView 0 float]
    set ly [gtk_ffi::peek $pLightView 4 float]
    set lz [gtk_ffi::peek $pLightView 8 float]
    gcl::glUniform3f $loc_lp $lx $ly $lz
    gcl::free $pLight; gcl::free $pLightView
    
    # Room
    gtk_ffi::call graphene_matrix_to_float void pointer $mCam pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    gcl::glUniform3f $loc_col 0.1 1.0 0.5 ;# Greenish
    gcl::glBindVertexArray $::vaoRoom
    gcl::glDrawArrays 0x0004 0 [expr {$::numTrisRoom * 3}]
    
    # Object (Cross/Cube)
    set o [lindex $::objNames $::currentObjIndex]
    set mObjPos [graphene3d::translate [lindex $::ObjPos 0] [lindex $::ObjPos 1] [lindex $::ObjPos 2]]
    set mObjRotX [graphene3d::rotate $::xrot 1 0 0]
    set mObjRotY [graphene3d::rotate $::yrot 0 1 0]
    set t1 [graphene3d::multiply $mObjRotX $mObjPos]
    set t2 [graphene3d::multiply $mObjRotY $t1]
    set mObjMv [graphene3d::multiply $t2 $mCam]
    
    gtk_ffi::call graphene_matrix_to_float void pointer $mObjMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    gcl::glUniform3f $loc_col 0.7 0.4 0.0 ;# Orange
    gcl::glBindVertexArray $::vaoObj($o)
    gcl::glDrawArrays 0x0004 0 [expr {$::numTrisObj($o) * 3}]
    
    # --------------------------------
    # 2. Shadow Volume Extraction
    # --------------------------------
    # Light pos relative to object's local coordinate system!
    # wlp = inverse(mObj) * LightPos
    # But instead, original demo inverted the rotations and translations to get lpList
    # Actually, simpler: just transform LightPos by inverse of mObj Model matrix!
    # mObjModel = Translate(ObjPos) * RotateX * RotateY
    # Inverse = RotateY(-yrot) * RotateX(-xrot) * Translate(-ObjPos)
    set minvRotY [graphene3d::rotate [expr {-$::yrot}] 0 1 0]
    set minvRotX [graphene3d::rotate [expr {-$::xrot}] 1 0 0]
    set minvTrans [graphene3d::translate [expr {-[lindex $::ObjPos 0]}] [expr {-[lindex $::ObjPos 1]}] [expr {-[lindex $::ObjPos 2]}]]
    
    set inv1 [graphene3d::multiply $minvRotX $minvRotY]
    set mInvObj [graphene3d::multiply $minvTrans $inv1]
    
    set pLightGlobal [graphene3d::alloc_point3d [lindex $::LightPos 0] [lindex $::LightPos 1] [lindex $::LightPos 2]]
    set pLightLocal [graphene3d::alloc_point3d 0 0 0]
    gtk_ffi::call graphene_matrix_transform_point void pointer $mInvObj pointer $pLightGlobal pointer $pLightLocal
    
    set loc_lx [gtk_ffi::peek $pLightLocal 0 float]
    set loc_ly [gtk_ffi::peek $pLightLocal 4 float]
    set loc_lz [gtk_ffi::peek $pLightLocal 8 float]
    set lpList [list $loc_lx $loc_ly $loc_lz 1.0]
    
    gcl::free $pLightGlobal; gcl::free $pLightLocal
    graphene3d::free_matrix $minvRotY; graphene3d::free_matrix $minvRotX; graphene3d::free_matrix $minvTrans; graphene3d::free_matrix $inv1; graphene3d::free_matrix $mInvObj
    
    set numShadowTris [calculate_shadow_volume $lpList]
    
    # --------------------------------
    # 3. Render Shadow Volume
    # --------------------------------
    gcl::glUseProgram $::progShadowVol
    set loc_projS [gcl::glGetUniformLocation $::progShadowVol "projection"]
    set loc_mvS [gcl::glGetUniformLocation $::progShadowVol "modelview"]
    gtk_ffi::call graphene_matrix_to_float void pointer $::projMat pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_projS int 1 uint 0 pointer $pFloat
    gtk_ffi::call graphene_matrix_to_float void pointer $mObjMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mvS int 1 uint 0 pointer $pFloat
    
    gtk_ffi::call glDepthMask void bool 0 ;# GL_FALSE
    gcl::glEnable 0x0B90 ;# GL_STENCIL_TEST
    gcl::glDisable 0x0B44 ;# GL_CULL_FACE
    gtk_ffi::call glColorMask void bool 0 bool 0 bool 0 bool 0
    gtk_ffi::call glStencilFunc void uint 0x0207 int 1 uint 0xFFFFFFFF ;# GL_ALWAYS
    
    # Modern two-sided stencil!
    # Front faces (CCW) INCR, Back faces (CW) DECR
    # GL_FRONT=0x0404, GL_BACK=0x0405
    # GL_KEEP=0x1E00, GL_INCR_WRAP=0x8507, GL_DECR_WRAP=0x8508
    gtk_ffi::call glStencilOpSeparate void uint 0x0404 uint 0x1E00 uint 0x1E00 uint 0x8507
    gtk_ffi::call glStencilOpSeparate void uint 0x0405 uint 0x1E00 uint 0x1E00 uint 0x8508
    
    gcl::glBindVertexArray $::vaoShadow
    gcl::glDrawArrays 0x0004 0 [expr {$numShadowTris * 3}]
    
    # --------------------------------
    # 4. Draw Shadow Overlay Quad
    # --------------------------------
    gcl::glEnable 0x0B44 ;# GL_CULL_FACE
    gcl::glCullFace 0x0405 ;# GL_BACK
    gtk_ffi::call glColorMask void bool 1 bool 1 bool 1 bool 1
    
    gcl::glUseProgram $::progQuad
    gcl::glEnable 0x0BE2 ;# GL_BLEND
    gtk_ffi::call glBlendFunc void uint 0x0302 uint 0x0303 ;# GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA
    gtk_ffi::call glStencilFunc void uint 0x0205 int 0 uint 0xFFFFFFFF ;# GL_NOTEQUAL 0
    gtk_ffi::call glStencilOp void uint 0x1E00 uint 0x1E00 uint 0x1E00 ;# GL_KEEP
    
    gcl::glBindVertexArray $::vaoQuad
    gcl::glDrawArrays 0x0004 0 6
    
    gcl::glDisable 0x0BE2 ;# GL_BLEND
    gcl::glDisable 0x0B90 ;# GL_STENCIL_TEST
    gtk_ffi::call glDepthMask void bool 1 ;# GL_TRUE
    
    # --------------------------------
    # 5. Draw Light Sphere
    # --------------------------------
    gcl::glUseProgram $::progColor
    set mSpherePos [graphene3d::translate [lindex $::LightPos 0] [lindex $::LightPos 1] [lindex $::LightPos 2]]
    set mSphereMv [graphene3d::multiply $mSpherePos $mCam]
    gtk_ffi::call graphene_matrix_to_float void pointer $mSphereMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    gcl::glUniform3f $loc_col 1.0 1.0 0.0 ;# Yellow
    gcl::glBindVertexArray $::vaoSphere
    gcl::glDrawArrays 0x0004 0 [expr {$::numTrisSphere * 3}]
    
    graphene3d::free_matrix $mCam; graphene3d::free_matrix $mObjPos; graphene3d::free_matrix $mObjRotX
    graphene3d::free_matrix $mObjRotY; graphene3d::free_matrix $t1; graphene3d::free_matrix $t2; graphene3d::free_matrix $mObjMv
    graphene3d::free_matrix $mSpherePos; graphene3d::free_matrix $mSphereMv; gcl::free $pFloat
    return 1
}

proc on_tick {} {
    set ::xrot [expr {$::xrot + $::xspeed}]
    set ::yrot [expr {$::yrot + $::yspeed}]
    .gla queue_render
    return 1
}

# ----------------------------------------------------------------------
# Keyboard
# ----------------------------------------------------------------------
proc on_key_pressed {ctrl keyval keycode state} {
    # Convert uppercase letters to lowercase for easier matching
    if {$keyval >= 0x41 && $keyval <= 0x5a} { set keyval [expr {$keyval + 0x20}] }

    # Arrow keys (Rotation speed)
    if {$keyval == 0xff52} { set ::yspeed [expr {$::yspeed + 0.1}] } ;# Up
    if {$keyval == 0xff54} { set ::yspeed [expr {$::yspeed - 0.1}] } ;# Down
    if {$keyval == 0xff51} { set ::xspeed [expr {$::xspeed - 0.1}] } ;# Left
    if {$keyval == 0xff53} { set ::xspeed [expr {$::xspeed + 0.1}] } ;# Right
    
    # I/J/K/L/O/U or W/A/S/D/Q/E (Light Pos)
    if {$keyval == 0x6c || $keyval == 0x64} { lset ::LightPos 0 [expr {[lindex $::LightPos 0] + 0.1}] } ;# l or d
    if {$keyval == 0x6a || $keyval == 0x61} { lset ::LightPos 0 [expr {[lindex $::LightPos 0] - 0.1}] } ;# j or a
    if {$keyval == 0x69 || $keyval == 0x77} { lset ::LightPos 1 [expr {[lindex $::LightPos 1] + 0.1}] } ;# i or w
    if {$keyval == 0x6b || $keyval == 0x73} { lset ::LightPos 1 [expr {[lindex $::LightPos 1] - 0.1}] } ;# k or s
    if {$keyval == 0x6f || $keyval == 0x65} { lset ::LightPos 2 [expr {[lindex $::LightPos 2] + 0.1}] } ;# o or e
    if {$keyval == 0x75 || $keyval == 0x71} { lset ::LightPos 2 [expr {[lindex $::LightPos 2] - 0.1}] } ;# u or q
    
    # Numbers / Numpad (Object Pos)
    if {$keyval == 0x36 || $keyval == 0xffb6} { lset ::ObjPos 0 [expr {[lindex $::ObjPos 0] + 0.1}] } ;# 6
    if {$keyval == 0x34 || $keyval == 0xffb4} { lset ::ObjPos 0 [expr {[lindex $::ObjPos 0] - 0.1}] } ;# 4
    if {$keyval == 0x38 || $keyval == 0xffb8} { lset ::ObjPos 1 [expr {[lindex $::ObjPos 1] + 0.1}] } ;# 8
    if {$keyval == 0x35 || $keyval == 0xffb5} { lset ::ObjPos 1 [expr {[lindex $::ObjPos 1] - 0.1}] } ;# 5
    if {$keyval == 0x39 || $keyval == 0xffb9} { lset ::ObjPos 2 [expr {[lindex $::ObjPos 2] + 0.1}] } ;# 9
    if {$keyval == 0x37 || $keyval == 0xffb7} { lset ::ObjPos 2 [expr {[lindex $::ObjPos 2] - 0.1}] } ;# 7
    
    # R (Reset)
    if {$keyval == 0x72} {
        set ::LightPos { 0.0  5.0 -4.0 1.0}
        set ::ObjPos    {-2.0 -2.0 -5.0}
        set ::xrot 0.0; set ::xspeed 0.0
        set ::yrot 0.0; set ::yspeed 0.5
    }
    
    if {$keyval == 0x20} { set ::currentObjIndex [expr {($::currentObjIndex + 1) % 3}] } ;# Spacebar
}

# ----------------------------------------------------------------------
# Application Setup
# ----------------------------------------------------------------------
set win [gcl::window -title "NeHe Lesson 27 - Stencil Shadow Volumes" -width 640 -height 480]

proc show_help {} {
    set dlg [gcl::window -title "Help" -width 300 -height 150]
    set box [gtk_ffi::call gtk_box_new pointer uint 1 int 20] ;# VERTICAL, spacing 20
    
    set msg "Keyboard Controls:\nUP/DOWN / LEFT/RIGHT: Change rotation speed\nI, J, K, L, O, U: Move Light Source\nSPACE: Cycle 3D Object"
    set lbl [gtk_ffi::call gtk_label_new pointer string $msg]
    gtk_ffi::call gtk_box_append void pointer $box pointer $lbl
    
    $dlg configure -child $box
    
    gtk_ffi::call gtk_window_set_transient_for void pointer [gcl::get_ptr $dlg] pointer [gcl::get_ptr $::win]
    gtk_ffi::call gtk_window_set_modal void pointer [gcl::get_ptr $dlg] bool true
    
    $dlg show
}

set header [gtk_ffi::call gtk_header_bar_new pointer]
gtk_ffi::call gtk_window_set_titlebar void pointer [gcl::get_ptr $::win] pointer $header

set help_btn [gtk_ffi::call gtk_button_new_with_label pointer string "Help"]
gtk_ffi::call gtk_widget_set_focusable void pointer $help_btn bool false
gtk_ffi::call gtk_header_bar_pack_end void pointer $header pointer $help_btn
proc _on_help {btn} { show_help; return 0 }
gtk_ffi::signal_connect $help_btn "clicked" {pointer} [list _on_help]

set gla [gcl::glArea]
rename $gla .gla

# Ask GTK to give us a stencil buffer!
set gla_ptr [gcl::get_ptr .gla]
gtk_ffi::call gtk_gl_area_set_has_stencil_buffer void pointer $gla_ptr bool true

.gla configure -onRealize "on_realize %W"
.gla configure -onResize  "on_resize %W %1 %2"
.gla configure -onRender  "on_render %W %0"
.gla configure -hasDepthBuffer 1

proc _key_handler {ctrl keyval keycode state} { on_key_pressed $ctrl $keyval $keycode $state; return 1 }
set key_controller [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_event_controller_set_propagation_phase void pointer $key_controller uint 1 ;# GTK_PHASE_CAPTURE
set win_ptr [gcl::get_ptr $win]
gtk_ffi::call gtk_widget_add_controller void pointer $win_ptr pointer $key_controller
gtk_ffi::signal_connect $key_controller "key-pressed" {pointer uint uint uint} [list _key_handler]
gtk_ffi::call gtk_widget_set_focusable void pointer $win_ptr bool true
after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $win_ptr]

$win configure -child .gla
$win show
$win tick "on_tick"

vwait forever
