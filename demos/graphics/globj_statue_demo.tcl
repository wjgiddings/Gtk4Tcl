#!/usr/bin/tclsh
# globj_statue_demo.tcl - 3D OBJ Wavefront Statue Parser & Texture Mapping Demo
# Features: Real-time OBJ Parser, GdkPixbuf Texture Loader, Texture Mapping,
# Clay Shading Presets, Phong Lighting with Orbiting Spotlight, and Interactive Panel.

set project_root [file normalize [file join [file dirname [info script]] .. ..]]
set auto_path [linsert $auto_path 0 $project_root]
package require Gtk4Tcl

gcl::init

# --- Load GL Constants ---
if {![info exists ::GL_VERTEX_SHADER]} {
    catch {gcl::glGetError}
}

# --- Application State ---
set angle_x 10.0
set angle_y 180.0
set speed_x 0.0
set speed_y 0.4
set zoom -7.0

# Material & Shader variables
set use_texture 1
set flip_v 1
set clay_preset "Gypsum (White)"
set clay_r 0.92
set clay_g 0.91
set clay_b 0.88

set shininess 32.0
set specular 0.8
set ambient 0.25
set diffuse 0.75

set light_speed 1.2
set light_angle 0.0

# GL Resources
set program 0
set vbo 0
set vao 0
set texture_id 0
set total_vertices 0
set gla ""

# --- Dynamic Paths ---
set obj_dir [file join $project_root demos OBJ Statue_v1_L2.123ce0579293-53f0-494d-aebb-8a216896421b]
set obj_path [file join $obj_dir "12328_Statue_v1_L2.obj"]
set img_path [file join $obj_dir "statue.jpg"]

# --- OBJ File Parser ---
proc parse_obj_file {filepath} {
    set t0 [clock milliseconds]
    set fp [open $filepath r]
    
    set vs {}
    set vts {}
    set vns {}
    set faces {}
    
    set min_x 1e9; set max_x -1e9
    set min_y 1e9; set max_y -1e9
    set min_z 1e9; set max_z -1e9
    
    while {[gets $fp line] >= 0} {
        set line [string trim $line]
        if {[string index $line 0] eq "#" || $line eq ""} { continue }
        
        # Split line by whitespace using regex (handles double spaces)
        set parts [regexp -all -inline {\S+} $line]
        set type [lindex $parts 0]
        
        switch -exact -- $type {
            v {
                set x [lindex $parts 1]
                set y [lindex $parts 2]
                set z [lindex $parts 3]
                lappend vs $x $y $z
                
                if {$x < $min_x} { set min_x $x }
                if {$x > $max_x} { set max_x $x }
                if {$y < $min_y} { set min_y $y }
                if {$y > $max_y} { set max_y $y }
                if {$z < $min_z} { set min_z $z }
                if {$z > $max_z} { set max_z $z }
            }
            vt {
                lappend vts [lindex $parts 1] [lindex $parts 2]
            }
            vn {
                lappend vns [lindex $parts 1] [lindex $parts 2] [lindex $parts 3]
            }
            f {
                set face_indices {}
                foreach part [lrange $parts 1 end] {
                    if {$part eq ""} continue
                    lappend face_indices $part
                }
                lappend faces $face_indices
            }
        }
    }
    close $fp
    
    # Center & Scale normalization factor (Z is the vertical axis)
    set cx [expr {($min_x + $max_x) * 0.5}]
    set cy [expr {($min_y + $max_y) * 0.5}]
    set cz [expr {($min_z + $max_z) * 0.5}]
    
    set dx [expr {$max_x - $min_x}]
    set dy [expr {$max_y - $min_y}]
    set dz [expr {$max_z - $min_z}]
    
    set max_dim $dx
    if {$dy > $max_dim} { set max_dim $dy }
    if {$dz > $max_dim} { set max_dim $dz }
    if {$max_dim == 0.0} { set max_dim 1.0 }
    
    # Normalize model height to fit target system size
    set scale_factor [expr {5.2 / $max_dim}]
    
    # Interleave to format: pos(3), norm(3), uv(2)
    set vertices {}
    foreach f $faces {
        set num_v [llength $f]
        if {$num_v < 3} continue
        
        # Triangulate polygons using triangle fan
        set p0 [lindex $f 0]
        for {set k 1} {$k < ($num_v - 1)} {incr k} {
            set p1 [lindex $f $k]
            set p2 [lindex $f [expr {$k + 1}]]
            
            foreach p [list $p0 $p1 $p2] {
                set subparts [split $p "/"]
                set v_idx [lindex $subparts 0]
                set vt_idx [lindex $subparts 1]
                set vn_idx [lindex $subparts 2]
                
                # Coordinates mapping: Z up in OBJ -> Y up in OpenGL
                if {$v_idx ne ""} {
                    set v_idx [expr {int($v_idx)}]
                    set raw_x [lindex $vs [expr {($v_idx - 1) * 3}]]
                    set raw_y [lindex $vs [expr {($v_idx - 1) * 3 + 1}]]
                    set raw_z [lindex $vs [expr {($v_idx - 1) * 3 + 2}]]
                    
                    set x [expr {($raw_x - $cx) * $scale_factor}]
                    set y [expr {($raw_y - $cy) * $scale_factor}]
                    set z [expr {($raw_z - $cz) * $scale_factor}]
                } else {
                    set x 0.0; set y 0.0; set z 0.0
                }
                
                # Normal mapping (swapped Y and Z values)
                if {$vn_idx ne ""} {
                    set vn_idx [expr {int($vn_idx)}]
                    set nx [lindex $vns [expr {($vn_idx - 1) * 3}]]
                    set ny [lindex $vns [expr {($vn_idx - 1) * 3 + 1}]]
                    set nz [lindex $vns [expr {($vn_idx - 1) * 3 + 2}]]
                } else {
                    set nx 0.0; set ny 0.0; set nz 1.0
                }
                
                # Texture coordinate
                if {$vt_idx ne ""} {
                    set vt_idx [expr {int($vt_idx)}]
                    set tu [lindex $vts [expr {($vt_idx - 1) * 2}]]
                    set tv [lindex $vts [expr {($vt_idx - 1) * 2 + 1}]]
                } else {
                    set tu 0.0; set tv 0.0
                }
                
                lappend vertices $x $z $y $nx $nz $ny $tu $tv
            }
        }
    }
    set t1 [clock milliseconds]
    puts "Loaded OBJ: [expr {$t1 - $t0}] ms ([expr {[llength $vertices] / 8}] vertices)"
    return $vertices
}

