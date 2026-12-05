#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
source [file join [file dirname [info script]] vermilion.tcl]
source [file join [file dirname [info script]] graphene3d.tcl]
gcl::init

set ::app_time 0

# gluLookAt-style view matrix (right-handed, camera looks down -Z), built by hand.
# graphene_matrix_init_look_at returned a matrix whose rotation was transposed and
# whose translation was the raw -eye, which is not a valid GL view matrix.
proc lookat {ex ey ez cx cy cz ux uy uz} {
    # z = normalize(eye - center)
    set zx [expr {$ex - $cx}]; set zy [expr {$ey - $cy}]; set zz [expr {$ez - $cz}]
    set l [expr {sqrt($zx*$zx + $zy*$zy + $zz*$zz)}]
    set zx [expr {$zx/$l}]; set zy [expr {$zy/$l}]; set zz [expr {$zz/$l}]
    # x = normalize(up x z)
    set xx [expr {$uy*$zz - $uz*$zy}]
    set xy [expr {$uz*$zx - $ux*$zz}]
    set xz [expr {$ux*$zy - $uy*$zx}]
    set l [expr {sqrt($xx*$xx + $xy*$xy + $xz*$xz)}]
    set xx [expr {$xx/$l}]; set xy [expr {$xy/$l}]; set xz [expr {$xz/$l}]
    # y = z x x
    set yx [expr {$zy*$xz - $zz*$xy}]
    set yy [expr {$zz*$xx - $zx*$xz}]
    set yz [expr {$zx*$xy - $zy*$xx}]

    set tx [expr {-($xx*$ex + $xy*$ey + $xz*$ez)}]
    set ty [expr {-($yx*$ex + $yy*$ey + $yz*$ez)}]
    set tz [expr {-($zx*$ex + $zy*$ey + $zz*$ez)}]

    # Column-major (same memory layout graphene_matrix_to_float produces)
    set vals [list \
        $xx $yx $zx 0.0 \
        $xy $yy $zy 0.0 \
        $xz $yz $zz 0.0 \
        $tx $ty $tz 1.0]
    set fp [gcl::carray::float $vals]
    set mat [graphene3d::alloc_matrix]
    gtk_ffi::call graphene_matrix_init_from_float pointer pointer $mat pointer $fp
    gcl::carray::free $fp
    return $mat
}

proc frustum {left right bottom top zNear zFar} {
    set mat [graphene3d::alloc_matrix]
    gtk_ffi::call graphene_matrix_init_frustum void pointer $mat float $left float $right float $bottom float $top float $zNear float $zFar
    return $mat
}

set shadow_vs {
#version 300 es
uniform mat4 model_view_projection_matrix;
layout (location = 0) in vec4 position;
void main(void)
{
    gl_Position = model_view_projection_matrix * position;
}
}

set shadow_fs {
#version 300 es
precision mediump float;
layout (location = 0) out vec4 color;
void main(void)
{
    color = vec4(1.0);
}
}

set scene_vs {
#version 300 es
uniform mat4 model_matrix;
uniform mat4 view_matrix;
uniform mat4 projection_matrix;
uniform mat4 shadow_matrix;

layout (location = 0) in vec4 position;
layout (location = 1) in vec3 normal;

out vec4 shadow_coord;
out vec3 world_coord;
out vec3 eye_coord;
out vec3 vs_fs_normal;

void main(void)
{
    vec4 world_pos = model_matrix * position;
    vec4 eye_pos = view_matrix * world_pos;
    vec4 clip_pos = projection_matrix * eye_pos;

    world_coord = world_pos.xyz;
    eye_coord = eye_pos.xyz;
    shadow_coord = shadow_matrix * world_pos;
    
    // Approximating mat3(view_matrix * model_matrix) * normal
    // Since we only do translations/rotations, the upper 3x3 is orthonormal.
    // We can just multiply normal by model_matrix and then view_matrix directly.
    vec4 n4 = view_matrix * (model_matrix * vec4(normal, 0.0));
    vs_fs_normal = n4.xyz;

    gl_Position = clip_pos;
}
}

