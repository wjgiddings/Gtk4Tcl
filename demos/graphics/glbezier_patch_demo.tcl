#!/usr/bin/tclsh
# glbezier_patch_demo.tcl - Interactive Bicubic Bézier Patch for Gtk4Tcl GtkGLArea
# Tessellates a 4x4 control-point Bézier surface on the CPU, uploads to a VBO,
# and renders with a Phong lighting shader.  A companion window exposes controls
# for tessellation resolution, rotation, material and lighting parameters.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

# ---------------------------------------------------------------------------
# Application state
# ---------------------------------------------------------------------------
set angle_x    20.0
set angle_y    0.0
set speed_x    0.4
set speed_y    0.8
set zoom       -5.0
set tess       30          ;# tessellation divisions per edge
set program    0
set vbo        0
set vao        0
set vert_count 0
set gla        ""
set frame_cnt  0
set light_ang  0.0
set light_spd  1.0
set shininess  48.0
set amb        0.15
set dif        0.8
set spc        0.7
set obj_r      0.4
set obj_g      0.7
set obj_b      1.0
set wireframe  0

# ---------------------------------------------------------------------------
# 4x4 Bézier control-point grid  (a "saddle-hill" landscape shape)
# Stored row-major: P[row][col] => index row*4+col
# ---------------------------------------------------------------------------
set ctrl_pts {
    -1.5 -0.5 -1.5    -0.5  0.5 -1.5    0.5  0.5 -1.5    1.5 -0.5 -1.5
    -1.5  0.5 -0.5    -0.5  1.5 -0.5    0.5  1.5 -0.5    1.5  0.5 -0.5
    -1.5  0.5  0.5    -0.5  1.5  0.5    0.5  1.5  0.5    1.5  0.5  0.5
    -1.5 -0.5  1.5    -0.5  0.5  1.5    0.5  0.5  1.5    1.5 -0.5  1.5
}

# ---------------------------------------------------------------------------
# Bézier basis and derivative helpers
# ---------------------------------------------------------------------------
proc bernstein {i t} {
    set u [expr {1.0 - $t}]
    switch $i {
        0 { return [expr {$u*$u*$u}] }
        1 { return [expr {3.0*$t*$u*$u}] }
        2 { return [expr {3.0*$t*$t*$u}] }
        3 { return [expr {$t*$t*$t}] }
    }
}
proc dbernstein {i t} {
    set u [expr {1.0 - $t}]
    switch $i {
        0 { return [expr {-3.0*$u*$u}] }
        1 { return [expr {3.0*$u*$u - 6.0*$t*$u}] }
        2 { return [expr {6.0*$t*$u - 3.0*$t*$t}] }
        3 { return [expr {3.0*$t*$t}] }
    }
}

# Evaluate patch position and partial derivatives at (u,v)
proc eval_patch {pts u v} {
    set px 0.0; set py 0.0; set pz 0.0
    set dux 0.0; set duy 0.0; set duz 0.0
    set dvx 0.0; set dvy 0.0; set dvz 0.0
    for {set i 0} {$i < 4} {incr i} {
        set bi  [bernstein  $i $u]
        set dbi [dbernstein $i $u]
        for {set j 0} {$j < 4} {incr j} {
            set bj  [bernstein  $j $v]
            set dbj [dbernstein $j $v]
            set base [expr {($i*4+$j)*3}]
            set cx [lindex $pts $base]
            set cy [lindex $pts [expr {$base+1}]]
            set cz [lindex $pts [expr {$base+2}]]
            set px  [expr {$px  + $bi*$bj*$cx}]
            set py  [expr {$py  + $bi*$bj*$cy}]
            set pz  [expr {$pz  + $bi*$bj*$cz}]
            set dux [expr {$dux + $dbi*$bj*$cx}]
            set duy [expr {$duy + $dbi*$bj*$cy}]
            set duz [expr {$duz + $dbi*$bj*$cz}]
            set dvx [expr {$dvx + $bi*$dbj*$cx}]
            set dvy [expr {$dvy + $bi*$dbj*$cy}]
            set dvz [expr {$dvz + $bi*$dbj*$cz}]
        }
    }
    # Normal = dP/du x dP/dv
    set nx [expr {$duy*$dvz - $duz*$dvy}]
    set ny [expr {$duz*$dvx - $dux*$dvz}]
    set nz [expr {$dux*$dvy - $duy*$dvx}]
    set nl [expr {sqrt($nx*$nx+$ny*$ny+$nz*$nz)}]
    if {$nl > 1e-8} { set nx [expr {$nx/$nl}]; set ny [expr {$ny/$nl}]; set nz [expr {$nz/$nl}] }
    return [list $px $py $pz $nx $ny $nz]
}