# --- Shader Sources ---
set v_shader_src {
    #version 300 es
    precision mediump float;
    layout(location = 0) in vec3 aPos;
    layout(location = 1) in vec3 aNormal;
    layout(location = 2) in vec2 aTexCoord;

    uniform mat4 model;
    uniform mat4 view;
    uniform mat4 projection;

    out vec3 FragPos;
    out vec3 Normal;
    out vec2 TexCoord;

    void main() {
        FragPos = vec3(model * vec4(aPos, 1.0));
        Normal = normalize(mat3(model) * aNormal);
        TexCoord = aTexCoord;
        gl_Position = projection * view * vec4(FragPos, 1.0);
    }
}

set f_shader_src {
    #version 300 es
    precision mediump float;

    in vec3 FragPos;
    in vec3 Normal;
    in vec2 TexCoord;

    out vec4 FragColor;

    uniform vec3 viewPos;
    uniform vec3 lightPos;
    uniform vec3 lightColor;

    // Material options
    uniform float ambientStrength;
    uniform float diffuseStrength;
    uniform float specularStrength;
    uniform float shininess;

    // Texturing & Clay properties
    uniform sampler2D uTexture;
    uniform bool useTexture;
    uniform bool flipV;
    uniform vec3 clayColor;

    void main() {
        vec3 norm = normalize(Normal);
        vec3 lightDir = normalize(lightPos - FragPos);
        
        // Ambient
        vec3 ambient = ambientStrength * lightColor;
        
        // Diffuse
        float diff = max(dot(norm, lightDir), 0.0);
        vec3 diffuse = diff * diffuseStrength * lightColor;
        
        // Specular
        vec3 viewDir = normalize(viewPos - FragPos);
        vec3 reflectDir = reflect(-lightDir, norm);
        float spec = pow(max(dot(viewDir, reflectDir), 0.0), shininess);
        vec3 specular = specularStrength * spec * lightColor;
        
        // Base Color
        vec3 baseColor = clayColor;
        if (useTexture) {
            vec2 uv = TexCoord;
            if (flipV) {
                uv.y = 1.0 - uv.y;
            }
            baseColor = texture(uTexture, uv).rgb;
        }
        
        vec3 result = (ambient + diffuse) * baseColor + specular;
        FragColor = vec4(result, 1.0);
    }
}

