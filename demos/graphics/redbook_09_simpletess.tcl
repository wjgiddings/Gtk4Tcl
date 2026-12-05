#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
source [file join [file dirname [info script]] graphene3d.tcl]

gcl::init

set simple_vert {
#version 320 es
layout(location = 0) in vec2 vPosition;
void main() {
    gl_Position = vec4(vPosition, 0.0, 1.0);
}
}

set simple_cont {
#version 320 es
layout (vertices = 4) out;
void main() {
    gl_TessLevelInner[0] = 8.0;
    gl_TessLevelInner[1] = 8.0;
    gl_TessLevelOuter[0] = 4.0;
    gl_TessLevelOuter[1] = 4.0;
    gl_TessLevelOuter[2] = 4.0;
    gl_TessLevelOuter[3] = 4.0;
    gl_out[gl_InvocationID].gl_Position = gl_in[gl_InvocationID].gl_Position;
}
}

set simple_eval {
#version 320 es
precision mediump float;
layout (quads, equal_spacing, ccw) in;
uniform mat4 MV;
uniform mat4 P;
#define M_PI 3.14159265358979323846

float Hanning(vec2 p) {
    p -= 0.5; // map unit square to [-.5, .5]
    float r = length(p);
    r = cos(M_PI * r / 2.0);
    r *= r;
    return r;
}

void main() {
    float u = gl_TessCoord.x;
    float v = gl_TessCoord.y;
#define p(i) gl_in[i].gl_Position

    vec4 pos = v*(u*p(0) + (1.0-u)*p(1)) + (1.0-v)*(u*p(3) + (1.0-u)*p(2));
    pos.z = Hanning(gl_TessCoord.xy);
    
    gl_Position = P * MV * pos;
}
}

set simple_frag {
#version 320 es
precision mediump float;
out vec4 fColor;
void main() {
    fColor = (1.0 - gl_FragCoord.z) * vec4(1.0, 0.0, 1.0, 1.0);
}
}

set simple_geom {
#version 320 es
layout(triangles) in;
layout(line_strip, max_vertices = 4) out;
void main() {
    gl_Position = gl_in[0].gl_Position; EmitVertex();
    gl_Position = gl_in[1].gl_Position; EmitVertex();
    gl_Position = gl_in[2].gl_Position; EmitVertex();
    gl_Position = gl_in[0].gl_Position; EmitVertex();
    EndPrimitive();
}
}

set ::wireframe 0

