#!/usr/bin/env tclsh
# NeHe Lesson 25: Morphing 3D Objects
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]

# --- State ---
set ::xrot    0.0
set ::yrot    0.0
set ::zrot    0.0
set ::xspeed  0.5
set ::yspeed  0.5
set ::zspeed  0.0
set ::cx      0.0
set ::cy      0.0
set ::cz    -15.0

set ::step    0
set ::steps 200
set ::morph false

set ::sour 1
set ::dest 1
set ::maxver 486
array set ::gObjects {}

# --- GL Constants ---
set ::GL_POINTS 0
set ::GL_FLOAT 0x1406
set ::GL_ARRAY_BUFFER 0x8892
set ::GL_VERTEX_SHADER 0x8B31
set ::GL_FRAGMENT_SHADER 0x8B30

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

proc readstr { fp } {
    while { 1 } {
        if {[gets $fp line] < 0} break
        set line [string trim $line]
        if {($line eq "") || ([string index $line 0] eq "/")} {
            continue
        } else {
            break
        }
    }
    return $line
}

proc objload {name k} {
    set dataDir [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson25/Data]]
    set fileName [file join $dataDir $name]

    set fp [open $fileName r]
    set header [readstr $fp]
    scan $header "Vertices: %d" ver

    set pts {}
    for {set i 0} {$i < $ver} {incr i} {
        set line [readstr $fp]
        scan $line "%f %f %f" rx ry rz
        lappend pts [list $rx $ry $rz]
    }
    close $fp

    set ::gObjects($k,verts) $ver
    set ::gObjects($k,points) $pts
}

