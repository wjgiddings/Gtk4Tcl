#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]

proc frustum {left right bottom top zNear zFar} {
    set mat [graphene3d::alloc_matrix]
    gtk_ffi::call graphene_matrix_init_frustum void pointer $mat float $left float $right float $bottom float $top float $zNear float $zFar
    return $mat
}

proc check_shader {shader type} {
    set status [gcl::malloc 4]
    gcl::glGetShaderiv $shader $::GL_COMPILE_STATUS $status
    if {[gcl::peek $status 0 int] == 0} {
        puts "Shader Compile Error ($type)"
        set lenPtr [gcl::malloc 4]
        gcl::glGetShaderiv $shader 0x8B84 $lenPtr ;# GL_INFO_LOG_LENGTH
        set len [gcl::peek $lenPtr 0 int]
        gcl::free $lenPtr
        if {$len > 0} {
            set logPtr [gcl::malloc $len]
            gtk_ffi::call glGetShaderInfoLog void uint $shader int $len pointer 0 pointer $logPtr
            set logStr [gtk_ffi::call g_strdup string pointer $logPtr]
            puts "Log: $logStr"
            gcl::free $logPtr
        }
    }
    gcl::free $status
}

set render_vs {
#version 300 es
uniform mat4 model_matrix;
uniform mat4 projection_matrix;

layout (location = 0) in vec4 position;

void main(void)
{
    vec4 pos = projection_matrix * (model_matrix * position);
    gl_PointSize = (1.0 - pos.z / pos.w) * 64.0;
    gl_Position = pos;
}
}

set render_fs {
#version 300 es
precision mediump float;

uniform sampler2D sprite_texture;

out vec4 color;

void main(void)
{
    color = texture(sprite_texture, vec2(gl_PointCoord.x, 1.0 - gl_PointCoord.y));
}
}

set ::POINT_COUNT 4
set ::app_time 0

proc on_realize {area} {
    global render_vs render_fs
    $area make_current
    
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $render_vs
    gcl::glCompileShader $vs
    check_shader $vs "Vertex"
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $render_fs
    gcl::glCompileShader $fs
    check_shader $fs "Fragment"
    
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram $program
    
    set ::render_prog $program
    set ::render_model_matrix_loc [gcl::glGetUniformLocation $program "model_matrix"]
    set ::render_projection_matrix_loc [gcl::glGetUniformLocation $program "projection_matrix"]
    
    # Load texture
    set pb [gtk_ffi::call gdk_pixbuf_new_from_file pointer string "/home/wjgiddings/Downloads/OGLPG-9th-Edition/OGLPG-9th-Edition/bin/media/sprite2_rgba.png" pointer 0]
    set width [gtk_ffi::call gdk_pixbuf_get_width int pointer $pb]
    set height [gtk_ffi::call gdk_pixbuf_get_height int pointer $pb]
    set has_alpha [gtk_ffi::call gdk_pixbuf_get_has_alpha int pointer $pb]
    set pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $pb]
    
    set ptr [gcl::malloc 4]
    gcl::glGenTextures 1 $ptr
    set ::sprite_texture [gcl::peek $ptr 0 int]
    gcl::glBindTexture $::GL_TEXTURE_2D $::sprite_texture
    
    set internalFormat 0x8058 ;# GL_RGBA8
    set format [expr {$has_alpha ? 0x1908 : 0x1907}] ;# GL_RGBA or GL_RGB
    gtk_ffi::call glTexImage2D void \
        uint $::GL_TEXTURE_2D int 0 \
        int $internalFormat int $width int $height int 0 \
        uint $format uint $::GL_UNSIGNED_BYTE pointer $pixels
    
    gcl::glGenerateMipmap $::GL_TEXTURE_2D
    gcl::glTexParameteri $::GL_TEXTURE_2D 0x2801 0x2703 ;# GL_TEXTURE_MIN_FILTER = GL_LINEAR_MIPMAP_LINEAR
    gcl::glTexParameteri $::GL_TEXTURE_2D 0x2800 0x2601 ;# GL_TEXTURE_MAG_FILTER = GL_LINEAR
    gtk_ffi::call g_object_unref void pointer $pb
    
    # Vertex data
    gcl::glGenVertexArrays 1 $ptr
    set ::vao [gcl::peek $ptr 0 int]
    gcl::glBindVertexArray $::vao
    
    gcl::glGenBuffers 1 $ptr
    set ::vbo [gcl::peek $ptr 0 int]
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::vbo
    
    set vertex_positions [list]
    for {set n 0} {$n < $::POINT_COUNT} {incr n} {
        lappend vertex_positions [expr {rand() * 2.0 - 1.0}]
        lappend vertex_positions [expr {rand() * 2.0 - 1.0}]
        lappend vertex_positions [expr {rand() * 2.0 - 1.0}]
        lappend vertex_positions 1.0
    }
    
    set floatPtr [gcl::carray::float $vertex_positions]
    set size [expr {$::POINT_COUNT * 16}]
    gcl::glBufferData $::GL_ARRAY_BUFFER $size $floatPtr 0x88E4 ;# GL_STATIC_DRAW
    gcl::carray::free $floatPtr
    
    gcl::glVertexAttribPointer 0 4 $::GL_FLOAT false 0 0
    gcl::glEnableVertexAttribArray 0
    
    gcl::free $ptr
}