# --- OpenGL Initialization ---
proc init_gl {area_ptr} {
    global program vbo vao texture_id obj_path img_path total_vertices v_shader_src f_shader_src
    
    # 1. Compile Shaders
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $v_shader_src
    gcl::glCompileShader $vs
    
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $f_shader_src
    gcl::glCompileShader $fs
    
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram $program
    
    # 2. Setup VAO
    set vao_ptr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vao_ptr
    set vao [gcl::peek $vao_ptr 0 int]
    gcl::free $vao_ptr
    gcl::glBindVertexArray $vao
    
    # 3. Parse OBJ model data
    set mesh_data [parse_obj_file $obj_path]
    set total_vertices [expr {[llength $mesh_data] / 8}]
    set data_ptr [gcl::floatArray $mesh_data]
    
    # 4. Setup VBO
    set vbo_ptr [gcl::malloc 4]
    gcl::glGenBuffers 1 $vbo_ptr
    set vbo [gcl::peek $vbo_ptr 0 int]
    gcl::free $vbo_ptr
    
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $mesh_data] * 4}] $data_ptr $::GL_STATIC_DRAW
    gcl::free $data_ptr
    
    # 5. Load Texture via GdkPixbuf
    set pixbuf [gtk_ffi::call gdk_pixbuf_new_from_file pointer string $img_path pointer 0]
    if {$pixbuf == 0} {
        puts "Failed to load JPG texture: $img_path"
    } else {
        set tex_w [gtk_ffi::call gdk_pixbuf_get_width int pointer $pixbuf]
        set tex_h [gtk_ffi::call gdk_pixbuf_get_height int pointer $pixbuf]
        set pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $pixbuf]
        
        set tex_ptr [gcl::malloc 4]
        gcl::glGenTextures 1 $tex_ptr
        set texture_id [gcl::peek $tex_ptr 0 int]
        gcl::free $tex_ptr
        
        gcl::glBindTexture $::GL_TEXTURE_2D $texture_id
        gcl::glPixelStorei 0x0CF5 1 ;# 4-byte/1-byte align
        
        # Texture parameters
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_WRAP_S $::GL_REPEAT
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_WRAP_T $::GL_REPEAT
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER $::GL_LINEAR
        gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MAG_FILTER $::GL_LINEAR
        
        # Upload (GL_RGB = 0x1907)
        gcl::glTexImage2D $::GL_TEXTURE_2D 0 0x1907 $tex_w $tex_h 0 0x1907 $::GL_UNSIGNED_BYTE $pixels
        
        gtk_ffi::call g_object_unref void pointer $pixbuf
    }
    
    gcl::glEnable $::GL_DEPTH_TEST
    gcl::glEnable $::GL_CULL_FACE
}

