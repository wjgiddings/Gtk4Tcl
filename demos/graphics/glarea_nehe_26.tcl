#!/usr/bin/env tclsh
# NeHe Lesson 26: Reflections & Stencil Buffers
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# --- State ---
set ::xrot       0.0
set ::yrot       0.0
set ::xrotspeed  0.0
set ::yrotspeed  0.5
set ::zoom      -7.0
set ::height     2.0
set ::camHeight  0.6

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

proc build_sphere {radius slices stacks} {
    set verts {}
    set pi 3.141592653589793
    for {set i 0} {$i < $stacks} {incr i} {
        set lat0 [expr {-$pi/2.0 + $pi * double($i) / $stacks}]
        set lat1 [expr {-$pi/2.0 + $pi * double($i + 1) / $stacks}]

        set y0 [expr {sin($lat0)}]
        set r0 [expr {cos($lat0)}]
        set y1 [expr {sin($lat1)}]
        set r1 [expr {cos($lat1)}]

        set v0 [expr {double($i) / $stacks}]
        set v1 [expr {double($i + 1) / $stacks}]

        for {set j 0} {$j < $slices} {incr j} {
            set lng0 [expr {2.0 * $pi * double($j) / $slices}]
            set lng1 [expr {2.0 * $pi * double($j + 1) / $slices}]

            set x0 [expr {cos($lng0)}]; set z0 [expr {sin($lng0)}]
            set x1 [expr {cos($lng1)}]; set z1 [expr {sin($lng1)}]

            set u0 [expr {double($j) / $slices}]
            set u1 [expr {double($j + 1) / $slices}]

            # p00
            set px00 [expr {$radius * $r0 * $x0}]; set py00 [expr {$radius * $y0}]; set pz00 [expr {$radius * $r0 * $z0}]
            set nx00 [expr {$r0 * $x0}];            set ny00 [expr {$y0}];            set nz00 [expr {$r0 * $z0}]

            # p10
            set px10 [expr {$radius * $r1 * $x0}]; set py10 [expr {$radius * $y1}]; set pz10 [expr {$radius * $r1 * $z0}]
            set nx10 [expr {$r1 * $x0}];            set ny10 [expr {$y1}];            set nz10 [expr {$r1 * $z0}]

            # p01
            set px01 [expr {$radius * $r0 * $x1}]; set py01 [expr {$radius * $y0}]; set pz01 [expr {$radius * $r0 * $z1}]
            set nx01 [expr {$r0 * $x1}];            set ny01 [expr {$y0}];            set nz01 [expr {$r0 * $z1}]

            # p11
            set px11 [expr {$radius * $r1 * $x1}]; set py11 [expr {$radius * $y1}]; set pz11 [expr {$radius * $r1 * $z1}]
            set nx11 [expr {$r1 * $x1}];            set ny11 [expr {$y1}];            set nz11 [expr {$r1 * $z1}]

            # Triangle 1: p00, p10, p11
            lappend verts $px00 $py00 $pz00  $nx00 $ny00 $nz00  $u0 $v0
            lappend verts $px10 $py10 $pz10  $nx10 $ny10 $nz10  $u0 $v1
            lappend verts $px11 $py11 $pz11  $nx11 $ny11 $nz11  $u1 $v1

            # Triangle 2: p00, p11, p01
            lappend verts $px00 $py00 $pz00  $nx00 $ny00 $nz00  $u0 $v0
            lappend verts $px11 $py11 $pz11  $nx11 $ny11 $nz11  $u1 $v1
            lappend verts $px01 $py01 $pz01  $nx01 $ny01 $nz01  $u1 $v0
        }
    }
    return $verts
}

