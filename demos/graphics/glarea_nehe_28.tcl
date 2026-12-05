#!/usr/bin/env tclsh
# NeHe Lesson 28: Bézier Curves & Curved Surfaces
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# --- State ---
set ::rotz        0.0
set ::rotzSpeed   0.5
set ::showCPoints 1
set ::divs        7

# ---------------------------------------------------------------------------
proc init_bezier {} {
    set ::patch(0,0) [list -0.75 -0.75 -0.5]
    set ::patch(0,1) [list -0.25 -0.75  0.0]
    set ::patch(0,2) [list  0.25 -0.75  0.0]
    set ::patch(0,3) [list  0.75 -0.75 -0.5]

    set ::patch(1,0) [list -0.75 -0.25 -0.75]
    set ::patch(1,1) [list -0.25 -0.25  0.5]
    set ::patch(1,2) [list  0.25 -0.25  0.5]
    set ::patch(1,3) [list  0.75 -0.25 -0.75]

    set ::patch(2,0) [list -0.75  0.25  0.0]
    set ::patch(2,1) [list -0.25  0.25 -0.5]
    set ::patch(2,2) [list  0.25  0.25 -0.5]
    set ::patch(2,3) [list  0.75  0.25  0.0]

    set ::patch(3,0) [list -0.75  0.75 -0.5]
    set ::patch(3,1) [list -0.25  0.75 -1.0]
    set ::patch(3,2) [list  0.25  0.75 -1.0]
    set ::patch(3,3) [list  0.75  0.75 -0.5]
}

proc bernstein { u p0 p1 p2 p3 } {
    set u3 [expr {$u * $u * $u}]
    set u2 [expr {$u * $u}]
    set om [expr {1.0 - $u}]
    set om2 [expr {$om * $om}]
    set om3 [expr {$om * $om * $om}]

    set b0 $u3
    set b1 [expr {3.0 * $u2 * $om}]
    set b2 [expr {3.0 * $u * $om2}]
    set b3 $om3

    set x [expr {[lindex $p0 0]*$b0 + [lindex $p1 0]*$b1 + [lindex $p2 0]*$b2 + [lindex $p3 0]*$b3}]
    set y [expr {[lindex $p0 1]*$b0 + [lindex $p1 1]*$b1 + [lindex $p2 1]*$b2 + [lindex $p3 1]*$b3}]
    set z [expr {[lindex $p0 2]*$b0 + [lindex $p1 2]*$b1 + [lindex $p2 2]*$b2 + [lindex $p3 2]*$b3}]
    return [list $x $y $z]
}