proc check_shader {shader name} {
    set ptr [gcl::malloc 4]
    gcl::glGetShaderiv $shader $::GL_COMPILE_STATUS $ptr
    if {[gcl::peek $ptr 0 int] == 0} {
        set log [gcl::malloc 1024]
        gtk_ffi::call glGetShaderInfoLog void uint $shader int 1024 pointer 0 pointer $log
        puts "$name Shader Error: [gtk_ffi::call g_strdup string pointer $log]"
        gcl::free $log
    }
    gcl::free $ptr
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
    
    set ptr [gcl::malloc 4]
    
    set ::program [gcl::glCreateProgram]
    
    # 1. Vertex Shader
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $::simple_vert
    gcl::glCompileShader $vs
    check_shader $vs "Vertex"
    
    # 2. Tessellation Control Shader (0x8E88)
    set tcs [gcl::glCreateShader 0x8E88]
    gcl::glShaderSource $tcs $::simple_cont
    gcl::glCompileShader $tcs
    check_shader $tcs "TessControl"
    
    # 3. Tessellation Evaluation Shader (0x8E87)
    set tes [gcl::glCreateShader 0x8E87]
    gcl::glShaderSource $tes $::simple_eval
    gcl::glCompileShader $tes
    check_shader $tes "TessEval"
    
    # 4. Fragment Shader
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $::simple_frag
    gcl::glCompileShader $fs
    check_shader $fs "Fragment"
    
    # 5. Geometry Shader (0x8DD9) for Wireframe
    set gs [gcl::glCreateShader 0x8DD9]
    gcl::glShaderSource $gs $::simple_geom
    gcl::glCompileShader $gs
    check_shader $gs "Geometry"
    
    # Program Fill
    set ::program_fill [gcl::glCreateProgram]
    gcl::glAttachShader $::program_fill $vs
    gcl::glAttachShader $::program_fill $tcs
    gcl::glAttachShader $::program_fill $tes
    gcl::glAttachShader $::program_fill $fs
    gcl::glLinkProgram $::program_fill
    
    # Program Wireframe
    set ::program_wire [gcl::glCreateProgram]
    gcl::glAttachShader $::program_wire $vs
    gcl::glAttachShader $::program_wire $tcs
    gcl::glAttachShader $::program_wire $tes
    gcl::glAttachShader $::program_wire $gs
    gcl::glAttachShader $::program_wire $fs
    gcl::glLinkProgram $::program_wire
    
    # Check link status
    gcl::glGetProgramiv $::program_fill $::GL_LINK_STATUS $ptr
    if {[gcl::peek $ptr 0 int] == 0} {
        set log [gcl::malloc 1024]
        gtk_ffi::call glGetProgramInfoLog void uint $::program_fill int 1024 pointer 0 pointer $log
        puts "Program Fill Link Error: [gtk_ffi::call g_strdup string pointer $log]"
        gcl::free $log
    }
    
    gcl::glGetProgramiv $::program_wire $::GL_LINK_STATUS $ptr
    if {[gcl::peek $ptr 0 int] == 0} {
        set log [gcl::malloc 1024]
        gtk_ffi::call glGetProgramInfoLog void uint $::program_wire int 1024 pointer 0 pointer $log
        puts "Program Wire Link Error: [gtk_ffi::call g_strdup string pointer $log]"
        gcl::free $log
    }
    gcl::free $ptr
    
    set ::mv_loc_fill [gtk_ffi::call glGetUniformLocation int uint $::program_fill string "MV"]
    set ::p_loc_fill [gtk_ffi::call glGetUniformLocation int uint $::program_fill string "P"]
    set ::mv_loc_wire [gtk_ffi::call glGetUniformLocation int uint $::program_wire string "MV"]
    set ::p_loc_wire [gtk_ffi::call glGetUniformLocation int uint $::program_wire string "P"]
    
    # Create VAO
    set vaoPtr [gcl::malloc 4]
    gtk_ffi::call glGenVertexArrays void int 1 pointer $vaoPtr
    set ::vao [gcl::peek $vaoPtr 0 uint]
    gcl::glBindVertexArray $::vao
    
    # Create VBO
    gtk_ffi::call glGenBuffers void int 1 pointer $vaoPtr
    set ::vbo [gcl::peek $vaoPtr 0 uint]
    gcl::free $vaoPtr
    
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::vbo
    
    # 4 vertices (x, y)
    set vertex_data [binary format f* {
        -0.5 -0.5
         0.5 -0.5
         0.5  0.5
        -0.5  0.5
    }]
    
    set vPtr [gcl::malloc [string length $vertex_data]]
    gtk_ffi::put_data $vPtr $vertex_data
    gtk_ffi::call glBufferData void uint $::GL_ARRAY_BUFFER int [string length $vertex_data] pointer $vPtr uint 0x88E4 ;# GL_STATIC_DRAW
    gcl::free $vPtr
    
    # We use program_fill to get the attribute location (or we could just use 0 since we hardcoded layout(location=0))
    set vPosition [gtk_ffi::call glGetAttribLocation int uint $::program_fill string "vPosition"]
    gtk_ffi::call glEnableVertexAttribArray void uint $vPosition
    gtk_ffi::call glVertexAttribPointer void uint $vPosition int 2 uint 0x1406 uint 0 int 0 pointer 0
    
    # GL_PATCH_VERTICES = 0x8E22
    gtk_ffi::call glPatchParameteri void uint 0x8E22 int 4
}

set ::start_time [clock milliseconds]

