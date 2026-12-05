#!/usr/bin/env tclsh
# ----------------------------------------------------------------------
# NeHe Lesson 48 - ArcBall Rotation Controller
# Converted to Gtk4Tcl Core Profile by Antigravity
# ----------------------------------------------------------------------
package require Gtk4Tcl
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_Source.tcl]
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_GL.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

# State Variables
set ::winWidth 640
set ::winHeight 480
set ::accumMatrix [graphene3d::translate 0.0 0.0 0.0]

set ::prog 0
set ::vaoTorus 0
set ::numTrisTorus 0
set ::vaoSphere 0
set ::numTrisSphere 0

# Arcball State
set ::vStart {0.0 0.0 0.0}
set ::startX 0.0
set ::startY 0.0

# ----------------------------------------------------------------------
# ArcBall Math
# ----------------------------------------------------------------------
proc map_to_sphere {x y width height} {
    set px [expr {(2.0 * $x / $width) - 1.0}]
    set py [expr {1.0 - (2.0 * $y / $height)}]
    set z2 [expr {1.0 - $px*$px - $py*$py}]
    
    if {$z2 > 0.0} {
        set pz [expr {sqrt($z2)}]
    } else {
        set pz 0.0
        set len [expr {sqrt($px*$px + $py*$py)}]
        if {$len > 0.0} {
            set px [expr {$px / $len}]
            set py [expr {$py / $len}]
        }
    }
    return [list $px $py $pz]
}

proc cross_product {v1 v2} {
    lassign $v1 x1 y1 z1
    lassign $v2 x2 y2 z2
    set rx [expr {$y1*$z2 - $z1*$y2}]
    set ry [expr {$z1*$x2 - $x1*$z2}]
    set rz [expr {$x1*$y2 - $y1*$x2}]
    return [list $rx $ry $rz]
}

proc dot_product {v1 v2} {
    lassign $v1 x1 y1 z1
    lassign $v2 x2 y2 z2
    return [expr {$x1*$x2 + $y1*$y2 + $z1*$z2}]
}

# ----------------------------------------------------------------------
# Geometry Generation
# ----------------------------------------------------------------------
proc generate_sphere {radius slices stacks} {
    set triList {}
    set numTris 0
    set pi 3.1415926535
    for {set i 0} {$i < $stacks} {incr i} {
        set lat0 [expr {$pi * (-0.5 + double($i) / $stacks)}]
        set z0  [expr {sin($lat0)}]
        set zr0 [expr {cos($lat0)}]
        
        set lat1 [expr {$pi * (-0.5 + double($i+1) / $stacks)}]
        set z1  [expr {sin($lat1)}]
        set zr1 [expr {cos($lat1)}]
        
        for {set j 0} {$j < $slices} {incr j} {
            set lng0 [expr {2.0 * $pi * double($j) / $slices}]
            set x0 [expr {cos($lng0)}]
            set y0 [expr {sin($lng0)}]
            
            set lng1 [expr {2.0 * $pi * double($j+1) / $slices}]
            set x1 [expr {cos($lng1)}]
            set y1 [expr {sin($lng1)}]
            
            set px00 [expr {$x0 * $zr0 * $radius}]; set py00 [expr {$y0 * $zr0 * $radius}]; set pz00 [expr {$z0 * $radius}]
            set px10 [expr {$x1 * $zr0 * $radius}]; set py10 [expr {$y1 * $zr0 * $radius}]; set pz10 [expr {$z0 * $radius}]
            set px01 [expr {$x0 * $zr1 * $radius}]; set py01 [expr {$y0 * $zr1 * $radius}]; set pz01 [expr {$z1 * $radius}]
            set px11 [expr {$x1 * $zr1 * $radius}]; set py11 [expr {$y1 * $zr1 * $radius}]; set pz11 [expr {$z1 * $radius}]
            
            lappend triList $px00 $py00 $pz00  $px10 $py10 $pz10  $px11 $py11 $pz11
            lappend triList $px00 $py00 $pz00  $px11 $py11 $pz11  $px01 $py01 $pz01
            incr numTris 2
        }
    }
    return [list $triList $numTris]
}