# ---------------------------------------------------------------------------
proc on_realize {area} {
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    # Detect GLSL version
    set strPtr [gtk_ffi::call glGetString pointer uint 0x1F02]
    set version ""
    if {$strPtr != 0} { set version [gtk_ffi::call g_strdup string pointer $strPtr] }
    set ::glsl_prefix [expr {[string match "*ES*" $version] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Load Textures
    set dataDir [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson26/Data]]

    set ::texFloor [texture3d::load_texture [file join $dataDir Envwall.bmp] linear 0]
    set ::texBall  [texture3d::load_texture [file join $dataDir Ball.bmp]    linear 0]
    set ::texEnv   [texture3d::load_texture [file join $dataDir Envroll.bmp] linear 0]

    # Set GL_CLAMP_TO_EDGE (0x812F) to prevent seam wrapping artifacts
    gcl::glBindTexture 0x0DE1 $::texBall
    gcl::glTexParameteri 0x0DE1 0x2802 0x812F
    gcl::glTexParameteri 0x0DE1 0x2803 0x812F
    gcl::glBindTexture 0x0DE1 $::texEnv
    gcl::glTexParameteri 0x0DE1 0x2802 0x812F
    gcl::glTexParameteri 0x0DE1 0x2803 0x812F

    # Shaders
    set vsrc {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec3 aNormal;
        layout (location = 2) in vec2 aTexCoord;

        uniform mat4 projection;
        uniform mat4 modelview;
        uniform mat4 model;

        out vec3 FragPos;
        out vec3 Normal;
        out vec2 TexCoord;
        out float vWorldY;

        void main() {
            vec4 worldPos = modelview * vec4(aPos, 1.0);
            FragPos = worldPos.xyz;
            vWorldY = (model * vec4(aPos, 1.0)).y;

            // Use inverse-transpose of modelview for correct normal transform
            // (handles non-uniform scale like Y-flip for reflections)
            mat3 normMat = transpose(inverse(mat3(modelview)));
            Normal = normalize(normMat * aNormal);
            TexCoord = aTexCoord;

            gl_Position = projection * worldPos;
        }
    }

    set fsrc {
        in vec3 FragPos;
        in vec3 Normal;
        in vec2 TexCoord;
        in float vWorldY;
        out vec4 FragColor;

        uniform sampler2D ourTexture;
        uniform vec4 colorTint;
        uniform vec3 lightPos;
        uniform vec3 lightAmb;
        uniform vec3 lightDif;
        uniform int isSphereMap;
        uniform float clipSign;
        uniform int mirrorY;   // 1 = flip sphere-map Y for reflected ball

        void main() {
            // Clip reflection (clipSign=-1) to fragments above the floor plane in World Space (vWorldY > 0.0)
            if (clipSign < 0.0 && vWorldY > 0.0) {
                discard;
            }

            vec3 norm = normalize(Normal);
            vec3 lightDir = normalize(lightPos - FragPos);
            float diff = max(dot(norm, lightDir), 0.0);
            vec3 lighting = lightAmb + lightDif * diff;

            vec2 tc = TexCoord;
            if (isSphereMap != 0) {
                vec3 u = normalize(FragPos);
                vec3 r = reflect(u, norm);
                float m = 2.0 * sqrt(r.x * r.x + r.y * r.y + (r.z + 1.0) * (r.z + 1.0));
                if (m < 0.0001) m = 0.0001;
                float sy = (mirrorY != 0) ? (r.y / m + 0.5) : (1.0 - (r.y / m + 0.5));
                tc = vec2(r.x / m + 0.5, sy);
            }

            vec4 texColor = texture(ourTexture, tc);
            FragColor = vec4(texColor.rgb * lighting, texColor.a) * colorTint;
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

    # --- VAO / VBO Setup ---
    set ::mIdentity [graphene3d::translate 0.0 0.0 0.0]

    # 1. Floor Quad Mesh (-2..2 X,Z at Y=0, CCW winding order facing up)
    set floorData [list \
        -20.0 0.0  20.0   0.0 1.0 0.0   0.0 4.0 \
         20.0 0.0  20.0   0.0 1.0 0.0   4.0 4.0 \
         20.0 0.0 -20.0   0.0 1.0 0.0   4.0 0.0 \
        -20.0 0.0  20.0   0.0 1.0 0.0   0.0 4.0 \
         20.0 0.0 -20.0   0.0 1.0 0.0   4.0 0.0 \
        -20.0 0.0 -20.0   0.0 1.0 0.0   0.0 0.0 \
    ]

    set vaoPtr [gcl::malloc 8]
    set vboPtr [gcl::malloc 8]
    gcl::glGenVertexArrays 2 $vaoPtr
    gcl::glGenBuffers      2 $vboPtr

    set ::VAO_Floor [gcl::peek $vaoPtr 0 int]
    set ::VBO_Floor [gcl::peek $vboPtr 0 int]
    set ::VAO_Sphere [gcl::peek $vaoPtr 4 int]
    set ::VBO_Sphere [gcl::peek $vboPtr 4 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    # Upload Floor VBO
    set stride 32 ;# 8 floats * 4 bytes
    gcl::glBindVertexArray $::VAO_Floor
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO_Floor
    set dataPtr [gcl::carray::float $floorData]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $floorData] * 4}] $dataPtr 0x88E4
    gcl::carray::free $dataPtr

    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0   ;# pos
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 $stride 12  ;# norm
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 $stride 24  ;# tex
    gcl::glEnableVertexAttribArray 2

    # Upload Sphere VBO
    set sphereData [build_sphere 0.35 32 16]
    set ::sphereVertCount [expr {[llength $sphereData] / 8}]

    gcl::glBindVertexArray $::VAO_Sphere
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO_Sphere
    set dataPtr [gcl::carray::float $sphereData]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $sphereData] * 4}] $dataPtr 0x88E4
    gcl::carray::free $dataPtr

    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0   ;# pos
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 $stride 12  ;# norm
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 $stride 24  ;# tex
    gcl::glEnableVertexAttribArray 2

    gcl::glBindVertexArray 0
}

