#!/usr/bin/env tclsh
# NeHe Lesson 24: Tokens, Extensions, Scissoring & Textures
# Ported to GTK4 / Modern OpenGL 3.3 Core Profile for Gtk4Tcl

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]
source [file join [file dirname [info script]] texture3d.tcl]

# --- State ---
set ::scroll 0
set ::maxtokens 0
set ::glExtensions [list]
set ::swidth 640
set ::sheight 480

set ::glVendor ""
set ::glRenderer ""
set ::glVersion ""

# --- GL Constants ---
set ::GL_LINES 1
set ::GL_LINE_STRIP 3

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

    # Detect GLSL version & query system GL info
    set strPtr [gtk_ffi::call glGetString pointer uint 0x1F02] ;# GL_VERSION
    if {$strPtr != 0} { set ::glVersion [gtk_ffi::call g_strdup string pointer $strPtr] }

    set strPtr [gtk_ffi::call glGetString pointer uint 0x1F00] ;# GL_VENDOR
    if {$strPtr != 0} { set ::glVendor [gtk_ffi::call g_strdup string pointer $strPtr] }

    set strPtr [gtk_ffi::call glGetString pointer uint 0x1F01] ;# GL_RENDERER
    if {$strPtr != 0} { set ::glRenderer [gtk_ffi::call g_strdup string pointer $strPtr] }

    set ::glsl_prefix [expr {[string match "*ES*" $::glVersion] ?
        "#version 300 es\nprecision mediump float;\n" : "#version 330 core\n"}]

    # Query extensions count/list
    set extPtr [gtk_ffi::call glGetString pointer uint 0x1F03] ;# GL_EXTENSIONS
    set extStr ""
    if {$extPtr != 0} {
        set extStr [gtk_ffi::call g_strdup string pointer $extPtr]
    }
    if {$extStr eq ""} {
        # Core profile query extension list from glGetStringi
        set numExtPtr [gcl::malloc 4]
        gtk_ffi::call glGetIntegerv void uint 0x821D pointer $numExtPtr ;# GL_NUM_EXTENSIONS
        set numExt [gcl::peek $numExtPtr 0 int]
        gcl::free $numExtPtr

        set extList {}
        for {set i 0} {$i < $numExt} {incr i} {
            set sPtr [gtk_ffi::call glGetStringi pointer uint 0x1F03 uint $i]
            if {$sPtr != 0} {
                lappend extList [gtk_ffi::call g_strdup string pointer $sPtr]
            }
        }
        set ::glExtensions $extList
    } else {
        set ::glExtensions [split $extStr " "]
    }
    set ::maxtokens [llength $::glExtensions]

    # Load Font Texture
    set fontFile [file normalize [file join \
        /home/wjgiddings/.gemini/antigravity/scratch/tcl3d-demos \
        tcl3d-demos-1.0.3/TutorialsAndBooks/NeHe/Lesson24/Data/Font.tga]]

    set ::texFont [texture3d::load_texture $fontFile linear 1]

    # Shaders
    set vsrc {
        layout (location = 0) in vec2 aPos;
        layout (location = 1) in vec4 aColor;
        layout (location = 2) in vec2 aTexCoord;

        uniform mat4 projection;

        out vec4 Color;
        out vec2 TexCoord;

        void main() {
            gl_Position = projection * vec4(aPos, 0.0, 1.0);
            Color       = aColor;
            TexCoord    = aTexCoord;
        }
    }

    set fsrc {
        in vec4 Color;
        in vec2 TexCoord;
        out vec4 FragColor;

        uniform sampler2D ourTexture;
        uniform int useTexture;

        void main() {
            if (useTexture != 0) {
                vec4 tex = texture(ourTexture, TexCoord);
                FragColor = tex * Color;
            } else {
                FragColor = Color;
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

    set stride 32 ;# 8 floats * 4 bytes
    gcl::glVertexAttribPointer 0 2 $::GL_FLOAT 0 $stride 0   ;# pos
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 1 4 $::GL_FLOAT 0 $stride 8   ;# color
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 $stride 24  ;# tex
    gcl::glEnableVertexAttribArray 2
    gcl::glBindVertexArray 0
}

proc on_resize {area width height} {
    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    gtk_ffi::call glViewport void int 0 int 0 int $width int $height

    set ::swidth $width
    set ::sheight $height

    # Orthographic Projection 0..640 (left..right), 0..480 (top..bottom)
    set mat [gcl::malloc 64]
    set rl 640.0
    set tb -480.0
    set m00 [expr {2.0 / $rl}]
    set m11 [expr {2.0 / $tb}]
    set m30 -1.0
    set m31 1.0

    set floats [list \
        $m00 0.0  0.0 0.0 \
        0.0  $m11 0.0 0.0 \
        0.0  0.0  1.0 0.0 \
        $m30 $m31 0.0 1.0 \
    ]
    for {set i 0} {$i < 16} {incr i} {
        gcl::poke $mat [expr {$i * 4}] float [lindex $floats $i]
    }
    if {[info exists ::projection_matrix]} {
        gcl::free $::projection_matrix
    }
    set ::projection_matrix $mat
}

# ---------------------------------------------------------------------------
proc draw_text {x y set text r g b {scaleY 2.0}} {
    set len [string length $text]
    if {$len == 0} return

    set rawData {}
    set charW 14.0
    set charH [expr {16.0 * ($scaleY / 2.0)}]
    set curX $x

    for {set i 0} {$i < $len} {incr i} {
        scan [string index $text $i] %c ascii
        set code [expr {$ascii - 32}]
        if {$code < 0 || $code > 223} { set code 0 }
        if {$set > 0} { incr code 128 }

        set cx [expr {double($code % 16) / 16.0}]
        set cy [expr {double($code / 16) / 16.0}]
        set cw 0.0625
        set ch 0.0625

        # 6 vertices per char quad
        lappend rawData \
            $curX [expr {$y + $charH}]              $r $g $b 1.0  $cx [expr {1.0 - $cy - $ch}] \
            [expr {$curX + $charW}] [expr {$y + $charH}] $r $g $b 1.0  [expr {$cx + $cw}] [expr {1.0 - $cy - $ch}] \
            [expr {$curX + $charW}] $y              $r $g $b 1.0  [expr {$cx + $cw}] [expr {1.0 - $cy}] \
            $curX [expr {$y + $charH}]              $r $g $b 1.0  $cx [expr {1.0 - $cy - $ch}] \
            [expr {$curX + $charW}] $y              $r $g $b 1.0  [expr {$cx + $cw}] [expr {1.0 - $cy}] \
            $curX $y                                $r $g $b 1.0  $cx [expr {1.0 - $cy}]

        set curX [expr {$curX + $charW}]
    }

    set dataPtr [gcl::carray::float $rawData]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $rawData] * 4}] $dataPtr 0x88E8
    gcl::carray::free $dataPtr

    set useTexLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "useTexture"]
    gtk_ffi::call glUniform1i void int $useTexLoc int 1

    set texLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "ourTexture"]
    gtk_ffi::call glUniform1i void int $texLoc int 0
    gcl::glActiveTexture 0x84C0
    gtk_ffi::call glBindTexture void uint 0x0DE1 uint $::texFont

    gcl::glDrawArrays $::GL_TRIANGLES 0 [expr {$len * 6}]
}

