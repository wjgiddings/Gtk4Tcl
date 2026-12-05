#!/usr/bin/env tclsh
# NeHe Lesson 18: Quadrics & Geometry Primitives
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# --- State ---
set ::xrot 0.0
set ::yrot 0.0
set ::xspeed 0.5
set ::yspeed 0.5
set ::zpos -5.0

set ::light 1
set ::filterIdx 1         ;# 0=Nearest, 1=Linear, 2=Mipmap
set ::objectIdx 0         ;# 0=Cube, 1=Cylinder, 2=Sphere, 3=Cone, 4=Disk, 5=Partial Disk

set ::objectNames [list "Cube" "Cylinder" "Sphere" "Cone" "Disk" "Partial Disk"]

# ---------------------------------------------------------------------------
# Procedural Geometry Builders (Returns float list of position, normal, texcoord)
# ---------------------------------------------------------------------------

proc gen_cube {} {
    return [list \
        -1.0 -1.0  1.0   0.0 0.0 1.0   0.0 0.0 \
         1.0 -1.0  1.0   0.0 0.0 1.0   1.0 0.0 \
         1.0  1.0  1.0   0.0 0.0 1.0   1.0 1.0 \
        -1.0 -1.0  1.0   0.0 0.0 1.0   0.0 0.0 \
         1.0  1.0  1.0   0.0 0.0 1.0   1.0 1.0 \
        -1.0  1.0  1.0   0.0 0.0 1.0   0.0 1.0 \
        -1.0 -1.0 -1.0   0.0 0.0 -1.0  1.0 0.0 \
        -1.0  1.0 -1.0   0.0 0.0 -1.0  1.0 1.0 \
         1.0  1.0 -1.0   0.0 0.0 -1.0  0.0 1.0 \
        -1.0 -1.0 -1.0   0.0 0.0 -1.0  1.0 0.0 \
         1.0  1.0 -1.0   0.0 0.0 -1.0  0.0 1.0 \
         1.0 -1.0 -1.0   0.0 0.0 -1.0  0.0 0.0 \
        -1.0  1.0 -1.0   0.0 1.0 0.0   0.0 1.0 \
        -1.0  1.0  1.0   0.0 1.0 0.0   0.0 0.0 \
         1.0  1.0  1.0   0.0 1.0 0.0   1.0 0.0 \
        -1.0  1.0 -1.0   0.0 1.0 0.0   0.0 1.0 \
         1.0  1.0  1.0   0.0 1.0 0.0   1.0 0.0 \
         1.0  1.0 -1.0   0.0 1.0 0.0   1.0 1.0 \
        -1.0 -1.0 -1.0   0.0 -1.0 0.0  1.0 1.0 \
         1.0 -1.0 -1.0   0.0 -1.0 0.0  0.0 1.0 \
         1.0 -1.0  1.0   0.0 -1.0 0.0  0.0 0.0 \
        -1.0 -1.0 -1.0   0.0 -1.0 0.0  1.0 1.0 \
         1.0 -1.0  1.0   0.0 -1.0 0.0  0.0 0.0 \
        -1.0 -1.0  1.0   0.0 -1.0 0.0  1.0 0.0 \
         1.0 -1.0 -1.0   1.0 0.0 0.0   1.0 0.0 \
         1.0  1.0 -1.0   1.0 0.0 0.0   1.0 1.0 \
         1.0  1.0  1.0   1.0 0.0 0.0   0.0 1.0 \
         1.0 -1.0 -1.0   1.0 0.0 0.0   1.0 0.0 \
         1.0  1.0  1.0   1.0 0.0 0.0   0.0 1.0 \
         1.0 -1.0  1.0   1.0 0.0 0.0   0.0 0.0 \
        -1.0 -1.0 -1.0  -1.0 0.0 0.0   0.0 0.0 \
        -1.0 -1.0  1.0  -1.0 0.0 0.0   1.0 0.0 \
        -1.0  1.0  1.0  -1.0 0.0 0.0   1.0 1.0 \
        -1.0 -1.0 -1.0  -1.0 0.0 0.0   0.0 0.0 \
        -1.0  1.0  1.0  -1.0 0.0 0.0   1.0 1.0 \
        -1.0  1.0 -1.0  -1.0 0.0 0.0   0.0 1.0 \
    ]
}