proc generate_torus {innerRadius outerRadius nsides nrings} {
    set triList {}
    set numTris 0
    set pi 3.1415926535
    for {set i 0} {$i < $nrings} {incr i} {
        set theta0 [expr {$i * 2.0 * $pi / $nrings}]
        set theta1 [expr {($i+1) * 2.0 * $pi / $nrings}]
        
        for {set j 0} {$j < $nsides} {incr j} {
            set phi0 [expr {$j * 2.0 * $pi / $nsides}]
            set phi1 [expr {($j+1) * 2.0 * $pi / $nsides}]
            
            set calc_v {
                set rcos [expr {$outerRadius + $innerRadius * cos($phi)}]
                set px [expr {$rcos * cos($theta)}]
                set py [expr {$rcos * sin($theta)}]
                set pz [expr {$innerRadius * sin($phi)}]
            }
            
            set phi $phi0; set theta $theta0; eval $calc_v; set p00 [list $px $py $pz]
            set phi $phi0; set theta $theta1; eval $calc_v; set p10 [list $px $py $pz]
            set phi $phi1; set theta $theta0; eval $calc_v; set p01 [list $px $py $pz]
            set phi $phi1; set theta $theta1; eval $calc_v; set p11 [list $px $py $pz]
            
            eval lappend triList $p00 $p10 $p11
            eval lappend triList $p00 $p11 $p01
            incr numTris 2
        }
    }
    return [list $triList $numTris]
}

proc upload_vbo {triList numTris vao_var} {
    set vData [gcl::carray::float $triList]
    set dataSize [expr {$numTris * 3 * 3 * 4}] ;# 3 floats per vertex
    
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
    
    gcl::glVertexAttribPointer 0 3 0x1406 0 12 0
    gcl::glEnableVertexAttribArray 0
}

# ----------------------------------------------------------------------
# Shaders
# ----------------------------------------------------------------------
set ::vs_source "
layout (location = 0) in vec3 aPos;
uniform mat4 modelview;
uniform mat4 projection;
out vec3 FragPos;
void main() {
    vec4 viewPos = modelview * vec4(aPos, 1.0);
    FragPos = viewPos.xyz;
    gl_Position = projection * viewPos;
}
"

set ::fs_source "
in vec3 FragPos;
out vec4 FragColor;
uniform vec3 objectColor;

void main() {
    // Generate flat normals via derivatives
    vec3 dx = dFdx(FragPos);
    vec3 dy = dFdy(FragPos);
    vec3 normal = normalize(cross(dx, dy));
    
    vec3 lightDir = normalize(vec3(0.5, 0.5, 1.0));
    float diff = max(dot(normal, lightDir), 0.2);
    FragColor = vec4(objectColor * diff, 1.0);
}
"

