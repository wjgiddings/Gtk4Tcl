#!/usr/bin/env tclsh
# NeHe Lesson 32: Picking, Target Shooting Game & Alpha Blending
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# ---------------------------------------------------------------------------
# Game State Variables
# ---------------------------------------------------------------------------
set ::roll        0.0
set ::level       1
set ::miss        0
set ::kills       0
set ::score       0
set ::game        0  ;# 0 = Playing, 1 = Game Over
set ::mouseX      375
set ::mouseY      290
set ::winWidth    750
set ::winHeight   580
set ::lastTime    [clock milliseconds]
set ::soundEnabled 1

# Object dimensions: BlueFace (0), Bucket (1), Target (2), Coke (3), Vase (4)
array set ::gSizes {
    0,w 1.0  0,h 1.0
    1,w 1.0  1,h 1.0
    2,w 1.0  2,h 1.0
    3,w 0.5  3,h 1.0
    4,w 0.75 4,h 1.5
}

# Texture names (10 files)
set ::texFiles {
    0 "BlueFace.tga"
    1 "Bucket.tga"
    2 "Target.tga"
    3 "Coke.tga"
    4 "Vase.tga"
    5 "Explode.tga"
    6 "Ground.tga"
    7 "Sky.tga"
    8 "Crosshair.tga"
    9 "Font.tga"
}

# Helper: Random integer in range [0, max]
proc rand_int {max} {
    if {$max <= 0} { return 0 }
    return [expr {int(rand() * ($max + 1))}]
}

# ---------------------------------------------------------------------------
# Object Initialization & Management
# ---------------------------------------------------------------------------
proc init_object {num} {
    set lvl $::level

    set ::gObjects($num,rot)   1
    set ::gObjects($num,spin)  0.0
    set ::gObjects($num,frame) 0
    set ::gObjects($num,hit)   0
    set ::gObjects($num,texid) [rand_int 4]

    set dist [expr {-double([rand_int 4000]) / 100.0}]
    set ::gObjects($num,distance) $dist

    set ::gObjects($num,y)   [expr {-1.5 + double([rand_int 450]) / 100.0}]
    set ::gObjects($num,x)   [expr {(($dist - 15.0) / 2.0) - (5 * $lvl) - double([rand_int [expr {5 * $lvl}]])}]
    set ::gObjects($num,dir) [rand_int 1]

    if {$::gObjects($num,dir) == 0} {
        set ::gObjects($num,rot) 2
        set ::gObjects($num,x) [expr {-$::gObjects($num,x)}]
    }

    if {$::gObjects($num,texid) == 0} {
        # Blue Face rolls on ground
        set ::gObjects($num,y) -2.0
    }

    if {$::gObjects($num,texid) == 1} {
        # Bucket drops from sky
        set ::gObjects($num,dir) 3
        set range [expr {max(1, int(abs($dist) + 10.0))}]
        set ::gObjects($num,x) [expr {double([rand_int $range]) + (($dist - 10.0) / 2.0)}]
        set ::gObjects($num,y) 4.5
    }

    if {$::gObjects($num,texid) == 2} {
        # Target rises from ground
        set ::gObjects($num,dir) 2
        set range [expr {max(1, int(abs($dist) + 10.0))}]
        set ::gObjects($num,x) [expr {double([rand_int $range]) + (($dist - 10.0) / 2.0)}]
        set ::gObjects($num,y) [expr {-3.0 - double([rand_int [expr {5 * $lvl}]])}]
    }
}

proc reset_game {} {
    set ::roll     0.0
    set ::level    1
    set ::miss     0
    set ::kills    0
    set ::score    0
    set ::game     0
    set ::lastTime 0

    for {set i 0} {$i < 30} {incr i} {
        init_object $i
    }
    update_status
    if {[info commands .gla] ne ""} { .gla queue_render }
}

