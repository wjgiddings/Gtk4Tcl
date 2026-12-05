#!/usr/bin/tclsh
set project_root [file normalize [file join [file dirname [info script]] .. ..]]
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

# Explicitly initialize the library to load GL constants
gcl::init

set angle 0.0
set program 0
set vao 0
set gears {}

set v_shader_src {
    #version 300 es
    precision mediump float;
    layout(location = 0) in vec3 position;
    layout(location = 1) in vec3 normal;
    uniform mat4 mvp;
    uniform mat4 model;
    out vec3 vNormal;
    out vec3 vPos;
    void main() {
        vNormal = mat3(model) * normal;
        vPos = vec3(model * vec4(position, 1.0));
        gl_Position = mvp * vec4(position, 1.0);
    }
}

set f_shader_src {
    #version 300 es
    precision mediump float;
    in vec3 vNormal;
    in vec3 vPos;
    uniform vec3 lightPos;
    uniform vec3 color;
    out vec4 fragColor;
    void main() {
        vec3 n = normalize(vNormal);
        vec3 l = normalize(lightPos - vPos);
        float diff = max(dot(n, l), 0.2);
        fragColor = vec4(color * diff, 1.0);
    }
}

proc check_shader {shader type} {
    set status [gcl::malloc 4]
    gcl::glGetShaderiv $shader $::GL_COMPILE_STATUS $status
    if {[gcl::peek $status 0 int] == 0} {
        set len [gcl::malloc 4]
        gcl::glGetShaderiv $shader 0x8B84 $len ;# GL_INFO_LOG_LENGTH
        set l [gcl::peek $len 0 int]
        set log [gcl::malloc $l]
        gtk_ffi::call glGetShaderInfoLog void uint $shader int $l pointer 0 pointer $log
        puts "$type Shader Error: [gtk_ffi::peek $log 0 string]"
        gcl::free $log; gcl::free $len
    }
    gcl::free $status
}

proc make_gear_data {inner_radius outer_radius width teeth tooth_depth} {
    set r0 $inner_radius
    set r1 [expr {$outer_radius - $tooth_depth / 2.0}]
    set r2 [expr {$outer_radius + $tooth_depth / 2.0}]
    set da [expr {2.0 * 3.14159265 / $teeth / 4.0}]
    set data {}
    
    set w [expr {$width / 2.0}]
    
    for {set i 0} {$i < $teeth} {incr i} {
        set angle [expr {$i * 2.0 * 3.14159265 / $teeth}]
        
        set c0 [expr {cos($angle + $da * 0)}]; set s0 [expr {sin($angle + $da * 0)}]
        set c1 [expr {cos($angle + $da * 1)}]; set s1 [expr {sin($angle + $da * 1)}]
        set c2 [expr {cos($angle + $da * 2)}]; set s2 [expr {sin($angle + $da * 2)}]
        set c3 [expr {cos($angle + $da * 3)}]; set s3 [expr {sin($angle + $da * 3)}]
        set c4 [expr {cos($angle + $da * 4)}]; set s4 [expr {sin($angle + $da * 4)}]
        
        set px [list [expr {$r2 * $c1}] [expr {$r2 * $c2}] [expr {$r1 * $c0}] [expr {$r1 * $c3}] [expr {$r0 * $c0}] [expr {$r1 * $c4}] [expr {$r0 * $c4}]]
        set py [list [expr {$r2 * $s1}] [expr {$r2 * $s2}] [expr {$r1 * $s0}] [expr {$r1 * $s3}] [expr {$r0 * $s0}] [expr {$r1 * $s4}] [expr {$r0 * $s4}]]
        
        # Front face strip: 0, 1, 2, 3, 4, 5, 6
        set nx 0.0; set ny 0.0; set nz 1.0; set zsign 1
        foreach {vA vB vC} { 0 1 2   2 1 3   2 3 4   4 3 5   4 5 6 } {
            lappend data [lindex $px $vA] [lindex $py $vA] [expr {$zsign * $w}] $nx $ny $nz
            lappend data [lindex $px $vB] [lindex $py $vB] [expr {$zsign * $w}] $nx $ny $nz
            lappend data [lindex $px $vC] [lindex $py $vC] [expr {$zsign * $w}] $nx $ny $nz
        }
        
        # Back face strip: 6, 5, 4, 3, 2, 1, 0
        set nx 0.0; set ny 0.0; set nz -1.0; set zsign -1
        foreach {vA vB vC} { 6 5 4   4 5 3   4 3 2   2 3 1   2 1 0 } {
            lappend data [lindex $px $vA] [lindex $py $vA] [expr {$zsign * $w}] $nx $ny $nz
            lappend data [lindex $px $vB] [lindex $py $vB] [expr {$zsign * $w}] $nx $ny $nz
            lappend data [lindex $px $vC] [lindex $py $vC] [expr {$zsign * $w}] $nx $ny $nz
        }
        
        # Helper for quads with calculated normals
        foreach {pA pB} { 4 6   0 2   1 0   3 1   5 3 } {
            set pxA [lindex $px $pA]; set pyA [lindex $py $pA]
            set pxB [lindex $px $pB]; set pyB [lindex $py $pB]
            set nx [expr {$pyA - $pyB}]; set ny [expr {-($pxA - $pxB)}]; set nz 0.0
            
            # (pA, -1), (pA, 1), (pB, -1)
            lappend data $pxA $pyA -$w $nx $ny $nz
            lappend data $pxA $pyA  $w $nx $ny $nz
            lappend data $pxB $pyB -$w $nx $ny $nz
            # (pB, -1), (pA, 1), (pB, 1)
            lappend data $pxB $pyB -$w $nx $ny $nz
            lappend data $pxA $pyA  $w $nx $ny $nz
            lappend data $pxB $pyB  $w $nx $ny $nz
        }
    }
    return $data
}