proc on_resize {area width height} {
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    gtk_ffi::call glViewport void int 0 int 0 int $width int $height

    set aspect [expr {double($width) / double($height > 0 ? $height : 1)}]
    set ::projMat [graphene3d::perspective 45.0 $aspect 0.1 100.0]
}

# ---------------------------------------------------------------------------
proc draw_ball {clipVal mirrorY} {
    set clipLoc   [gtk_ffi::call glGetUniformLocation int uint $::prog string "clipSign"]
    set tintLoc   [gtk_ffi::call glGetUniformLocation int uint $::prog string "colorTint"]
    set mapLoc    [gtk_ffi::call glGetUniformLocation int uint $::prog string "isSphereMap"]
    set texLoc    [gtk_ffi::call glGetUniformLocation int uint $::prog string "ourTexture"]
    set mirrorLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "mirrorY"]
    set posLoc    [gtk_ffi::call glGetUniformLocation int uint $::prog string "lightPos"]

    gtk_ffi::call glUniform1f void int $clipLoc float $clipVal
    gtk_ffi::call glUniform1i void int $mirrorLoc int $mirrorY

    if {$mirrorY != 0} {
        gtk_ffi::call glUniform3f void int $posLoc float 4.0 float -4.0 float 6.0
    } else {
        gtk_ffi::call glUniform3f void int $posLoc float 4.0 float 4.0 float 6.0
    }

    gcl::glBindVertexArray $::VAO_Sphere

    # Pass 1: Base Beach Ball Texture
    gtk_ffi::call glUniform1i void int $mapLoc int 0
    gtk_ffi::call glUniform4f void int $tintLoc float 1.0 float 1.0 float 1.0 float 1.0
    gtk_ffi::call glUniform1i void int $texLoc int 0
    gcl::glActiveTexture 0x84C0
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::texBall
    gcl::glDrawArrays 0x0004 0 $::sphereVertCount ;# GL_TRIANGLES

    # Pass 2: Glossy Reflection Overlay
    gtk_ffi::call glEnable void uint 0x0BE2 ;# GL_BLEND
    gtk_ffi::call glBlendFunc void uint 0x0302 uint 0x0001 ;# GL_SRC_ALPHA, GL_ONE
    gtk_ffi::call glUniform1i void int $mapLoc int 1
    gtk_ffi::call glUniform4f void int $tintLoc float 1.0 float 1.0 float 1.0 float 0.4
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::texEnv
    gcl::glDrawArrays 0x0004 0 $::sphereVertCount ;# GL_TRIANGLES
    gtk_ffi::call glDisable void uint 0x0BE2
}

proc draw_floor {r g b a} {
    set clipLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "clipSign"]
    set tintLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "colorTint"]
    set mapLoc  [gtk_ffi::call glGetUniformLocation int uint $::prog string "isSphereMap"]
    set texLoc  [gtk_ffi::call glGetUniformLocation int uint $::prog string "ourTexture"]

    gtk_ffi::call glUniform1f void int $clipLoc float 0.0
    gtk_ffi::call glUniform1i void int $mapLoc int 0
    gtk_ffi::call glUniform4f void int $tintLoc float $r float $g float $b float $a
    gtk_ffi::call glUniform1i void int $texLoc int 0
    gcl::glActiveTexture 0x84C0
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::texFloor

    gcl::glBindVertexArray $::VAO_Floor
    gcl::glDrawArrays 0x0004 0 6 ;# GL_TRIANGLES
}

