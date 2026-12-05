#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
source [file join [file dirname [info script]] vermilion.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]
gcl::init

proc frustum {left right bottom top zNear zFar} {
    set mat [graphene3d::alloc_matrix]
    gtk_ffi::call graphene_matrix_init_frustum void pointer $mat float $left float $right float $bottom float $top float $zNear float $zFar
    return $mat
}

set update_vs {
#version 320 es
uniform mat4 model_matrix;
uniform mat4 projection_matrix;
uniform int triangle_count;

layout (location = 0) in vec4 position;
layout (location = 1) in vec3 velocity;

out vec4 position_out;
out vec3 velocity_out;

uniform highp samplerBuffer geometry_tbo;
uniform float time_step;

bool intersect(vec3 origin, vec3 direction, vec3 v0, vec3 v1, vec3 v2, out vec3 point)
{
    vec3 u, v, n;
    vec3 w0, w;
    float r, a, b;
    u = (v1 - v0);
    v = (v2 - v0);
    n = cross(u, v);
    w0 = origin - v0;
    a = -dot(n, w0);
    b = dot(n, direction);
    r = a / b;
    if (r < 0.0 || r > 1.0)
        return false;
    point = origin + r * direction;
    float uu, uv, vv, wu, wv, D;
    uu = dot(u, u);
    uv = dot(u, v);
    vv = dot(v, v);
    w = point - v0;
    wu = dot(w, u);
    wv = dot(w, v);
    D = uv * uv - uu * vv;
    float s, t;
    s = (uv * wv - vv * wu) / D;
    if (s < 0.0 || s > 1.0)
        return false;
    t = (uv * wu - uu * wv) / D;
    if (t < 0.0 || (s + t) > 1.0)
        return false;
    return true;
}

vec3 reflect_vector(vec3 v, vec3 n)
{
    return v - 2.0 * dot(v, n) * n;
}

void main(void)
{
    vec3 accelleration = vec3(0.0, -0.3, 0.0);
    vec3 new_velocity = velocity + accelleration * time_step;
    vec4 new_position = position + vec4(new_velocity * time_step, 0.0);
    vec3 v0, v1, v2;
    vec3 point;
    int i;
    for (i = 0; i < triangle_count; i++)
    {
        v0 = texelFetch(geometry_tbo, i * 3).xyz;
        v1 = texelFetch(geometry_tbo, i * 3 + 1).xyz;
        v2 = texelFetch(geometry_tbo, i * 3 + 2).xyz;
        if (intersect(position.xyz, position.xyz - new_position.xyz, v0, v1, v2, point))
        {
            vec3 n = normalize(cross(v1 - v0, v2 - v0));
            new_position = vec4(point + reflect_vector(new_position.xyz - point, n), 1.0);
            new_velocity = 0.8 * reflect_vector(new_velocity, n);
        }
    }
    if (new_position.y < -40.0)
    {
        new_position = vec4(-new_position.x * 0.3, position.y + 80.0, 0.0, 1.0);
        new_velocity *= vec3(0.2, 0.1, -0.3);
    }
    velocity_out = new_velocity * 0.9999;
    position_out = new_position;
    gl_Position = projection_matrix * (model_matrix * position);
    gl_PointSize = 3.0;
}
}

set white_fs {
#version 320 es
precision mediump float;
layout (location = 0) out vec4 color;
void main(void)
{
    color = vec4(1.0);
}
}

set render_vs {
#version 320 es
uniform mat4 model_matrix;
uniform mat4 projection_matrix;

layout (location = 0) in vec4 position;
layout (location = 1) in vec3 normal;

out vec4 world_space_position;
out vec3 vs_fs_normal;

void main(void)
{
    vec4 pos = (model_matrix * (position * vec4(1.0, 1.0, 1.0, 1.0)));
    world_space_position = pos;
    vs_fs_normal = normalize((model_matrix * vec4(normal, 0.0)).xyz);
    gl_Position = projection_matrix * pos;
}
}

set blue_fs {
#version 320 es
precision mediump float;
layout (location = 0) out vec4 color;
in vec3 vs_fs_normal;
void main(void)
{
    color = vec4(0.0, 0.2, 0.0, 1.0) + vec4(0.2, 0.5, 0.4, 1.0) * abs(vs_fs_normal.z) + vec4(0.8, 0.9, 0.7, 1.0) * pow(abs(vs_fs_normal.z), 70.0);
}
}

set ::app_time 0
set ::frame_count 0
set ::point_count 5000

