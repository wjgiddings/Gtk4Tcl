#!/usr/bin/tclsh
set project_root [file normalize [file join [file dirname [info script]] .. ..]]
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

puts "Gtk4Tcl project root: $project_root"
gcl::init

if {![info exists ::GL_VERTEX_SHADER]} {
    # Trigger on-demand loading of GL constants via Ghost Dispatcher
    catch {gcl::glGetError}
}
puts "Defined constants: [info globals GL_*]"
# Draws a colorful triangle using Shaders and VBOs.
# Compatible with OpenGL ES 3.2.

set program 0
set vbo 0

set v_shader_src {
    #version 300 es
    uniform float time;
    out vec3 vColor;
    void main() {
        vec2 pos[3] = vec2[](
            vec2(0.0, 0.5),
            vec2(-0.5, -0.5),
            vec2(0.5, -0.5)
        );
        float s = sin(time);
        float c = cos(time);
        mat2 rot = mat2(c, -s, s, c);
        vec2 p = rot * pos[gl_VertexID];
        
        vec3 col[3] = vec3[](
            vec3(1.0, 0.0, 0.0),
            vec3(0.0, 1.0, 0.0),
            vec3(0.0, 0.0, 1.0)
        );
        vColor = col[gl_VertexID];
        gl_Position = vec4(p, 0.0, 1.0);
    }
}

set f_shader_src {
    #version 300 es
    precision mediump float;
    in vec3 vColor;
    out vec4 fragColor;
    void main() {
        fragColor = vec4(vColor, 1.0);
    }
}

proc check_shader {shader type} {
    set status [gcl::malloc 4]
    gcl::glGetShaderiv $shader $::GL_COMPILE_STATUS $status
    if {[gcl::peek $status 0 int] == 0} {
        # Get log (simplified: just report failure for now)
        puts "Shader Compile Error ($type)"
    }
    gcl::free $status
}

proc on_realize {area} {
    global program vbo vao v_shader_src f_shader_src
    
    puts "GLArea Realized (Shader Demo)."
    
    # Compile Shaders
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $v_shader_src
    gcl::glCompileShader $vs
    check_shader $vs "Vertex"
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $f_shader_src
    gcl::glCompileShader $fs
    check_shader $fs "Fragment"
    
    # Link Program
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram $program
    
    set status [gcl::malloc 4]
    gtk_ffi::call glGetProgramiv void uint $program uint $::GL_LINK_STATUS pointer $status
    if {[gcl::peek $status 0 int] == 0} {
        puts "Program Link Error!"
    }
    gcl::free $status

    # Setup Geometry (No VBOs needed for this demo!)
    
    # Global state fixes for 2D triangle
    gcl::glDisable $::GL_CULL_FACE
    gcl::glDisable $::GL_DEPTH_TEST

    set err [$area get_error]
    if {$err ne ""} { puts "Init Error: $err" }
}

set frame 0
proc on_render {area context} {
    global program vbo vao frame
    
    gcl::glClearColor 0.15 0.15 0.2 1.0 ;# Dark Blue-ish Gray
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    if {$program == 0} { return 1 }
    
    gcl::glUseProgram $program
    
    # Update time uniform for rotation
    set time_loc [gcl::glGetUniformLocation $program "time"]
    gcl::glUniform1f $time_loc [expr {$frame * 0.05}]
    incr frame

    # Ensure VAO is bound for this frame
    if {[info exists vao]} {
        gtk_ffi::call glBindVertexArray void uint $vao
    }
    
    gtk_ffi::call glDrawArrays void uint $::GL_TRIANGLES int 0 int 3
    
    return 1
}

set win [gcl::window -title "Gtk4Tcl Modern Shader" -width 400 -height 400]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]

# Use Overlay for stable decorations
set overlay [gcl::overlay]
$overlay configure -child $gla
$win configure -child $overlay

$win show

# Use high-performance native tick callback for v-synced animation
$gla tick {
    $gla queue_render
}

gcl::mainLoop
