#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. .. src]]]
package require Gtk4Tcl
source [file join [file dirname [info script]] .. graphene3d.tcl]

gcl::init

set ::vertices [dict create]
set ::faces {}
set ::vertex_data ""
set ::wireframe 0
if {[info exists ::env(D3D_MODE)]} { set ::wireframe $::env(D3D_MODE) }
# Eye-space depth biases (fractions of object size) for hidden-line mode: fill pushed away, edges pulled closer
set ::fill_bias [expr {[info exists ::env(D3D_FILLB)] ? $::env(D3D_FILLB) : 0.0}]
set ::line_bias [expr {[info exists ::env(D3D_LINEB)] ? $::env(D3D_LINEB) : 0.002}]
set ::num_vertices 0
set ::line_data ""
set ::num_line_vertices 0
# Viewpoint in spherical coordinates, as in Ammeraal's D3D:
#   theta = azimuth about the Z axis, phi = polar angle from the +Z axis,
#   rho   = distance from the origin (as a multiple of the object's size).
set ::theta 30.0
set ::phi 65.0
set ::rho 3.0
set ::perspective 1

proc load_dat {filename} {
    set fd [open $filename r]
    set content [read $fd]
    close $fd

    set ::vertices [dict create]
    set ::faces {}
    set current_face {}

    set mode "vertices"
    foreach line [split $content \n] {
        set line [string trim $line]
        if {$line eq ""} continue
        if {$line eq "Faces:"} {
            set mode "faces"
            continue
        }

        if {$mode eq "vertices"} {
            if {[scan $line "%d %f %f %f" id x y z] == 4} {
                dict set ::vertices $id [list $x $y $z]
            }
        } else {
            set line [string map { . " . " # " # " } $line]
            foreach token [split $line " \t"] {
                if {$token eq ""} continue
                if {$token eq "." || $token eq "#"} {
                    if {[llength $current_face] >= 3} {
                        lappend ::faces $current_face
                    }
                    set current_face {}
                } else {
                    lappend current_face [expr {abs($token)}]
                }
            }
        }
    }

    # Triangulate and build vertex buffer
    set ::vertex_data ""
    set ::num_vertices 0

    foreach face $::faces {
        set v0 [lindex $face 0]
        for {set i 1} {$i < [llength $face] - 1} {incr i} {
            set v1 [lindex $face $i]
            set v2 [lindex $face [expr {$i+1}]]
            
            foreach v [list $v0 $v1 $v2] {
                if {[dict exists $::vertices $v]} {
                    set coords [dict get $::vertices $v]
                    lassign $coords x y z
                    append ::vertex_data [binary format fff $x $y $z]
                    incr ::num_vertices
                }
            }
        }
    }
    # Polygon outlines for wireframe mode (GLES has no glPolygonMode): GL_LINES pairs
    set ::line_data ""
    set ::num_line_vertices 0
    foreach face $::faces {
        set n [llength $face]
        for {set i 0} {$i < $n} {incr i} {
            set a [lindex $face $i]
            set b [lindex $face [expr {($i+1) % $n}]]
            if {[dict exists $::vertices $a] && [dict exists $::vertices $b]} {
                foreach v [list $a $b] {
                    lassign [dict get $::vertices $v] x y z
                    append ::line_data [binary format fff $x $y $z]
                    incr ::num_line_vertices
                }
            }
        }
    }
    puts "Loaded $filename: [dict size $::vertices] vertices, [llength $::faces] faces, $::num_vertices GL vertices."
    
    # Reload buffers if GL is ready
    if {[info exists ::vbo]} {
        upload_buffer $::vbo $::vertex_data
        upload_buffer $::vbo_lines $::line_data
    }
}

proc upload_buffer {buf data} {
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $buf
    if {[string length $data] == 0} return
    set vPtr [gcl::malloc [string length $data]]
    gtk_ffi::put_data $vPtr $data
    gtk_ffi::call glBufferData void uint $::GL_ARRAY_BUFFER int [string length $data] pointer $vPtr uint 0x88E4
    gcl::free $vPtr
}

set simple_vert {
#version 320 es
layout(location = 0) in vec3 vPosition;
uniform mat4 MV;
uniform mat4 P;
uniform float zbias;
out vec3 fPos;
void main() {
    fPos = vPosition;
    vec4 eye = MV * vec4(vPosition, 1.0);
    // Bias along the view direction in world units (+ = towards the viewer, -z is forward)
    eye.z += zbias;
    gl_Position = P * eye;
}
}

set simple_frag {
#version 320 es
precision mediump float;
in vec3 fPos;
out vec4 fColor;
uniform int wireframe;
void main() {
    if (wireframe == 2) {
        fColor = vec4(0.1, 0.1, 0.2, 1.0); // hidden-line pass: match background
    } else if (wireframe == 1) {
        fColor = vec4(0.0, 1.0, 0.0, 1.0); // Green wireframe
    } else {
        // Simple directional lighting based on position derivatives (flat shading)
        vec3 dx = dFdx(fPos);
        vec3 dy = dFdy(fPos);
        vec3 normal = normalize(cross(dx, dy));
        vec3 lightDir = normalize(vec3(0.5, 1.0, 1.0));
        float diff = max(dot(normal, lightDir), 0.2);
        fColor = vec4(diff, diff, diff, 1.0);
    }
}
}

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
    $area make_current
    
    set ::program [gcl::glCreateProgram]
    
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $::simple_vert
    gcl::glCompileShader $vs
    check_shader $vs "Vertex"
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $::simple_frag
    gcl::glCompileShader $fs
    check_shader $fs "Fragment"
    
    gcl::glAttachShader $::program $vs
    gcl::glAttachShader $::program $fs
    gcl::glLinkProgram $::program
    
    set ::mv_loc [gtk_ffi::call glGetUniformLocation int uint $::program string "MV"]
    set ::p_loc [gtk_ffi::call glGetUniformLocation int uint $::program string "P"]
    set ::wire_loc [gtk_ffi::call glGetUniformLocation int uint $::program string "wireframe"]
    set ::zbias_loc [gtk_ffi::call glGetUniformLocation int uint $::program string "zbias"]
    
    set vaoPtr [gcl::malloc 8]
    gtk_ffi::call glGenVertexArrays void int 1 pointer $vaoPtr
    set ::vao [gcl::peek $vaoPtr 0 int]
    gcl::glBindVertexArray $::vao
    
    # NB: gcl::peek with type uint returns "" - read GL names back as int.
    gtk_ffi::call glGenBuffers void int 2 pointer $vaoPtr
    set ::vbo       [gcl::peek $vaoPtr 0 int]
    set ::vbo_lines [gcl::peek $vaoPtr 4 int]
    gcl::free $vaoPtr
    
    upload_buffer $::vbo_lines $::line_data
    upload_buffer $::vbo $::vertex_data
    
    gtk_ffi::call glEnableVertexAttribArray void uint 0
    gtk_ffi::call glVertexAttribPointer void uint 0 int 3 uint 0x1406 uint 0 int 0 pointer 0
}

proc vcross {a b} {
    lassign $a ax ay az
    lassign $b bx by bz
    return [list [expr {$ay*$bz - $az*$by}] [expr {$az*$bx - $ax*$bz}] [expr {$ax*$by - $ay*$bx}]]
}

proc vnorm {v} {
    lassign $v x y z
    set l [expr {sqrt($x*$x + $y*$y + $z*$z)}]
    if {$l == 0.0} { return {0.0 0.0 0.0} }
    return [list [expr {$x/$l}] [expr {$y/$l}] [expr {$z/$l}]]
}

proc draw_triangles {} {
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::vbo
    gtk_ffi::call glVertexAttribPointer void uint 0 int 3 uint 0x1406 uint 0 int 0 pointer 0
    gtk_ffi::call glDrawArrays void uint 0x0004 int 0 int $::num_vertices ;# GL_TRIANGLES
}

proc draw_lines {} {
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $::vbo_lines
    gtk_ffi::call glVertexAttribPointer void uint 0 int 3 uint 0x1406 uint 0 int 0 pointer 0
    gtk_ffi::call glDrawArrays void uint 0x0001 int 0 int $::num_line_vertices ;# GL_LINES
}

proc on_render {area context} {
    $area make_current
    
    gtk_ffi::call glClearColor void float 0.1 float 0.1 float 0.2 float 1.0
    gtk_ffi::call glClearDepthf void float 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    gtk_ffi::call glEnable void uint 0x0B71 ;# GL_DEPTH_TEST
    
    
    gcl::glUseProgram $::program
    gcl::glBindVertexArray $::vao
    
    gtk_ffi::call glUniform1i void int $::wire_loc int $::wireframe

    # Object size (largest absolute coordinate) sets the viewing scale
    set max_coord 1.0
    foreach {id coords} $::vertices {
        lassign $coords x y z
        set max_coord [expr {max($max_coord, abs($x), abs($y), abs($z))}]
    }

    # Eye position from spherical viewpoint (rho, theta, phi); looking at origin, Z up
    set pi 3.14159265358979
    set th [expr {$::theta * $pi / 180.0}]
    set ph [expr {$::phi * $pi / 180.0}]
    set dist [expr {$::rho * $max_coord}]
    set ex [expr {$dist * sin($ph) * cos($th)}]
    set ey [expr {$dist * sin($ph) * sin($th)}]
    set ez [expr {$dist * cos($ph)}]

    # lookAt: f = forward, s = right, u = true up
    lassign [vnorm [list [expr {-$ex}] [expr {-$ey}] [expr {-$ez}]]] fx fy fz
    lassign [vnorm [vcross [list $fx $fy $fz] {0.0 0.0 1.0}]] sx sy sz
    lassign [vcross [list $sx $sy $sz] [list $fx $fy $fz]] ux uy uz
    # column-major view matrix
    set view [list \
        $sx $ux [expr {-$fx}] 0.0 \
        $sy $uy [expr {-$fy}] 0.0 \
        $sz $uz [expr {-$fz}] 0.0 \
        [expr {-($sx*$ex + $sy*$ey + $sz*$ez)}] \
        [expr {-($ux*$ex + $uy*$ey + $uz*$ez)}] \
        [expr {  $fx*$ex + $fy*$ey + $fz*$ez}] 1.0]

    set width [$area width]
    set height [$area height]
    set aspect 1.0
    if {$height > 0} { set aspect [expr {double($width) / $height}] }
    set near [expr {0.05 * $max_coord}]
    set far  [expr {($dist + 4.0 * $max_coord)}]
    if {$::perspective} {
        set prj_matrix [graphene3d::perspective 40.0 $aspect $near $far]
    } else {
        # Orthographic: distance acts as zoom
        set hh [expr {0.5 * $::rho * $max_coord}]
        set hw [expr {$hh * $aspect}]
        set prj_matrix [graphene3d::ortho [expr {-$hw}] $hw [expr {-$hh}] $hh $near $far]
    }

    set mv_ptr [gcl::carray::float $view]
    set prj_ptr [graphene3d::to_float $prj_matrix]
    graphene3d::free_matrix $prj_matrix

    gtk_ffi::call glUniformMatrix4fv void int $::mv_loc int 1 uint 0 pointer $mv_ptr
    gtk_ffi::call glUniformMatrix4fv void int $::p_loc int 1 uint 0 pointer $prj_ptr

    gcl::carray::free $mv_ptr
    gcl::free $prj_ptr
    
    # Display modes (::wireframe): 0 = solid, 1 = wireframe, 2 = hidden-line removal
    gtk_ffi::call glUniform1f void int $::zbias_loc float 0.0
    switch -- $::wireframe {
        1 {
            gtk_ffi::call glUniform1i void int $::wire_loc int 1
            if {$::num_line_vertices > 0} { draw_lines }
        }
        2 {
            # Pass 1: faces in background colour fill the depth buffer (pushed back slightly)
            gtk_ffi::call glUniform1i void int $::wire_loc int 2
            gtk_ffi::call glUniform1f void int $::zbias_loc float [expr {-$::fill_bias * $max_coord}]
            gtk_ffi::call glEnable void uint 0x8037 ;# GL_POLYGON_OFFSET_FILL
            gtk_ffi::call glPolygonOffset void float 2.0 float 2.0
            if {$::num_vertices > 0} { draw_triangles }
            gtk_ffi::call glDisable void uint 0x8037
            # Pass 2: edges, biased towards the viewer and depth-tested so hidden edges vanish
            gtk_ffi::call glUniform1i void int $::wire_loc int 1
            gtk_ffi::call glUniform1f void int $::zbias_loc float [expr {$::line_bias * $max_coord}]
            gtk_ffi::call glDepthFunc void uint 0x0203 ;# GL_LEQUAL
            if {$::num_line_vertices > 0} { draw_lines }
            gtk_ffi::call glDepthFunc void uint 0x0201 ;# GL_LESS
            gtk_ffi::call glUniform1f void int $::zbias_loc float 0.0
        }
        default {
            gtk_ffi::call glUniform1i void int $::wire_loc int 0
            if {$::num_vertices > 0} { draw_triangles }
        }
    }
    
    return 1
}

set ::data_dir [file normalize [file join [file dirname [info script]] src]]

proc resolve_dat {name} {
    # Try as given (absolute or relative to cwd), then relative to src/, case-insensitively
    if {[file exists $name]} { return [file normalize $name] }
    foreach cand [list $name [string tolower $name] [string toupper $name]] {
        set p [file join $::data_dir $cand]
        if {[file exists $p]} { return $p }
    }
    return ""
}

proc do_load {entry} {
    set name [$entry get text]
    set path [resolve_dat $name]
    if {$path ne ""} {
        load_dat $path
        .gla queue_render
    } else {
        puts "File not found: $name (searched cwd and $::data_dir)"
    }
}

set win [gcl::window -title "Ammeraal D3D Viewer" -width 800 -height 600]
set box [gcl::box -orientation vertical]

set headerBox [gcl::box -orientation horizontal -spacing 10]
set fileEntry [gcl::entry -text "cylinder.dat"]
set btnOpen [gcl::button -label "Load .DAT" -data fileEntry -onClicked {
	$fileEntry set [gcl::fileDialog \
		-title "Load D3D Object File" \
		-fileFilters { d3d {*.dat *.DAT} }  \
		-initialFolder /home/wjgiddings/Gtk4Tcl/demos/graphics/ammeraal/src ]
	 
	do_load $fileEntry	
	
	
	#do_load $fileEntry
	}]
set btnSolid [gcl::button -label "Solid" -onClicked {
    set ::wireframe 0
    .gla queue_render
}]
set btnWire [gcl::button -label "Wireframe" -onClicked {
    set ::wireframe 1
    .gla queue_render
}]
set btnHidden [gcl::button -label "Hidden Line" -onClicked {
    set ::wireframe 2
    .gla queue_render
}]

$headerBox add $fileEntry -expand 1 -fill 1
$headerBox add $btnOpen -expand 0
$headerBox add $btnSolid -expand 0
$headerBox add $btnWire -expand 0
$headerBox add $btnHidden -expand 0

set controlsBox [gcl::box -orientation horizontal -spacing 10]
set btnPersp [gcl::button -label "Perspective / Ortho" -onClicked {
    set ::perspective [expr {!$::perspective}]
    .gla queue_render
}]
$headerBox add $btnPersp -expand 0

set sRho   [gcl::scale -orientation horizontal -from 1.5 -to 12.0 -roundDigits 1 -drawValue 1 -value $::rho   -onChanged { set ::rho   %v; .gla queue_render }]
set sTheta [gcl::scale -orientation horizontal -from 0.0 -to 360.0 -roundDigits 0 -drawValue 1 -value $::theta -onChanged { set ::theta %v; .gla queue_render }]
set sPhi   [gcl::scale -orientation horizontal -from 1.0 -to 179.0 -roundDigits 0 -drawValue 1 -value $::phi   -onChanged { set ::phi   %v; .gla queue_render }]

$controlsBox add [gcl::label -text "Distance (rho):"] -expand 0
$controlsBox add $sRho -expand 1 -fill 1
$controlsBox add [gcl::label -text "Azimuth (theta):"] -expand 0
$controlsBox add $sTheta -expand 1 -fill 1
$controlsBox add [gcl::label -text "Polar (phi):"] -expand 0
$controlsBox add $sPhi -expand 1 -fill 1

set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
rename $gla .gla

$box add $headerBox
$box add $controlsBox
$box add .gla -expand 1 -fill 1

$win add $box

# Try to load a default file if it exists
set defaultDat [resolve_dat "cylinder.dat"]
if {$defaultDat ne ""} {
    load_dat $defaultDat
}

$win show

gcl::mainLoop