# ---------------------------------------------------------------------------
# Update Game Animation
# ---------------------------------------------------------------------------
proc update_game {dt} {
    set ms [expr {$dt * 1000.0}]

    set ::roll [expr {$::roll - $ms * 0.00005}]

    for {set i 0} {$i < $::level} {incr i} {
        if {$i >= 30} break

        # Spin rotation
        if {$::gObjects($i,rot) == 1} {
            set ::gObjects($i,spin) [expr {$::gObjects($i,spin) - 0.2 * ($i + $ms)}]
        }
        if {$::gObjects($i,rot) == 2} {
            set ::gObjects($i,spin) [expr {$::gObjects($i,spin) + 0.2 * ($i + $ms)}]
        }

        # Translation movement
        if {$::gObjects($i,dir) == 1} { set ::gObjects($i,x) [expr {$::gObjects($i,x) + 0.012 * $ms}] }
        if {$::gObjects($i,dir) == 0} { set ::gObjects($i,x) [expr {$::gObjects($i,x) - 0.012 * $ms}] }
        if {$::gObjects($i,dir) == 2} { set ::gObjects($i,y) [expr {$::gObjects($i,y) + 0.012 * $ms}] }
        if {$::gObjects($i,dir) == 3} { set ::gObjects($i,y) [expr {$::gObjects($i,y) - 0.0025 * $ms}] }

        set dist $::gObjects($i,distance)

        # Out of bounds checks
        if {$::gObjects($i,x) < ($dist - 15.0) / 2.0 && $::gObjects($i,dir) == 0 && !$::gObjects($i,hit)} {
            incr ::miss
            set ::gObjects($i,hit) 1
        }
        if {$::gObjects($i,x) > -($dist - 15.0) / 2.0 && $::gObjects($i,dir) == 1 && !$::gObjects($i,hit)} {
            incr ::miss
            set ::gObjects($i,hit) 1
        }
        if {$::gObjects($i,y) < -2.0 && $::gObjects($i,dir) == 3 && !$::gObjects($i,hit)} {
            incr ::miss
            set ::gObjects($i,hit) 1
        }
        if {$::gObjects($i,y) > 4.5 && $::gObjects($i,dir) == 2} {
            set ::gObjects($i,dir) 3
        }
    }

    if {$::miss > 9} {
        set ::miss 10
        set ::game 1
    }
    update_status
}

proc play_sound {} {
	puts [info level 0]
	
	
    if {!$::soundEnabled || ![info exists ::sndFile] || ![file exists $::sndFile]} return

    foreach player {pw-play paplay aplay play} {
        set bin [auto_execok $player]
        if {$bin ne ""} {
            if {$player eq "aplay" || $player eq "play"} {
                catch { exec $bin -q $::sndFile & }
            } else {
                catch { exec $bin $::sndFile & }
            }
            return
        }
    }
}

# ---------------------------------------------------------------------------
# Selection / 3D Picking Logic
# ---------------------------------------------------------------------------
proc perform_selection {x y} {
	puts [info level 0]
    # Play gunshot sound effect on every click
    play_sound

    if {$::game} return

    set W $::winWidth
    set H $::winHeight
    if {$W <= 0 || $H <= 0} return

    # Mouse Normalized Device Coordinates [-1, 1]
    set x_ndc [expr {(2.0 * double($x) / double($W)) - 1.0}]
    set y_ndc [expr {1.0 - (2.0 * double($y) / double($H))}]

    set aspect [expr {double($W) / double($H)}]
    set tanHalfFov 0.41421356 ;# tan(22.5 deg) for 45 deg FOV

    set bestIdx -1
    set minDepth 1e9

    for {set i 0} {$i < $::level} {incr i} {
        if {$i >= 30} break
        if {$::gObjects($i,hit)} continue

        set objDist $::gObjects($i,distance)
        set D [expr {10.0 - $objDist}] ;# Distance from camera at Z = -10

        # Unproject mouse NDC to object depth plane in camera space
        set mx_cam [expr {$x_ndc * $D * $tanHalfFov * $aspect}]
        set my_cam [expr {$y_ndc * $D * $tanHalfFov}]

        set objX $::gObjects($i,x)
        set objY $::gObjects($i,y)
        set texid $::gObjects($i,texid)
        set hw $::gSizes($texid,w)
        set hh $::gSizes($texid,h)

        # Check ray-quad bounding box intersection
        if {abs($mx_cam - $objX) <= $hw && abs($my_cam - $objY) <= $hh} {
            if {$D < $minDepth} {
                set minDepth $D
                set bestIdx $i
            }
        }
    }

    if {$bestIdx != -1} {
        set ::gObjects($bestIdx,hit) 1
        incr ::score
        incr ::kills
        if {$::kills > ($::level * 5)} {
            set ::kills 0
            set ::miss  0
            incr ::level
            if {$::level > 30} { set ::level 30 }
        }
        update_status
    }
}