proc gen_cylinder {baseR topR height slices} {
    set verts {}
    set pi 3.141592653589793
    set halfH [expr {$height / 2.0}]

    for {set i 0} {$i < $slices} {incr i} {
        set t0 [expr {2.0 * $pi * $i / $slices}]
        set t1 [expr {2.0 * $pi * ($i + 1) / $slices}]

        set u0 [expr {double($i) / $slices}]
        set u1 [expr {double($i + 1) / $slices}]

        set cos0 [expr {cos($t0)}]; set sin0 [expr {sin($t0)}]
        set cos1 [expr {cos($t1)}]; set sin1 [expr {sin($t1)}]

        set x0_bot [expr {$baseR * $cos0}]; set y0_bot [expr {$baseR * $sin0}]
        set x1_bot [expr {$baseR * $cos1}]; set y1_bot [expr {$baseR * $sin1}]

        set x0_top [expr {$topR * $cos0}];  set y0_top [expr {$topR * $sin0}]
        set x1_top [expr {$topR * $cos1}];  set y1_top [expr {$topR * $sin1}]

        set dr [expr {$baseR - $topR}]
        set nz [expr {$dr / $height}]

        set len0 [expr {hypot(1.0, $nz)}]
        set nx0 [expr {$cos0 / $len0}]; set ny0 [expr {$sin0 / $len0}]; set nz0 [expr {$nz / $len0}]
        set nx1 [expr {$cos1 / $len0}]; set ny1 [expr {$sin1 / $len0}]; set nz1 [expr {$nz / $len0}]

        lappend verts $x0_bot $y0_bot -$halfH  $nx0 $ny0 $nz0  $u0 0.0
        lappend verts $x1_bot $y1_bot -$halfH  $nx1 $ny1 $nz1  $u1 0.0
        lappend verts $x1_top $y1_top  $halfH  $nx1 $ny1 $nz1  $u1 1.0

        lappend verts $x0_bot $y0_bot -$halfH  $nx0 $ny0 $nz0  $u0 0.0
        lappend verts $x1_top $y1_top  $halfH  $nx1 $ny1 $nz1  $u1 1.0
        lappend verts $x0_top $y0_top  $halfH  $nx0 $ny0 $nz0  $u0 1.0
    }
    return $verts
}

proc gen_sphere {radius stacks slices} {
    set verts {}
    set pi 3.141592653589793

    for {set i 0} {$i < $stacks} {incr i} {
        set lat0 [expr {$pi * (-0.5 + double($i) / $stacks)}]
        set z0   [expr {sin($lat0)}]
        set zr0  [expr {cos($lat0)}]

        set lat1 [expr {$pi * (-0.5 + double($i + 1) / $stacks)}]
        set z1   [expr {sin($lat1)}]
        set zr1  [expr {cos($lat1)}]

        set v0 [expr {double($i) / $stacks}]
        set v1 [expr {double($i + 1) / $stacks}]

        for {set j 0} {$j < $slices} {incr j} {
            set lng0 [expr {2.0 * $pi * double($j) / $slices}]
            set x0 [expr {cos($lng0)}]; set y0 [expr {sin($lng0)}]

            set lng1 [expr {2.0 * $pi * double($j + 1) / $slices}]
            set x1 [expr {cos($lng1)}]; set y1 [expr {sin($lng1)}]

            set u0 [expr {double($j) / $slices}]
            set u1 [expr {double($j + 1) / $slices}]

            set px00 [expr {$radius * $x0 * $zr0}]; set py00 [expr {$radius * $y0 * $zr0}]; set pz00 [expr {$radius * $z0}]
            set px10 [expr {$radius * $x1 * $zr0}]; set py10 [expr {$radius * $y1 * $zr0}]; set pz10 [expr {$radius * $z0}]
            set px11 [expr {$radius * $x1 * $zr1}]; set py11 [expr {$radius * $y1 * $zr1}]; set pz11 [expr {$radius * $z1}]
            set px01 [expr {$radius * $x0 * $zr1}]; set py01 [expr {$radius * $y0 * $zr1}]; set pz01 [expr {$radius * $z1}]

            set nx00 [expr {$x0 * $zr0}]; set ny00 [expr {$y0 * $zr0}]; set nz00 $z0
            set nx10 [expr {$x1 * $zr0}]; set ny10 [expr {$y1 * $zr0}]; set nz10 $z0
            set nx11 [expr {$x1 * $zr1}]; set ny11 [expr {$y1 * $zr1}]; set nz11 $z1
            set nx01 [expr {$x0 * $zr1}]; set ny01 [expr {$y0 * $zr1}]; set nz01 $z1

            lappend verts $px00 $py00 $pz00  $nx00 $ny00 $nz00  $u0 $v0
            lappend verts $px10 $py10 $pz10  $nx10 $ny10 $nz10  $u1 $v0
            lappend verts $px11 $py11 $pz11  $nx11 $ny11 $nz11  $u1 $v1

            lappend verts $px00 $py00 $pz00  $nx00 $ny00 $nz00  $u0 $v0
            lappend verts $px11 $py11 $pz11  $nx11 $ny11 $nz11  $u1 $v1
            lappend verts $px01 $py01 $pz01  $nx01 $ny01 $nz01  $u0 $v1
        }
    }
    return $verts
}