# --- Draw Frame ---
proc on_render {area context} {
    global program vbo vao texture_id angle_x angle_y zoom total_vertices
    global use_texture flip_v clay_r clay_g clay_b shininess specular ambient diffuse
    global light_angle
    
    set ptr [$area pointer]
    set w [gtk_ffi::call gtk_widget_get_allocated_width int pointer $ptr]
    set h [gtk_ffi::call gtk_widget_get_allocated_height int pointer $ptr]
    if {$h == 0} { set h 1 }
    
    gcl::glViewport 0 0 $w $h
    gcl::glClearColor 0.05 0.06 0.09 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    if {$program == 0 || $total_vertices == 0} return
    
    gcl::glUseProgram $program
    gcl::glBindVertexArray $vao
    
    # Texture bind
    gcl::glBindTexture $::GL_TEXTURE_2D $texture_id
    
    # Projection & View Matrices
    set aspect [expr {double($w)/$h}]
    set proj_mat [gcl::math::perspective 45.0 $aspect 1.0 100.0]
    set view_mat [gcl::math::translate [gcl::math::identity] 0.0 0.0 $zoom]
    
    set model_mat [gcl::math::identity]
    set model_mat [gcl::math::rotate $model_mat $angle_x 1 0 0]
    set model_mat [gcl::math::rotate $model_mat $angle_y 0 1 0]
    
    # Orbiting Light Source Coords
    set rad [expr {$light_angle * 0.01745329}]
    set lx [expr {4.5 * cos($rad)}]
    set ly [expr {2.0 * sin($rad)}]
    set lz [expr {4.5 * sin($rad)}]
    
    # Upload Matrix Uniforms
    gcl::glUniformMatrix4fv [gcl::glGetUniformLocation $program "projection"] 1 0 $proj_mat
    gcl::glUniformMatrix4fv [gcl::glGetUniformLocation $program "view"] 1 0 $view_mat
    gcl::glUniformMatrix4fv [gcl::glGetUniformLocation $program "model"] 1 0 $model_mat
    
    # Lighting & Shading Uniforms
    gcl::glUniform3f [gcl::glGetUniformLocation $program "lightPos"] $lx $ly $lz
    gcl::glUniform3f [gcl::glGetUniformLocation $program "lightColor"] 1.0 1.0 0.95
    gcl::glUniform3f [gcl::glGetUniformLocation $program "viewPos"] 0.0 0.0 0.0
    
    gcl::glUniform1f [gcl::glGetUniformLocation $program "ambientStrength"] $ambient
    gcl::glUniform1f [gcl::glGetUniformLocation $program "diffuseStrength"] $diffuse
    gcl::glUniform1f [gcl::glGetUniformLocation $program "specularStrength"] $specular
    gcl::glUniform1f [gcl::glGetUniformLocation $program "shininess"] $shininess
    
    # Texture config uniforms
    gcl::glUniform1i [gcl::glGetUniformLocation $program "uTexture"] 0
    gcl::glUniform1i [gcl::glGetUniformLocation $program "useTexture"] $use_texture
    gcl::glUniform1i [gcl::glGetUniformLocation $program "flipV"] $flip_v
    gcl::glUniform3f [gcl::glGetUniformLocation $program "clayColor"] $clay_r $clay_g $clay_b
    
    # Bind VBO Layout
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glEnableVertexAttribArray 0
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 32 0
    gcl::glEnableVertexAttribArray 1
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 32 12
    gcl::glEnableVertexAttribArray 2
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 32 24
    
    gcl::glDrawArrays $::GL_TRIANGLES 0 $total_vertices
}

proc on_realize {area} {
    set ptr [$area pointer]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    init_gl $ptr
}

# --- Cleanup ---
proc cleanup_gl {} {
    global program vbo vao texture_id
    if {$program != 0} { gcl::glDeleteProgram $program; set program 0 }
    if {$vbo != 0} {
        set p [gcl::malloc 4]; gcl::poke $p 0 int $vbo
        gcl::glDeleteBuffers 1 $p; gcl::free $p; set vbo 0
    }
    if {$vao != 0} {
        set p [gcl::malloc 4]; gcl::poke $p 0 int $vao
        gcl::glDeleteVertexArrays 1 $p; gcl::free $p; set vao 0
    }
    if {$texture_id != 0} {
        set p [gcl::malloc 4]; gcl::poke $p 0 int $texture_id
        gtk_ffi::call glDeleteTextures void int 1 pointer $p
        gcl::free $p; set texture_id 0
    }
}

# --- GUI Windows ---
proc build_main_window {} {
    global gla
    set win [gcl::window -width 780 -height 680 -useHeaderBar 0]
    set hb [gcl::headerBar -title "Gtk4Tcl — 3D OBJ Viewer (Venus de Milo)"]
    $win configure -titlebar $hb
    $win configure -onClose { exit }
    $win configure -onDestroy { cleanup_gl; exit }
    
    set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
    
    set overlay [gcl::overlay]
    $overlay configure -child $gla
    $win configure -child $overlay
    $win show
    
    $gla tick {
        global angle_x angle_y speed_x speed_y light_speed light_angle gla
        if {$gla eq ""} return
        set angle_x [expr {$angle_x + $speed_x}]
        set angle_y [expr {$angle_y + $speed_y}]
        set light_angle [expr {$light_angle + $light_speed}]
        $gla queue_render
    }
    return $win
}