proc draw_lines {verts r g b a {mode 3}} {
    if {[llength $verts] == 0} return

    set rawData {}
    foreach {x y} $verts {
        lappend rawData $x $y $r $g $b $a 0.0 0.0
    }

    set dataPtr [gcl::carray::float $rawData]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::VBO
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $rawData] * 4}] $dataPtr 0x88E8
    gcl::carray::free $dataPtr

    set useTexLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "useTexture"]
    gtk_ffi::call glUniform1i void int $useTexLoc int 0

    gcl::glDrawArrays $mode 0 [expr {[llength $verts] / 2}]
}

# ---------------------------------------------------------------------------
proc on_render {area context} {
    if {![info exists ::VAO] || ![info exists ::projection_matrix]} return

    set ptr [gcl::get_ptr $area]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr

    gtk_ffi::call glClearColor void float 0.0 float 0.0 float 0.0 float 1.0
    gtk_ffi::call glClear void uint 0x4100

    gtk_ffi::call glEnable void uint 0x0BE2   ;# GL_BLEND
    gtk_ffi::call glBlendFunc void uint 0x0302 uint 0x0303 ;# GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA

    gcl::glUseProgram $::prog
    gcl::glBindVertexArray $::VAO

    # Set Projection Uniform
    set projLoc [gtk_ffi::call glGetUniformLocation int uint $::prog string "projection"]
    gtk_ffi::call glUniformMatrix4fv void int $projLoc int 1 uint 0 pointer $::projection_matrix

    # 1. Header Information
    draw_text 50 16 1 "Renderer" 1.0 0.5 0.5
    draw_text 80 48 1 "Vendor"   1.0 0.5 0.5
    draw_text 66 80 1 "Version"  1.0 0.5 0.5

    draw_text 200 16 1 $::glRenderer 1.0 0.7 0.4
    draw_text 200 48 1 $::glVendor   1.0 0.7 0.4
    draw_text 200 80 1 $::glVersion  1.0 0.7 0.4

    # 2. Footer Text & Borders
    draw_text 72 432 1 "NeHe Productions (Gtk4Tcl Core 3.3)" 0.5 0.5 1.0

    set box1 [list 639 417  0 417  0 480  639 480  639 128]
    draw_lines $box1 1.0 1.0 1.0 1.0 $::GL_LINE_STRIP

    set box2 [list 0 128  639 128  639 1  0 1  0 417]
    draw_lines $box2 1.0 1.0 1.0 1.0 $::GL_LINE_STRIP

    # 3. Scissored Extensions List
    # Scale scissor region to actual window pixel coordinates
    set winW [gtk_ffi::call gtk_widget_get_width int pointer $ptr]
    set winH [gtk_ffi::call gtk_widget_get_height int pointer $ptr]
    if {$winH <= 0} { set winH 1 }

    set scY [expr {int(0.135416 * $winH)}]
    set scH [expr {int(0.597916 * $winH)}]
    set scW [expr {$winW - 2}]

    gtk_ffi::call glScissor void int 1 int $scY int $scW int $scH
    gtk_ffi::call glEnable void uint 0x0C11 ;# GL_SCISSOR_TEST

    set cnt 1
    foreach token $::glExtensions {
        if {$token eq ""} continue
        set yPos [expr {96 + ($cnt * 24) - $::scroll}]

        # Only draw visible lines
        if {$yPos >= 90 && $yPos <= 420} {
            draw_text 0  $yPos 0 [format "%i" $cnt] 0.5 1.0 0.5 1.5
            draw_text 50 $yPos 0 $token             1.0 1.0 0.5 1.5
        }
        incr cnt
    }

    gtk_ffi::call glDisable void uint 0x0C11 ;# GL_SCISSOR_TEST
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
        .lbl configure -label "Tokens: $::maxtokens | Scroll Offset: $::scroll"
    }
}

