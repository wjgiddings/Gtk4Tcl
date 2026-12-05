#!/usr/bin/env tclsh
# ----------------------------------------------------------------------
# Catmull-Rom Spline Blob (Bicubic Patch Torus)
# ----------------------------------------------------------------------
package require Gtk4Tcl
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_Source.tcl]
source [file join [file dirname [info script]] .. .. src Gtk4Tcl_GL.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

# State Variables
set ::xrot   45.0
set ::yrot   45.0
set ::zrot   0.0
set ::zoom   -15.0
set ::ticks  0

set ::winWidth 640
set ::winHeight 480

set ::prog 0
set ::vao 0
set ::vbo 0

set ::W 6   ;# Control points u
set ::H 6   ;# Control points v
set ::grid {}

set ::Su 40 ;# Mesh segments u
set ::Sv 40 ;# Mesh segments v
set ::maxVerts [expr {$::Su * $::Sv * 6}]

# ----------------------------------------------------------------------
# Math
# ----------------------------------------------------------------------
proc catmull_rom {p0 p1 p2 p3 t} {
    set t2 [expr {$t * $t}]
    set t3 [expr {$t2 * $t}]
    return [expr {0.5 * ( (2.0 * $p1) + (-$p0 + $p2) * $t + (2.0 * $p0 - 5.0 * $p1 + 4.0 * $p2 - $p3) * $t2 + (-$p0 + 3.0 * $p1 - 3.0 * $p2 + $p3) * $t3 )}]
}

proc get_radius {u_val v_val} {
    global grid W H
    set u_int [expr {int(floor($u_val))}]
    set u_frac [expr {$u_val - $u_int}]
    set v_int [expr {int(floor($v_val))}]
    set v_frac [expr {$v_val - $v_int}]
    
    set q_vals {}
    for {set i -1} {$i <= 2} {incr i} {
        set col [expr {($u_int + $i) % $W}]
        if {$col < 0} { set col [expr {$col + $W}] }
        
        set r0 [lindex $grid [expr {($v_int - 1 + $H) % $H}] $col]
        set r1 [lindex $grid [expr {($v_int + 0 + $H) % $H}] $col]
        set r2 [lindex $grid [expr {($v_int + 1 + $H) % $H}] $col]
        set r3 [lindex $grid [expr {($v_int + 2 + $H) % $H}] $col]
        
        lappend q_vals [catmull_rom $r0 $r1 $r2 $r3 $v_frac]
    }
    
    return [catmull_rom [lindex $q_vals 0] [lindex $q_vals 1] [lindex $q_vals 2] [lindex $q_vals 3] $u_frac]
}

proc eval_torus {i j} {
    set u_val [expr {double($i) / $::Su * $::W}]
    set v_val [expr {double($j) / $::Sv * $::H}]
    
    set r [get_radius $u_val $v_val]
    set R 2.5
    
    set u_ang [expr {double($i) / $::Su * 2.0 * 3.1415926535}]
    set v_ang [expr {double($j) / $::Sv * 2.0 * 3.1415926535}]
    
    set x [expr {($R + $r * cos($v_ang)) * cos($u_ang)}]
    set y [expr {($R + $r * cos($v_ang)) * sin($u_ang)}]
    set z [expr {$r * sin($v_ang)}]
    return [list $x $y $z]
}

proc normalize_vec {v} {
    set len [expr {sqrt([lindex $v 0]*[lindex $v 0] + [lindex $v 1]*[lindex $v 1] + [lindex $v 2]*[lindex $v 2])}]
    if {$len == 0} { return {0 0 1} }
    return [list [expr {[lindex $v 0]/$len}] [expr {[lindex $v 1]/$len}] [expr {[lindex $v 2]/$len}]]
}

proc cross_vec {a b} {
    set x [expr {[lindex $a 1]*[lindex $b 2] - [lindex $a 2]*[lindex $b 1]}]
    set y [expr {[lindex $a 2]*[lindex $b 0] - [lindex $a 0]*[lindex $b 2]}]
    set z [expr {[lindex $a 0]*[lindex $b 1] - [lindex $a 1]*[lindex $b 0]}]
    return [list $x $y $z]
}

proc calc_normal {i j p} {
    set px [eval_torus [expr {$i + 0.1}] $j]
    set py [eval_torus $i [expr {$j + 0.1}]]
    set vx [list [expr {[lindex $px 0]-[lindex $p 0]}] [expr {[lindex $px 1]-[lindex $p 1]}] [expr {[lindex $px 2]-[lindex $p 2]}]]
    set vy [list [expr {[lindex $py 0]-[lindex $p 0]}] [expr {[lindex $py 1]-[lindex $p 1]}] [expr {[lindex $py 2]-[lindex $p 2]}]]
    return [normalize_vec [cross_vec $vx $vy]]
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
    vec3 lightDir = normalize(vec3(0.0, 10.0, 10.0) - FragPos);
    vec3 viewDir = normalize(-FragPos);
    vec3 reflectDir = reflect(-lightDir, norm);
    
    float diff = max(dot(norm, lightDir), 0.0);
    float spec = pow(max(dot(viewDir, reflectDir), 0.0), 32.0);
    
    vec3 objectColor = vec3(0.2, 0.8, 1.0); // Cyan blob
    vec3 ambient = 0.3 * objectColor;
    vec3 diffuse = diff * objectColor;
    vec3 specular = 0.5 * spec * vec3(1.0);
    
    FragColor = vec4(ambient + diffuse + specular, 1.0);
}
"

# ----------------------------------------------------------------------
# Callbacks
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
    set maxSize [expr {$::maxVerts * 6 * 4}] ;# 6 floats per vertex
    gtk_ffi::call glBufferData void uint 0x8892 int $maxSize pointer 0 uint 0x88E8 ;# GL_DYNAMIC_DRAW
    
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

proc generate_blob_mesh {} {
    set t [expr {$::ticks * 0.05}]
    set ::grid {}
    for {set j 0} {$j < $::H} {incr j} {
        set row {}
        for {set i 0} {$i < $::W} {incr i} {
            set r [expr {1.2 + 0.6 * sin($t + $i * 1.5 + $j * 2.1) + 0.3 * cos($t * 1.3 - $i * 0.8)}]
            lappend row $r
        }
        lappend ::grid $row
    }
    
    set triList {}
    set numTris 0
    for {set j 0} {$j < $::Sv} {incr j} {
        for {set i 0} {$i < $::Su} {incr i} {
            set p00 [eval_torus $i $j]
            set p10 [eval_torus [expr {$i+1}] $j]
            set p01 [eval_torus $i [expr {$j+1}]]
            set p11 [eval_torus [expr {$i+1}] [expr {$j+1}]]
            
            set n00 [calc_normal $i $j $p00]
            set n10 [calc_normal [expr {$i+1}] $j $p10]
            set n01 [calc_normal $i [expr {$j+1}] $p01]
            set n11 [calc_normal [expr {$i+1}] [expr {$j+1}] $p11]
            
            # Tri 1
            eval lappend triList $p00 $n00  $p10 $n10  $p01 $n01
            # Tri 2
            eval lappend triList $p10 $n10  $p11 $n11  $p01 $n01
            
            incr numTris 2
        }
    }
    
    gcl::glBindBuffer 0x8892 $::vbo
    set vData [gcl::carray::float $triList]
    set dataSize [expr {$numTris * 3 * 6 * 4}]
    gtk_ffi::call glBufferSubData void uint 0x8892 int 0 int $dataSize pointer $vData
    gcl::carray::free $vData
    
    return $numTris
}

proc on_render {area context} {
    gcl::glClearColor 0.1 0.1 0.1 1.0
    gcl::glClear [expr {0x4000 | 0x0100}] ;# GL_COLOR | GL_DEPTH
    gcl::glEnable 0x0B71 ;# GL_DEPTH_TEST
    
    set numTris [generate_blob_mesh]
    
    gcl::glUseProgram $::prog
    set pFloat [gcl::malloc 64]
    
    set loc_proj [gcl::glGetUniformLocation $::prog "projection"]
    gtk_ffi::call graphene_matrix_to_float void pointer $::projMat pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_proj int 1 uint 0 pointer $pFloat
    
    set loc_mv [gcl::glGetUniformLocation $::prog "modelview"]
    set mCam [graphene3d::translate 0.0 0.0 $::zoom]
    set mRotX [graphene3d::rotate $::xrot 1 0 0]
    set mRotY [graphene3d::rotate $::yrot 0 1 0]
    set mRotZ [graphene3d::rotate $::zrot 0 0 1]
    
    set t1 [graphene3d::multiply $mRotZ $mRotY]
    set t2 [graphene3d::multiply $t1 $mRotX]
    set mMv [graphene3d::multiply $t2 $mCam]
    
    gtk_ffi::call graphene_matrix_to_float void pointer $mMv pointer $pFloat
    gtk_ffi::call glUniformMatrix4fv void int $loc_mv int 1 uint 0 pointer $pFloat
    
    gcl::glBindVertexArray $::vao
    gcl::glDrawArrays 0x0004 0 [expr {$numTris * 3}]
    
    graphene3d::free_matrix $mCam; graphene3d::free_matrix $mRotX; graphene3d::free_matrix $mRotY; graphene3d::free_matrix $mRotZ
    graphene3d::free_matrix $t1; graphene3d::free_matrix $t2; graphene3d::free_matrix $mMv
    gcl::free $pFloat
    
    return 1
}

proc on_tick {} {
    incr ::ticks
    set ::xrot [expr {$::xrot + 0.5}]
    set ::yrot [expr {$::yrot + 0.3}]
    if {[info commands .gla] ne ""} { .gla queue_render }
    return 1
}

# ----------------------------------------------------------------------
# Application Setup
# ----------------------------------------------------------------------
set win [gcl::window -title "Catmull-Rom Spline Blob" -width 800 -height 600]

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
