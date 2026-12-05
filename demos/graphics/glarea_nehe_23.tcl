#!/usr/bin/env tclsh
# NeHe Lesson 23: Sphere Environment Mapping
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
set ::zpos -10.0

set ::useLight 1
set ::objectIdx 1   ;# 0: Cube, 1: Sphere, 2: Cylinder, 3: Cone
set ::filterIdx 1   ;# Nearest, Linear, Mipmap

set ::objNames [list "Cube" "Sphere" "Cylinder" "Cone"]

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

# ---------------------------------------------------------------------------
# Procedural Geometry Generators (Cube, Sphere, Cylinder, Cone)
# ---------------------------------------------------------------------------
proc gen_cube {} {
    return [list \
        -1.0 -1.0  1.0   0.0  0.0  1.0   0.0 0.0 \
         1.0 -1.0  1.0   0.0  0.0  1.0   1.0 0.0 \
         1.0  1.0  1.0   0.0  0.0  1.0   1.0 1.0 \
        -1.0 -1.0  1.0   0.0  0.0  1.0   0.0 0.0 \
         1.0  1.0  1.0   0.0  0.0  1.0   1.0 1.0 \
        -1.0  1.0  1.0   0.0  0.0  1.0   0.0 1.0 \
        -1.0 -1.0 -1.0   0.0  0.0 -1.0   1.0 0.0 \
        -1.0  1.0 -1.0   0.0  0.0 -1.0   1.0 1.0 \
         1.0  1.0 -1.0   0.0  0.0 -1.0   0.0 1.0 \
        -1.0 -1.0 -1.0   0.0  0.0 -1.0   1.0 0.0 \
         1.0  1.0 -1.0   0.0  0.0 -1.0   0.0 1.0 \
         1.0 -1.0 -1.0   0.0  0.0 -1.0   0.0 0.0 \
        -1.0  1.0 -1.0   0.0  1.0  0.0   0.0 1.0 \
        -1.0  1.0  1.0   0.0  1.0  0.0   0.0 0.0 \
         1.0  1.0  1.0   0.0  1.0  0.0   1.0 0.0 \
        -1.0  1.0 -1.0   0.0  1.0  0.0   0.0 1.0 \
         1.0  1.0  1.0   0.0  1.0  0.0   1.0 0.0 \
         1.0  1.0 -1.0   0.0  1.0  0.0   1.0 1.0 \
        -1.0 -1.0 -1.0   0.0 -1.0  0.0   1.0 1.0 \
         1.0 -1.0 -1.0   0.0 -1.0  0.0   0.0 1.0 \
         1.0 -1.0  1.0   0.0 -1.0  0.0   0.0 0.0 \
        -1.0 -1.0 -1.0   0.0 -1.0  0.0   1.0 1.0 \
         1.0 -1.0  1.0   0.0 -1.0  0.0   0.0 0.0 \
        -1.0 -1.0  1.0   0.0 -1.0  0.0   1.0 0.0 \
         1.0 -1.0 -1.0   1.0  0.0  0.0   1.0 0.0 \
         1.0  1.0 -1.0   1.0  0.0  0.0   1.0 1.0 \
         1.0  1.0  1.0   1.0  0.0  0.0   0.0 1.0 \
         1.0 -1.0 -1.0   1.0  0.0  0.0   1.0 0.0 \
         1.0  1.0  1.0   1.0  0.0  0.0   0.0 1.0 \
         1.0 -1.0  1.0   1.0  0.0  0.0   0.0 0.0 \
        -1.0 -1.0 -1.0  -1.0  0.0  0.0   0.0 0.0 \
        -1.0 -1.0  1.0  -1.0  0.0  0.0   1.0 0.0 \
        -1.0  1.0  1.0  -1.0  0.0  0.0   1.0 1.0 \
        -1.0 -1.0 -1.0  -1.0  0.0  0.0   0.0 0.0 \
        -1.0  1.0  1.0  -1.0  0.0  0.0   1.0 1.0 \
        -1.0  1.0 -1.0  -1.0  0.0  0.0   0.0 1.0 \
    ]
}

