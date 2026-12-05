#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
source [file join [file dirname [info script]] vermilion.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]

gcl::init

set render_vs {
#version 300 es
uniform mat4 model_matrix;
uniform mat4 proj_matrix;

layout (location = 0) in vec4 in_position;
layout (location = 1) in vec3 in_normal;

out vec3 vs_worldpos;
out vec3 vs_normal;

void main(void)
{
    // Note: The original book calculates vs_worldpos in clip space, which is technically
    // incorrect for standard Phong lighting (it should be view space or world space),
    // but we preserve the book's exact logic here for authenticity.
    vec4 pos = proj_matrix * model_matrix * in_position;
    gl_Position = pos;
    vs_worldpos = pos.xyz;
    vs_normal = mat3(model_matrix) * in_normal;
}
}

set render_fs {
#version 300 es
precision mediump float;

layout (location = 0) out vec4 color;

in vec3 vs_worldpos;
in vec3 vs_normal;

// In GLSL ES 3.0, we cannot use uniform initializers like "uniform vec4 X = vec4(1.0);".
// Since these values never change in the demo, we define them as const.
const vec4 color_ambient = vec4(0.1, 0.2, 0.5, 1.0);
const vec4 color_diffuse = vec4(0.2, 0.3, 0.6, 1.0);
const vec4 color_specular = vec4(1.0, 1.0, 1.0, 1.0); // Changed from 0.0 so we can actually see the specular highlight!
const float shininess = 77.0;

const vec3 light_position = vec3(12.0, 32.0, 560.0);

void main(void)
{
    vec3 light_direction = normalize(light_position - vs_worldpos);
    vec3 normal = normalize(vs_normal);
    vec3 half_vector = normalize(light_direction + normalize(vs_worldpos));
    
    float diffuse = max(0.0, dot(normal, light_direction));
    float specular = pow(max(0.0, dot(normal, half_vector)), shininess);
    
    color = color_ambient + diffuse * color_diffuse + specular * color_specular;
}
}

proc on_realize {area} {
    if {[catch {
        _on_realize $area
    } err]} {
        puts "ERROR IN ON_REALIZE: $err\n$::errorInfo"
        exit
    }
}

proc _on_realize {area} {
    $area make_current
    vermilion::init
    
    set ptr [gcl::malloc 4]
    
    set ::render_prog [gcl::glCreateProgram]
    
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $::render_vs
    gcl::glCompileShader $vs
    
    set status [gcl::peek $ptr 0 int]
    gcl::glGetShaderiv $vs $::GL_COMPILE_STATUS $ptr
    if {[gcl::peek $ptr 0 int] == 0} {
        set log [gcl::malloc 1024]
        gcl::glGetShaderInfoLog $vs 1024 $ptr $log
        puts "Vertex Shader Error: [gtk_ffi::get_string $log]"
        gcl::free $log
    }
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $::render_fs
    gcl::glCompileShader $fs
    
    gcl::glGetShaderiv $fs $::GL_COMPILE_STATUS $ptr
    if {[gcl::peek $ptr 0 int] == 0} {
        set log [gcl::malloc 1024]
        gcl::glGetShaderInfoLog $fs 1024 $ptr $log
        puts "Fragment Shader Error: [gtk_ffi::get_string $log]"
        gcl::free $log
    }
    
    gcl::glAttachShader $::render_prog $vs
    gcl::glAttachShader $::render_prog $fs
    gcl::glLinkProgram $::render_prog
    
    gcl::glGetProgramiv $::render_prog $::GL_LINK_STATUS $ptr
    if {[gcl::peek $ptr 0 int] == 0} {
        set log [gcl::malloc 1024]
        gcl::glGetProgramInfoLog $::render_prog 1024 $ptr $log
        puts "Program Link Error: [gtk_ffi::get_string $log]"
        gcl::free $log
    }
    
    set ::mv_mat_loc [gtk_ffi::call glGetUniformLocation int uint $::render_prog string "model_matrix"]
    set ::prj_mat_loc [gtk_ffi::call glGetUniformLocation int uint $::render_prog string "proj_matrix"]
    
    gcl::free $ptr
    
    # Load Torus
    set media_path [file normalize [file join [file dirname [info script]] .. .. .. Downloads OGLPG-9th-Edition OGLPG-9th-Edition bin media torus.vbm]]
    set ::object [vermilion::load_vbm $media_path 0 1 2]
    vermilion::bind_vao $::object
}

set ::start_time [clock milliseconds]

proc on_render {area context} {
    set current_time [clock milliseconds]
    set t [expr {double($current_time - $::start_time) / 1000.0}]
    
    $area make_current
    
    gtk_ffi::call glClearColor void float 0.1 float 0.1 float 0.1 float 1.0
    gtk_ffi::call glClearDepthf void float 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    gtk_ffi::call glCullFace void uint 0x0405 ;# GL_BACK
    gtk_ffi::call glEnable void uint 0x0B44 ;# GL_CULL_FACE
    gtk_ffi::call glEnable void uint 0x0B71 ;# GL_DEPTH_TEST
    gtk_ffi::call glDepthFunc void uint 0x0203 ;# GL_LEQUAL
    
    gcl::glUseProgram $::render_prog
    
    set m_trans [graphene3d::translate 0.0 0.0 -60.0]
    set m_rot_z [graphene3d::rotate [expr {987.0 * $t * 3.14159 / 180.0}] 0.0 0.0 1.0]
    set m_rot_x [graphene3d::rotate [expr {1234.0 * $t * 3.14159 / 180.0}] 1.0 0.0 0.0]
    
    set mv_matrix [graphene3d::multiply $m_rot_x $m_rot_z]
    set mv_matrix [graphene3d::multiply $mv_matrix $m_trans]
    
    set prj_matrix [graphene3d::perspective 60.0 1.333 0.1 1000.0]
    
    set mv_ptr [graphene3d::to_float $mv_matrix]
    set prj_ptr [graphene3d::to_float $prj_matrix]
    
    gtk_ffi::call glUniformMatrix4fv void int $::mv_mat_loc int 1 uint 0 pointer $mv_ptr
    gtk_ffi::call glUniformMatrix4fv void int $::prj_mat_loc int 1 uint 0 pointer $prj_ptr
    
    gcl::free $mv_ptr
    gcl::free $prj_ptr
    
    vermilion::render $::object 0 1
    
    # Clear any pending GL errors
    while {[gtk_ffi::call glGetError uint] != 0} {}
    
    return 1
}

set win [gcl::window -title "Red Book - 08 Light Models" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 08-LightModels - Simple Phong Lighting" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla
$box add $infoBar
$box add .gla -expand 1 -fill 1

$win add $box
$win show

.gla tick { .gla queue_render }

# Keep application running
gcl::mainLoop
