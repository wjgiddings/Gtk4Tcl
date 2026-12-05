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
    
    # 6 vertices. Each is 4 bytes (color) + 8 bytes (position) = 12 bytes.
    # Total = 72 bytes.
    # Using byte representation for colors and float for positions.
    # We will build it in memory.
    set buf [gcl::malloc 72]
    
    # Triangle 1
    # V0: Color(255,0,0,255), Pos(-0.9, -0.9)
    gcl::poke $buf 0 char 255; gcl::poke $buf 1 char 0; gcl::poke $buf 2 char 0; gcl::poke $buf 3 char 255
    gcl::poke $buf 4 float -0.9; gcl::poke $buf 8 float -0.9
    
    # V1: Color(0,255,0,255), Pos(0.85, -0.9)
    gcl::poke $buf 12 char 0; gcl::poke $buf 13 char 255; gcl::poke $buf 14 char 0; gcl::poke $buf 15 char 255
    gcl::poke $buf 16 float 0.85; gcl::poke $buf 20 float -0.9
    
    # V2: Color(0,0,255,255), Pos(-0.9, 0.85)
    gcl::poke $buf 24 char 0; gcl::poke $buf 25 char 0; gcl::poke $buf 26 char 255; gcl::poke $buf 27 char 255
    gcl::poke $buf 28 float -0.9; gcl::poke $buf 32 float 0.85
    
    # Triangle 2
    # V3: Color(10,10,10,255), Pos(0.9, -0.85)
    gcl::poke $buf 36 char 10; gcl::poke $buf 37 char 10; gcl::poke $buf 38 char 10; gcl::poke $buf 39 char 255
    gcl::poke $buf 40 float 0.9; gcl::poke $buf 44 float -0.85
    
    # V4: Color(100,100,100,255), Pos(0.9, 0.9)
    gcl::poke $buf 48 char 100; gcl::poke $buf 49 char 100; gcl::poke $buf 50 char 100; gcl::poke $buf 51 char 255
    gcl::poke $buf 52 float 0.9; gcl::poke $buf 56 float 0.9
    
    # V5: Color(255,255,255,255), Pos(-0.85, 0.9)
    gcl::poke $buf 60 char 255; gcl::poke $buf 61 char 255; gcl::poke $buf 62 char 255; gcl::poke $buf 63 char 255
    gcl::poke $buf 64 float -0.85; gcl::poke $buf 68 float 0.9
    
    gcl::glBufferData $::GL_ARRAY_BUFFER 72 $buf 0x88E4 ;# GL_STATIC_DRAW
    
    # vPosition (index 0) is at offset 4. 2 floats. Stride is 12 bytes.
    # vColor (index 1) is at offset 0. 4 bytes. Stride is 12 bytes.
    # In C++, vPosition was 0 and vColor was 1. 
    # glVertexAttribPointer(index, size, type, normalized, stride, pointer)
    # 0x1401 = GL_UNSIGNED_BYTE
    gcl::glVertexAttribPointer 1 4 0x1401 1 12 0 ;# GL_TRUE normalization
    gcl::glVertexAttribPointer 0 2 $::GL_FLOAT 0 12 4
    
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

set win [gcl::window -title "Red Book - 04 Gouraud Shading" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 04-Gouraud - Basic vertex color interpolation over two triangles" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W"]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show
.gla tick { .gla queue_render }
gcl::mainLoop