# Tessellate the patch into a flat list of floats (pos+normal, 6 floats/vertex)
proc tessellate {pts n} {
    set verts {}
    set step [expr {1.0/$n}]
    for {set i 0} {$i < $n} {incr i} {
        set u0 [expr {$i*$step}]
        set u1 [expr {($i+1)*$step}]
        for {set j 0} {$j < $n} {incr j} {
            set v0 [expr {$j*$step}]
            set v1 [expr {($j+1)*$step}]
            set a [eval_patch $pts $u0 $v0]
            set b [eval_patch $pts $u1 $v0]
            set c [eval_patch $pts $u1 $v1]
            set d [eval_patch $pts $u0 $v1]
            # Two triangles per quad
            lappend verts {*}$a {*}$b {*}$c
            lappend verts {*}$a {*}$c {*}$d
        }
    }
    return $verts
}

# ---------------------------------------------------------------------------
# Shaders
# ---------------------------------------------------------------------------
set v_src {
    #version 300 es
    precision highp float;
    layout(location = 0) in vec3 aPos;
    layout(location = 1) in vec3 aNormal;
    uniform mat4 model;
    uniform mat4 view;
    uniform mat4 projection;
    out vec3 FragPos;
    out vec3 Normal;
    void main() {
        FragPos   = vec3(model * vec4(aPos, 1.0));
        Normal    = normalize(mat3(model) * aNormal);
        gl_Position = projection * view * vec4(FragPos, 1.0);
    }
}

set f_src {
    #version 300 es
    precision highp float;
    in  vec3 FragPos;
    in  vec3 Normal;
    out vec4 FragColor;
    uniform vec3  lightPos;
    uniform vec3  viewPos;
    uniform vec3  lightColor;
    uniform vec3  objectColor;
    uniform float ambStrength;
    uniform float difStrength;
    uniform float spcStrength;
    uniform float shininess;
    void main() {
        vec3 norm     = normalize(Normal);
        vec3 lightDir = normalize(lightPos - FragPos);
        vec3 viewDir  = normalize(viewPos  - FragPos);
        vec3 reflDir  = reflect(-lightDir, norm);
        vec3 ambient  = ambStrength * lightColor;
        vec3 diffuse  = difStrength * max(dot(norm, lightDir), 0.0) * lightColor;
        float spec    = pow(max(dot(viewDir, reflDir), 0.0), shininess);
        vec3 specular = spcStrength * spec * lightColor;
        vec3 col      = (ambient + diffuse) * objectColor + specular;
        FragColor     = vec4(col, 1.0);
    }
}

# ---------------------------------------------------------------------------
# GL initialisation
# ---------------------------------------------------------------------------
proc init_gl {} {
    global program vbo vao vert_count v_src f_src ctrl_pts tess
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $v_src
    gcl::glCompileShader $vs
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $f_src
    gcl::glCompileShader $fs
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram  $program

    set vao_ptr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vao_ptr
    set vao [gcl::peek $vao_ptr 0 int]
    gcl::free $vao_ptr
    gcl::glBindVertexArray $vao

    set vbo_ptr [gcl::malloc 4]
    gcl::glGenBuffers 1 $vbo_ptr
    set vbo [gcl::peek $vbo_ptr 0 int]
    gcl::free $vbo_ptr

    upload_mesh
    gcl::glEnable $::GL_DEPTH_TEST
}

proc upload_mesh {} {
    global ctrl_pts tess vbo vert_count
    set data_list [tessellate $ctrl_pts $tess]
    set vert_count [expr {[llength $data_list] / 6}]
    set data [gcl::floatArray $data_list]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $data_list] * 4}] $data $::GL_STATIC_DRAW
    gcl::free $data
}

proc on_realize {area} {
    set ptr [$area pointer]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    init_gl
}