proc create_gear_vbo {inner outer width teeth depth} {
    set data_list [make_gear_data $inner $outer $width $teeth $depth]
    set count [expr {[llength $data_list] / 6}]
    set data [gcl::floatArray $data_list]
    set vbo_ptr [gcl::malloc 4]
    gcl::glGenBuffers 1 $vbo_ptr
    set vbo [gcl::peek $vbo_ptr 0 int]
    gcl::free $vbo_ptr
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $data_list] * 4}] $data $::GL_STATIC_DRAW
    gcl::free $data
    return [list $vbo $count]
}

proc on_realize {area} {
    global program gears vao v_shader_src f_shader_src
    
    puts "Gears Realized. Initializing..."
    
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $v_shader_src
    gcl::glCompileShader $vs
    check_shader $vs "Vertex"
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $f_shader_src
    gcl::glCompileShader $fs
    check_shader $fs "Fragment"
    
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram $program
    
    set vao_ptr [gcl::malloc 4]
    gtk_ffi::call glGenVertexArrays void int 1 pointer $vao_ptr
    set vao [gcl::peek $vao_ptr 0 int]
    gcl::free $vao_ptr
    gtk_ffi::call glBindVertexArray void uint $vao
    
    # Red
    lappend gears [concat [create_gear_vbo 1.0 4.0 1.0 20 0.7] [list {0.8 0.1 0.1} 0.0 {-3.0 -2.0 0.0} 1.0]]
    # Green
    lappend gears [concat [create_gear_vbo 0.5 2.0 2.0 10 0.7] [list {0.1 0.8 0.1} -9.0 {3.1 -2.0 0.0} -2.0]]
    # Blue
    lappend gears [concat [create_gear_vbo 1.3 2.0 0.5 10 0.7] [list {0.1 0.1 0.8} -25.0 {-3.1 4.2 0.0} -2.0]]

    gcl::glEnable $::GL_DEPTH_TEST
}

proc cleanup_gl_resources {} {
    global program gears vao
    if {$program != 0} {
        gcl::glDeleteProgram $program
        set program 0
    }
    if {$vao != 0} {
        set ptr [gcl::malloc 4]
        gcl::poke $ptr 0 int $vao
        gcl::glDeleteVertexArrays 1 $ptr
        gcl::free $ptr
        set vao 0
    }
    foreach gear $gears {
        set vbo [lindex $gear 0]
        set ptr [gcl::malloc 4]
        gcl::poke $ptr 0 int $vbo
        gcl::glDeleteBuffers 1 $ptr
        gcl::free $ptr
    }
    set gears {}
}