proc check_shader {shader type} {
    set status [gcl::malloc 4]
    gcl::glGetShaderiv $shader $::GL_COMPILE_STATUS $status
    if {[gcl::peek $status 0 int] == 0} {
        puts "Shader Compile Error ($type)"
        set lenPtr [gcl::malloc 4]
        gcl::glGetShaderiv $shader 0x8B84 $lenPtr
        set len [gcl::peek $lenPtr 0 int]
        gcl::free $lenPtr
        if {$len > 0} {
            set logPtr [gcl::malloc $len]
            gtk_ffi::call glGetShaderInfoLog void uint $shader int $len pointer 0 pointer $logPtr
            puts "Log: [gtk_ffi::call g_strdup string pointer $logPtr]"
            gcl::free $logPtr
        }
    }
    gcl::free $status
}

proc on_realize {area} {
    global update_vs white_fs render_vs blue_fs
    $area make_current
    vermilion::init
    
    # ------------------ UPDATE PROGRAM ------------------
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $update_vs
    gcl::glCompileShader $vs
    check_shader $vs "Update Vertex"
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]

    gcl::glShaderSource $fs $white_fs
    gcl::glCompileShader $fs
    check_shader $fs "Update Fragment"
    
    set ::update_prog [gcl::glCreateProgram]
    gcl::glAttachShader $::update_prog $vs
    gcl::glAttachShader $::update_prog $fs
    
    # Configure Transform Feedback Varyings BEFORE linking!
    set str1 [gtk_ffi::call g_strdup pointer string "position_out"]
    set str2 [gtk_ffi::call g_strdup pointer string "velocity_out"]
    set varyings [gcl::malloc 16]
    gcl::poke $varyings 0 pointer $str1
    gcl::poke $varyings 8 pointer $str2
    
    # 0x8C8C = GL_INTERLEAVED_ATTRIBS
    gtk_ffi::call glTransformFeedbackVaryings void uint $::update_prog int 2 pointer $varyings uint 0x8C8C
    
    gcl::glLinkProgram $::update_prog
    
    gtk_ffi::call g_free void pointer $str1
    gtk_ffi::call g_free void pointer $str2
    gcl::free $varyings
    
    gcl::glUseProgram $::update_prog
    set ::model_matrix_loc [gcl::glGetUniformLocation $::update_prog "model_matrix"]
    set ::projection_matrix_loc [gcl::glGetUniformLocation $::update_prog "projection_matrix"]
    set ::triangle_count_loc [gcl::glGetUniformLocation $::update_prog "triangle_count"]

    set ::time_step_loc [gcl::glGetUniformLocation $::update_prog "time_step"]
    
    # ------------------ RENDER PROGRAM ------------------
    set rvs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $rvs $render_vs
    gcl::glCompileShader $rvs
    check_shader $rvs "Render Vertex"
    
    set rfs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $rfs $blue_fs
    gcl::glCompileShader $rfs
    check_shader $rfs "Render Fragment"
    
    set ::render_prog [gcl::glCreateProgram]
    gcl::glAttachShader $::render_prog $rvs
    gcl::glAttachShader $::render_prog $rfs
    
    set str3 [gtk_ffi::call g_strdup pointer string "world_space_position"]
    set varyings2 [gcl::malloc 8]
    gcl::poke $varyings2 0 pointer $str3
    
    gtk_ffi::call glTransformFeedbackVaryings void uint $::render_prog int 1 pointer $varyings2 uint 0x8C8C
    
    gcl::glLinkProgram $::render_prog
    
    gtk_ffi::call g_free void pointer $str3
    gcl::free $varyings2
    
    gcl::glUseProgram $::render_prog

    set ::render_model_matrix_loc [gcl::glGetUniformLocation $::render_prog "model_matrix"]
    set ::render_projection_matrix_loc [gcl::glGetUniformLocation $::render_prog "projection_matrix"]
    
    # ------------------ PARTICLE BUFFERS ------------------
    set ptr [gcl::malloc 8]
    gtk_ffi::call glGenVertexArrays void int 2 pointer $ptr
    set ::vao_0 [gcl::peek $ptr 0 int]
    set ::vao_1 [gcl::peek $ptr 4 int]
    
    gtk_ffi::call glGenBuffers void int 2 pointer $ptr
    set ::vbo_0 [gcl::peek $ptr 0 int]
    set ::vbo_1 [gcl::peek $ptr 4 int]
    
    # Initialize random particles
    set ::seed 0x13371337
    proc rand_float {} {
        global seed
        set seed [expr {($seed * 16807) & 0xFFFFFFFF}]
        set tmp [expr {$seed ^ ($seed >> 4) ^ (($seed << 15) & 0xFFFFFFFF)}]
        set res_i [expr {($tmp >> 9) | 0x3F800000}]
        # Very dirty hack to reinterpret Int as Float in Tcl
        set p [gcl::malloc 4]
        gcl::poke $p 0 int $res_i
        set f [gcl::peek $p 0 float]
        gcl::free $p
        return [expr {$f - 1.0}]
    }
    
    set particle_data [list]
    for {set j 0} {$j < $::point_count} {incr j} {
        set vx [expr {([rand_float] * 2.0) - 1.0}]

        set vy [expr {([rand_float] * 2.0) - 1.0}]
        set vz [expr {([rand_float] * 2.0) - 1.0}]
        set len [expr {sqrt($vx*$vx + $vy*$vy + $vz*$vz)}]
        if {$len > 0} {
            set vx [expr {$vx / $len}]
            set vy [expr {$vy / $len}]
            set vz [expr {$vz / $len}]
        }
        set mag [expr {[rand_float] * 1.0}]
        set vx [expr {$vx * $mag}]
        set vy [expr {$vy * $mag}]
        set vz [expr {$vz * $mag}]
        
        # position (x, y, z, 1.0)
        lappend particle_data [expr {$vx - 0.5}] [expr {$vy + 40.0}] $vz 1.0
        # velocity (x, y, z)
        lappend particle_data $vx [expr {$vy * 0.3}] [expr {$vz * 0.3}]
    }
    
    # Buffer 0
    gcl::glBindBuffer 0x8C8E $::vbo_0 ;# GL_TRANSFORM_FEEDBACK_BUFFER
    set pDataPtr [gcl::carray::float $particle_data]
    set dataSize [expr {$::point_count * 7 * 4}]
    # 0x88EA = GL_DYNAMIC_COPY
    gcl::glBufferData 0x8C8E $dataSize $pDataPtr 0x88EA
    gcl::carray::free $pDataPtr
    
    gcl::glBindVertexArray $::vao_0
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::vbo_0
    gcl::glVertexAttribPointer 0 4 $::GL_FLOAT 0 28 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 28 16
    gcl::glEnableVertexAttribArray 0
    gcl::glEnableVertexAttribArray 1
    
    # Buffer 1
    gcl::glBindBuffer 0x8C8E $::vbo_1
    gcl::glBufferData 0x8C8E $dataSize 0 0x88EA
    
    gcl::glBindVertexArray $::vao_1
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::vbo_1
    gcl::glVertexAttribPointer 0 4 $::GL_FLOAT 0 28 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 28 16

    gcl::glEnableVertexAttribArray 0
    gcl::glEnableVertexAttribArray 1
    
    # ------------------ GEOMETRY TBO ------------------
    gcl::glGenBuffers 1 $ptr
    set ::geometry_vbo [gcl::peek $ptr 0 int]
    
    gcl::glGenTextures 1 $ptr
    set ::geometry_tex [gcl::peek $ptr 0 int]
    
    gcl::glBindBuffer 0x8C2A $::geometry_vbo ;# GL_TEXTURE_BUFFER
    gcl::glBufferData 0x8C2A [expr {1024 * 1024 * 16}] 0 0x88EA
    
    gcl::glBindTexture 0x8C2A $::geometry_tex
    # 0x8814 = GL_RGBA32F
    gtk_ffi::call glTexBuffer void uint 0x8C2A uint 0x8814 uint $::geometry_vbo
    
    gtk_ffi::call glGenVertexArrays void int 1 pointer $ptr
    set ::render_vao [gcl::peek $ptr 0 int]

    gcl::glBindVertexArray $::render_vao
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::geometry_vbo
    gcl::glVertexAttribPointer 0 4 $::GL_FLOAT 0 0 0
    gcl::glEnableVertexAttribArray 0
    
    gcl::free $ptr
    
    gcl::glClearColor 0.0 0.0 0.0 1.0
    
    set ::vbm_object [vermilion::load_vbm "/home/wjgiddings/Downloads/OGLPG-9th-Edition/OGLPG-9th-Edition/bin/media/armadillo_low.vbm" 0 1 -1]
}