# ---------------------------------------------------------------------------
# OpenGL Shaders & Setup
# ---------------------------------------------------------------------------
proc compile_shader {type src prefix} {
    set sh [gcl::glCreateShader $type]
    gcl::glShaderSource $sh "$prefix$src"
    gcl::glCompileShader $sh
    set okPtr  [gcl::malloc 4]
    set logPtr [gcl::malloc 1024]
    gcl::glGetShaderiv $sh 0x8B81 $okPtr
    if {[gcl::peek $okPtr 0 int] == 0} {
        gcl::glGetShaderInfoLog $sh 1024 0 $logPtr
        puts "Shader error: [gtk_ffi::call g_strdup string pointer $logPtr]"
    }
    gcl::free $okPtr; gcl::free $logPtr
    return $sh
}

proc send_matrix_uniform {loc mat} {
    if {$loc == -1} return
    set ptr [graphene3d::to_float $mat]
    gtk_ffi::call glUniformMatrix4fv void int $loc int 1 uint 0 pointer $ptr
    gcl::free $ptr
}

proc on_realize {area} {
    set ptr [gcl::get_ptr $area]
    .gla make_current

    set version [gcl::glGetString 0x1F02]
    set ::glsl_prefix [expr {[string match "*ES*" $version] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Search and Load Texture Files
    set dataDirs [list \
        [file normalize [file join [file dirname [info script]] Data]] \
        [file normalize [file join /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos/tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson32/Data]] \
    ]
    
    foreach {idx fname} $::texFiles {
        set found ""
        foreach dir $dataDirs {
            set candidate [file join $dir $fname]
            if {[file exists $candidate]} {
                set found $candidate
                break
            }
        }
        if {$found eq ""} {
            error "Texture file $fname not found!"
        }
        set ::texID($idx) [texture3d::load_texture $found linear 1]
    }

    # Locate Sound File
    foreach dir $dataDirs {
        set candidate [file join $dir "Shot.wav"]
        if {[file exists $candidate]} {
            set ::sndFile $candidate
            break
        }
    }

    # Shader Source
    set vsrc {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec2 aTexCoord;

        uniform mat4 projection;
        uniform mat4 modelview;
        uniform vec2 uvOffset;
        uniform vec2 uvScale;

        out vec2 TexCoord;

        void main() {
            TexCoord = aTexCoord * uvScale + uvOffset;
            gl_Position = projection * modelview * vec4(aPos, 1.0);
        }
    }

    set fsrc {
        in vec2 TexCoord;
        out vec4 FragColor;

        uniform sampler2D ourTexture;
        uniform vec4 colorTint;
        uniform int is2D;

        void main() {
            vec4 texColor = texture(ourTexture, TexCoord);
            if (is2D == 1) {
                float alpha = max(texColor.a, max(texColor.r, max(texColor.g, texColor.b)));
                if (alpha < 0.15) discard;
                FragColor = vec4(colorTint.rgb, alpha * colorTint.a);
            } else {
                float alpha = texColor.a;
                if (alpha < 0.15) discard;
                FragColor = texColor * colorTint;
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

    set ::loc_proj  [gcl::glGetUniformLocation $::prog "projection"]
    set ::loc_mv    [gcl::glGetUniformLocation $::prog "modelview"]
    set ::loc_off   [gcl::glGetUniformLocation $::prog "uvOffset"]
    set ::loc_scale [gcl::glGetUniformLocation $::prog "uvScale"]
    set ::loc_tint  [gcl::glGetUniformLocation $::prog "colorTint"]
    set ::loc_tex   [gcl::glGetUniformLocation $::prog "ourTexture"]
    set ::loc_is2D  [gcl::glGetUniformLocation $::prog "is2D"]

    # Unit Quad VAO / VBO: [-1, 1] x [-1, 1] with UVs [0, 1] x [0, 1]
    set quadVerts {
        -1.0 -1.0 0.0   0.0 1.0
         1.0 -1.0 0.0   1.0 1.0
         1.0  1.0 0.0   1.0 0.0

        -1.0 -1.0 0.0   0.0 1.0
         1.0  1.0 0.0   1.0 0.0
        -1.0  1.0 0.0   0.0 0.0
    }

    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::VAO_Quad [gcl::peek $vaoPtr 0 int]
    set ::VBO_Quad [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::VAO_Quad
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO_Quad
    set ptr [gcl::carray::float $quadVerts]
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $quadVerts] * 4}] $ptr 0x88E4
    gcl::carray::free $ptr

    set stride 20 ;# 5 floats * 4 bytes
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0   ;# pos
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 2 $::GL_FLOAT 0 $stride 12  ;# tex
    gcl::glEnableVertexAttribArray 1

    gcl::glBindVertexArray 0

    reset_game
}

proc on_resize {area width height} {
    set ptr [gcl::get_ptr $area]
    .gla make_current
    gcl::glViewport 0 0 $width $height

    set ::winWidth  $width
    set ::winHeight $height

    set aspect [expr {double($width) / double($height > 0 ? $height : 1)}]
    if {[info exists ::projMat]}  { graphene3d::free_matrix $::projMat }
    if {[info exists ::orthoMat]} { graphene3d::free_matrix $::orthoMat }

    set ::projMat  [graphene3d::perspective 45.0 $aspect 0.1 100.0]
    set ::orthoMat [graphene3d::ortho 0.0 [expr {double($width)}] 0.0 [expr {double($height)}] -1.0 1.0]
}

# Helper to draw a single textured quad with shader parameters
proc draw_quad {texId mProj mMv {uOffX 0.0} {uOffY 0.0} {uScaleX 1.0} {uScaleY 1.0} {r 1.0} {g 1.0} {b 1.0} {a 1.0} {is2D 0}} {
    gcl::glUseProgram $::prog

    send_matrix_uniform $::loc_proj $mProj
    send_matrix_uniform $::loc_mv   $mMv

    if {$::loc_off != -1}   { gcl::glUniform2f $::loc_off $uOffX $uOffY }
    if {$::loc_scale != -1} { gcl::glUniform2f $::loc_scale $uScaleX $uScaleY }
    if {$::loc_tint != -1}  { gcl::glUniform4f $::loc_tint $r $g $b $a }
    if {$::loc_is2D != -1}  { gcl::glUniform1i $::loc_is2D $is2D }

    if {$::loc_tex != -1}   { gcl::glUniform1i $::loc_tex 0 }
    gcl::glActiveTexture 0x84C0
    gcl::glBindTexture 0x0DE1 $texId

    gcl::glBindVertexArray $::VAO_Quad
    gcl::glDrawArrays 0x0004 0 6 ;# GL_TRIANGLES
}

# Helper to draw text using Font.tga bitmap atlas
proc draw_text {x y str} {
    set len [string length $str]
    set charW 16.0
    set charH 16.0

    for {set i 0} {$i < $len} {incr i} {
        set ch [string index $str $i]
        scan $ch %c ascii
        set idx [expr {$ascii - 32}]
        if {$idx < 0 || $idx > 94} { set idx 0 }

        set cx [expr {double($idx % 16) / 16.0}]
        set cy [expr {double($idx / 16) / 8.0}]

        set uOffX $cx
        set uOffY $cy
        set uScaleX 0.0625
        set uScaleY 0.125

        set posX [expr {double($x) + $i * $charW + ($charW / 2.0)}]
        set posY [expr {double($y) + ($charH / 2.0)}]

        set mTrans [graphene3d::translate $posX $posY 0.0]
        set mScale [graphene3d::scale [expr {$charW / 2.0}] [expr {$charH / 2.0}] 1.0]
        # Transform V = T * S * V
        set mMv [graphene3d::multiply $mScale $mTrans]

        draw_quad $::texID(9) $::orthoMat $mMv $uOffX $uOffY $uScaleX $uScaleY 1.0 1.0 1.0 1.0 1

        gcl::free $mTrans; gcl::free $mScale; gcl::free $mMv
    }
}

# ---------------------------------------------------------------------------
# Main Rendering Loop
# ---------------------------------------------------------------------------
proc on_render {area context} {
    if {![info exists ::VAO_Quad] || ![info exists ::projMat]} return

    set ptr [gcl::get_ptr $area]
    .gla make_current

    # Calculate delta time with frame cap
    set cur [clock milliseconds]
    if {![info exists ::lastTime] || $::lastTime == 0} {
        set dt 0.016
    } else {
        set dt [expr {($cur - $::lastTime) / 1000.0}]
        if {$dt > 0.033} { set dt 0.016 }
    }
    set ::lastTime $cur
    update_game $dt

    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear 0x4100 ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT

    gcl::glEnable 0x0BE2 ;# GL_BLEND
    gcl::glBlendFunc 0x0302 0x0303 ;# GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA
    gcl::glDisable 0x0B44 ;# GL_CULL_FACE off
    gcl::glDisable 0x0B71 ;# GL_DEPTH_TEST off for layered alpha quads

    set roll  $::roll
    set roll1 [expr {$roll / 1.5}]

    # 1. DRAW SKY (Two Scrolling Layers filling upper background at Z = -50)
    set mTransSky [graphene3d::translate 0.0 13.5 -50.0]
    set mScaleSky [graphene3d::scale 35.0 16.5 1.0]
    set mMvSky [graphene3d::multiply $mScaleSky $mTransSky]

    # Sky Layer 1 (Static)
    draw_quad $::texID(7) $::projMat $mMvSky 0.0 0.0 1.0 1.0
    # Sky Layer 2 (Static parallax)
    draw_quad $::texID(7) $::projMat $mMvSky 0.5 0.0 1.0 1.0

    gcl::free $mTransSky; gcl::free $mScaleSky; gcl::free $mMvSky

    # 2. DRAW GROUND (Scrolling Plane at Y = -3 filling lower background)
    set mTransGnd [graphene3d::translate 0.0 -3.0 -25.0]
    set mRotGnd   [graphene3d::rotate 90.0 1 0 0]
    set mScaleGnd [graphene3d::scale 35.0 25.0 1.0]
    set mSR       [graphene3d::multiply $mScaleGnd $mRotGnd]
    set mMvGnd    [graphene3d::multiply $mSR $mTransGnd]

    # Ground (Static)
    draw_quad $::texID(6) $::projMat $mMvGnd 0.0 0.0 7.0 4.0

    gcl::free $mTransGnd; gcl::free $mRotGnd; gcl::free $mScaleGnd; gcl::free $mSR; gcl::free $mMvGnd

    # 3. DRAW TARGETS & EXPLOSIONS
    for {set i 0} {$i < $::level} {incr i} {
        if {$i >= 30} break

        set objX    $::gObjects($i,x)
        set objY    $::gObjects($i,y)
        set objDist $::gObjects($i,distance)

        set mTotalTrans [graphene3d::translate $objX $objY [expr {-10.0 + $objDist}]]

        if {$::gObjects($i,hit)} {
            # Explosion Animation (16 tile atlas)
            set frame $::gObjects($i,frame)
            set ex [expr {double(($frame / 4) % 4) / 4.0}]
            set ey [expr {double(($frame / 4) / 4) / 4.0}]

            set uOffX   $ex
            set uOffY   [expr {1.0 - $ey - 0.25}]
            set uScaleX 0.25
            set uScaleY 0.25

            set mExplScale [graphene3d::scale 1.0 1.0 1.0]
            set mMvExpl    [graphene3d::multiply $mExplScale $mTotalTrans]

            draw_quad $::texID(5) $::projMat $mMvExpl $uOffX $uOffY $uScaleX $uScaleY

            gcl::free $mExplScale; gcl::free $mMvExpl

            incr ::gObjects($i,frame)
            if {$::gObjects($i,frame) > 63} {
                init_object $i
            }
        } else {
            # Target Object
            set texid $::gObjects($i,texid)
            set hw $::gSizes($texid,w)
            set hh $::gSizes($texid,h)

            set mRot   [graphene3d::rotate $::gObjects($i,spin) 0 0 1]
            set mScale [graphene3d::scale $hw $hh 1.0]
            set mSR    [graphene3d::multiply $mScale $mRot]
            set mMv    [graphene3d::multiply $mSR $mTotalTrans]

            draw_quad $::texID($texid) $::projMat $mMv

            gcl::free $mRot; gcl::free $mScale; gcl::free $mSR; gcl::free $mMv
        }

        gcl::free $mTotalTrans
    }

    # 4. DRAW CROSSHAIR (2D Ortho Projection)
    set cx $::mouseX
    set cy [expr {$::winHeight - $::mouseY}]
    set mTransCH [graphene3d::translate $cx $cy 0.0]
    set mScaleCH [graphene3d::scale 16.0 16.0 1.0]
    set mMvCH    [graphene3d::multiply $mScaleCH $mTransCH]

    draw_quad $::texID(8) $::orthoMat $mMvCH 0.0 0.0 1.0 1.0 1.0 0.0 0.0 1.0 1

    gcl::free $mTransCH; gcl::free $mScaleCH; gcl::free $mMvCH

    # 5. DRAW HUD TEXT
    draw_text 240 330 "Gtk4Tcl Shooter"
    draw_text 20  540 [format "Level: %d" $::level]
    draw_text 240 540 [format "Score: %d" $::score]

    if {$::game} {
        draw_text 480 540 "GAME OVER"
    } else {
        draw_text 480 540 [format "Morale: %d/10" [expr {10 - $::miss}]]
    }

    gcl::glBindVertexArray 0
}

proc on_tick {} {
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
    return 1
}

# ---------------------------------------------------------------------------
# UI Controls & Event Handlers
# ---------------------------------------------------------------------------
proc update_status {} {
    if {[info commands .lbl] ne ""} {
        set statusText [format "Level: %d | Score: %d | Kills: %d | Morale: %d/10 | Status: %s" \
            $::level $::score $::kills [expr {10 - $::miss}] \
            [expr {$::game ? "GAME OVER (Press Space/R to Restart)" : "PLAYING"}]]
        .lbl configure -label $statusText
    }
}

proc toggle_sound {} {
    set ::soundEnabled [expr {!$::soundEnabled}]
    if {[info commands .btnSnd] ne ""} {
        .btnSnd configure -label [expr {$::soundEnabled ? "Sound: ON" : "Sound: OFF"}]
    }
}

proc show_help {} {
    set msg "NEHE LESSON 32 - TARGET SHOOTING & 3D PICKING GAME\n\n\
• Objective: Shoot active moving targets (Blue Faces, Buckets, Targets, Cokes, Vases) using mouse crosshair aiming.\n\
• Mechanics: Real-time unprojection 3D ray-quad picking and alpha blending with animated explosions.\n\n\
CONTROLS:\n\
• Left Mouse Click: Aim and shoot targets\n\
• Space / R: Restart Game / Reset Score\n\
• S: Toggle Gunshot Sound\n\
• H: Show this Help window\n\
• ESC: Exit Demo"

    gcl::dialog -title "NeHe Lesson 32 - Instructions" -text $msg
}

proc _key_handler {ctrl keyval keycode state} {
    switch $keyval {
        32 - 114 - 82 { reset_game }                       ;# Space / R / r
        115 - 83      { toggle_sound }                     ;# S / s
        104 - 72      { show_help }                        ;# H / h
        65307         { exit }                             ;# ESC
    }
    return 1
}

proc _motion_handler {x y args} {
    set ::mouseX [expr {int($x)}]
    set ::mouseY [expr {int($y)}]
    $::win configure -title "MOTION: $::mouseX, $::mouseY"
}

proc _click_handler {x y} {
    puts [info level 0]
    puts "CLICK HANDLER TRIGGERED: x=$x, y=$y"
    perform_selection [int $x] [int $y]
}

proc int {v} { return [expr {int($v)}] }

# ---------------------------------------------------------------------------
# Window & GTK4 Widget Construction
# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 32 - Target Shooter Game (Gtk4Tcl Core 3.3)" \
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

set btnReset [gcl::button -label "Restart Game (Space)"]
$btnReset signal_connect "clicked" {} { reset_game }

set btnSnd [gcl::button -label "Sound: ON"]
rename $btnSnd .btnSnd
.btnSnd signal_connect "clicked" {} { toggle_sound }

set btnHelp [gcl::button -label "Help (H)"]
$btnHelp signal_connect "clicked" {} { show_help }

set lbl [gcl::label -label ""]
rename $lbl .lbl

$ctrlBox add $btnReset
$ctrlBox add .btnSnd
$ctrlBox add $btnHelp
$ctrlBox add .lbl

$mainBox add $ctrlBox
update_status

$win configure -child $mainBox
$win show

set _wp [gcl::get_ptr $win]
set _gla_ptr [gcl::get_ptr .gla]

$win configure -focusable 1
.gla configure -focusable 1

# We bind the native properties:
$win configure -onKeyPress "_key_handler %W %0 %1 %2"
.gla configure -canTarget 1
.gla configure -onButtonPress "_click_handler %x %y"

# Direct FFI for Motion on Window
set win_ptr [gcl::get_ptr $win]
set gla_ptr [gcl::get_ptr .gla]
set motion_ctrl [gtk_ffi::call gtk_event_controller_motion_new pointer]
gtk_ffi::call gtk_widget_add_controller void pointer $win_ptr pointer $motion_ctrl
proc _motion_ffi_handler {ctrl x y args} {
    set xPtr [gcl::malloc 8]
    set yPtr [gcl::malloc 8]
    gtk_ffi::call gtk_widget_translate_coordinates bool pointer $::win_ptr pointer $::gla_ptr double $x double $y pointer $xPtr pointer $yPtr
    set localX [gcl::peek $xPtr 0 double]
    set localY [gcl::peek $yPtr 0 double]
    gcl::free $xPtr; gcl::free $yPtr
    _motion_handler $localX $localY
}
gtk_ffi::signal_connect $motion_ctrl "motion" {double double} "_motion_ffi_handler"

after 100 [list $win focus]

$win tick "on_tick"

play_sound