proc build_dashboard_window {} {
    global speed_x speed_y zoom shininess specular light_speed use_texture flip_v clay_preset
    
    set win [gcl::window -title "Sculpture Analysis Board" -width 340 -height 580]
    $win configure -onClose { exit }
    
    gcl::apply_css $win {
        window {
            background-color: #0d0f15;
            
            label {
                font-family: "Outfit", "Inter", sans-serif;
                color: #e2e8f0;
                font-size: 13px;
                
                &.title {
                    color: #fbbf24;
                    font-weight: bold;
                    font-size: 15px;
                    margin-top: 15px;
                    margin-bottom: 5px;
                }
            }
            
            scale {
                margin: 4px 0px;
            }
            
            checkbutton {
                color: #fbbf24;
                font-weight: bold;
                margin: 6px 0px;
            }
            
            dropdown {
                background-color: #1e293b;
                color: #f8fafc;
                border-radius: 8px;
                padding: 6px;
                border: 1px solid #334155;
            }
            
            button {
                background-color: #1e293b;
                color: #fbbf24;
                border: 1px solid #334155;
                border-radius: 8px;
                padding: 8px 12px;
                font-weight: bold;
                
                &:hover {
                    background-color: #334155;
                    border-color: #fbbf24;
                }
            }
        }
    }
    
    set scroll [gcl::scrolledWindow -hPolicy never -vPolicy automatic]
    $win add $scroll
    
    set controls [gcl::box -orientation vertical -spacing 8 -margin 20]
    $scroll add $controls
    
    # 1. Texture Configuration
    $controls add [gcl::label -text "TEXTURE CONTROLS" -classes {title}]
    
    set chkTex [gcl::checkButton -label "Enable Texture Mapping" -active $use_texture -onToggled {
        set ::use_texture [%W get_active]
    }]
    $controls add $chkTex
    
    set chkFlip [gcl::checkButton -label "Flip Texture V-Coordinate" -active $flip_v -onToggled {
        set ::flip_v [%W get_active]
    }]
    $controls add $chkFlip
    
    # 2. Material Shading Presets (for clay/non-textured mode)
    $controls add [gcl::label -text "CLAY SHADING PRESETS" -classes {title}]
    set presets {"Gypsum (White)" "Terracotta (Clay)" "Antique Bronze" "Polished Gold"}
    set drp [gcl::dropDown -model $presets -enableSearch 0 -selected 0 -onChanged {
        global clay_r clay_g clay_b clay_preset
        set sel [%W getSelectedString]
        set clay_preset $sel
        switch -exact -- $sel {
            "Gypsum (White)" {
                set clay_r 0.92; set clay_g 0.91; set clay_b 0.88
            }
            "Terracotta (Clay)" {
                set clay_r 0.72; set clay_g 0.35; set clay_b 0.22
            }
            "Antique Bronze" {
                set clay_r 0.25; set clay_g 0.23; set clay_b 0.18
            }
            "Polished Gold" {
                set clay_r 0.85; set clay_g 0.65; set clay_b 0.15
            }
        }
    }]
    $controls add $drp
    
    # 3. Camera Display
    $controls add [gcl::label -text "CAMERA & VIEWPORT" -classes {title}]
    
    $controls add [gcl::label -text "Statue Rotation Speed:"]
    $controls add [gcl::scale -orientation horizontal -from -3.0 -to 3.0 -value $speed_y -variable speed_y -roundDigits 2]
    
    $controls add [gcl::label -text "Camera Zoom:"]
    $controls add [gcl::scale -orientation horizontal -from -12.0 -to -4.5 -value $zoom -variable zoom -roundDigits 1]
    
    # 4. Phong Lighting & Polish
    $controls add [gcl::label -text "PHONG SHADING LABORATORY" -classes {title}]
    
    $controls add [gcl::label -text "Specular Intensity:"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 1.5 -value $specular -variable specular -roundDigits 2]
    
    $controls add [gcl::label -text "Shininess Factor:"]
    $controls add [gcl::scale -orientation horizontal -from 4.0 -to 128.0 -value $shininess -variable shininess -roundDigits 0]
    
    $controls add [gcl::label -text "Spotlight Orbit Speed:"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 3.0 -value $light_speed -variable light_speed -roundDigits 2]
    
    # 5. Reset
    $controls add [gcl::button -text "RESET DISPLAY SETTINGS" -onClicked {
        set speed_y 0.4; set zoom -7.0; set light_speed 1.2
        set use_texture 1; set flip_v 1
        $chkTex configure -active 1
        $chkFlip configure -active 1
        $drp configure -selected 0
    } -style "margin-top: 15px;"]
    
    $win show
    return $win
}

# --- Entry Point ---
build_main_window
build_dashboard_window

gcl::mainLoop