set scene_fs {
#version 300 es
precision highp float;

uniform highp sampler2D depth_texture;
uniform vec3 light_position;

uniform vec3 material_ambient;
uniform vec3 material_diffuse;
uniform vec3 material_specular;
uniform float material_specular_power;

in vec4 shadow_coord;
in vec3 world_coord;
in vec3 eye_coord;
in vec3 vs_fs_normal;

layout (location = 0) out vec4 color;

void main(void)
{
    vec3 N = normalize(vs_fs_normal);
    vec3 L = normalize(light_position - world_coord);
    float LdotN = dot(N, L);
    vec3 R = reflect(-L, N);

    float diffuse = max(LdotN, 0.0);
    float specular = max(pow(max(dot(normalize(-eye_coord), R), 0.0), material_specular_power), 0.0);

    float f = 1.0;
    if (shadow_coord.w > 0.0) {
        vec3 projCoords = shadow_coord.xyz / shadow_coord.w;
        if (projCoords.x >= 0.0 && projCoords.x <= 1.0 &&
            projCoords.y >= 0.0 && projCoords.y <= 1.0 &&
            projCoords.z <= 1.0) {
            
            float closestDepth = texture(depth_texture, projCoords.xy).r;
            float currentDepth = projCoords.z;

            // Linearise depths (light frustum near=1, far=800); non-linear
            // depth is too compressed for a meaningful constant bias.
            const float n = 1.0;
            const float fr = 800.0;
            float zc = closestDepth * 2.0 - 1.0;
            float zr = currentDepth * 2.0 - 1.0;
            float linClosest = 2.0 * n * fr / (fr + n - zc * (fr - n));
            float linCurrent = 2.0 * n * fr / (fr + n - zr * (fr - n));

            // Bias (world units) to prevent shadow acne
            if (linCurrent - 2.0 > linClosest) {
                f = 0.0;
            }
        }
    }

    color = vec4(material_ambient + f * (material_diffuse * diffuse + material_specular * specular), 1.0);
}
}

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
    if {[catch {
        _on_realize $area
    } err]} {
        puts "ERROR IN ON_REALIZE: $err\n$::errorInfo"
        exit
    }
}
proc _on_realize {area} {
    global shadow_vs shadow_fs scene_vs scene_fs
    $area make_current
    vermilion::init
    
    # --- Light Pass Program ---
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $shadow_vs
    gcl::glCompileShader $vs
    check_shader $vs "Shadow Vertex"
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $shadow_fs
    gcl::glCompileShader $fs
    check_shader $fs "Shadow Fragment"
    
    set ::render_light_prog [gcl::glCreateProgram]
    gcl::glAttachShader $::render_light_prog $vs
    gcl::glAttachShader $::render_light_prog $fs
    gcl::glLinkProgram $::render_light_prog
    
    set ::light_mvp_loc [gcl::glGetUniformLocation $::render_light_prog "model_view_projection_matrix"]
    
    # --- Scene Pass Program ---
    set vs2 [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs2 $scene_vs
    gcl::glCompileShader $vs2
    check_shader $vs2 "Scene Vertex"
    
    set fs2 [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs2 $scene_fs
    gcl::glCompileShader $fs2
    check_shader $fs2 "Scene Fragment"
    
    set ::render_scene_prog [gcl::glCreateProgram]
    gcl::glAttachShader $::render_scene_prog $vs2
    gcl::glAttachShader $::render_scene_prog $fs2
    gcl::glLinkProgram $::render_scene_prog
    
    set ::scene_model_loc [gcl::glGetUniformLocation $::render_scene_prog "model_matrix"]
    set ::scene_view_loc [gcl::glGetUniformLocation $::render_scene_prog "view_matrix"]
    set ::scene_proj_loc [gcl::glGetUniformLocation $::render_scene_prog "projection_matrix"]
    set ::scene_shadow_loc [gcl::glGetUniformLocation $::render_scene_prog "shadow_matrix"]
    set ::scene_light_loc [gcl::glGetUniformLocation $::render_scene_prog "light_position"]
    set ::scene_mat_ambient_loc [gcl::glGetUniformLocation $::render_scene_prog "material_ambient"]
    set ::scene_mat_diffuse_loc [gcl::glGetUniformLocation $::render_scene_prog "material_diffuse"]
    set ::scene_mat_spec_loc [gcl::glGetUniformLocation $::render_scene_prog "material_specular"]
    set ::scene_mat_pow_loc [gcl::glGetUniformLocation $::render_scene_prog "material_specular_power"]
    
    gcl::glUseProgram $::render_scene_prog
    set loc [gcl::glGetUniformLocation $::render_scene_prog "depth_texture"]
    gcl::glUniform1i $loc 0
    
    # --- Depth Texture and FBO ---
    set ptr [gcl::malloc 4]
    
    gcl::glGenTextures 1 $ptr
    set ::depth_texture [gcl::peek $ptr 0 int]
    gcl::glBindTexture $::GL_TEXTURE_2D $::depth_texture
    
    set TEX_SIZE 2048
    # GL_DEPTH_COMPONENT32F = 0x8CAC
    # GL_DEPTH_COMPONENT = 0x1902
    # GL_FLOAT = 0x1406
    gtk_ffi::call glTexImage2D void uint $::GL_TEXTURE_2D int 0 int 0x8CAC int $TEX_SIZE int $TEX_SIZE int 0 uint 0x1902 uint 0x1406 pointer 0
    
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER $::GL_LINEAR
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MAG_FILTER $::GL_LINEAR
    
    # GL_TEXTURE_COMPARE_MODE = 0x884C
    # GL_NONE = 0x0000
    gcl::glTexParameteri $::GL_TEXTURE_2D 0x884C 0x0000
    # GL_TEXTURE_COMPARE_FUNC = 0x884D
    gcl::glTexParameteri $::GL_TEXTURE_2D 0x884D 0x0203
    # GL_TEXTURE_WRAP_S = 0x2802, GL_TEXTURE_WRAP_T = 0x2803
    # GL_CLAMP_TO_EDGE = 0x812F
    gcl::glTexParameteri $::GL_TEXTURE_2D 0x2802 0x812F
    gcl::glTexParameteri $::GL_TEXTURE_2D 0x2803 0x812F
    gcl::glBindTexture $::GL_TEXTURE_2D 0
    
    # FBO
    gtk_ffi::call glGenFramebuffers void int 1 pointer $ptr
    set ::depth_fbo [gcl::peek $ptr 0 int]
    gtk_ffi::call glBindFramebuffer void uint 0x8D40 uint $::depth_fbo ;# GL_FRAMEBUFFER
    
    # GL_DEPTH_ATTACHMENT = 0x8D00
    gtk_ffi::call glFramebufferTexture2D void uint 0x8D40 uint 0x8D00 uint $::GL_TEXTURE_2D uint $::depth_texture int 0
    
    set status [gtk_ffi::call glCheckFramebufferStatus uint uint 0x8D40]
    if {$status != 0x8CD5} {
        puts "FBO INCOMPLETE: [format %X $status]"
    }
    
    # glDrawBuffer(GL_NONE) to tell OpenGL we only care about depth
    # glDrawBuffers is supported in ES 3.0
    set noneBuf [gcl::malloc 4]
    gcl::poke $noneBuf 0 uint 0 ;# GL_NONE
    gtk_ffi::call glDrawBuffers void int 1 pointer $noneBuf
    gcl::free $noneBuf
    # For GLES 3.0, glReadBuffer is also needed:
    gtk_ffi::call glReadBuffer void uint 0 ;# GL_NONE
    
    gtk_ffi::call glBindFramebuffer void uint 0x8D40 uint 0
    
    # --- Ground Plane ---
    set ::ground_vertices [list \
        -500.0 -50.0 -500.0 1.0 \
        -500.0 -50.0  500.0 1.0 \
         500.0 -50.0  500.0 1.0 \
         500.0 -50.0 -500.0 1.0]
         
    set ::ground_normals [list \
         0.0 1.0 0.0 \
         0.0 1.0 0.0 \
         0.0 1.0 0.0 \
         0.0 1.0 0.0]
         
    gtk_ffi::call glGenVertexArrays void int 1 pointer $ptr
    set ::ground_vao [gcl::peek $ptr 0 int]
    gcl::glGenBuffers 1 $ptr
    set ::ground_vbo [gcl::peek $ptr 0 int]
    gcl::free $ptr
    
    gcl::glBindVertexArray $::ground_vao
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::ground_vbo
    
    # Vertices (16 floats) + Normals (12 floats) = 28 floats = 112 bytes
    set vPtr [gcl::carray::float $::ground_vertices]
    set nPtr [gcl::carray::float $::ground_normals]
    
    gcl::glBufferData $::GL_ARRAY_BUFFER 112 0 0x88E4
    gtk_ffi::call glBufferSubData void uint $::GL_ARRAY_BUFFER int 0 int 64 pointer $vPtr
    gtk_ffi::call glBufferSubData void uint $::GL_ARRAY_BUFFER int 64 int 48 pointer $nPtr
    
    gcl::carray::free $vPtr
    gcl::carray::free $nPtr
    
    gcl::glVertexAttribPointer 0 4 $::GL_FLOAT 0 0 0
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 0 64
    gcl::glEnableVertexAttribArray 0
    gcl::glEnableVertexAttribArray 1
    
    # --- Armadillo Model ---
    set ::object [vermilion::load_vbm "/home/wjgiddings/Downloads/OGLPG-9th-Edition/OGLPG-9th-Edition/bin/media/armadillo_low.vbm" 0 1 2]
}

proc draw_scene {depth_only} {
    if {!$depth_only} {
        gtk_ffi::call glUniform3f void int $::scene_mat_ambient_loc float 0.1 float 0.0 float 0.2
        gtk_ffi::call glUniform3f void int $::scene_mat_diffuse_loc float 0.3 float 0.2 float 0.8
        gtk_ffi::call glUniform3f void int $::scene_mat_spec_loc float 1.0 float 1.0 float 1.0
        gtk_ffi::call glUniform1f void int $::scene_mat_pow_loc float 25.0
    }
    vermilion::render $::object 0 0
    
    if {!$depth_only} {
        gtk_ffi::call glUniform3f void int $::scene_mat_ambient_loc float 0.1 float 0.1 float 0.1
        gtk_ffi::call glUniform3f void int $::scene_mat_diffuse_loc float 0.1 float 0.5 float 0.1
        gtk_ffi::call glUniform3f void int $::scene_mat_spec_loc float 0.1 float 0.1 float 0.1
        gtk_ffi::call glUniform1f void int $::scene_mat_pow_loc float 3.0
    }
    
    gcl::glBindVertexArray $::ground_vao
    gtk_ffi::call glDrawArrays void uint 0x0006 int 0 int 4 ;# GL_TRIANGLE_FAN
    gcl::glBindVertexArray 0
}

proc on_render {area context} {
    $area make_current
    
    set t [expr {double($::app_time & 0xFFFF) / double(0xFFFF)}]
    
    set light_pos_x [expr {sin($t * 6.0 * 3.141592) * 300.0}]
    set light_pos_y 200.0
    set light_pos_z [expr {cos($t * 4.0 * 3.141592) * 100.0 + 250.0}]

    # Live readout of the animated values (refreshed every 4 frames)
    if {[info exists ::stat_lbl] && (($::app_time / 16) % 4) == 0} {
        set rot_y [expr {fmod($t * 720.0, 360.0)}]
        $::stat_lbl configure -text [format "Armadillo Y rotation: %6.1f\u00b0    Light  x: %7.1f   y: %6.1f   z: %7.1f" $rot_y $light_pos_x $light_pos_y $light_pos_z]
    }
    
    set width [gtk_ffi::call gtk_widget_get_width int pointer [$area pointer]]
    set height [gtk_ffi::call gtk_widget_get_height int pointer [$area pointer]]
    if {$width == 0} { set width 1 }
    set aspect [expr {double($height) / double($width)}]
    
    gcl::glEnable $::GL_CULL_FACE
    gcl::glEnable $::GL_DEPTH_TEST
    
    # 0x0203 = GL_LEQUAL
    gtk_ffi::call glDepthFunc void uint 0x0203
    
    # Save the GTK Framebuffer Object so we can restore it later!
    set fboPtr [gcl::malloc 4]
    gcl::glGetIntegerv 0x8CA6 $fboPtr ;# GL_FRAMEBUFFER_BINDING
    set gtk_fbo [gcl::peek $fboPtr 0 int]
    gcl::free $fboPtr
    
    # --- Matrices ---
    set scene_model_matrix [graphene3d::rotate [expr {$t * 720.0}] 0.0 1.0 0.0]
    set scene_view_matrix [graphene3d::translate 0.0 0.0 -300.0]
    set scene_projection_matrix [frustum -1.0 1.0 [expr {-1.0 * $aspect}] $aspect 1.0 800.0]
    
    set m_s [graphene3d::scale 0.5 0.5 0.5]
    set m_t [graphene3d::translate 0.5 0.5 0.5]
    set scale_bias_matrix [graphene3d::multiply $m_s $m_t]
    graphene3d::free_matrix $m_s
    graphene3d::free_matrix $m_t
    
    set light_view_matrix [lookat $light_pos_x $light_pos_y $light_pos_z 0.0 0.0 0.0 0.0 1.0 0.0]
    set light_projection_matrix [frustum -1.0 1.0 -1.0 1.0 1.0 800.0]
    
    # --- LIGHT PASS ---
    gcl::glUseProgram $::render_light_prog
    
    # light_projection_matrix * light_view_matrix * scene_model_matrix
    # In Graphene, multiply A B computes A * B. Because of the transpose when passing to OpenGL, we multiply in reverse order!
    set l_vp [graphene3d::multiply $light_view_matrix $light_projection_matrix]
    set l_mvp [graphene3d::multiply $scene_model_matrix $l_vp]
    
    set mvp_f [graphene3d::to_float $l_mvp]
    gtk_ffi::call glUniformMatrix4fv void int $::light_mvp_loc int 1 uint 0 pointer $mvp_f
    
    gtk_ffi::call glBindFramebuffer void uint 0x8D40 uint $::depth_fbo
    gtk_ffi::call glViewport void int 0 int 0 int 2048 int 2048
    
    gtk_ffi::call glClearDepthf void float 1.0
    gcl::glClear $::GL_DEPTH_BUFFER_BIT
    
    # 0x8037 = GL_POLYGON_OFFSET_FILL
    # gcl::glEnable 0x8037
    # gtk_ffi::call glPolygonOffset void float 2.0 float 4.0
    
    # Unbind texture to avoid feedback loop
    gcl::glBindTexture $::GL_TEXTURE_2D 0
    
    draw_scene 1
    
    gtk_ffi::call glDisable void uint 0x8037
    
    # --- SCENE PASS ---
    gtk_ffi::call glBindFramebuffer void uint 0x8D40 uint $gtk_fbo
    gtk_ffi::call glViewport void int 0 int 0 int $width int $height
    
    gtk_ffi::call glClearColor void float 0.2 float 0.2 float 0.4 float 1.0
    
    gcl::glUseProgram $::render_scene_prog
    gcl::glClear [expr {$::GL_DEPTH_BUFFER_BIT | $::GL_COLOR_BUFFER_BIT}]
    
    set sm_f [graphene3d::to_float $scene_model_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $::scene_model_loc int 1 uint 0 pointer $sm_f
    
    set sv_f [graphene3d::to_float $scene_view_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $::scene_view_loc int 1 uint 0 pointer $sv_f
    
    set sp_f [graphene3d::to_float $scene_projection_matrix]
    gtk_ffi::call glUniformMatrix4fv void int $::scene_proj_loc int 1 uint 0 pointer $sp_f
    
    # shadow_matrix = scale_bias_matrix * light_projection_matrix * light_view_matrix
    # In Graphene:
    set sh_1 [graphene3d::multiply $light_view_matrix $light_projection_matrix]
    set sh_2 [graphene3d::multiply $sh_1 $scale_bias_matrix]
    set sh_f [graphene3d::to_float $sh_2]
    gtk_ffi::call glUniformMatrix4fv void int $::scene_shadow_loc int 1 uint 0 pointer $sh_f
    
    gtk_ffi::call glUniform3f void int $::scene_light_loc float $light_pos_x float $light_pos_y float $light_pos_z
    
    gcl::glBindTexture $::GL_TEXTURE_2D $::depth_texture
    
    draw_scene 0
    
    gcl::free $mvp_f
    gcl::free $sm_f
    gcl::free $sv_f
    gcl::free $sp_f
    gcl::free $sh_f
    
    graphene3d::free_matrix $scene_model_matrix
    graphene3d::free_matrix $scene_view_matrix
    graphene3d::free_matrix $scene_projection_matrix
    graphene3d::free_matrix $scale_bias_matrix
    graphene3d::free_matrix $light_view_matrix
    graphene3d::free_matrix $light_projection_matrix
    graphene3d::free_matrix $l_vp
    graphene3d::free_matrix $l_mvp
    graphene3d::free_matrix $sh_1
    graphene3d::free_matrix $sh_2
    
    set ::app_time [expr {$::app_time + 16}]
    
    return 1
}

set win [gcl::window -title "Red Book - 04 Shadow Mapping" -width 800 -height 600]
set box [gcl::box -orientation vertical]
set infoBar [gcl::label -text "<b>Info:</b> 04-ShadowMap - Multipass Rendering with Framebuffer Depth Maps" -useMarkup 1 -style "label { padding: 8px; background: #313244; color: #cdd6f4; font-family: monospace; border-bottom: 2px solid #b4befe; }"]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla
set ::stat_lbl [gcl::label -text "" -style "label { padding: 6px 8px; background: #1e1e2e; color: #a6e3a1; font-family: monospace; font-weight: bold; }"]
$box add $infoBar
$box add $::stat_lbl
$box add .gla -expand 1 -fill 1
$win add $box
$win show
.gla tick { .gla queue_render }
gcl::mainLoop