proc build_bezier_mesh {divs} {
    # 1. Evaluate grid points
    for {set u 0} {$u <= $divs} {incr u} {
        set py [expr {double($u)/double($divs)}]
        set temp0 [bernstein $py $::patch(0,0) $::patch(0,1) $::patch(0,2) $::patch(0,3)]
        set temp1 [bernstein $py $::patch(1,0) $::patch(1,1) $::patch(1,2) $::patch(1,3)]
        set temp2 [bernstein $py $::patch(2,0) $::patch(2,1) $::patch(2,2) $::patch(2,3)]
        set temp3 [bernstein $py $::patch(3,0) $::patch(3,1) $::patch(3,2) $::patch(3,3)]

        for {set v 0} {$v <= $divs} {incr v} {
            set px [expr {double($v)/double($divs)}]
            set grid($u,$v) [bernstein $px $temp0 $temp1 $temp2 $temp3]
        }
    }

    # 2. Build Triangles with normals and texcoords
    # Vertex layout: x, y, z, nx, ny, nz, u, v (8 floats = 32 bytes)
    set verts {}
    for {set i 0} {$i < $divs} {incr i} {
        set py0 [expr {double($i)/double($divs)}]
        set py1 [expr {double($i+1)/double($divs)}]

        for {set j 0} {$j < $divs} {incr j} {
            set px0 [expr {double($j)/double($divs)}]
            set px1 [expr {double($j+1)/double($divs)}]

            set p00 $grid($i,$j)
            set p10 $grid([expr {$i+1}],$j)
            set p01 $grid($i,[expr {$j+1}])
            set p11 $grid([expr {$i+1}],[expr {$j+1}])

            # Calculate normal for triangle 1 (p00, p10, p11)
            set ax [expr {[lindex $p10 0] - [lindex $p00 0]}]
            set ay [expr {[lindex $p10 1] - [lindex $p00 1]}]
            set az [expr {[lindex $p10 2] - [lindex $p00 2]}]

            set bx [expr {[lindex $p01 0] - [lindex $p00 0]}]
            set by [expr {[lindex $p01 1] - [lindex $p00 1]}]
            set bz [expr {[lindex $p01 2] - [lindex $p00 2]}]

            set nx [expr {$ay * $bz - $az * $by}]
            set ny [expr {$az * $bx - $ax * $bz}]
            set nz [expr {$ax * $by - $ay * $bx}]

            set len [expr {sqrt($nx*$nx + $ny*$ny + $nz*$nz)}]
            if {$len < 0.0001} { set len 1.0 }
            set nx [expr {$nx / $len}]
            set ny [expr {$ny / $len}]
            set nz [expr {$nz / $len}]

            # Triangle 1
            lappend verts [lindex $p00 0] [lindex $p00 1] [lindex $p00 2]  $nx $ny $nz  $py0 $px0
            lappend verts [lindex $p10 0] [lindex $p10 1] [lindex $p10 2]  $nx $ny $nz  $py1 $px0
            lappend verts [lindex $p11 0] [lindex $p11 1] [lindex $p11 2]  $nx $ny $nz  $py1 $px1

            # Triangle 2
            lappend verts [lindex $p00 0] [lindex $p00 1] [lindex $p00 2]  $nx $ny $nz  $py0 $px0
            lappend verts [lindex $p11 0] [lindex $p11 1] [lindex $p11 2]  $nx $ny $nz  $py1 $px1
            lappend verts [lindex $p01 0] [lindex $p01 1] [lindex $p01 2]  $nx $ny $nz  $py0 $px1
        }
    }
    return $verts
}

proc build_control_grid {} {
    set lines {}
    # Horizontal line strips
    for {set i 0} {$i < 4} {incr i} {
        for {set j 0} {$j < 3} {incr j} {
            set p0 $::patch($i,$j)
            set p1 $::patch($i,[expr {$j+1}])
            lappend lines [lindex $p0 0] [lindex $p0 1] [lindex $p0 2]
            lappend lines [lindex $p1 0] [lindex $p1 1] [lindex $p1 2]
        }
    }
    # Vertical line strips
    for {set j 0} {$j < 4} {incr j} {
        for {set i 0} {$i < 3} {incr i} {
            set p0 $::patch($i,$j)
            set p1 $::patch([expr {$i+1}],$j)
            lappend lines [lindex $p0 0] [lindex $p0 1] [lindex $p0 2]
            lappend lines [lindex $p1 0] [lindex $p1 1] [lindex $p1 2]
        }
    }
    return $lines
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

proc upload_mesh_data {} {
    set meshData [build_bezier_mesh $::divs]
    set ::meshVertCount [expr {[llength $meshData] / 8}]

    gcl::glBindVertexArray $::VAO_Mesh
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO_Mesh
    set ptr [gcl::carray::float $meshData]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $meshData] * 4}] $ptr 0x88E4
    gcl::carray::free $ptr

    set stride 32 ;# 8 floats * 4 bytes
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0   ;# pos
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 $stride 12  ;# norm
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 $stride 24  ;# tex
    gcl::glEnableVertexAttribArray 2
}