proc calculate {i sour dest} {
    set sourPoint [lindex $::gObjects($sour,points) $i]
    set destPoint [lindex $::gObjects($dest,points) $i]
    set x [expr {([lindex $sourPoint 0] - [lindex $destPoint 0]) / double($::steps)}]
    set y [expr {([lindex $sourPoint 1] - [lindex $destPoint 1]) / double($::steps)}]
    set z [expr {([lindex $sourPoint 2] - [lindex $destPoint 2]) / double($::steps)}]
    return [list $x $y $z]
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

    # Load 3D Meshes
    objload "Sphere.txt" 1
    objload "Torus.txt"  2
    objload "Tube.txt"   3

    # Object 4: Chaos Random Point Cloud
    set pts4 {}
    for {set i 0} {$i < 486} {incr i} {
        set x [expr {(rand() * 14.0) - 7.0}]
        set y [expr {(rand() * 14.0) - 7.0}]
        set z [expr {(rand() * 14.0) - 7.0}]
        lappend pts4 [list $x $y $z]
    }
    set ::gObjects(4,verts) 486
    set ::gObjects(4,points) $pts4

    # Shaders for rendering point particles
    set vsrc {
        layout (location = 0) in vec3 aPos;
        layout (location = 1) in vec4 aColor;

        uniform mat4 projection;
        uniform mat4 modelview;

        out vec4 Color;

        void main() {
            gl_Position = projection * modelview * vec4(aPos, 1.0);
            gl_PointSize = 3.5;
            Color = aColor;
        }
    }

    set fsrc {
        in vec4 Color;
        out vec4 FragColor;

        void main() {
            FragColor = Color;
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

    # VAO / VBO setup
    set vaoPtr [gcl::malloc 4]
    set vboPtr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vaoPtr
    gcl::glGenBuffers      1 $vboPtr
    set ::VAO [gcl::peek $vaoPtr 0 int]
    set ::VBO [gcl::peek $vboPtr 0 int]
    gcl::free $vaoPtr; gcl::free $vboPtr

    gcl::glBindVertexArray $::VAO
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO

    set stride 28 ;# 7 floats * 4 bytes
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 $stride 0   ;# pos
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 4 $::GL_FLOAT 0 $stride 12  ;# color
    gcl::glEnableVertexAttribArray 1
    gcl::glBindVertexArray 0

    gtk_ffi::call glEnable void uint 0x8642 ;# GL_PROGRAM_POINT_SIZE
}

proc on_resize {area width height} {
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    gtk_ffi::call glViewport void int 0 int 0 int $width int $height

    set aspect [expr {double($width) / double($height > 0 ? $height : 1)}]
    set ::projMat [graphene3d::perspective 45.0 $aspect 0.1 100.0]
}

# ---------------------------------------------------------------------------
proc on_render {area context} {
    if {![info exists ::VAO] || ![info exists ::projMat]} return

    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    gtk_ffi::call glClearColor void float 0.0 float 0.0 float 0.0 float 1.0
    gtk_ffi::call glClear void uint 0x4100 ;# GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT

    gtk_ffi::call glEnable void uint 0x8642   ;# GL_PROGRAM_POINT_SIZE
    gtk_ffi::call glEnable void uint 0x0BE2   ;# GL_BLEND
    gtk_ffi::call glBlendFunc void uint 0x0302 uint 0x0001 ;# GL_SRC_ALPHA, GL_ONE (Additive glow)
    gtk_ffi::call glEnable void uint 0x0B71   ;# GL_DEPTH_TEST

    # Update rotations
    set ::xrot [expr {fmod($::xrot + $::xspeed, 360.0)}]
    set ::yrot [expr {fmod($::yrot + $::yspeed, 360.0)}]
    set ::zrot [expr {fmod($::zrot + $::zspeed, 360.0)}]

    # Compute Modelview Matrix: Rotate around object origin first, then translate to (cx, cy, cz)
    set mTrans [graphene3d::translate $::cx $::cy $::cz]
    set mRotX  [graphene3d::rotate $::xrot 1 0 0]
    set mRotY  [graphene3d::rotate $::yrot 0 1 0]
    set mRotZ  [graphene3d::rotate $::zrot 0 0 1]

    set mRotXY [graphene3d::multiply $mRotX $mRotY]
    set mRot   [graphene3d::multiply $mRotXY $mRotZ]
    set mv     [graphene3d::multiply $mRot $mTrans]

    gcl::free $mTrans; gcl::free $mRotX; gcl::free $mRotY; gcl::free $mRotZ
    gcl::free $mRotXY; gcl::free $mRot

    gcl::glUseProgram $::prog
    gcl::glBindVertexArray $::VAO

    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    set mvLoc   [gtk_ffi::call glGetUniformLocation int uint $::prog string "modelview"]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $::projMat
    gtk_ffi::call glUniformMatrix4fv void int $mvLoc   int 1 uint 0 pointer $mv
    gcl::free $mv

    # Calculate morph step vertex positions & colors
    set rawData {}
    set numVerts $::gObjects(1,verts)

    if {$::morph} {
        set t  [expr {double($::step) / double($::steps)}]
        set t2 [expr {double($::step > 1 ? $::step - 1 : 0) / double($::steps)}]
        set t3 [expr {double($::step > 2 ? $::step - 2 : 0) / double($::steps)}]
    } else {
        set t  0.0
        set t2 0.0
        set t3 0.0
    }

    for {set i 0} {$i < $numVerts} {incr i} {
        set sPt [lindex $::gObjects($::sour,points) $i]
        set dPt [lindex $::gObjects($::dest,points) $i]

        set sx [lindex $sPt 0]; set sy [lindex $sPt 1]; set sz [lindex $sPt 2]
        set dx [lindex $dPt 0]; set dy [lindex $dPt 1]; set dz [lindex $dPt 2]

        # Point 1: Bright Cyan Glow (Current Interpolated Position)
        set tx [expr {$sx + $t * ($dx - $sx)}]
        set ty [expr {$sy + $t * ($dy - $sy)}]
        set tz [expr {$sz + $t * ($dz - $sz)}]
        lappend rawData $tx $ty $tz  0.0 1.0 1.0 1.0

        # Point 2: Mid-Blue Trail
        set tx2 [expr {$sx + $t2 * ($dx - $sx)}]
        set ty2 [expr {$sy + $t2 * ($dy - $sy)}]
        set tz2 [expr {$sz + $t2 * ($dz - $sz)}]
        lappend rawData $tx2 $ty2 $tz2  0.0 0.5 1.0 0.8

        # Point 3: Dark Blue Outer Trail
        set tx3 [expr {$sx + $t3 * ($dx - $sx)}]
        set ty3 [expr {$sy + $t3 * ($dy - $sy)}]
        set tz3 [expr {$sz + $t3 * ($dz - $sz)}]
        lappend rawData $tx3 $ty3 $tz3  0.0 0.0 1.0 0.5
    }

    # Upload buffer
    set dataPtr [gcl::carray::float $rawData]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $rawData] * 4}] $dataPtr 0x88E8
    gcl::carray::free $dataPtr

    gcl::glDrawArrays $::GL_POINTS 0 [expr {$numVerts * 3}]
    gcl::glBindVertexArray 0

    # Advance morph step counter
    if {$::morph} {
        if {$::step < $::steps} {
            incr ::step
        } else {
            set ::morph false
            set ::sour $::dest
            set ::step 0
        }
        update_status
    }
}

proc on_tick {widget frame_clock} {
    if {[info commands .gla] ne ""} {
        .gla queue_render
    }
    return 1
}

# ---------------------------------------------------------------------------
proc get_name {id} {
    switch $id {
        1 { return "Sphere" }
        2 { return "Torus" }
        3 { return "Tube" }
        4 { return "Chaos" }
    }
    return "Unknown"
}

