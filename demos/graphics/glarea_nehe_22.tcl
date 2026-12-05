#!/usr/bin/env tclsh
# NeHe Lesson 22: Bump Mapping & Specular Highlights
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

set ::useBump 1
set ::useLight 1
set ::filterIdx 1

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
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    # Detect GLSL version
    set strPtr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set glver ""
    if {$strPtr != 0} { set glver [gtk_ffi::call g_strdup string pointer $strPtr] }
    set ::glsl_prefix [expr {[string match "*ES*" $glver] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Load Base & Bump textures
    set dataDir [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson22/Data]]

    set ::texBase [texture3d::load_texture [file join $dataDir "Base.bmp"] linear 1]
    set ::texBump [texture3d::load_texture [file join $dataDir "Bump.bmp"] linear 1]

    # GLSL Bump Mapping Shaders
    set vsrc {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec3 aNormal;
        layout (location = 2) in vec2 aTexCoord;
        layout (location = 3) in vec3 aTangent;

        uniform mat4 projection;
        uniform mat4 modelview;
        uniform vec3 lightPos;
        uniform vec3 viewPos;

        out vec2 TexCoord;
        out vec3 TangentLightPos;
        out vec3 TangentViewPos;
        out vec3 TangentFragPos;

        void main() {
            vec4 fragPos4 = modelview * vec4(aPos, 1.0);
            vec3 fragPos = fragPos4.xyz;
            TexCoord = aTexCoord;

            mat3 normalMatrix = transpose(inverse(mat3(modelview)));
            vec3 T = normalize(normalMatrix * aTangent);
            vec3 N = normalize(normalMatrix * aNormal);
            T = normalize(T - dot(T, N) * N);
            vec3 B = cross(N, T);

            mat3 TBN = transpose(mat3(T, B, N));
            TangentLightPos = TBN * lightPos;
            TangentViewPos  = TBN * viewPos;
            TangentFragPos  = TBN * fragPos;

            gl_Position = projection * fragPos4;
        }
    }

    set fsrc {
        in vec2 TexCoord;
        in vec3 TangentLightPos;
        in vec3 TangentViewPos;
        in vec3 TangentFragPos;

        out vec4 FragColor;

        uniform sampler2D baseMap;
        uniform sampler2D bumpMap;
        uniform int useBump;
        uniform int useLight;

        void main() {
            vec3 color = texture(baseMap, TexCoord).rgb;

            if (useLight == 0) {
                FragColor = vec4(color, 1.0);
                return;
            }

            vec3 normal;
            if (useBump != 0) {
                normal = texture(bumpMap, TexCoord).rgb;
                normal = normalize(normal * 2.0 - 1.0);
            } else {
                normal = vec3(0.0, 0.0, 1.0);
            }

            // Ambient
            vec3 ambient = 0.25 * color;

            // Diffuse
            vec3 lightDir = normalize(TangentLightPos - TangentFragPos);
            float diff = max(dot(normal, lightDir), 0.0);
            vec3 diffuse = diff * color;

            // Specular
            vec3 viewDir = normalize(TangentViewPos - TangentFragPos);
            vec3 halfVector = normalize(lightDir + viewDir);
            float spec = pow(max(dot(normal, halfVector), 0.0), 32.0);
            vec3 specular = vec3(0.5) * spec;

            FragColor = vec4(ambient + diffuse + specular, 1.0);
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

    # Build Cube Geometry (Pos, Normal, Tex, Tangent)
    # 6 faces * 2 triangles * 3 verts * (3+3+2+3 = 11 floats)
    set cubeVerts [list \
        -1.0 -1.0  1.0   0.0  0.0  1.0   0.0 0.0   1.0  0.0  0.0 \
         1.0 -1.0  1.0   0.0  0.0  1.0   1.0 0.0   1.0  0.0  0.0 \
         1.0  1.0  1.0   0.0  0.0  1.0   1.0 1.0   1.0  0.0  0.0 \
        -1.0 -1.0  1.0   0.0  0.0  1.0   0.0 0.0   1.0  0.0  0.0 \
         1.0  1.0  1.0   0.0  0.0  1.0   1.0 1.0   1.0  0.0  0.0 \
        -1.0  1.0  1.0   0.0  0.0  1.0   0.0 1.0   1.0  0.0  0.0 \
        -1.0 -1.0 -1.0   0.0  0.0 -1.0   1.0 0.0  -1.0  0.0  0.0 \
        -1.0  1.0 -1.0   0.0  0.0 -1.0   1.0 1.0  -1.0  0.0  0.0 \
         1.0  1.0 -1.0   0.0  0.0 -1.0   0.0 1.0  -1.0  0.0  0.0 \
        -1.0 -1.0 -1.0   0.0  0.0 -1.0   1.0 0.0  -1.0  0.0  0.0 \
         1.0  1.0 -1.0   0.0  0.0 -1.0   0.0 1.0  -1.0  0.0  0.0 \
         1.0 -1.0 -1.0   0.0  0.0 -1.0   0.0 0.0  -1.0  0.0  0.0 \
        -1.0  1.0 -1.0   0.0  1.0  0.0   0.0 1.0   1.0  0.0  0.0 \
        -1.0  1.0  1.0   0.0  1.0  0.0   0.0 0.0   1.0  0.0  0.0 \
         1.0  1.0  1.0   0.0  1.0  0.0   1.0 0.0   1.0  0.0  0.0 \
        -1.0  1.0 -1.0   0.0  1.0  0.0   0.0 1.0   1.0  0.0  0.0 \
         1.0  1.0  1.0   0.0  1.0  0.0   1.0 0.0   1.0  0.0  0.0 \
         1.0  1.0 -1.0   0.0  1.0  0.0   1.0 1.0   1.0  0.0  0.0 \
        -1.0 -1.0 -1.0   0.0 -1.0  0.0   1.0 1.0   1.0  0.0  0.0 \
         1.0 -1.0 -1.0   0.0 -1.0  0.0   0.0 1.0   1.0  0.0  0.0 \
         1.0 -1.0  1.0   0.0 -1.0  0.0   0.0 0.0   1.0  0.0  0.0 \
        -1.0 -1.0 -1.0   0.0 -1.0  0.0   1.0 1.0   1.0  0.0  0.0 \
         1.0 -1.0  1.0   0.0 -1.0  0.0   0.0 0.0   1.0  0.0  0.0 \
        -1.0 -1.0  1.0   0.0 -1.0  0.0   1.0 0.0   1.0  0.0  0.0 \
         1.0 -1.0 -1.0   1.0  0.0  0.0   1.0 0.0   0.0  0.0 -1.0 \
         1.0  1.0 -1.0   1.0  0.0  0.0   1.0 1.0   0.0  0.0 -1.0 \
         1.0  1.0  1.0   1.0  0.0  0.0   0.0 1.0   0.0  0.0 -1.0 \
         1.0 -1.0 -1.0   1.0  0.0  0.0   1.0 0.0   0.0  0.0 -1.0 \
         1.0  1.0  1.0   1.0  0.0  0.0   0.0 1.0   0.0  0.0 -1.0 \
         1.0 -1.0  1.0   1.0  0.0  0.0   0.0 0.0   0.0  0.0 -1.0 \
        -1.0 -1.0 -1.0  -1.0  0.0  0.0   0.0 0.0   0.0  0.0  1.0 \
        -1.0 -1.0  1.0  -1.0  0.0  0.0   1.0 0.0   0.0  0.0  1.0 \
        -1.0  1.0  1.0  -1.0  0.0  0.0   1.0 1.0   0.0  0.0  1.0 \
        -1.0 -1.0 -1.0  -1.0  0.0  0.0   0.0 0.0   0.0  0.0  1.0 \
        -1.0  1.0  1.0  -1.0  0.0  0.0   1.0 1.0   0.0  0.0  1.0 \
        -1.0  1.0 -1.0  -1.0  0.0  0.0   0.0 1.0   0.0  0.0  1.0 \
    ]

    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::CubeVAO [gcl::peek $vaoPtr 0 int]
    set ::CubeVBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::CubeVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::CubeVBO

    set dataPtr [gcl::carray::float $cubeVerts]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $cubeVerts] * 4}] $dataPtr 0x88E4 ;# GL_STATIC_DRAW
    gcl::carray::free $dataPtr

    set stride 44 ;# 11 floats * 4 bytes
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0   ;# pos
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 $stride 12  ;# normal
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 $stride 24  ;# tex
    gcl::glEnableVertexAttribArray 2
    gcl::glVertexAttribPointer 3 3 $::GL_FLOAT 0 $stride 32  ;# tangent
    gcl::glEnableVertexAttribArray 3

    gcl::glBindVertexArray 0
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
    if {![info exists ::CubeVAO] || ![info exists ::projection_matrix]} return

    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    gtk_ffi::call glClearColor void float 0.0 float 0.0 float 0.0 float 1.0
    gtk_ffi::call glClear void uint 0x4100 ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT

    gtk_ffi::call glEnable void uint 0x0B71 ;# GL_DEPTH_TEST

    gcl::glUseProgram $::prog
    gcl::glBindVertexArray $::CubeVAO

    # Projection
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set projPtr [graphene3d::to_float $::projection_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr

    # Modelview: Translate Z, Rotate X, Rotate Y
    set tmat [graphene3d::translate 0.0 0.0 $::zpos]
    set rx   [graphene3d::rotate $::xrot 1.0 0.0 0.0]
    set ry   [graphene3d::rotate $::yrot 0.0 1.0 0.0]

    set m1   [graphene3d::multiply $rx $tmat]
    set mv   [graphene3d::multiply $ry $m1]

    set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set mvPtr [graphene3d::to_float $mv]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
    gcl::free $mvPtr

    graphene3d::free_matrix $tmat
    graphene3d::free_matrix $rx
    graphene3d::free_matrix $ry
    graphene3d::free_matrix $m1
    graphene3d::free_matrix $mv

    # Uniforms: Light & View positions
    set lpLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "lightPos"]
    gtk_ffi::call glUniform3f void int $lpLoc float 0.0 float 0.0 float 2.0

    set vpLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "viewPos"]
    gtk_ffi::call glUniform3f void int $vpLoc float 0.0 float 0.0 float 0.0

    # Toggle Uniforms
    set ubLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "useBump"]
    gtk_ffi::call glUniform1i void int $ubLoc int $::useBump

    set ulLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "useLight"]
    gtk_ffi::call glUniform1i void int $ulLoc int $::useLight

    # Bind Texture Unit 0 (Base Map)
    set baseLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "baseMap"]
    gtk_ffi::call glUniform1i void int $baseLoc int 0
    gcl::glActiveTexture 0x84C0 ;# GL_TEXTURE0
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::texBase

    # Bind Texture Unit 1 (Bump Map)
    set bumpLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "bumpMap"]
    gtk_ffi::call glUniform1i void int $bumpLoc int 1
    gcl::glActiveTexture 0x84C1 ;# GL_TEXTURE1
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::texBump

    # Draw Cube
    gcl::glDrawArrays $::GL_TRIANGLES 0 36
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
    set bumpStr  [expr {$::useBump ? "ON" : "OFF"}]
    set lightStr [expr {$::useLight ? "ON" : "OFF"}]
    if {[info commands .lbl] ne ""} {
        .lbl configure -label "Bump Map: $bumpStr | Light: $lightStr | Zoom: [format "%.1f" $::zpos]"
    }
}

proc toggle_bump {} {
    set ::useBump [expr {!$::useBump}]
    update_status
}

proc toggle_light {} {
    set ::useLight [expr {!$::useLight}]
    update_status
}

proc _key_handler {ctrl keyval keycode state} {
    switch $keyval {
        98 - 66  { toggle_bump }                                      ;# 'b' / 'B'
        108 - 76 { toggle_light }                                     ;# 'l' / 'L'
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
    -title "NeHe Lesson 22 - Bump Mapping & Specular Highlights (Gtk4Tcl)" \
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

set btnBump [gcl::button -label "Toggle Bump Map (B)"]
$btnBump signal_connect "clicked" {} { toggle_bump }

set btnLight [gcl::button -label "Toggle Lighting (L)"]
$btnLight signal_connect "clicked" {} { toggle_light }

set lbl [gcl::label -label ""]
rename $lbl .lbl

$ctrlBox add $btnBump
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