# ----------------------------------------------------------------------
# GtkGLArea Callbacks
# ----------------------------------------------------------------------
proc on_realize {area} {
    .gla make_current

    set version [gcl::glGetString 0x1F02]
    set glsl_prefix [expr {[string match "*ES*" $version] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    set vs [gcl::glCreateShader 0x8B31]
    gcl::glShaderSource $vs "${glsl_prefix}${::vs_source}"
    gcl::glCompileShader $vs

    set fs [gcl::glCreateShader 0x8B30]
    gcl::glShaderSource $fs "${glsl_prefix}${::fs_source}"
    gcl::glCompileShader $fs

    set ::prog [gcl::glCreateProgram]
    gcl::glAttachShader $::prog $vs
    gcl::glAttachShader $::prog $fs
    gcl::glLinkProgram $::prog

    # Generate Geometry
    set torusData [generate_torus 0.3 1.0 20 20]
    upload_vbo [lindex $torusData 0] [lindex $torusData 1] ::vaoTorus
    set ::numTrisTorus [lindex $torusData 1]
    
    set sphereData [generate_sphere 1.3 20 20]
    upload_vbo [lindex $sphereData 0] [lindex $sphereData 1] ::vaoSphere
    set ::numTrisSphere [lindex $sphereData 1]
}

proc on_resize {area width height} {
    .gla make_current
    set ::winWidth [expr {$width > 0 ? $width : 1}]
    set ::winHeight [expr {$height > 0 ? $height : 1}]
    
    if {[info exists ::projMat]} { graphene3d::free_matrix $::projMat }
    set aspect [expr {double($::winWidth) / double($::winHeight)}]
    set ::projMat [graphene3d::perspective 45.0 $aspect 1.0 100.0]
}

proc on_render {area context} {
    gcl::glClearColor 0.0 0.0 0.0 0.5
    gcl::glClear [expr {0x4000 | 0x0100}]
    gcl::glEnable 0x0B71 ;# GL_DEPTH_TEST
    
    set pFloat [gcl::malloc 64]
    gcl::glUseProgram $::prog
    
    set loc_proj [gcl::glGetUniformLocation $::prog "projection"]
    gtk_ffi::call graphene_matrix_to_float void pointer $::projMat pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_proj int 1 uint 0 pointer $pFloat
    
    set loc_mv [gcl::glGetUniformLocation $::prog "modelview"]
    set loc_col [gcl::glGetUniformLocation $::prog "objectColor"]
    
    # --------------------------------
    # Draw Torus (Left)
    # --------------------------------
    set mBase [graphene3d::translate -1.5 0.0 -6.0]
    set mRot90 [graphene3d::rotate 90.0 1 0 0]
    set t1 [graphene3d::multiply $::accumMatrix $mBase] ;# Apply Arcball
    set mMv [graphene3d::multiply $mRot90 $t1] ;# Rotate torus 90 deg so it faces front
    
    gtk_ffi::call graphene_matrix_to_float void pointer $mMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    gcl::glUniform3f $loc_col 0.75 0.75 1.0
    
    gcl::glBindVertexArray $::vaoTorus
    gcl::glDrawArrays 0x0004 0 [expr {$::numTrisTorus * 3}]
    
    graphene3d::free_matrix $mBase
    graphene3d::free_matrix $mRot90
    graphene3d::free_matrix $t1
    graphene3d::free_matrix $mMv
    
    # --------------------------------
    # Draw Sphere (Right)
    # --------------------------------
    set mBase [graphene3d::translate 1.5 0.0 -6.0]
    set mMv [graphene3d::multiply $::accumMatrix $mBase] ;# Apply Arcball
    
    gtk_ffi::call graphene_matrix_to_float void pointer $mMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    gcl::glUniform3f $loc_col 1.0 0.75 0.75
    
    gcl::glBindVertexArray $::vaoSphere
    gcl::glDrawArrays 0x0004 0 [expr {$::numTrisSphere * 3}]
    
    graphene3d::free_matrix $mBase
    graphene3d::free_matrix $mMv
    
    gcl::free $pFloat
    return 1
}

# ----------------------------------------------------------------------
# Mouse Input (GtkGestureDrag)
# ----------------------------------------------------------------------
proc on_drag_begin {controller x y} {
    set ::startX $x
    set ::startY $y
    set ::vStart [map_to_sphere $x $y $::winWidth $::winHeight]
}

proc on_drag_update {controller offset_x offset_y} {
    set x [expr {$::startX + $offset_x}]
    set y [expr {$::startY + $offset_y}]
    
    set vEnd [map_to_sphere $x $y $::winWidth $::winHeight]
    set axis [cross_product $::vStart $vEnd]
    set dot [dot_product $::vStart $vEnd]
    
    if {$dot > 1.0} { set dot 1.0 }
    if {$dot < -1.0} { set dot -1.0 }
    
    set angle_rad [expr {acos($dot)}]
    if {$angle_rad > 0.001} {
        set angle_deg [expr {$angle_rad * 180.0 / 3.1415926535}]
        lassign $axis rx ry rz
        
        # Arcball usually needs rotation scaled up slightly to feel responsive
        set angle_deg [expr {$angle_deg * 2.0}]
        
        set mRot [graphene3d::rotate $angle_deg $rx $ry $rz]
        set mNew [graphene3d::multiply $mRot $::accumMatrix]
        graphene3d::free_matrix $::accumMatrix
        graphene3d::free_matrix $mRot
        set ::accumMatrix $mNew
        
        set ::vStart $vEnd
        set ::startX $x
        set ::startY $y
        
        .gla queue_render
    }
}

# ----------------------------------------------------------------------
# Application Setup
# ----------------------------------------------------------------------
set win [gcl::window -title "NeHe Lesson 48 - ArcBall Rotation" -width 640 -height 480]
set gla [gcl::glArea]
rename $gla .gla

.gla configure -onRealize "on_realize %W"
.gla configure -onResize  "on_resize %W %1 %2"
.gla configure -onRender  "on_render %W %0"
.gla configure -hasDepthBuffer 1

# Setup Drag Controller
set gla_ptr [gcl::get_ptr .gla]
set drag_ctrl [gtk_ffi::call gtk_gesture_drag_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer $gla_ptr pointer $drag_ctrl

proc _drag_begin {ctrl x y} { on_drag_begin $ctrl $x $y; return 1 }
proc _drag_update {ctrl ox oy} { on_drag_update $ctrl $ox $oy; return 1 }

gtk_ffi::signal_connect $drag_ctrl "drag-begin" {pointer double double} [list _drag_begin]
gtk_ffi::signal_connect $drag_ctrl "drag-update" {pointer double double} [list _drag_update]

$win configure -child .gla
$win show

vwait forever