proc on_render {area context} {
    $area make_current
    
    set t [expr {double(int($::app_time) & 0x3FFFF) / double(0x3FFFF)}]
    
    set width [gtk_ffi::call gtk_widget_get_width int pointer [$area pointer]]
    set height [gtk_ffi::call gtk_widget_get_height int pointer [$area pointer]]
    if {$width == 0} { set width 1 }
    set aspect [expr {double($height) / double($width)}]
    
    set proj_mat1 [frustum -1.0 1.0 [expr {-1.0 * $aspect}] $aspect 1.0 5000.0]
    set proj_mat2 [graphene3d::translate 0.0 0.0 -100.0]
    set projection_matrix [graphene3d::multiply $proj_mat2 $proj_mat1]
    
    set m1 [graphene3d::scale 0.3 0.3 0.3]
    set m2 [graphene3d::rotate [expr {$t * 360.0}] 0.0 1.0 0.0]
    set m3 [graphene3d::rotate [expr {$t * 360.0 * 3.0}] 0.0 0.0 1.0]
    set t1 [graphene3d::multiply $m3 $m2]
    set model_matrix [graphene3d::multiply $t1 $m1]
    
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    gcl::glEnable $::GL_CULL_FACE
    gcl::glEnable $::GL_DEPTH_TEST
    
    # ------------------ PASS 1: CAPTURE GEOMETRY ------------------
    gcl::glUseProgram $::render_prog
    
    set mod_f [graphene3d::to_float $model_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $::render_model_matrix_loc int 1 uint 0 pointer $mod_f
    set proj_f [graphene3d::to_float $projection_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $::render_projection_matrix_loc int 1 uint 0 pointer $proj_f
    
    gcl::glBindVertexArray $::render_vao
    
    # glBindBufferBase(GL_TRANSFORM_FEEDBACK_BUFFER, 0, geometry_vbo)
    gtk_ffi::call glBindBufferBase void uint 0x8C8E uint 0 uint $::geometry_vbo
    
    gtk_ffi::call glBeginTransformFeedback void uint 0x0004 ;# GL_TRIANGLES
    vermilion::render $::vbm_object 0 0
    gtk_ffi::call glEndTransformFeedback void
    
    # ------------------ PASS 2: SIMULATE PARTICLES ------------------
    gcl::glUseProgram $::update_prog
    
    set ident [graphene3d::alloc_matrix]
    gtk_ffi::call graphene_matrix_init_identity void pointer $ident
    set ident_f [graphene3d::to_float $ident]
    gtk_ffi::call glUniformMatrix4fv void int $::model_matrix_loc int 1 uint 0 pointer $ident_f
    gtk_ffi::call glUniformMatrix4fv void int $::projection_matrix_loc int 1 uint 0 pointer $proj_f
    
    set vertCount [vermilion::get_vertex_count $::vbm_object 0]
    gcl::glUniform1i $::triangle_count_loc [expr {$vertCount / 3}]
    
    if {![info exists ::last_t]} {
        set ::last_t 0.0
    }
    if {$t > $::last_t} {
        gtk_ffi::call glUniform1f void int $::time_step_loc float [expr {($t - $::last_t) * 2000.0}]
    }
    set ::last_t $t
    
    if {($::frame_count % 2) != 0} {
        gcl::glBindVertexArray $::vao_1
        gtk_ffi::call glBindBufferBase void uint 0x8C8E uint 0 uint $::vbo_0
    } else {
        gcl::glBindVertexArray $::vao_0
        gtk_ffi::call glBindBufferBase void uint 0x8C8E uint 0 uint $::vbo_1
    }
    
    gtk_ffi::call glBeginTransformFeedback void uint 0x0000 ;# GL_POINTS
    set draw_count [expr {$::frame_count >> 3}]
    if {$draw_count > $::point_count} { set draw_count $::point_count }
    gtk_ffi::call glDrawArrays void uint 0x0000 int 0 int $draw_count
    gtk_ffi::call glEndTransformFeedback void
    
    gcl::glBindVertexArray 0
    
    graphene3d::free_matrix $proj_mat1
    graphene3d::free_matrix $proj_mat2
    graphene3d::free_matrix $projection_matrix
    graphene3d::free_matrix $m1
    graphene3d::free_matrix $m2
    graphene3d::free_matrix $m3
    graphene3d::free_matrix $t1
    graphene3d::free_matrix $model_matrix
    graphene3d::free_matrix $ident
    gcl::free $mod_f
    gcl::free $proj_f
    gcl::free $ident_f
    
    set ::frame_count [expr {$::frame_count + 1}]
    set ::app_time [expr {$::app_time + 16}]
    
    return 1
}

set win [gcl::window -title "Red Book - 03 Transform Feedback" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 03-TransformFeedback - GPU Particle Simulation with Real-Time Collision" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1
$win add $box
$win show
.gla tick { .gla queue_render }
gcl::mainLoop