proc on_render {area context} {
    $area make_current
    
    gcl::glEnable $::GL_CULL_FACE
    gcl::glDisable $::GL_DEPTH_TEST
    
    gcl::glClearColor 0.0 0.0 0.0 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    gcl::glUseProgram $::render_prog
    
    set width [gtk_ffi::call gtk_widget_get_width int pointer [$area pointer]]
    set height [gtk_ffi::call gtk_widget_get_height int pointer [$area pointer]]
    if {$width == 0} { set width 1 }
    set aspect [expr {double($height) / double($width)}]
    
    set p1 [frustum -1.0 1.0 [expr {-1.0 * $aspect}] $aspect 1.0 8.0]
    set p1_f [graphene3d::to_float $p1]
    gtk_ffi::call glUniformMatrix4fv void int $::render_projection_matrix_loc int 1 uint 0 pointer $p1_f
    graphene3d::free_matrix $p1
    gcl::free $p1_f
    
    gcl::glBindTexture $::GL_TEXTURE_2D $::sprite_texture
    
    gcl::glEnable 0x0BE2 ;# GL_BLEND
    gcl::glBlendFunc 1 1 ;# GL_ONE, GL_ONE
    # gtk_ffi::call glEnable void uint 0x8642 ;# GL_PROGRAM_POINT_SIZE
    
    set t [expr {double(int($::app_time) & 0x1FFF) / double(0x1FFF)}]
    
    set m1 [graphene3d::translate 0.0 0.0 -2.0]
    set m2 [graphene3d::rotate [expr {$t * 360.0}] 0.0 1.0 0.0]
    set m3 [graphene3d::rotate [expr {$t * 720.0}] 0.0 0.0 1.0]
    
    # Graphene multiplication: m3 * m2 applies m3 first, then m2.
    # To match OpenGL's translate * rotate * rotate:
    set t1 [graphene3d::multiply $m3 $m2]
    set model_mat [graphene3d::multiply $t1 $m1]
    
    set model_f [graphene3d::to_float $model_mat]
    gtk_ffi::call glUniformMatrix4fv void int $::render_model_matrix_loc int 1 uint 0 pointer $model_f
    
    graphene3d::free_matrix $m1
    graphene3d::free_matrix $m2
    graphene3d::free_matrix $m3
    graphene3d::free_matrix $t1
    graphene3d::free_matrix $model_mat
    gcl::free $model_f
    
    gcl::glBindVertexArray $::vao
    gcl::glDrawArrays 0x0000 0 $::POINT_COUNT ;# GL_POINTS = 0x0000
    
    set ::app_time [expr {$::app_time + 16}]
    set err [gcl::glGetError]
    if {$err != 0} { puts "GL ERROR: $err" }
    return 1
}

set win [gcl::window -title "Red Book - 03 Point Sprites" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 03-PointSprites - Animating GL_POINTS with gl_PointSize and textures" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W"]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show
.gla tick { .gla queue_render }
gcl::mainLoop