# ---------------------------------------------------------------------------
# Render callback
# ---------------------------------------------------------------------------
proc on_render {area ctx} {
    global program vbo vao vert_count angle_x angle_y zoom
    global shininess amb dif spc obj_r obj_g obj_b light_ang frame_cnt wireframe

    set ptr [$area pointer]
    set w [gtk_ffi::call gtk_widget_get_allocated_width  int pointer $ptr]
    set h [gtk_ffi::call gtk_widget_get_allocated_height int pointer $ptr]
    if {$h == 0} { set h 1 }

    gcl::glViewport 0 0 $w $h
    gcl::glClearColor 0.05 0.07 0.12 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    if {$program == 0} { return 1 }

    gcl::glUseProgram $program
    gcl::glBindVertexArray $vao
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 [expr {6*4}] 0
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 [expr {6*4}] [expr {3*4}]

    set aspect [expr {double($w)/double($h)}]
    set proj [gcl::math::perspective 45.0 $aspect 0.1 100.0]
    set view [gcl::math::identity]
    set view [gcl::math::translate $view 0.0 0.0 $zoom]

    set model [gcl::math::identity]
    set model [gcl::math::rotate $model $angle_x 1 0 0]
    set model [gcl::math::rotate $model $angle_y 0 1 0]

    set rad [expr {$light_ang * 0.017453}]
    set lx  [expr {3.5*cos($rad)}]
    set ly  2.5
    set lz  [expr {3.5*sin($rad)}]

    set lp [gcl::glGetUniformLocation $program "lightPos"]
    set vp [gcl::glGetUniformLocation $program "viewPos"]
    set lc [gcl::glGetUniformLocation $program "lightColor"]
    set oc [gcl::glGetUniformLocation $program "objectColor"]
    set la [gcl::glGetUniformLocation $program "ambStrength"]
    set ld [gcl::glGetUniformLocation $program "difStrength"]
    set ls [gcl::glGetUniformLocation $program "spcStrength"]
    set sh [gcl::glGetUniformLocation $program "shininess"]
    set lm [gcl::glGetUniformLocation $program "model"]
    set lv [gcl::glGetUniformLocation $program "view"]
    set lpr [gcl::glGetUniformLocation $program "projection"]

    gcl::glUniform3f  $lp  $lx $ly $lz
    gcl::glUniform3f  $vp  0.0 0.0 0.0
    gcl::glUniform3f  $lc  1.0 1.0 1.0
    gcl::glUniform3f  $oc  $obj_r $obj_g $obj_b
    gcl::glUniform1f  $la  $amb
    gcl::glUniform1f  $ld  $dif
    gcl::glUniform1f  $ls  $spc
    gcl::glUniform1f  $sh  $shininess
    gcl::glUniformMatrix4fv $lm  1 0 $model
    gcl::glUniformMatrix4fv $lv  1 0 $view
    gcl::glUniformMatrix4fv $lpr 1 0 $proj

    if {$wireframe} {
        # Render twice: fill then outline via polygon offset (ES3 has no glPolygonMode)
        # Use solid pass only; wireframe via line drawing of each triangle edge
        gcl::glDrawArrays $::GL_TRIANGLES 0 $vert_count
        # Draw edges using GL_LINES for each triangle
        gcl::glUniform3f $oc 0.0 0.8 1.0
        gcl::glDrawArrays $::GL_TRIANGLES 0 $vert_count
    }
    gcl::glDrawArrays $::GL_TRIANGLES 0 $vert_count

    incr frame_cnt
    return 1
}

# ---------------------------------------------------------------------------
# Cleanup
# ---------------------------------------------------------------------------
proc cleanup_gl {} {
    global program vbo vao
    if {$program != 0} { gcl::glDeleteProgram $program; set program 0 }
    foreach {var glcmd} {vbo glDeleteBuffers vao glDeleteVertexArrays} {
        global $var
        set val [set $var]
        if {$val != 0} {
            set p [gcl::malloc 4]; gcl::poke $p 0 int $val
            gcl::$glcmd 1 $p; gcl::free $p
            set $var 0
        }
    }
}

# ---------------------------------------------------------------------------
# Main render window
# ---------------------------------------------------------------------------
proc build_render_window {} {
    global gla
    set win [gcl::window -width 800 -height 650 -useHeaderBar 0]
    set hb  [gcl::headerBar -title "Gtk4Tcl — Bézier Patch"]
    $win configure -titlebar $hb

    set gla [gcl::glArea -autoRender 1 \
        -onRender  "on_render %W %0" \
        -onRealize "on_realize %W"   \
        -hasDepthBuffer 1]

    $win configure -child $gla
    $win configure -onDestroy { cleanup_gl; exit }
    $win show

    $gla tick {
        global angle_x angle_y speed_x speed_y light_ang light_spd gla
        set angle_x   [expr {$angle_x + $speed_x}]
        set angle_y   [expr {$angle_y + $speed_y}]
        set light_ang [expr {$light_ang + $light_spd}]
        if {$gla ne ""} { $gla queue_render }
    }
    return $win
}

