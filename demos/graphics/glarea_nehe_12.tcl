#!/usr/bin/env tclsh
# NeHe Lesson 12: Display Lists / Cube Pyramid Grid
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# --- State & Color Palettes ---
set ::xrot 0.0
set ::yrot 0.0

# 5 Tier body colors (RGB)
set ::boxcol(0) {1.0 0.0 0.0}
set ::boxcol(1) {1.0 0.5 0.0}
set ::boxcol(2) {1.0 1.0 0.0}
set ::boxcol(3) {0.0 1.0 0.0}
set ::boxcol(4) {0.0 1.0 1.0}

# 5 Tier top colors (RGB)
set ::topcol(0) {0.5 0.0 0.0}
set ::topcol(1) {0.5 0.25 0.0}
set ::topcol(2) {0.5 0.5 0.0}
set ::topcol(3) {0.0 0.5 0.0}
set ::topcol(4) {0.0 0.5 0.5}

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
proc on_realize {area} {
    $area make_current
    gtk_ffi::call glEnable void uint 0x0B71 ;# GL_DEPTH_TEST

    # Detect GLSL version
    set ptr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set glver ""
    if {$ptr != 0} { set glver [gtk_ffi::call g_strdup string pointer $ptr] }
    set ::glsl_prefix [expr {[string match "*ES*" $glver] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Load Cube.bmp texture
    set texFile [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson12/Data/Cube.bmp]]
    set ::cubeTex [texture3d::load_texture $texFile linear 0]

    # Vertex Shader (Pos + Normal + TexCoord)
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

    # Fragment Shader (Lighting + Material Color Tint)
    set fsrc {
        in vec3 Normal;
        in vec2 TexCoord;

        out vec4 FragColor;

        uniform sampler2D ourTexture;
        uniform vec3 uColor;

        void main() {
            vec3 norm = normalize(Normal);
            vec3 lightDir = normalize(vec3(0.5, 1.0, 1.0)); // Directional light

            float diff = max(dot(norm, lightDir), 0.3); // Ambient + Diffuse
            vec4 tex = texture(ourTexture, TexCoord);

            FragColor = vec4(uColor * diff, 1.0) * tex;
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

    # -----------------------------------------------------------------------
    # Build Mesh Geometry for Cube Body (Bottom, Front, Back, Right, Left faces)
    # Stride = 8 floats: x, y, z, nx, ny, nz, u, v (32 bytes)
    # -----------------------------------------------------------------------
    set bodyData {
        -1.0 -1.0 -1.0   0.0 -1.0  0.0   1.0 1.0
         1.0 -1.0 -1.0   0.0 -1.0  0.0   0.0 1.0
         1.0 -1.0  1.0   0.0 -1.0  0.0   0.0 0.0
        -1.0 -1.0 -1.0   0.0 -1.0  0.0   1.0 1.0
         1.0 -1.0  1.0   0.0 -1.0  0.0   0.0 0.0
        -1.0 -1.0  1.0   0.0 -1.0  0.0   1.0 0.0

        -1.0 -1.0  1.0   0.0  0.0  1.0   0.0 0.0
         1.0 -1.0  1.0   0.0  0.0  1.0   1.0 0.0
         1.0  1.0  1.0   0.0  0.0  1.0   1.0 1.0
        -1.0 -1.0  1.0   0.0  0.0  1.0   0.0 0.0
         1.0  1.0  1.0   0.0  0.0  1.0   1.0 1.0
        -1.0  1.0  1.0   0.0  0.0  1.0   0.0 1.0

        -1.0 -1.0 -1.0   0.0  0.0 -1.0   1.0 0.0
        -1.0  1.0 -1.0   0.0  0.0 -1.0   1.0 1.0
         1.0  1.0 -1.0   0.0  0.0 -1.0   0.0 1.0
        -1.0 -1.0 -1.0   0.0  0.0 -1.0   1.0 0.0
         1.0  1.0 -1.0   0.0  0.0 -1.0   0.0 1.0
         1.0 -1.0 -1.0   0.0  0.0 -1.0   0.0 0.0

         1.0 -1.0 -1.0   1.0  0.0  0.0   1.0 0.0
         1.0  1.0 -1.0   1.0  0.0  0.0   1.0 1.0
         1.0  1.0  1.0   1.0  0.0  0.0   0.0 1.0
         1.0 -1.0 -1.0   1.0  0.0  0.0   1.0 0.0
         1.0  1.0  1.0   1.0  0.0  0.0   0.0 1.0
         1.0 -1.0  1.0   1.0  0.0  0.0   0.0 0.0

        -1.0 -1.0 -1.0  -1.0  0.0  0.0   0.0 0.0
        -1.0 -1.0  1.0  -1.0  0.0  0.0   1.0 0.0
        -1.0  1.0  1.0  -1.0  0.0  0.0   1.0 1.0
        -1.0 -1.0 -1.0  -1.0  0.0  0.0   0.0 0.0
        -1.0  1.0  1.0  -1.0  0.0  0.0   1.0 1.0
        -1.0  1.0 -1.0  -1.0  0.0  0.0   0.0 1.0
    }

    # Cube Body VAO & VBO
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::bodyVAO [gcl::peek $vaoPtr 0 int]
    set ::bodyVBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::bodyVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::bodyVBO

    set dataPtr [gcl::carray::float $bodyData]
    gcl::glBufferData $::GL_ARRAY_BUFFER \
        [expr {[llength $bodyData] * 4}] $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr

    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 32 0   ;# pos (x,y,z)
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 32 12  ;# norm (nx,ny,nz)
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 32 24  ;# tex (u,v)
    gcl::glEnableVertexAttribArray 2

    # -----------------------------------------------------------------------
    # Build Mesh Geometry for Cube Top Cap (1 Top face)
    # -----------------------------------------------------------------------
    set topData {
        -1.0  1.0 -1.0   0.0  1.0  0.0   0.0 1.0
        -1.0  1.0  1.0   0.0  1.0  0.0   0.0 0.0
         1.0  1.0  1.0   0.0  1.0  0.0   1.0 0.0
        -1.0  1.0 -1.0   0.0  1.0  0.0   0.0 1.0
         1.0  1.0  1.0   0.0  1.0  0.0   1.0 0.0
         1.0  1.0 -1.0   0.0  1.0  0.0   1.0 1.0
    }

    # Cube Top VAO & VBO
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::topVAO [gcl::peek $vaoPtr 0 int]
    set ::topVBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::topVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::topVBO

    set dataPtr [gcl::carray::float $topData]
    gcl::glBufferData $::GL_ARRAY_BUFFER \
        [expr {[llength $topData] * 4}] $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr

    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 32 0   ;# pos (x,y,z)
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 32 12  ;# norm (nx,ny,nz)
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 32 24  ;# tex (u,v)
    gcl::glEnableVertexAttribArray 2

    gcl::glBindVertexArray 0
}

proc on_render {area context} {
    $area make_current

    set w [$area width]
    set h [$area height]
    if {$h == 0} { set h 1 }

    gcl::glViewport 0 0 $w $h
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]

    gcl::glUseProgram $::prog

    # Projection
    set pmat [graphene3d::perspective 45.0 [expr {double($w)/double($h)}] 0.1 100.0]
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set projPtr [graphene3d::to_float $pmat]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr
    graphene3d::free_matrix $pmat

    set mvLoc    [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set colorLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "uColor"]

    # Bind Texture
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::cubeTex

    # NeHe 12: Render 5-tier cube pyramid (row yloop = 1..5)
    for {set yloop 1} {$yloop < 6} {incr yloop} {
        for {set xloop 0} {$xloop < $yloop} {incr xloop} {
            set tx [expr {1.4 + (double($xloop) * 2.8) - (double($yloop) * 1.4)}]
            set ty [expr {((6.0 - double($yloop)) * 2.4) - 7.0}]
            set tz -20.0

            set rotX [expr {45.0 - (2.0 * $yloop) + $::xrot}]
            set rotY [expr {45.0 + $::yrot}]

            set tmat [graphene3d::translate $tx $ty $tz]
            set rx   [graphene3d::rotate $rotX 1.0 0.0 0.0]
            set ry   [graphene3d::rotate $rotY 0.0 1.0 0.0]

            # In graphene3d::multiply(A, B) = B * A:
            # We want OpenGL result M = Translate * RotateX * RotateY
            # Step 1: m1 = multiply(rx, tmat) => Translate * RotateX
            # Step 2: mv = multiply(ry, m1)   => Translate * RotateX * RotateY
            set m1 [graphene3d::multiply $rx $tmat]
            set mv [graphene3d::multiply $ry $m1]

            set mvPtr [graphene3d::to_float $mv]
            gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
            gcl::free $mvPtr

            foreach mat [list $tmat $rx $ry $m1 $mv] {
                graphene3d::free_matrix $mat
            }

            set tierIdx [expr {$yloop - 1}]

            # 1. Draw Body
            lassign $::boxcol($tierIdx) br bg bb
            gtk_ffi::call glUniform3f void int $colorLoc float [expr {double($br)}] float [expr {double($bg)}] float [expr {double($bb)}]
            gcl::glBindVertexArray $::bodyVAO
            gcl::glDrawArrays $::GL_TRIANGLES 0 30

            # 2. Draw Top Cap
            lassign $::topcol($tierIdx) tr tg tb
            gtk_ffi::call glUniform3f void int $colorLoc float [expr {double($tr)}] float [expr {double($tg)}] float [expr {double($tb)}]
            gcl::glBindVertexArray $::topVAO
            gcl::glDrawArrays $::GL_TRIANGLES 0 6

            gcl::glBindVertexArray 0
        }
    }
}

# ---------------------------------------------------------------------------
# Key Handler
# ---------------------------------------------------------------------------
proc _key_handler {controller keyval keycode state} {
    switch $keyval {
        65361 { set ::yrot [expr {$::yrot - 2.0}] } ;# Left
        65363 { set ::yrot [expr {$::yrot + 2.0}] } ;# Right
        65362 { set ::xrot [expr {$::xrot - 2.0}] } ;# Up
        65364 { set ::xrot [expr {$::xrot + 2.0}] } ;# Down
        65307 { exit }
    }
    if {[info commands .gla] ne ""} { .gla queue_render }
    return 1
}

# ---------------------------------------------------------------------------
# Main Window setup
# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 12 - Cube Pyramid Grid (Gtk4Tcl)" \
    -width 640 -height 480]

set box [gcl::box -orientation 1]

set gla [gcl::glArea \
    -autoRender 1 \
    -onRender  "on_render %W %0" \
    -onRealize "on_realize %W" \
    -vexpand 1 -hexpand 1 \
    -hasDepthBuffer 1]
rename $gla .gla
$box add .gla

$win configure -child $box
$win show

# Key controller
proc _nehe12_key {ctrl k kc st} { _key_handler $ctrl $k $kc $st; return 1 }

set _gp [gcl::get_ptr .gla]
set _wp [gcl::get_ptr $win]
gtk_ffi::call gtk_widget_set_focusable void pointer $_gp bool true
set _kc [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer $_gp pointer $_kc
gtk_ffi::signal_connect $_kc "key-pressed" {pointer uint uint uint} [list _nehe12_key]

# Ensure window gets focus for key capture
after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $_wp]