proc gen_disk {innerR outerR slices startAngle sweepAngle} {
    set verts {}
    set pi 3.141592653589793
    set radStart [expr {$startAngle * $pi / 180.0}]
    set radSweep [expr {$sweepAngle * $pi / 180.0}]

    for {set i 0} {$i < $slices} {incr i} {
        set a0 [expr {$radStart + $radSweep * double($i) / $slices}]
        set a1 [expr {$radStart + $radSweep * double($i + 1) / $slices}]

        set cos0 [expr {cos($a0)}]; set sin0 [expr {sin($a0)}]
        set cos1 [expr {cos($a1)}]; set sin1 [expr {sin($a1)}]

        set xi0 [expr {$innerR * $cos0}]; set yi0 [expr {$innerR * $sin0}]
        set xo0 [expr {$outerR * $cos0}]; set yo0 [expr {$outerR * $sin0}]

        set xi1 [expr {$innerR * $cos1}]; set yi1 [expr {$innerR * $sin1}]
        set xo1 [expr {$outerR * $cos1}]; set yo1 [expr {$outerR * $sin1}]

        set u_i0 [expr {0.5 + 0.5 * ($innerR / $outerR) * $cos0}]; set v_i0 [expr {0.5 + 0.5 * ($innerR / $outerR) * $sin0}]
        set u_o0 [expr {0.5 + 0.5 * $cos0}];                       set v_o0 [expr {0.5 + 0.5 * $sin0}]
        set u_i1 [expr {0.5 + 0.5 * ($innerR / $outerR) * $cos1}]; set v_i1 [expr {0.5 + 0.5 * ($innerR / $outerR) * $sin1}]
        set u_o1 [expr {0.5 + 0.5 * $cos1}];                       set v_o1 [expr {0.5 + 0.5 * $sin1}]

        lappend verts $xi0 $yi0 0.0  0.0 0.0 1.0  $u_i0 $v_i0
        lappend verts $xo0 $yo0 0.0  0.0 0.0 1.0  $u_o0 $v_o0
        lappend verts $xo1 $yo1 0.0  0.0 0.0 1.0  $u_o1 $v_o1

        lappend verts $xi0 $yi0 0.0  0.0 0.0 1.0  $u_i0 $v_i0
        lappend verts $xo1 $yo1 0.0  0.0 0.0 1.0  $u_o1 $v_o1
        lappend verts $xi1 $yi1 0.0  0.0 0.0 1.0  $u_i1 $v_i1
    }
    return $verts
}

proc create_mesh {vertex_data} {
    set count [expr {[llength $vertex_data] / 8}]
    set floatCount [llength $vertex_data]
    set ptr [gcl::malloc [expr {$floatCount * 4}]]
    for {set i 0} {$i < $floatCount} {incr i} {
        gcl::poke $ptr [expr {$i * 4}] float [lindex $vertex_data $i]
    }
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers 1 $vboPtr
    set vao [gcl::peek $vaoPtr 0 int]
    set vbo [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $vao
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {$floatCount * 4}] $ptr $::GL_STATIC_DRAW
    gcl::free $ptr

    set stride 32
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 $stride 12
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 $stride 24
    gcl::glEnableVertexAttribArray 2

    gcl::glBindVertexArray 0
    return [list $vao $count]
}

