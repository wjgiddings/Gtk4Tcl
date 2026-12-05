#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

set vs_source {
#version 300 es
layout( location = 0 ) in vec4 vPosition;
layout( location = 1 ) in vec4 vColor;
out vec4 color;
void main()
{
    color = vColor;
    gl_Position = vPosition;
}
}

set fs_source {
#version 300 es
precision mediump float;
in vec4 color;
layout (location = 0) out vec4 fColor;
void main()
{
    fColor = color;
}
}

proc on_realize {area} {
    global vs_source fs_source
    $area make_current
    
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $vs_source
    gcl::glCompileShader $vs
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $fs_source
    gcl::glCompileShader $fs
    
    set prog [gcl::glCreateProgram]
    gcl::glAttachShader $prog $vs
    gcl::glAttachShader $prog $fs
    gcl::glLinkProgram $prog
    gcl::glUseProgram $prog
    set ::render_prog $prog
    
    set ptr [gcl::malloc 4]
    gtk_ffi::call glGenVertexArrays void int 1 pointer $ptr
    set ::vao [gcl::peek $ptr 0 int]
    gcl::glBindVertexArray $::vao
    
    gcl::glGenBuffers 1 $ptr
    set ::vbo [gcl::peek $ptr 0 int]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::vbo
    
    # 6 vertices. Each is 12 bytes (color: 3 floats) + 8 bytes (position: 2 floats) = 20 bytes.
    # Total = 120 bytes.
    set buf [gcl::malloc 120]
    
    # Triangle 1
    # V0: Color(1.0, 0.0, 0.0), Pos(-0.9, -0.9)
    gcl::poke $buf 0 float 1.0; gcl::poke $buf 4 float 0.0; gcl::poke $buf 8 float 0.0
    gcl::poke $buf 12 float -0.9; gcl::poke $buf 16 float -0.9
    
    # V1: Color(0.0, 1.0, 0.0), Pos(0.85, -0.9)
    gcl::poke $buf 20 float 0.0; gcl::poke $buf 24 float 1.0; gcl::poke $buf 28 float 0.0
    gcl::poke $buf 32 float 0.85; gcl::poke $buf 36 float -0.9
    
    # V2: Color(0.0, 0.0, 1.0), Pos(-0.9, 0.85)
    gcl::poke $buf 40 float 0.0; gcl::poke $buf 44 float 0.0; gcl::poke $buf 48 float 1.0
    gcl::poke $buf 52 float -0.9; gcl::poke $buf 56 float 0.85
    
    # Triangle 2
    # V3: Color(0.04, 0.04, 0.04), Pos(0.9, -0.85)
    gcl::poke $buf 60 float 0.04; gcl::poke $buf 64 float 0.04; gcl::poke $buf 68 float 0.04
    gcl::poke $buf 72 float 0.9; gcl::poke $buf 76 float -0.85
    
    # V4: Color(0.40, 0.40, 0.40), Pos(0.9, 0.9)
    gcl::poke $buf 80 float 0.40; gcl::poke $buf 84 float 0.40; gcl::poke $buf 88 float 0.40
    gcl::poke $buf 92 float 0.9; gcl::poke $buf 96 float 0.9
    
    # V5: Color(1.0, 1.0, 1.0), Pos(-0.85, 0.9)
    gcl::poke $buf 100 float 1.0; gcl::poke $buf 104 float 1.0; gcl::poke $buf 108 float 1.0
    gcl::poke $buf 112 float -0.85; gcl::poke $buf 116 float 0.9
    
    gcl::glBufferData $::GL_ARRAY_BUFFER 120 $buf 0x88E4 ;# GL_STATIC_DRAW
    
    # vColor (index 1) is at offset 0. 3 floats. Stride is 20 bytes.
    # vPosition (index 0) is at offset 12. 2 floats. Stride is 20 bytes.
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 1 20 0 ;# GL_TRUE normalization
    gcl::glVertexAttribPointer 0 2 $::GL_FLOAT 0 20 12
    
    gcl::glEnableVertexAttribArray 1
    gcl::glEnableVertexAttribArray 0
    
    gcl::free $buf
    gcl::free $ptr
    
    gcl::glClearColor 0.0 0.0 0.0 0.0
}

proc on_render {area context} {
    $area make_current
    
    gcl::glClear $::GL_COLOR_BUFFER_BIT
    
    gcl::glUseProgram $::render_prog
    gcl::glBindVertexArray $::vao
    
    gtk_ffi::call glDrawArrays void uint $::GL_TRIANGLES int 0 int 6
    
    return 1
}

set win [gcl::window -title "Red Book - 04 Gouraud Float" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 04-Gouraud-Float - Floating point vertex color interpolation" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W"]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show
.gla tick { .gla queue_render }
gcl::mainLoop