# ---------------------------------------------------------------------------
proc on_render {area context} {
    if {![info exists ::VAO_Floor] || ![info exists ::projMat]} return

    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    # Update rotations
    set ::xrot [expr {fmod($::xrot + $::xrotspeed, 360.0)}]
    set ::yrot [expr {fmod($::yrot + $::yrotspeed, 360.0)}]

    # Ensure stencil writing is enabled for clear
    gtk_ffi::call glStencilMask void uint 0xFF
    gtk_ffi::call glClearColor void float 0.05 float 0.05 float 0.1 float 1.0
    gtk_ffi::call glClearStencil void int 0
    gtk_ffi::call glClear void uint 0x4500 ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT | GL_STENCIL_BUFFER_BIT

    gcl::glUseProgram $::prog

    # Set Shader Uniforms
    set projLoc  [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set mvLoc    [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    set modelLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "model"]
    set ambLoc   [gtk_ffi::call glGetUniformLocation int uint $::prog string "lightAmb"]
    set difLoc   [gtk_ffi::call glGetUniformLocation int uint $::prog string "lightDif"]
    set posLoc   [gtk_ffi::call glGetUniformLocation int uint $::prog string "lightPos"]

    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $::projMat
    gtk_ffi::call glUniform3f void int $ambLoc float 0.7 float 0.7 float 0.7
    gtk_ffi::call glUniform3f void int $difLoc float 1.0 float 1.0 float 1.0
    gtk_ffi::call glUniform3f void int $posLoc float 4.0 float 4.0 float 6.0

    # Camera POV: height above floor = ::camHeight, pitched down looking at origin (0, 0, 0)
    set pitchDeg [expr {atan2($::camHeight, abs($::zoom)) * 180.0 / 3.141592653589793}]
    set mTrans [graphene3d::translate 0.0 [expr {-$::camHeight}] $::zoom]
    set mPitch [graphene3d::rotate $pitchDeg 1 0 0]
    set mCam   [graphene3d::multiply $mTrans $mPitch]
    gcl::free $mTrans; gcl::free $mPitch

    gtk_ffi::call glEnable void uint 0x0B71  ;# GL_DEPTH_TEST
    gtk_ffi::call glDepthMask void bool true
    gtk_ffi::call glColorMask void bool true bool true bool true bool true
    gtk_ffi::call glDisable void uint 0x0B90 ;# GL_STENCIL_TEST off
    gtk_ffi::call glDisable void uint 0x0B44 ;# GL_CULL_FACE off

    # --- PASS 1: STENCIL WRITE - mark where floor is ---
    gtk_ffi::call glEnable void uint 0x0B90   ;# GL_STENCIL_TEST
    gtk_ffi::call glColorMask void bool false bool false bool false bool false
    gtk_ffi::call glDepthMask void bool false
    gtk_ffi::call glStencilMask void uint 0xFF
    gtk_ffi::call glStencilFunc void uint 0x0207 int 1 uint 0xFF ;# GL_ALWAYS ref=1
    gtk_ffi::call glStencilOp void uint 0x1E00 uint 0x1E00 uint 0x1E02 ;# REPLACE on pass

    gtk_ffi::call glUniformMatrix4fv void int $modelLoc int 1 uint 0 pointer $::mIdentity
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mCam
    draw_floor 1.0 1.0 1.0 1.0

    # --- PASS 2: REFLECTED BALL (inside stencil only, depth test OFF) ---
    gtk_ffi::call glColorMask void bool true bool true bool true bool true
    gtk_ffi::call glDepthMask void bool false
    gtk_ffi::call glDisable void uint 0x0B71 ;# GL_DEPTH_TEST off
    gtk_ffi::call glStencilFunc void uint 0x0202 int 1 uint 0xFF ;# GL_EQUAL
    gtk_ffi::call glStencilOp void uint 0x1E00 uint 0x1E00 uint 0x1E00
    gtk_ffi::call glStencilMask void uint 0x00

    # Y-flip (scale 1,-1,1) inverts triangle winding → set GL_CW so front outside surface renders
    gtk_ffi::call glEnable void uint 0x0B44    ;# GL_CULL_FACE on
    gtk_ffi::call glFrontFace void uint 0x0900  ;# GL_CW

    set mPos     [graphene3d::translate 0.0 $::height 0.0]
    set mScale   [graphene3d::scale 1.0 -1.0 1.0]
    set mRotX    [graphene3d::rotate $::xrot 1 0 0]
    set mRotY    [graphene3d::rotate $::yrot 0 1 0]
    set mR       [graphene3d::multiply $mRotX $mRotY]
    set mObj     [graphene3d::multiply $mR $mPos]
    set mObjRefl [graphene3d::multiply $mObj $mScale]
    set mvRefl   [graphene3d::multiply $mObjRefl $mCam]

    gtk_ffi::call glUniformMatrix4fv void int $modelLoc int 1 uint 0 pointer $mObjRefl
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvRefl
    draw_ball -1.0 1

    gtk_ffi::call glFrontFace void uint 0x0901  ;# Restore GL_CCW
    gtk_ffi::call glDisable void uint 0x0B44    ;# GL_CULL_FACE off

    gcl::free $mPos; gcl::free $mScale; gcl::free $mRotX; gcl::free $mRotY
    gcl::free $mR; gcl::free $mObj; gcl::free $mObjRefl; gcl::free $mvRefl

    # --- PASS 3: TRANSLUCENT FLOOR over the reflection ---
    gtk_ffi::call glDepthMask void bool true
    gtk_ffi::call glEnable void uint 0x0B71  ;# GL_DEPTH_TEST on
    gtk_ffi::call glDisable void uint 0x0B90 ;# GL_STENCIL_TEST off
    gtk_ffi::call glEnable void uint 0x0BE2  ;# GL_BLEND
    gtk_ffi::call glBlendFunc void uint 0x0302 uint 0x0303

    gtk_ffi::call glUniformMatrix4fv void int $modelLoc int 1 uint 0 pointer $::mIdentity
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mCam
    draw_floor 0.7 0.9 0.5 0.7
    gtk_ffi::call glDisable void uint 0x0BE2

    # --- PASS 4: REAL BALL ---
    set mPos   [graphene3d::translate 0.0 $::height 0.0]
    set mRotX  [graphene3d::rotate $::xrot 1 0 0]
    set mRotY  [graphene3d::rotate $::yrot 0 1 0]
    set mR     [graphene3d::multiply $mRotX $mRotY]
    set mObj   [graphene3d::multiply $mR $mPos]
    set mvReal [graphene3d::multiply $mObj $mCam]

    gtk_ffi::call glUniformMatrix4fv void int $modelLoc int 1 uint 0 pointer $mObj
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc int 1 uint 0 pointer $mvReal
    draw_ball 0.0 0

    gcl::free $mCam; gcl::free $mPos; gcl::free $mRotX; gcl::free $mRotY; gcl::free $mR; gcl::free $mObj; gcl::free $mvReal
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
        set statusText [format "Cam POV: %.2f | Ball Height: %.2f | Zoom: %.2f | Speed X: %.2f Y: %.2f" \
            $::camHeight $::height $::zoom $::xrotspeed $::yrotspeed]
        .lbl configure -label $statusText
    }
}