proc on_realize {area} {
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    init_bezier

    set strPtr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set version ""
    if {$strPtr != 0} { set version [gtk_ffi::call g_strdup string pointer $strPtr] }
    set ::glsl_prefix [expr {[string match "*ES*" $version] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Load Texture
    set dataDirs [list \
        [file normalize [file join [file dirname [info script]] Data]] \
        [file normalize [file join /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos/tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson28/Data]] \
        [file normalize [file join /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos/tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson06/Data]] \
    ]
    set texFile ""
    foreach dir $dataDirs {
        set candidate [file join $dir "NeHe.bmp"]
        if {[file exists $candidate]} {
            set texFile $candidate
            break
        }
    }
    if {$texFile eq ""} {
        error "Texture file NeHe.bmp not found!"
    }
    set ::texID [texture3d::load_texture $texFile linear 1]

    # Shader 1: Textured Surface Shader
    set vsrcTex {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec3 aNormal;
        layout (location = 2) in vec2 aTexCoord;

        uniform mat4 projection;
        uniform mat4 modelview;

        out vec3 FragPos;
        out vec3 Normal;
        out vec2 TexCoord;

        void main() {
            vec4 worldPos = modelview * vec4(aPos, 1.0);
            FragPos = worldPos.xyz;
            mat3 normMat = mat3(modelview);
            Normal = normalize(normMat * aNormal);
            TexCoord = aTexCoord;
            gl_Position = projection * worldPos;
        }
    }

    set fsrcTex {
        in vec3 FragPos;
        in vec3 Normal;
        in vec2 TexCoord;
        out vec4 FragColor;

        uniform sampler2D ourTexture;

        void main() {
            vec3 N = normalize(Normal);
            vec3 L = normalize(vec3(0.0, 0.0, 5.0) - FragPos);
            float diff = max(dot(N, L), 0.3);

            vec4 texColor = texture(ourTexture, TexCoord);
            FragColor = vec4(texColor.rgb * diff, texColor.a);
        }
    }

    # Shader 2: Flat Wireframe Grid Shader
    set vsrcLine {
        layout (location = 0) in vec3 aPos;
        uniform mat4 projection;
        uniform mat4 modelview;
        void main() {
            gl_Position = projection * modelview * vec4(aPos, 1.0);
        }
    }

    set fsrcLine {
        out vec4 FragColor;
        uniform vec4 color;
        void main() {
            FragColor = color;
        }
    }

    set vsT [compile_shader $::GL_VERTEX_SHADER   $vsrcTex $::glsl_prefix]
    set fsT [compile_shader $::GL_FRAGMENT_SHADER $fsrcTex $::glsl_prefix]
    set ::progTex [gcl::glCreateProgram]
    gcl::glAttachShader $::progTex $vsT
    gcl::glAttachShader $::progTex $fsT
    gcl::glLinkProgram  $::progTex
    gcl::glDeleteShader $vsT
    gcl::glDeleteShader $fsT

    set vsL [compile_shader $::GL_VERTEX_SHADER   $vsrcLine $::glsl_prefix]
    set fsL [compile_shader $::GL_FRAGMENT_SHADER $fsrcLine $::glsl_prefix]
    set ::progLine [gcl::glCreateProgram]
    gcl::glAttachShader $::progLine $vsL
    gcl::glAttachShader $::progLine $fsL
    gcl::glLinkProgram  $::progLine
    gcl::glDeleteShader $vsL
    gcl::glDeleteShader $fsL

    set ::loc_pT   [gtk_ffi::call glGetUniformLocation int uint $::progTex string "projection"]
    set ::loc_mvT  [gtk_ffi::call glGetUniformLocation int uint $::progTex string "modelview"]
    set ::loc_texT [gtk_ffi::call glGetUniformLocation int uint $::progTex string "ourTexture"]

    set ::loc_pL   [gtk_ffi::call glGetUniformLocation int uint $::progLine string "projection"]
    set ::loc_mvL  [gtk_ffi::call glGetUniformLocation int uint $::progLine string "modelview"]
    set ::loc_colL [gtk_ffi::call glGetUniformLocation int uint $::progLine string "color"]

    # VAO / VBO Allocations
    set vaoPtr [gcl::malloc 8]
    set vboPtr [gcl::malloc 8]
    gcl::glGenVertexArrays 2 $vaoPtr
    gcl::glGenBuffers      2 $vboPtr
    set ::VAO_Mesh [gcl::peek $vaoPtr 0 int]
    set ::VBO_Mesh [gcl::peek $vboPtr 0 int]
    set ::VAO_Grid [gcl::peek $vaoPtr 4 int]
    set ::VBO_Grid [gcl::peek $vboPtr 4 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    upload_mesh_data

    # Upload Control Grid VBO
    set gridData [build_control_grid]
    set ::gridVertCount [expr {[llength $gridData] / 3}]
    gcl::glBindVertexArray $::VAO_Grid
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO_Grid
    set ptr [gcl::carray::float $gridData]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $gridData] * 4}] $ptr 0x88E4
    gcl::carray::free $ptr
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 12 0
    gcl::glEnableVertexAttribArray 0

    gcl::glBindVertexArray 0
}