# ---------------------------------------------------------------------------
proc compile_shader {type src prefix} {
    set sh [gcl::glCreateShader $type]
    gcl::glShaderSource $sh "$prefix$src"
    gcl::glCompileShader $sh
    set okPtr  [gcl::malloc 4]
    set logPtr [gcl::malloc 1024]
    gtk_ffi::call glGetShaderiv void uint $sh uint 0x8B81 pointer $okPtr
    if {[gcl::peek $okPtr 0 int] == 0} {
        gcl::glGetShaderInfoLog $sh 1024 0 $logPtr
        puts "Shader error: [gtk_ffi::call g_strdup string pointer $logPtr]"
    }
    gcl::free $okPtr; gcl::free $logPtr
    return $sh
}

proc on_realize {area} {
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    gtk_ffi::call glEnable void uint 0x0B71 ;# GL_DEPTH_TEST

    set strPtr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set glver ""
    if {$strPtr != 0} { set glver [gtk_ffi::call g_strdup string pointer $strPtr] }
    set ::glsl_prefix [expr {[string match "*ES*" $glver] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    set wallFile [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson18/Data/Wall.bmp]]

    set ::tex(0) [texture3d::load_texture $wallFile nearest 0]
    set ::tex(1) [texture3d::load_texture $wallFile linear  0]
    set ::tex(2) [texture3d::load_texture $wallFile linear  1]

    set vsrc {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec3 aNormal;
        layout (location = 2) in vec2 aTexCoord;

        uniform mat4 projection;
        uniform mat4 modelview;

        out vec3 Normal;
        out vec2 TexCoord;

        void main() {
            gl_Position = projection * modelview * vec4(aPos, 1.0);
            Normal      = mat3(modelview) * aNormal;
            TexCoord    = aTexCoord;
        }
    }

    set fsrc {
        in vec3 Normal;
        in vec2 TexCoord;
        out vec4 FragColor;

        uniform sampler2D ourTexture;
        uniform int uLighting;

        void main() {
            vec4 tex = texture(ourTexture, TexCoord);
            vec3 color = tex.rgb;
            if (uLighting == 1) {
                vec3 norm = normalize(Normal);
                vec3 lightDir = normalize(vec3(0.0, 0.0, 1.0));
                float diff = max(dot(norm, lightDir), 0.35);
                color = color * diff;
            }
            FragColor = vec4(color, tex.a);
        }
    }

    set vs [compile_shader $::GL_VERTEX_SHADER   $vsrc $::glsl_prefix]
    set fs [compile_shader $::GL_FRAGMENT_SHADER $fsrc $::glsl_prefix]
    set ::prog [gcl::glCreateProgram]
    gcl::glAttachShader $::prog $vs
    gcl::glAttachShader $::prog $fs
    gcl::glLinkProgram  $::prog
    gcl::glDeleteShader $vs
    gcl::glDeleteShader $fs

    set ::mesh(0) [create_mesh [gen_cube]]
    set ::mesh(1) [create_mesh [gen_cylinder 1.0 1.0 2.0 32]]
    set ::mesh(2) [create_mesh [gen_sphere 1.25 24 32]]
    set ::mesh(3) [create_mesh [gen_cylinder 1.25 0.0 2.0 32]] ;# Cone
    set ::mesh(4) [create_mesh [gen_disk 0.5 1.5 32 0.0 360.0]]
    set ::mesh(5) [create_mesh [gen_disk 0.5 1.5 32 0.0 270.0]] ;# Partial Disk
}

proc on_render {area context} {
    if {![info exists ::mesh(0)]} return

    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    set width  [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
    set height [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
    if {$height <= 0} { set height 1 }

    gtk_ffi::call glViewport void int 0 int 0 int $width int $height
    gtk_ffi::call glClearColor void float 0.0 float 0.0 float 0.0 float 1.0
    gtk_ffi::call glClear void uint 0x4100 ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT

    gcl::glUseProgram $::prog

    set pmat [graphene3d::perspective 45.0 [expr {double($width)/double($height)}] 0.1 100.0]
    set tmat [graphene3d::translate 0.0 0.0 $::zpos]
    set rx   [graphene3d::rotate $::xrot 1.0 0.0 0.0]
    set ry   [graphene3d::rotate $::yrot 0.0 1.0 0.0]
    set m1   [graphene3d::multiply $rx $tmat]
    set mv   [graphene3d::multiply $ry $m1]

    set pLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set mLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set lLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "uLighting"]

    set projPtr [graphene3d::to_float $pmat]
    gtk_ffi::call glUniformMatrix4fv void int $pLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr
    graphene3d::free_matrix $pmat

    set mvPtr [graphene3d::to_float $mv]
    gtk_ffi::call glUniformMatrix4fv void int $mLoc int 1 uint 0 pointer $mvPtr
    gcl::free $mvPtr

    foreach mat [list $tmat $rx $ry $m1 $mv] {
        graphene3d::free_matrix $mat
    }

    gtk_ffi::call glUniform1i void int $lLoc int $::light

    gcl::glActiveTexture 0x84C0
    gcl::glBindTexture $::GL_TEXTURE_2D $::tex($::filterIdx)

    set meshInfo $::mesh($::objectIdx)
    set vao [lindex $meshInfo 0]
    set count [lindex $meshInfo 1]

    gcl::glBindVertexArray $vao
    gcl::glDrawArrays $::GL_TRIANGLES 0 $count
    gcl::glBindVertexArray 0
}

proc on_tick {widget frame_clock} {
    set ::xrot [expr {$::xrot + $::xspeed}]
    set ::yrot [expr {$::yrot + $::yspeed}]
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
    return 1
}

# ---------------------------------------------------------------------------
proc update_status {} {
    set objName [lindex $::objectNames $::objectIdx]
    set filterNames [list "Nearest" "Linear" "Mipmap"]
    set filtName [lindex $filterNames $::filterIdx]
    set lightState [expr {$::light ? "ON" : "OFF"}]
    if {[info commands .lbl] ne ""} {
        .lbl configure -label "Object: $objName | Filter: $filtName | Light: $lightState"
    }
}

proc cycle_object {} {
    set ::objectIdx [expr {($::objectIdx + 1) % [llength $::objectNames]}]
    update_status
}

proc cycle_filter {} {
    set ::filterIdx [expr {($::filterIdx + 1) % 3}]
    update_status
}

proc toggle_light {} {
    set ::light [expr {!$::light}]
    update_status
}

proc _key_handler {ctrl keyval keycode state} {
    switch $keyval {
        101 - 69  { cycle_object }
        102 - 70  { cycle_filter }
        108 - 76  { toggle_light }
        115 - 83  { cycle_object }
        32        { cycle_object }
        65365     { set ::zpos [expr {$::zpos + 0.5}] }
        65366     { set ::zpos [expr {$::zpos - 0.5}] }
        65362     { set ::xspeed [expr {$::xspeed - 0.1}] }
        65364     { set ::xspeed [expr {$::xspeed + 0.1}] }
        65361     { set ::yspeed [expr {$::yspeed - 0.1}] }
        65363     { set ::yspeed [expr {$::yspeed + 0.1}] }
        65307     { exit }
    }
    return 1
}

# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 18 - Quadrics & Geometry Primitives (Gtk4Tcl)" \
    -width 680 -height 520]

set mainBox [gcl::box -orientation 1]

set gla [gcl::glArea \
    -autoRender 1 \
    -onRender  "on_render %W %0" \
    -onRealize "on_realize %W" \
    -vexpand 1 -hexpand 1 \
    -hasDepthBuffer 1]
rename $gla .gla
$mainBox add .gla

set ctrlBox [gcl::box -orientation 0 -spacing 8]

set btnObj [gcl::button -label "Next Object (E)"]
$btnObj signal_connect "clicked" {} { cycle_object }

set btnFilt [gcl::button -label "Filter (F)"]
$btnFilt signal_connect "clicked" {} { cycle_filter }

set btnLight [gcl::button -label "Light (L)"]
$btnLight signal_connect "clicked" {} { toggle_light }

set lbl [gcl::label -label ""]
rename $lbl .lbl

$ctrlBox add $btnObj
$ctrlBox add $btnFilt
$ctrlBox add $btnLight
$ctrlBox add .lbl

$mainBox add $ctrlBox
update_status

$win configure -child $mainBox
$win show

set _gp [gcl::get_ptr .gla]
set _wp [gcl::get_ptr $win]
gtk_ffi::call gtk_widget_set_focusable void pointer $_gp bool true
set _kc [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer $_gp pointer $_kc
gtk_ffi::signal_connect $_kc "key-pressed" {pointer uint uint uint} [list _key_handler]

after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $_wp]
gtk_ffi::add_tick_callback $_wp on_tick

gcl::mainLoop