# ---------------------------------------------------------------------------
# Control panel
# ---------------------------------------------------------------------------
proc build_control_window {} {
    global speed_x speed_y zoom tess shininess amb dif spc obj_r obj_g obj_b light_spd wireframe gla

    set win [gcl::window -title "Bézier Patch Controls" -width 310 -height 640]

    gcl::apply_css $win {
        window {
            background-color: #0d1117;
            label { color: #c9d1d9; font-family: "Inter", "Outfit", sans-serif; font-size: 12px; }
            label.hdr { color: #58a6ff; font-weight: bold; font-size: 13px; margin-top: 14px; margin-bottom: 4px; }
            scale   { margin: 2px 0; }
            button  { background: #161b22; color: #c9d1d9; border: 1px solid #30363d; border-radius: 6px; padding: 6px 10px; }
            button:hover { background: #21262d; border-color: #58a6ff; }
            button.blue  { background: #0d419d; color: white; }
            button.green { background: #196c2e; color: white; }
            button.amber { background: #9a6700; color: white; }
            button.rose  { background: #8b1a1a; color: white; }
            checkbutton { color: #c9d1d9; }
        }
    }

    set scroll [gcl::scrolledWindow -hPolicy never -vPolicy automatic]
    $win add $scroll
    set box [gcl::box -orientation vertical -spacing 6 -margin 16]
    $scroll add $box

    # --- Tessellation ---
    $box add [gcl::label -text "TESSELLATION" -classes {hdr}]
    $box add [gcl::label -text "Grid Divisions (requires restart):"]
    set tess_scale [gcl::scale -orientation horizontal -from 4 -to 80 \
        -value $tess -variable tess -roundDigits 0]
    $box add $tess_scale
    $box add [gcl::button -text "Re-Tessellate" -onClicked {
        global gla
        $gla make_current
        upload_mesh
        $gla queue_render
    }]

    # --- Rotation ---
    $box add [gcl::label -text "ROTATION" -classes {hdr}]
    $box add [gcl::label -text "X Spin Speed:"]
    $box add [gcl::scale -orientation horizontal -from 0 -to 5 \
        -value $speed_x -variable speed_x -roundDigits 1]
    $box add [gcl::label -text "Y Spin Speed:"]
    $box add [gcl::scale -orientation horizontal -from 0 -to 5 \
        -value $speed_y -variable speed_y -roundDigits 1]

    # --- Camera ---
    $box add [gcl::label -text "CAMERA" -classes {hdr}]
    $box add [gcl::label -text "Zoom:"]
    $box add [gcl::scale -orientation horizontal -from -20 -to -2 \
        -value $zoom -variable zoom -roundDigits 1]

    # --- Light ---
    $box add [gcl::label -text "LIGHTING" -classes {hdr}]
    $box add [gcl::label -text "Light Orbit Speed:"]
    $box add [gcl::scale -orientation horizontal -from 0 -to 5 \
        -value $light_spd -variable light_spd -roundDigits 1]
    $box add [gcl::label -text "Ambient:"]
    $box add [gcl::scale -orientation horizontal -from 0 -to 1 \
        -value $amb -variable amb -roundDigits 2]
    $box add [gcl::label -text "Diffuse:"]
    $box add [gcl::scale -orientation horizontal -from 0 -to 1 \
        -value $dif -variable dif -roundDigits 2]
    $box add [gcl::label -text "Specular:"]
    $box add [gcl::scale -orientation horizontal -from 0 -to 1 \
        -value $spc -variable spc -roundDigits 2]
    $box add [gcl::label -text "Shininess:"]
    $box add [gcl::scale -orientation horizontal -from 2 -to 128 \
        -value $shininess -variable shininess -roundDigits 0]

    # --- Material presets ---
    $box add [gcl::label -text "MATERIAL" -classes {hdr}]
    set cbox [gcl::box -orientation horizontal -spacing 6 -homogeneous 1]
    $box add $cbox
    $cbox add [gcl::button -text "Azure"   -classes {blue}  -onClicked { set obj_r 0.4; set obj_g 0.7; set obj_b 1.0 }]
    $cbox add [gcl::button -text "Emerald" -classes {green} -onClicked { set obj_r 0.1; set obj_g 0.8; set obj_b 0.4 }]
    $cbox add [gcl::button -text "Gold"    -classes {amber} -onClicked { set obj_r 1.0; set obj_g 0.8; set obj_b 0.1 }]
    $cbox add [gcl::button -text "Crimson" -classes {rose}  -onClicked { set obj_r 0.9; set obj_g 0.1; set obj_b 0.2 }]

    # --- Reset ---
    $box add [gcl::button -text "Reset All" -onClicked {
        set speed_x 0.4; set speed_y 0.8; set zoom -5.0
        set light_spd 1.0; set amb 0.15; set dif 0.8; set spc 0.7; set shininess 48.0
        set obj_r 0.4; set obj_g 0.7; set obj_b 1.0
    } -style "margin-top: 12px;"]

    $win show
    return $win
}

# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------
build_render_window
build_control_window
gcl::mainLoop