proc update_status {} {
    if {[info commands .lbl] ne ""} {
        set sName [get_name $::sour]
        set dName [get_name $::dest]
        if {$::morph} {
            set statusText "Morphing: $sName -> $dName | Step: $::step / $::steps"
        } else {
            set statusText "Shape: $sName | Ready to Morph"
        }
        .lbl configure -label $statusText
    }
}

proc trigger_morph {targetId} {
    if {!$::morph && $targetId != $::sour} {
        set ::dest $targetId
        set ::morph true
        set ::step 0
        update_status
    }
}

proc reset_demo {} {
    set ::xrot 0.0
    set ::yrot 0.0
    set ::zrot 0.0
    set ::xspeed 0.5
    set ::yspeed 0.5
    set ::zspeed 0.0
    set ::cx 0.0
    set ::cy 0.0
    set ::cz -15.0
    set ::morph false
    set ::sour 1
    set ::dest 1
    set ::step 0
    update_status
}

proc show_help {} {
    set msg "NEHE LESSON 25 - MORPHING 3D OBJECTS\n\n\
• Objective: Morph 3D point cloud meshes across 4 geometric shapes.\n\
• Particle Trails: 486 vertices with fading cyan-to-blue particle motion trails.\n\n\
SHAPE CONTROLS:\n\
• 1: Morph to 3D Sphere\n\
• 2: Morph to 3D Torus\n\
• 3: Morph to 3D Tube\n\
• 4: Morph to 3D Chaos Point Cloud\n\
• R: Reset rotation, translation, and morph state\n\n\
3D ROTATION & MOVEMENT:\n\
• Up / Down: Adjust X-axis rotation speed\n\
• Left / Right: Adjust Y-axis rotation speed\n\
• PageUp / PageDown: Adjust Z-axis rotation speed\n\
• A / D: Move object Left / Right (X pos)\n\
• W / S: Move object Up / Down (Y pos)\n\
• Q / Z: Move object In / Out (Z pos)\n\
• H: Show this Help window\n\
• ESC: Exit Demo"

    gcl::dialog -title "NeHe Lesson 25 - Instructions" -text $msg
}

proc _key_handler {ctrl keyval keycode state} {
    switch $keyval {
        49 { trigger_morph 1 }      ;# 1 - Sphere
        50 { trigger_morph 2 }      ;# 2 - Torus
        51 { trigger_morph 3 }      ;# 3 - Tube
        52 { trigger_morph 4 }      ;# 4 - Chaos
        114 - 82 { reset_demo }     ;# R / r - Reset
        104 - 72 { show_help }      ;# H / h - Help
        65362 { set ::xspeed [expr {$::xspeed - 0.1}] } ;# Up
        65364 { set ::xspeed [expr {$::xspeed + 0.1}] } ;# Down
        65363 { set ::yspeed [expr {$::yspeed + 0.1}] } ;# Right
        65361 { set ::yspeed [expr {$::yspeed - 0.1}] } ;# Left
        65365 { set ::zspeed [expr {$::zspeed + 0.1}] } ;# PageUp
        65366 { set ::zspeed [expr {$::zspeed - 0.1}] } ;# PageDown
        97 - 65  { set ::cx [expr {$::cx - 0.2}] }      ;# A - X Pos -
        100 - 68 { set ::cx [expr {$::cx + 0.2}] }      ;# D - X Pos +
        119 - 87 { set ::cy [expr {$::cy + 0.2}] }      ;# W - Y Pos +
        115 - 83 { set ::cy [expr {$::cy - 0.2}] }      ;# S - Y Pos -
        113 - 81 { set ::cz [expr {$::cz - 0.5}] }      ;# Q - Z Pos -
        122 - 90 { set ::cz [expr {$::cz + 0.5}] }      ;# Z - Z Pos +
        65307 { exit }                                  ;# ESC
    }
    return 1
}

# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 25 - Morphing 3D Objects (Gtk4Tcl Core 3.3)" \
    -width 680 -height 560]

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

set btn1 [gcl::button -label "Sphere (1)"]
$btn1 signal_connect "clicked" {} { trigger_morph 1 }

set btn2 [gcl::button -label "Torus (2)"]
$btn2 signal_connect "clicked" {} { trigger_morph 2 }

set btn3 [gcl::button -label "Tube (3)"]
$btn3 signal_connect "clicked" {} { trigger_morph 3 }

set btn4 [gcl::button -label "Chaos (4)"]
$btn4 signal_connect "clicked" {} { trigger_morph 4 }

set btnReset [gcl::button -label "Reset (R)"]
$btnReset signal_connect "clicked" {} { reset_demo }

set btnHelp [gcl::button -label "Help (H)"]
$btnHelp signal_connect "clicked" {} { show_help }

set lbl [gcl::label -label ""]
rename $lbl .lbl

$ctrlBox add $btn1
$ctrlBox add $btn2
$ctrlBox add $btn3
$ctrlBox add $btn4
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