proc set_scroll {delta} {
    set maxScroll [expr {24 * ($::maxtokens - 9)}]
    if {$maxScroll < 0} { set maxScroll 0 }

    set ::scroll [expr {$::scroll + $delta}]
    if {$::scroll < 0} { set ::scroll 0 }
    if {$::scroll > $maxScroll} { set ::scroll $maxScroll }
    update_status
}

proc _key_handler {ctrl keyval keycode state} {
    switch $keyval {
        65362 { set_scroll -24 }       ;# Up
        65364 { set_scroll  24 }       ;# Down
        65365 { set_scroll -216 }      ;# PageUp
        65366 { set_scroll  216 }      ;# PageDown
        65360 { set ::scroll 0; update_status } ;# Home
        65367 { set ::scroll 100000; update_status } ;# End
        65307 { exit }                 ;# ESC
    }
    return 1
}

# ---------------------------------------------------------------------------
set win [gcl::window \
    -title "NeHe Lesson 24 - Tokens, Extensions & Scissoring (Gtk4Tcl)" \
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

set btnUp [gcl::button -label "Scroll Up (Up)"]
$btnUp signal_connect "clicked" {} { set_scroll -24 }

set btnDown [gcl::button -label "Scroll Down (Down)"]
$btnDown signal_connect "clicked" {} { set_scroll 24 }

set btnHome [gcl::button -label "Home"]
$btnHome signal_connect "clicked" {} { set ::scroll 0; update_status }

set btnEnd [gcl::button -label "End"]
$btnEnd signal_connect "clicked" {} { set ::scroll 100000; update_status }

set lbl [gcl::label -label ""]
rename $lbl .lbl

$ctrlBox add $btnUp
$ctrlBox add $btnDown
$ctrlBox add $btnHome
$ctrlBox add $btnEnd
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
