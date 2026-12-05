#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

set win [gcl::window -title "Test" -width 200 -height 200]
set gla [gcl::glArea -autoRender 1 -onRealize "test_shaders %W" -widthRequest 200 -heightRequest 200]

proc test_shaders {area} {
    $area make_current
    
    # Get GL Version using glGetString(7938) -> GL_VERSION
    set ptr [gtk_ffi::call glGetString pointer uint 7938]
    if {$ptr != 0} {
        puts "GL_VERSION: [gtk_ffi::call g_strdup string pointer $ptr]"
    }
    
    set vss "
        #version 330 core
        layout (location = 0) in vec3 aPos;
        void main() { gl_Position = vec4(aPos, 1.0); }
    "
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $vss
    gcl::glCompileShader $vs
    
    set statusPtr [gcl::malloc 4]
    gcl::glGetShaderiv $vs $::GL_COMPILE_STATUS $statusPtr
    set status [gcl::peek $statusPtr 0 int]
    gcl::free $statusPtr
    
    puts "Vertex Shader Compile Status: $status"
    
    exit
}

$win configure -child $gla
$win show
gcl::mainLoop