proc reset_demo {} {
    set ::xrot 0.0
    set ::yrot 0.0
    set ::xrotspeed 0.0
    set ::yrotspeed 0.5
    set ::zoom -7.0
    set ::height 2.0
    set ::camHeight 0.6
    update_status
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
}

proc show_help {} {
    set msg "NEHE LESSON 26 - REFLECTIONS & STENCIL BUFFERS\n\n\
• Objective: Render real-time planar reflections on a glossy floor using OpenGL Stencil Buffers.\n\
• Multi-Texture Sphere: Beach ball features a base texture layered with view-dependent sphere-mapped environment reflections.\n\n\
CONTROLS:\n\
• W / S: Raise / Lower Camera POV (Pitched towards floor center)\n\
• PageUp / PageDown: Raise / Lower ball height\n\
• Arrow Up / Down: Adjust X-axis rotation speed\n\
• Arrow Left / Right: Adjust Y-axis rotation speed\n\
• D / I: Zoom out / Zoom in\n\
• R: Reset rotation, height, and zoom\n\
• H: Show this Help window\n\
• ESC: Exit Demo"

    gcl::dialog -title "NeHe Lesson 26 - Instructions" -text $msg
}

proc _key_handler {ctrl keyval keycode state} {
    switch $keyval {
        65362 { set ::xrotspeed [expr {$::xrotspeed - 0.08}]; update_status } ;# Up
        65364 { set ::xrotspeed [expr {$::xrotspeed + 0.08}]; update_status } ;# Down
        65361 { set ::yrotspeed [expr {$::yrotspeed - 0.08}]; update_status } ;# Left
        65363 { set ::yrotspeed [expr {$::yrotspeed + 0.08}]; update_status } ;# Right
        65365 { set ::height [expr {$::height + 0.1}]; update_status }         ;# PageUp
        65366 { set ::height [expr {$::height - 0.1}]; update_status }         ;# PageDown
        119 - 87 { set ::camHeight [expr {min(10.0, $::camHeight + 0.3)}]; update_status } ;# W - Cam POV +
        115 - 83 { set ::camHeight [expr {max(0.1, $::camHeight - 0.3)}]; update_status }  ;# S - Cam POV -
        100 - 68 { set ::zoom [expr {$::zoom + 0.2}]; update_status }           ;# D - Zoom out
        105 - 73 { set ::zoom [expr {$::zoom - 0.2}]; update_status }           ;# I - Zoom in
        114 - 82 { reset_demo }                                                ;# R / r - Reset
        104 - 72 { show_help }                                                 ;# H / h - Help
        65307 { exit }                                                         ;# ESC
    }
    return 1
}

# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 26 - Reflections & Stencil Buffers (Gtk4Tcl Core 3.3)" \
    -width 750 -height 560]

set mainBox [gcl::box -orientation 1]

set gla [gcl::glArea \
    -autoRender 1 \
    -onRender  "on_render %W %0" \
    -onRealize "on_realize %W" \
    -onResize  "on_resize %W %1 %2" \
    -vexpand 1 -hexpand 1 \
    -hasDepthBuffer 1 \
    -hasStencilBuffer 1]
rename $gla .gla

set _gp [gcl::get_ptr .gla]
gtk_ffi::call gtk_gl_area_set_has_stencil_buffer void pointer $_gp bool true
gtk_ffi::call gtk_gl_area_set_has_depth_buffer void pointer $_gp bool true
$mainBox add .gla

set ctrlBox [gcl::box -orientation 0 -spacing 8]

set btnCamUp [gcl::button -label "Cam POV +"]
$btnCamUp signal_connect "clicked" {} { set ::camHeight [expr {min(10.0, $::camHeight + 0.4)}]; update_status }

set btnCamDn [gcl::button -label "Cam POV -"]
$btnCamDn signal_connect "clicked" {} { set ::camHeight [expr {max(0.1, $::camHeight - 0.4)}]; update_status }

set btnHUp [gcl::button -label "Height +"]
$btnHUp signal_connect "clicked" {} { set ::height [expr {$::height + 0.2}]; update_status }

set btnHDn [gcl::button -label "Height -"]
$btnHDn signal_connect "clicked" {} { set ::height [expr {$::height - 0.2}]; update_status }

set btnZIn [gcl::button -label "Zoom +"]
$btnZIn signal_connect "clicked" {} { set ::zoom [expr {$::zoom + 0.5}]; update_status }

set btnZOut [gcl::button -label "Zoom -"]
$btnZOut signal_connect "clicked" {} { set ::zoom [expr {$::zoom - 0.5}]; update_status }

set btnReset [gcl::button -label "Reset (R)"]
$btnReset signal_connect "clicked" {} { reset_demo }

set btnHelp [gcl::button -label "Help (H)"]
$btnHelp signal_connect "clicked" {} { show_help }

set lbl [gcl::label -label ""]
rename $lbl .lbl

$ctrlBox add $btnCamUp
$ctrlBox add $btnCamDn
$ctrlBox add $btnHUp
$ctrlBox add $btnHDn
$ctrlBox add $btnZIn
$ctrlBox add $btnZOut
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
gtk_ffi::add_tick_callback $_wp on_tick

gcl::mainLoop