proc on_resize {area width height} {
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    gtk_ffi::call glViewport void int 0 int 0 int $width int $height

    set aspect [expr {double($width) / double($height > 0 ? $height : 1)}]
    if {[info exists ::projMat]} { graphene3d::free_matrix $::projMat }
    set ::projMat [graphene3d::perspective 45.0 $aspect 0.1 100.0]
}

# ---------------------------------------------------------------------------
proc send_matrix_uniform {loc mat} {
    if {$loc == -1} return
    set ptr [graphene3d::to_float $mat]
    gtk_ffi::call glUniformMatrix4fv void int $loc int 1 uint 0 pointer $ptr
    gcl::free $ptr
}

proc on_render {area context} {
    if {![info exists ::VAO_Mesh] || ![info exists ::projMat]} return

    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    # Update rotation
    set ::rotz [expr {fmod($::rotz + $::rotzSpeed, 360.0)}]

    gtk_ffi::call glClearColor void float 0.05 float 0.05 float 0.05 float 1.0
    gtk_ffi::call glClear void uint 0x4100 ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT

    gtk_ffi::call glEnable void uint 0x0B71 ;# GL_DEPTH_TEST
    gtk_ffi::call glDisable void uint 0x0B44 ;# GL_CULL_FACE off

    # Modelview Matrix: translate(0, 0, -4.0) * rotate(-75, 1, 0, 0) * rotate(rotz, 0, 0, 1)
    set mTrans [graphene3d::translate 0.0 0.0 -4.0]
    set mRotX  [graphene3d::rotate -75.0 1 0 0]
    set mRotZ  [graphene3d::rotate $::rotz 0 0 1]
    set mR     [graphene3d::multiply $mRotZ $mRotX]
    set mCam   [graphene3d::multiply $mR $mTrans]

    # --- PASS 1: DRAW BEZIER TEXTURED PATCH ---
    gcl::glUseProgram $::progTex
    send_matrix_uniform $::loc_pT $::projMat
    send_matrix_uniform $::loc_mvT $mCam

    if {$::loc_texT != -1} { gtk_ffi::call glUniform1i void int $::loc_texT int 0 }
    gcl::glActiveTexture 0x84C0
    gcl::glBindTexture 0x0DE1 $::texID

    gcl::glBindVertexArray $::VAO_Mesh
    gcl::glDrawArrays 0x0004 0 $::meshVertCount ;# GL_TRIANGLES

    # --- PASS 2: DRAW RED CONTROL POINT GRID ---
    if {$::showCPoints} {
        gcl::glUseProgram $::progLine
        send_matrix_uniform $::loc_pL $::projMat
        send_matrix_uniform $::loc_mvL $mCam

        if {$::loc_colL != -1} {
            gtk_ffi::call glUniform4f void int $::loc_colL float 1.0 float 0.0 float 0.0 float 1.0
        }

        gcl::glBindVertexArray $::VAO_Grid
        gcl::glDrawArrays 0x0001 0 $::gridVertCount ;# GL_LINES
    }

    gcl::free $mTrans; gcl::free $mRotX; gcl::free $mRotZ; gcl::free $mR; gcl::free $mCam
    gcl::glBindVertexArray 0
}

proc on_tick {widget frame_clock} {
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
    return 1
}

