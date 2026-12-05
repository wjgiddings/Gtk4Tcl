#!/usr/bin/env tclsh
# NeHe Lesson 16: OpenGL Fog Effects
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
set ::fogMode 0           ;# 0=Linear, 1=Exp, 2=Exp2
set ::fogNames [list "Linear" "Exp" "Exp2"]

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
    gtk_ffi::call glEnable void uint 0x0B71 ;# GL_DEPTH_TEST

    # Detect GLSL version
    set strPtr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set glver ""
    if {$strPtr != 0} { set glver [gtk_ffi::call g_strdup string pointer $strPtr] }
    set ::glsl_prefix [expr {[string match "*ES*" $glver] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Load 3 texture variants (Nearest, Linear, Mipmap)
    set crateFile [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson16/Data/Crate.bmp]]

    set ::tex(0) [texture3d::load_texture $crateFile nearest 0]
    set ::tex(1) [texture3d::load_texture $crateFile linear  0]
    set ::tex(2) [texture3d::load_texture $crateFile linear  1]

    # Vertex Shader (Computes eye distance for fog calculation)
    set vsrc {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec3 aNormal;
        layout (location = 2) in vec2 aTexCoord;

        uniform mat4 projection;
        uniform mat4 modelview;

        out vec3 Normal;
        out vec2 TexCoord;
        out float EyeDistance;

        void main() {
            vec4 vertPos = modelview * vec4(aPos, 1.0);
            gl_Position  = projection * vertPos;

            Normal      = mat3(modelview) * aNormal;
            TexCoord    = aTexCoord;
            EyeDistance = length(vertPos.xyz);
        }
    }

    # Fragment Shader with 3 Fog Modes (Linear, Exp, Exp2)
    set fsrc {
        in vec3 Normal;
        in vec2 TexCoord;
        in float EyeDistance;

        out vec4 FragColor;

        uniform sampler2D ourTexture;
        uniform int uLighting;
        uniform int uFogMode;         // 0 = Linear, 1 = Exp, 2 = Exp2
        uniform vec4 uFogColor;
        uniform float uFogDensity;
        uniform float uFogStart;
        uniform float uFogEnd;

        void main() {
            vec4 tex = texture(ourTexture, TexCoord);

            // Lighting calculation
            vec3 color = tex.rgb;
            if (uLighting == 1) {
                vec3 norm = normalize(Normal);
                vec3 lightDir = normalize(vec3(0.0, 0.0, 1.0));
                float diff = max(dot(norm, lightDir), 0.4);
                color = color * diff;
            }

            // Fog factor calculation
            float fogFactor = 1.0;
            if (uFogMode == 0) {
                // Linear Fog
                fogFactor = (uFogEnd - EyeDistance) / (uFogEnd - uFogStart);
            } else if (uFogMode == 1) {
                // Exponential Fog
                fogFactor = exp(-uFogDensity * EyeDistance);
            } else if (uFogMode == 2) {
                // Exponential squared Fog
                fogFactor = exp(-pow(uFogDensity * EyeDistance, 2.0));
            }
            fogFactor = clamp(fogFactor, 0.0, 1.0);

            FragColor = mix(uFogColor, vec4(color, tex.a), fogFactor);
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

    # Build Cube Geometry VBO (36 vertices, Stride = 8 floats: pos, norm, tex)
    set cubeVerts [list \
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

    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::cubeVAO [gcl::peek $vaoPtr 0 int]
    set ::cubeVBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::cubeVAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::cubeVBO

    set dataPtr [gcl::carray::float $cubeVerts]
    gcl::glBufferData $::GL_ARRAY_BUFFER \
        [expr {[llength $cubeVerts] * 4}] $dataPtr $::GL_STATIC_DRAW
    gcl::carray::free $dataPtr

    set stride 32 ;# 8 floats * 4 bytes
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 $stride 12
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 $stride 24
    gcl::glEnableVertexAttribArray 2

    gcl::glBindVertexArray 0
}

proc on_render {area context} {
    if {![info exists ::cubeVAO]} return

    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    set winW [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
    set winH [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
    if {$winH <= 0} { set winH 1 }

    gtk_ffi::call glViewport void int 0 int 0 int $winW int $winH
    # Background cleared to NeHe Fog color (grey: 0.5, 0.5, 0.5)
    gtk_ffi::call glClearColor void float 0.5 float 0.5 float 0.5 float 1.0
    gtk_ffi::call glClear void uint 0x4100 ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT

    gcl::glUseProgram $::prog

    # Upload Projection
    set pmat [graphene3d::perspective 45.0 [expr {double($winW)/double($winH)}] 0.1 100.0]
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set projPtr [graphene3d::to_float $pmat]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $projPtr
    gcl::free $projPtr
    graphene3d::free_matrix $pmat

    # Upload Modelview (Translate zpos, rotate X and Y)
    # M = T * Rx * Ry
    set tmat [graphene3d::translate 0.0 0.0 $::zpos]
    set rx   [graphene3d::rotate $::xrot 1.0 0.0 0.0]
    set ry   [graphene3d::rotate $::yrot 0.0 1.0 0.0]

    set m1   [graphene3d::multiply $rx $tmat]
    set mv   [graphene3d::multiply $ry $m1]

    set mvLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set mvPtr [graphene3d::to_float $mv]
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvPtr
    gcl::free $mvPtr

    foreach mat [list $tmat $rx $ry $m1 $mv] {
        graphene3d::free_matrix $mat
    }

    set lightLoc    [gtk_ffi::call glGetUniformLocation int uint $::prog string "uLighting"]
    set fogModeLoc  [gtk_ffi::call glGetUniformLocation int uint $::prog string "uFogMode"]
    set fogColLoc   [gtk_ffi::call glGetUniformLocation int uint $::prog string "uFogColor"]
    set fogDensLoc  [gtk_ffi::call glGetUniformLocation int uint $::prog string "uFogDensity"]
    set fogStartLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "uFogStart"]
    set fogEndLoc   [gtk_ffi::call glGetUniformLocation int uint $::prog string "uFogEnd"]

    gtk_ffi::call glUniform1i void int $lightLoc int $::light
    gtk_ffi::call glUniform1i void int $fogModeLoc int $::fogMode
    gtk_ffi::call glUniform4f void int $fogColLoc float 0.5 float 0.5 float 0.5 float 1.0
    gtk_ffi::call glUniform1f void int $fogDensLoc float 0.35
    gtk_ffi::call glUniform1f void int $fogStartLoc float 1.0
    gtk_ffi::call glUniform1f void int $fogEndLoc float 10.0

    # Bind active texture variant
    gcl::glActiveTexture 0x84C0
    gcl::glBindTexture $::GL_TEXTURE_2D $::tex($::filterIdx)

    # Draw Cube
    gcl::glBindVertexArray $::cubeVAO
    gcl::glDrawArrays $::GL_TRIANGLES 0 36
    gcl::glBindVertexArray 0
}

# ---------------------------------------------------------------------------
# GTK4 Frame Clock Tick Callback (Synchronized 60FPS continuous motion)
# ---------------------------------------------------------------------------
proc on_tick {widget frame_clock} {
    set ::xrot [expr {fmod($::xrot + $::xspeed, 360.0)}]
    set ::yrot [expr {fmod($::yrot + $::yspeed, 360.0)}]
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
    return 1 ;# G_SOURCE_CONTINUE
}

# ---------------------------------------------------------------------------
# Key Handler & Controls
# ---------------------------------------------------------------------------
proc update_status {} {
    set modeName [lindex $::fogNames $::fogMode]
    set filterNames [list "Nearest" "Linear" "Mipmap"]
    set filtName [lindex $filterNames $::filterIdx]
    set lightState [expr {$::light ? "ON" : "OFF"}]
    if {[info commands .lbl] ne ""} {
        .lbl configure -label "Fog: $modeName | Filter: $filtName | Light: $lightState"
    }
}

proc cycle_fog {} {
    set ::fogMode [expr {($::fogMode + 1) % 3}]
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
        103 - 71 { cycle_fog }                         ;# 'g' or 'G': Cycle fog mode
        102 - 70 { cycle_filter }                      ;# 'f' or 'F': Cycle filter
        108 - 76 { toggle_light }                      ;# 'l' or 'L': Toggle light
        65365    { set ::zpos [expr {$::zpos + 0.5}] } ;# PageUp
        65366    { set ::zpos [expr {$::zpos - 0.5}] } ;# PageDown
        65362    { set ::xspeed [expr {$::xspeed - 0.1}] } ;# Up
        65364    { set ::xspeed [expr {$::xspeed + 0.1}] } ;# Down
        65361    { set ::yspeed [expr {$::yspeed - 0.1}] } ;# Left
        65363    { set ::yspeed [expr {$::yspeed + 0.1}] } ;# Right
        65307    { exit }
    }
    return 1
}

# ---------------------------------------------------------------------------
# Main Window setup
# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 16 - OpenGL Fog Effects (Gtk4Tcl)" \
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

# Control Bar
set ctrlBox [gcl::box -orientation 0 -spacing 8]

set btnFog [gcl::button -label "Fog Mode (G)"]
$btnFog signal_connect "clicked" {} { cycle_fog }

set btnFilt [gcl::button -label "Filter (F)"]
$btnFilt signal_connect "clicked" {} { cycle_filter }

set btnLight [gcl::button -label "Light (L)"]
$btnLight signal_connect "clicked" {} { toggle_light }

set lbl [gcl::label -label ""]
rename $lbl .lbl

$ctrlBox add $btnFog
$ctrlBox add $btnFilt
$ctrlBox add $btnLight
$ctrlBox add .lbl

$mainBox add $ctrlBox
update_status

$win configure -child $mainBox
$win show

# Key controller
set _gp [gcl::get_ptr .gla]
set _wp [gcl::get_ptr $win]
gtk_ffi::call gtk_widget_set_focusable void pointer $_gp bool true
set _kc [gtk_ffi::call gtk_event_controller_key_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer $_gp pointer $_kc
gtk_ffi::signal_connect $_kc "key-pressed" {pointer uint uint uint} [list _key_handler]

# Focus & tick animation callback
after 100 [list gtk_ffi::call gtk_widget_grab_focus void pointer $_wp]
gtk_ffi::add_tick_callback $_wp on_tick

gcl::mainLoop