proc gen_sphere {radius stacks slices} {
    set verts {}
    set pi 3.141592653589793
    for {set i 0} {$i < $stacks} {incr i} {
        set lat0 [expr {$pi * (-0.5 + double($i) / $stacks)}]
        set z0   [expr {$radius * sin($lat0)}]
        set zr0  [expr {$radius * cos($lat0)}]

        set lat1 [expr {$pi * (-0.5 + double($i+1) / $stacks)}]
        set z1   [expr {$radius * sin($lat1)}]
        set zr1  [expr {$radius * cos($lat1)}]

        for {set j 0} {$j < $slices} {incr j} {
            set lng0 [expr {2.0 * $pi * double($j) / $slices}]
            set x0 [expr {cos($lng0)}]; set y0 [expr {sin($lng0)}]

            set lng1 [expr {2.0 * $pi * double($j+1) / $slices}]
            set x1 [expr {cos($lng1)}]; set y1 [expr {sin($lng1)}]

            # Vertex 1
            set px1 [expr {$x0 * $zr0}]; set py1 [expr {$y0 * $zr0}]; set pz1 $z0
            set nx1 [expr {$px1 / $radius}]; set ny1 [expr {$py1 / $radius}]; set nz1 [expr {$pz1 / $radius}]
            set u1 [expr {double($j) / $slices}]; set v1 [expr {double($i) / $stacks}]

            # Vertex 2
            set px2 [expr {$x1 * $zr0}]; set py2 [expr {$y1 * $zr0}]; set pz2 $z0
            set nx2 [expr {$px2 / $radius}]; set ny2 [expr {$py2 / $radius}]; set nz2 [expr {$pz2 / $radius}]
            set u2 [expr {double($j+1) / $slices}]; set v2 [expr {double($i) / $stacks}]

            # Vertex 3
            set px3 [expr {$x1 * $zr1}]; set py3 [expr {$y1 * $zr1}]; set pz3 $z1
            set nx3 [expr {$px3 / $radius}]; set ny3 [expr {$py3 / $radius}]; set nz3 [expr {$pz3 / $radius}]
            set u3 [expr {double($j+1) / $slices}]; set v3 [expr {double($i+1) / $stacks}]

            # Vertex 4
            set px4 [expr {$x0 * $zr1}]; set py4 [expr {$y0 * $zr1}]; set pz4 $z1
            set nx4 [expr {$px4 / $radius}]; set ny4 [expr {$py4 / $radius}]; set nz4 [expr {$pz4 / $radius}]
            set u4 [expr {double($j) / $slices}]; set v4 [expr {double($i+1) / $stacks}]

            lappend verts \
                $px1 $py1 $pz1  $nx1 $ny1 $nz1  $u1 $v1 \
                $px2 $py2 $pz2  $nx2 $ny2 $nz2  $u2 $v2 \
                $px3 $py3 $pz3  $nx3 $ny3 $nz3  $u3 $v3 \
                $px1 $py1 $pz1  $nx1 $ny1 $nz1  $u1 $v1 \
                $px3 $py3 $pz3  $nx3 $ny3 $nz3  $u3 $v3 \
                $px4 $py4 $pz4  $nx4 $ny4 $nz4  $u4 $v4
        }
    }
    return $verts
}