# ---------------------------------------------------------------------------
proc update_status {} {
    if {[info commands .lbl] ne ""} {
        set statusText [format "Resolution (Divs): %d | RotSpeed Z: %.2f | Grid Points: %s" \
            $::divs $::rotzSpeed [expr {$::showCPoints ? "ON" : "OFF"}]]
        .lbl configure -label $statusText
    }
}

proc incr_num_divs {val} {
    set ::divs [expr {$::divs + $val}]
    if {$::divs < 1} { set ::divs 1 }
    upload_mesh_data
    update_status
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
}

proc toggle_show_points {} {
    set ::showCPoints [expr {!$::showCPoints}]
    update_status
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
}

proc reset_demo {} {
    set ::rotz 0.0
    set ::rotzSpeed 0.5
    set ::divs 7
    set ::showCPoints 1
    upload_mesh_data
    update_status
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
}

proc show_help {} {
    set msg "NEHE LESSON 28 - BÉZIER CURVES & CURVED SURFACES\n\n\
• Objective: Generate dynamic 3D curved surfaces from control points using Bernstein polynomials and texture mapping.\n\
• Algorithm: Evaluate 3rd degree Bernstein basis polynomials over a 4x4 grid of 3D control points, dynamically tessellating the patch into GPU triangle strips.\n\n\
CONTROLS:\n\
• Arrow Up / Down: Increase / Decrease surface mesh resolution (divisions)\n\
• Arrow Left / Right: Adjust Z-axis rotation speed\n\
• C: Toggle 3D control point grid wireframe overlay\n\
• R: Reset rotation, speed, and grid resolution\n\
• H: Show this Help window\n\
• ESC: Exit Demo"

    gcl::dialog -title "NeHe Lesson 28 - Instructions" -text $msg
}

proc _key_handler {ctrl keyval keycode state} {
    switch $keyval {
        65362 { incr_num_divs 1 }                           ;# Up
        65364 { incr_num_divs -1 }                          ;# Down
        65361 { set ::rotzSpeed [expr {$::rotzSpeed + 0.05}]; update_status } ;# Left
        65363 { set ::rotzSpeed [expr {$::rotzSpeed - 0.05}]; update_status } ;# Right

        99 - 67  { toggle_show_points }                    ;# C / c
        114 - 82 { reset_demo }                             ;# R / r
        104 - 72 { show_help }                              ;# H / h
        65307 { exit }                                      ;# ESC
    }
    return 1
}

# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 28 - Bézier Curved Surfaces (Gtk4Tcl Core 3.3)" \
    -width 750 -height 580]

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

set ctrlBox [gcl::box -orientation 0 -spacing 6]

set btnResUp [gcl::button -label "Res +"]
$btnResUp signal_connect "clicked" {} { incr_num_divs 1 }

set btnResDn [gcl::button -label "Res -"]
$btnResDn signal_connect "clicked" {} { incr_num_divs -1 }

set btnToggleGrid [gcl::button -label "Toggle Grid (C)"]
$btnToggleGrid signal_connect "clicked" {} { toggle_show_points }

set btnReset [gcl::button -label "Reset (R)"]
$btnReset signal_connect "clicked" {} { reset_demo }

set btnHelp [gcl::button -label "Help (H)"]
$btnHelp signal_connect "clicked" {} { show_help }

set lbl [gcl::label -label ""]
rename $lbl .lbl

$ctrlBox add $btnResUp
$ctrlBox add $btnResDn
$ctrlBox add $btnToggleGrid
$ctrlBox add $btnReset
$ctrlBox add $btnHelp
$ctrlBox add .lbl

$mainBox add $ctrlBox
update_status

$win configure -child $mainBox
$win show

set _wp [gcl::get_ptr $win]
gtk_ffi::call gtk_widget_set_focusable void pointer $_wp bool true
set _kc [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer $_wp pointer $_kc
gtk_ffi::signal_connect $_kc "key-pressed" {pointer uint uint uint} [list _key_handler]
after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $_wp]

gtk_ffi::add_tick_callback $_wp "on_tick"