proc on_render {area context} {
    set current_time [clock milliseconds]
    set t [expr {double($current_time - $::start_time) / 1000.0}]
    
    $area make_current
    
    gtk_ffi::call glClearColor void float 0.0 float 0.0 float 0.0 float 1.0
    gtk_ffi::call glClearDepthf void float 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    gtk_ffi::call glEnable void uint 0x0B71 ;# GL_DEPTH_TEST
    
    if {$::wireframe} {
        gcl::glUseProgram $::program_wire
        set prog $::program_wire
        set mv_loc $::mv_loc_wire
        set p_loc $::p_loc_wire
    } else {
        gcl::glUseProgram $::program_fill
        set prog $::program_fill
        set mv_loc $::mv_loc_fill
        set p_loc $::p_loc_fill
    }
    
    gcl::glBindVertexArray $::vao
    
    set m_trans [graphene3d::translate 0.0 0.0 -2.0]
    set m_rot_x [graphene3d::rotate -50.0 1.0 0.0 0.0]
    set m_rot_z [graphene3d::rotate [expr {20.0 * $t}] 0.0 0.0 1.0]

    # The correct order is to apply rotation first, then translation!
    # Because graphene3d::multiply A B computes A * B, and OpenGL uses column-vector M * v,
    # the transformations apply from right to left! 
    # Actually wait: in graphene3d (from earlier demos), multiply Rot Trans gives Rot * Trans, which mathematically is Rot * Trans.
    # Add a local translation to center the object on the Z-axis (since Z ranges from 0 to 1)
    set m_local_trans [graphene3d::translate 0.0 0.0 -0.5]
    
    # Graphene matrices are row-major, so OpenGL interprets them transposed.
    # To get OpenGL: Trans * Rot_x * Rot_z * LocalTrans
    # We need Graphene: LocalTrans * Rot_z * Rot_x * Trans
    set mv_matrix [graphene3d::multiply $m_local_trans $m_rot_z]
    set mv_matrix [graphene3d::multiply $mv_matrix $m_rot_x]
    set mv_matrix [graphene3d::multiply $mv_matrix $m_trans]
    
    # Free the temporary local matrix if possible, but our multiply proc allocates and we don't have free_matrix hooked up automatically here.
    gcl::free $m_local_trans
    
    # aspect ratio handling
    set width [$area width]
    set height [$area height]
    set aspect 1.0
    if {$height > 0} { set aspect [expr {double($width) / $height}] }
    
    set prj_matrix [graphene3d::perspective 60.0 $aspect 1.0 3.0]
    
    set mv_ptr [graphene3d::to_float $mv_matrix]
    set prj_ptr [graphene3d::to_float $prj_matrix]
    
    gtk_ffi::call glUniformMatrix4fv void int $mv_loc int 1 uint 0 pointer $mv_ptr
    gtk_ffi::call glUniformMatrix4fv void int $p_loc int 1 uint 0 pointer $prj_ptr
    
    gcl::free $mv_ptr
    gcl::free $prj_ptr
    
    # GL_PATCHES = 0x000E
    gtk_ffi::call glDrawArrays void uint 0x000E int 0 int 4
    
    # Clear any pending GL errors
    while {[gtk_ffi::call glGetError uint] != 0} {}
    
    return 1
}

set win [gcl::window -title "Red Book - 09 Simple Tessellation" -width 800 -height 600]
set box [gcl::box -orientation vertical]

set headerBox [gcl::box -orientation horizontal -spacing 10]
set infoBar [gcl::label -text "<b>Info:</b> 09-SimpleTess - Tessellation Shaders" -useMarkup 1 -style "label { padding: 8px; color: #cdd6f4; font-family: monospace; }"]
set check [gcl::button -label "Toggle Wireframe" -onClicked {
    set ::wireframe [expr {!$::wireframe}]
    puts "Wireframe clicked! State: $::wireframe"
}]
$headerBox add $infoBar -expand 1 -fill 1
$headerBox add $check -expand 0

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla
$box add $headerBox
$box add .gla -expand 1 -fill 1

$win add $box
$win show

.gla tick { .gla queue_render }

# Keep application running
gcl::mainLoop