proc gen_cylinder {radius height slices} {
    set verts {}
    set pi 3.141592653589793
    set halfH [expr {$height * 0.5}]

    for {set i 0} {$i < $slices} {incr i} {
        set a0 [expr {2.0 * $pi * double($i) / $slices}]
        set a1 [expr {2.0 * $pi * double($i+1) / $slices}]

        set x0 [expr {cos($a0)}]; set y0 [expr {sin($a0)}]
        set x1 [expr {cos($a1)}]; set y1 [expr {sin($a1)}]

        set u0 [expr {double($i) / $slices}]
        set u1 [expr {double($i+1) / $slices}]

        # Wall Quad (2 triangles)
        lappend verts \
            [expr {$x0 * $radius}] [expr {$y0 * $radius}] [expr {-$halfH}]  $x0 $y0 0.0  $u0 0.0 \
            [expr {$x1 * $radius}] [expr {$y1 * $radius}] [expr {-$halfH}]  $x1 $y1 0.0  $u1 0.0 \
            [expr {$x1 * $radius}] [expr {$y1 * $radius}] $halfH           $x1 $y1 0.0  $u1 1.0 \
            [expr {$x0 * $radius}] [expr {$y0 * $radius}] [expr {-$halfH}]  $x0 $y0 0.0  $u0 0.0 \
            [expr {$x1 * $radius}] [expr {$y1 * $radius}] $halfH           $x1 $y1 0.0  $u1 1.0 \
            [expr {$x0 * $radius}] [expr {$y0 * $radius}] $halfH           $x0 $y0 0.0  $u0 1.0
    }
    return $verts
}

proc gen_cone {radius height slices} {
    set verts {}
    set pi 3.141592653589793
    set halfH [expr {$height * 0.5}]

    for {set i 0} {$i < $slices} {incr i} {
        set a0 [expr {2.0 * $pi * double($i) / $slices}]
        set a1 [expr {2.0 * $pi * double($i+1) / $slices}]

        set x0 [expr {cos($a0)}]; set y0 [expr {sin($a0)}]
        set x1 [expr {cos($a1)}]; set y1 [expr {sin($a1)}]

        set u0 [expr {double($i) / $slices}]
        set u1 [expr {double($i+1) / $slices}]

        # Cone Triangle (Base to Tip)
        lappend verts \
            [expr {$x0 * $radius}] [expr {$y0 * $radius}] [expr {-$halfH}]  $x0 $y0 0.5  $u0 0.0 \
            [expr {$x1 * $radius}] [expr {$y1 * $radius}] [expr {-$halfH}]  $x1 $y1 0.5  $u1 0.0 \
            0.0                    0.0                    $halfH            0.0 0.0 1.0  0.5 1.0
    }
    return $verts
}

# ---------------------------------------------------------------------------
proc create_vbo_for_geometry {verts} {
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set vao [gcl::peek $vaoPtr 0 int]
    set vbo [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $vao
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo

    set dataPtr [gcl::carray::float $verts]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $verts] * 4}] $dataPtr 0x88E4
    gcl::carray::free $dataPtr

    set stride 32 ;# 8 floats * 4 bytes
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0   ;# pos
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 $stride 12  ;# normal
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 $stride 24  ;# tex
    gcl::glEnableVertexAttribArray 2

    gcl::glBindVertexArray 0
    return [list $vao [expr {[llength $verts] / 8}]]
}