proc on_render {area context} {
    global program gears vao angle view_rotX view_rotY view_rotZ
    
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    if {$program == 0} { return 1 }
    gcl::glUseProgram $program
    gtk_ffi::call glBindVertexArray void uint $vao
    
    set ptr [$area pointer]
    set w [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
    set h [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
    if {$h == 0} { set h 1 }
    set aspect [expr {double($w)/$h}]
    set p [gcl::math::perspective 45.0 $aspect 1.0 100.0]
    
    set v [gcl::math::identity]
    set v [gcl::math::translate $v 0.0 0.0 -20.0]
    set v [gcl::math::rotate $v $view_rotX 1 0 0]
    set v [gcl::math::rotate $v $view_rotY 0 1 0]
    set v [gcl::math::rotate $v $view_rotZ 0 0 1]
    
    set loc_mvp [gcl::glGetUniformLocation $program "mvp"]
    set loc_model [gcl::glGetUniformLocation $program "model"]
    set loc_color [gcl::glGetUniformLocation $program "color"]
    set loc_light [gcl::glGetUniformLocation $program "lightPos"]
    
    gcl::glUniform3f $loc_light 5.0 5.0 10.0
    
    foreach gear $gears {
        set vbo [lindex $gear 0]
        set count [lindex $gear 1]
        set col [lindex $gear 2]
        set offset_angle [lindex $gear 3]
        set pos [lindex $gear 4]
        set rot_mult [lindex $gear 5]
        
        set m [gcl::math::identity]
        set m [gcl::math::translate $m [lindex $pos 0] [lindex $pos 1] [lindex $pos 2]]
        set m [gcl::math::rotate $m [expr {$angle * $rot_mult + $offset_angle}] 0 0 1]
        
        set mvp [gcl::math::multiply $p [gcl::math::multiply $v $m]]
        
        gcl::glUniformMatrix4fv $loc_mvp 1 0 $mvp
        gcl::glUniformMatrix4fv $loc_model 1 0 $m
        gcl::glUniform3f $loc_color [lindex $col 0] [lindex $col 1] [lindex $col 2]
        
        gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
        gcl::glEnableVertexAttribArray 0
        gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 [expr {6 * 4}] 0
        gcl::glEnableVertexAttribArray 1
        gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 [expr {6 * 4}] [expr {3 * 4}]
        
        gtk_ffi::call glDrawArrays void uint $::GL_TRIANGLES int 0 int $count
    }
    return 1
}

set win [gcl::window -title "Gtk4Tcl Modern Gears" -width 600 -height 600]
set vbox [gcl::box -orientation vertical]

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]

# Use Overlay for stable decorations
set overlay [gcl::overlay]
$overlay configure -child $gla
$vbox add $overlay -expand 1 -fill 1

# Global state
set view_rotX 20.0
set view_rotY 30.0
set view_rotZ 0.0

# Controls Box
set controls [gcl::box -orientation vertical -spacing 10 -style "box { padding: 15px; background: #1e2030; color: #cad3f5; border-top: 2px solid #363a4f; }"]

set speed_box [gcl::box -orientation horizontal -spacing 15]
$speed_box add [gcl::label -text "<b>Rotation Speed</b>" -useMarkup 1]
set ::speed_scale [gcl::scale -orientation 0 -from -3.0 -to 3.0 -value 1.2 -roundDigits 2 -drawValue 1]
$speed_box add $::speed_scale -expand 1
$controls add $speed_box

set view_box [gcl::box -orientation horizontal -spacing 15]
$view_box add [gcl::label -text "<b>View X</b>" -useMarkup 1]
set ::rotX_scale [gcl::scale -orientation 0 -from -180.0 -to 180.0 -value 20.0 -roundDigits 1 -drawValue 1]
$view_box add $::rotX_scale -expand 1

$view_box add [gcl::label -text "<b>Y</b>" -useMarkup 1]
set ::rotY_scale [gcl::scale -orientation 0 -from -180.0 -to 180.0 -value 30.0 -roundDigits 1 -drawValue 1]
$view_box add $::rotY_scale -expand 1

$view_box add [gcl::label -text "<b>Z</b>" -useMarkup 1]
set ::rotZ_scale [gcl::scale -orientation 0 -from -180.0 -to 180.0 -value 0.0 -roundDigits 1 -drawValue 1]
$view_box add $::rotZ_scale -expand 1
$controls add $view_box

$vbox add $controls
$win configure -child $vbox
$win configure -onDestroy { cleanup_gl_resources; exit }

$win show

# Use high-performance native tick callback for v-synced animation
$gla tick {
    global angle speed_scale view_rotX view_rotY view_rotZ rotX_scale rotY_scale rotZ_scale
    set speed [$speed_scale cget -value]
    set angle [expr {$angle + $speed}]
    set view_rotX [$rotX_scale cget -value]
    set view_rotY [$rotY_scale cget -value]
    set view_rotZ [$rotZ_scale cget -value]
    $gla queue_render
}

gcl::mainLoop