# ---------------------------------------------------------------------------
proc on_realize {area} {
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    # Detect GLSL version
    set strPtr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set glver ""
    if {$strPtr != 0} { set glver [gtk_ffi::call g_strdup string pointer $strPtr] }
    set ::glsl_prefix [expr {[string match "*ES*" $glver] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Load Background and Reflection Textures
    set dataDir [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson23/Data]]

    set ::texBG      [texture3d::load_texture [file join $dataDir "BG.bmp"]      linear 1]
    set ::texReflect [texture3d::load_texture [file join $dataDir "Reflect.bmp"] linear 1]

    # Shaders
    set vsrc {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec3 aNormal;
        layout (location = 2) in vec2 aTexCoord;

        uniform mat4 projection;
        uniform mat4 modelview;

        out vec3 Normal;
        out vec3 EyeDir;
        out vec2 TexCoord;

        void main() {
            vec4 eyePos = modelview * vec4(aPos, 1.0);
            EyeDir   = normalize(eyePos.xyz);
            mat3 normalMatrix = transpose(inverse(mat3(modelview)));
            Normal   = normalize(normalMatrix * aNormal);
            TexCoord = aTexCoord;
            gl_Position = projection * eyePos;
        }
    }

    set fsrc {
        in vec3 Normal;
        in vec3 EyeDir;
        in vec2 TexCoord;
        out vec4 FragColor;

        uniform sampler2D texMap;
        uniform int isReflective;
        uniform int useLight;

        void main() {
            vec2 uv;
            if (isReflective != 0) {
                vec3 r = reflect(EyeDir, normalize(Normal));
                float m = 2.0 * sqrt(r.x * r.x + r.y * r.y + (r.z + 1.0) * (r.z + 1.0));
                uv = vec2(r.x / m + 0.5, -r.y / m + 0.5);
            } else {
                uv = TexCoord;
            }

            vec4 texColor = texture(texMap, uv);
            if (useLight != 0 && isReflective != 0) {
                vec3 lightDir = normalize(vec3(0.0, 0.0, 1.0) - EyeDir);
                float diff = max(dot(normalize(Normal), lightDir), 0.3);
                FragColor = vec4(texColor.rgb * diff, 1.0);
            } else {
                FragColor = vec4(texColor.rgb, 1.0);
            }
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

    # Build Geometry VBOs
    set ::meshCube     [create_vbo_for_geometry [gen_cube]]
    set ::meshSphere   [create_vbo_for_geometry [gen_sphere 1.5 24 32]]
    set ::meshCylinder [create_vbo_for_geometry [gen_cylinder 1.2 2.5 32]]
    set ::meshCone     [create_vbo_for_geometry [gen_cone 1.4 2.5 32]]

    # Background Quad VBO
    set bgVerts [list \
        -15.0 -12.0 -20.0   0.0 0.0 1.0   0.0 1.0 \
         15.0 -12.0 -20.0   0.0 0.0 1.0   1.0 1.0 \
         15.0  12.0 -20.0   0.0 0.0 1.0   1.0 0.0 \
        -15.0 -12.0 -20.0   0.0 0.0 1.0   0.0 1.0 \
         15.0  12.0 -20.0   0.0 0.0 1.0   1.0 0.0 \
        -15.0  12.0 -20.0   0.0 0.0 1.0   0.0 0.0 \
    ]
    set ::meshBG [create_vbo_for_geometry $bgVerts]
}

proc on_resize {area width height} {
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    gtk_ffi::call glViewport void int 0 int 0 int $width int $height

    if {$height <= 0} { set height 1 }
    set aspect [expr {double($width) / double($height)}]

    if {[info exists ::projection_matrix]} {
        graphene3d::free_matrix $::projection_matrix
    }
    set ::projection_matrix [graphene3d::perspective 45.0 $aspect 0.1 100.0]
}

# ---------------------------------------------------------------------------
proc on_render {area context} {
    if {![info exists ::meshCube] || ![info exists ::projection_matrix]} return

    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    gtk_ffi::call glClearColor void float 0.0 float 0.0 float 0.0 float 1.0
    gtk_ffi::call glClear void uint 0x4100 ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT

    gtk_ffi::call glEnable void uint 0x0B71 ;# GL_DEPTH_TEST

    gcl::glUseProgram $::prog

    # Set Projection Uniform
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set projPtr [graphene3d::to_float $::projection_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr

    set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set isRefLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "isReflective"]
    set useLgtLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "useLight"]
    set texMapLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "texMap"]

    gtk_ffi::call glUniform1i void int $useLgtLoc int $::useLight
    gtk_ffi::call glUniform1i void int $texMapLoc int 0

    # 1. Render Background Room Quad (Unreflected)
    gtk_ffi::call glUniform1i void int $isRefLoc int 0

    set identity [graphene3d::translate 0.0 0.0 0.0]
    set mvPtr [graphene3d::to_float $identity]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
    gcl::free $mvPtr
    graphene3d::free_matrix $identity

    gcl::glActiveTexture 0x84C0
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::texBG

    lassign $::meshBG bgVAO bgCount
    gcl::glBindVertexArray $bgVAO
    gcl::glDrawArrays $::GL_TRIANGLES 0 $bgCount

    # 2. Render Reflective 3D Geometry
    gtk_ffi::call glUniform1i void int $isRefLoc int 1
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::texReflect

    set tmat [graphene3d::translate 0.0 0.0 $::zpos]
    set rx   [graphene3d::rotate $::xrot 1.0 0.0 0.0]
    set ry   [graphene3d::rotate $::yrot 0.0 1.0 0.0]

    set m1   [graphene3d::multiply $rx $tmat]
    set mv   [graphene3d::multiply $ry $m1]

    set mvPtr [graphene3d::to_float $mv]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
    gcl::free $mvPtr

    graphene3d::free_matrix $tmat
    graphene3d::free_matrix $rx
    graphene3d::free_matrix $ry
    graphene3d::free_matrix $m1
    graphene3d::free_matrix $mv

    set activeMesh [lindex [list $::meshCube $::meshSphere $::meshCylinder $::meshCone] $::objectIdx]
    lassign $activeMesh objVAO objCount
    gcl::glBindVertexArray $objVAO
    gcl::glDrawArrays $::GL_TRIANGLES 0 $objCount

    gcl::glBindVertexArray 0
}

proc on_tick {widget frame_clock} {
    set ::xrot [expr {fmod($::xrot + $::xspeed, 360.0)}]
    set ::yrot [expr {fmod($::yrot + $::yspeed, 360.0)}]

    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
    return 1
}

# ---------------------------------------------------------------------------
proc update_status {} {
    set objName [lindex $::objNames $::objectIdx]
    set lightStr [expr {$::useLight ? "ON" : "OFF"}]
    if {[info commands .lbl] ne ""} {
        .lbl configure -label "Object: $objName | Light: $lightStr | Zoom: [format "%.1f" $::zpos]"
    }
}

proc cycle_object {} {
    set ::objectIdx [expr {($::objectIdx + 1) % 4}]
    update_status
}

proc toggle_light {} {
    set ::useLight [expr {!$::useLight}]
    update_status
}

proc _key_handler {ctrl keyval keycode state} {
    switch $keyval {
        111 - 79 { cycle_object }                                    ;# 'o' / 'O'
        108 - 76 { toggle_light }                                    ;# 'l' / 'L'
        65365    { set ::zpos [expr {$::zpos + 0.5}]; update_status } ;# PageUp
        65366    { set ::zpos [expr {$::zpos - 0.5}]; update_status } ;# PageDown
        65362    { set ::xspeed [expr {$::xspeed - 0.1}] }            ;# Up
        65364    { set ::xspeed [expr {$::xspeed + 0.1}] }            ;# Down
        65361    { set ::yspeed [expr {$::yspeed - 0.1}] }            ;# Left
        65363    { set ::yspeed [expr {$::yspeed + 0.1}] }            ;# Right
        65307    { exit }                                             ;# ESC
    }
    return 1
}

# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 23 - Sphere Environment Mapping (Gtk4Tcl)" \
    -width 680 -height 520]

set mainBox [gcl::box -orientation 1]

set gla [gcl::glArea \
    -autoRender 1 \
    -onRender  "on_render %W %0" \
    -onRealize "on_realize %W" \
    -onResize  "on_resize %W %1 %2" \
    -vexpand 1 -hexpand 1 \
    -hasDepthBuffer 1]
rename $gla .gla
$mainBox add .gla

set ctrlBox [gcl::box -orientation 0 -spacing 8]

set btnObj [gcl::button -label "Switch Object (O)"]
$btnObj signal_connect "clicked" {} { cycle_object }

set btnLight [gcl::button -label "Toggle Light (L)"]
$btnLight signal_connect "clicked" {} { toggle_light }

set lbl [gcl::label -label ""]
rename $lbl .lbl

$ctrlBox add $btnObj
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
