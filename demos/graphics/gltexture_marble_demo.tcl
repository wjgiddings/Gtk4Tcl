#!/usr/bin/tclsh
# gltexture_marble_demo.tcl - 3D Marble Venus de Milo Texture Mapping Demo for Gtk4Tcl
# Features: Procedural Statue Torso (Contrapposto), Sinusoidal Marble Texture,
# Color Preset Engine, Orbiting Light source, and Interactive Dashboard.

set project_root [file normalize [file join [file dirname [info script]] .. ..]]
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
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
set speed_y 0.5
set zoom -6.5

# Material Preset Colors (Default: Carrara White)
set base_r 0.95
set base_g 0.95
set base_b 0.95
set vein_r 0.40
set vein_g 0.42
set vein_b 0.46

set texture_scale 1.8
set vein_intensity 0.85
set shininess 24.0
set specular 0.7
set ambient 0.25
set diffuse 0.70

set light_speed 1.0
set light_angle 0.0

# GL Resources
set program 0
set vbo 0
set vao 0
set texture_id 0
set frame_count 0
set gla ""

# --- Procedural Texture Generator ---
# Simulates procedural marble veins using octaves of sinusoids
proc turbulence {x y} {
    set val 0.0
    set val [expr {$val + 0.5 * sin($x * 0.05 + $y * 0.03)}]
    set val [expr {$val + 0.25 * sin($x * 0.11 - $y * 0.07)}]
    set val [expr {$val + 0.125 * sin($x * 0.25 + $y * 0.21)}]
    set val [expr {$val + 0.0625 * sin($x * 0.53 - $y * 0.47)}]
    return $val
}

proc generate_marble_texture_rgba {width height} {
    set floats {}
    for {set y 0} {$y < $height} {incr y} {
        for {set x 0} {$x < $width} {incr x} {
            set val [expr {sin(($x + $y) * 0.04 + 6.0 * [turbulence $x $y])}]
            # Map sinusoidal waves to accent veins
            set t [expr {($val + 1.0) * 0.5}]
            set float_val [expr {pow($t, 2.0)}]
            lappend floats $float_val $float_val $float_val 1.0
        }
    }
    return $floats
}

# --- Load and Parse OBJ Geometry ---
proc load_normalized_obj {filename target_size} {
    set fd [open $filename r]
    set lines [split [read $fd] \n]
    close $fd

    set v_list {}
    set vt_list {}
    set vn_list {}
    set faces {}

    # 1. Parse OBJ
    foreach line $lines {
        set line [string trim $line]
        if {$line eq "" || [string index $line 0] eq "#"} continue
        
        set parts [split $line " "]
        set tokens {}
        foreach p $parts {
            if {$p ne ""} { lappend tokens $p }
        }
        if {[llength $tokens] == 0} continue
        
        set type [lindex $tokens 0]
        if {$type eq "v"} {
            lappend v_list [lindex $tokens 1] [lindex $tokens 2] [lindex $tokens 3]
        } elseif {$type eq "vt"} {
            lappend vt_list [lindex $tokens 1] [lindex $tokens 2]
        } elseif {$type eq "vn"} {
            lappend vn_list [lindex $tokens 1] [lindex $tokens 2] [lindex $tokens 3]
        } elseif {$type eq "f"} {
            set f_tokens [lrange $tokens 1 end]
            if {[llength $f_tokens] == 3} {
                lappend faces $f_tokens
            } elseif {[llength $f_tokens] == 4} {
                # Triangulate quad
                lappend faces [list [lindex $f_tokens 0] [lindex $f_tokens 1] [lindex $f_tokens 2]]
                lappend faces [list [lindex $f_tokens 0] [lindex $f_tokens 2] [lindex $f_tokens 3]]
            }
        }
    }

    # 2. Compute Bounding Box
    set min_x 99999.0; set max_x -99999.0
    set min_y 99999.0; set max_y -99999.0
    set min_z 99999.0; set max_z -99999.0
    foreach {x y z} $v_list {
        if {$x < $min_x} { set min_x $x }
        if {$x > $max_x} { set max_x $x }
        if {$y < $min_y} { set min_y $y }
        if {$y > $max_y} { set max_y $y }
        if {$z < $min_z} { set min_z $z }
        if {$z > $max_z} { set max_z $z }
    }

    set cx [expr {($min_x + $max_x) * 0.5}]
    set cy [expr {($min_y + $max_y) * 0.5}]
    set cz [expr {($min_z + $max_z) * 0.5}]

    set dx [expr {$max_x - $min_x}]
    set dy [expr {$max_y - $min_y}]
    set dz [expr {$max_z - $min_z}]

    set max_dim $dx
    if {$dy > $max_dim} { set max_dim $dy }
    if {$dz > $max_dim} { set max_dim $dz }
    set scale [expr {double($target_size) / $max_dim}]

    # 3. Assemble VBO floats list
    set vertices {}
    foreach f $faces {
        foreach v_def $f {
            set idxs [split $v_def "/"]
            set v_val [lindex $idxs 0]
            set t_val [lindex $idxs 1]
            set n_val [lindex $idxs 2]
            
            set v_idx [expr {($v_val - 1) * 3}]
            
            # Position (centered and scaled)
            set vx [expr {([lindex $v_list $v_idx] - $cx) * $scale}]
            set vy [expr {([lindex $v_list [expr {$v_idx+1}]] - $cy) * $scale}]
            set vz [expr {([lindex $v_list [expr {$v_idx+2}]] - $cz) * $scale}]
            
            # UV
            if {$t_val eq ""} {
                set tu 0.0; set tv 0.0
            } else {
                set t_idx [expr {($t_val - 1) * 2}]
                set tu [lindex $vt_list $t_idx]
                set tv [lindex $vt_list [expr {$t_idx+1}]]
            }
            
            # Normal
            if {$n_val eq ""} {
                set nx 0.0; set ny 1.0; set nz 0.0
            } else {
                set n_idx [expr {($n_val - 1) * 3}]
                set nx [lindex $vn_list $n_idx]
                set ny [lindex $vn_list [expr {$n_idx+1}]]
                set nz [lindex $vn_list [expr {$n_idx+2}]]
            }

            lappend vertices $vx $vy $vz $nx $ny $nz $tu $tv
        }
    }
    
    # Store vertex count for rendering
    set ::total_vertices [expr {[llength $vertices] / 8}]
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

    // Color gradient mapping
    uniform vec3 baseColor;
    uniform vec3 veinColor;

    // Material parameters
    uniform float ambientStrength;
    uniform float diffuseStrength;
    uniform float specularStrength;
    uniform float shininess;

    // Texture settings
    uniform sampler2D uTexture;
    uniform float textureScale;
    uniform float veinIntensity;

    void main() {
        vec3 norm = normalize(Normal);
        vec3 lightDir = normalize(lightPos - FragPos);
        
        // Ambient
        vec3 ambient = ambientStrength * lightColor;
        
        // Diffuse
        float diff = max(dot(norm, lightDir), 0.0);
        vec3 diffuse = diff * diffuseStrength * lightColor;
        
        // Specular (Phong)
        vec3 viewDir = normalize(viewPos - FragPos);
        vec3 reflectDir = reflect(-lightDir, norm);
        float spec = pow(max(dot(viewDir, reflectDir), 0.0), shininess);
        vec3 specular = specularStrength * spec * lightColor;
        
        // Sample texture
        vec2 scaledTex = TexCoord * textureScale;
        float t = texture(uTexture, scaledTex).r;
        
        // Interpolate between veinColor and baseColor using veinIntensity control
        vec3 marbleColor = mix(veinColor, baseColor, t);
        vec3 finalObjColor = mix(baseColor, marbleColor, veinIntensity);
        
        vec3 result = (ambient + diffuse) * finalObjColor + specular;
        FragColor = vec4(result, 1.0);
    }
}

# --- OpenGL Initialization ---
proc init_gl {area_ptr} {
    global program vbo vao texture_id v_shader_src f_shader_src
    
    # 1. Compile Shaders & Program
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
    
    # 2. Generate VAO
    set vao_ptr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vao_ptr
    set vao [gcl::peek $vao_ptr 0 int]
    gcl::free $vao_ptr
    gcl::glBindVertexArray $vao
    
    # 3. Load Real Statue Mesh
    set obj_path [file normalize [file join [file dirname [info script]] .. OBJ Statue_v1_L2.123ce0579293-53f0-494d-aebb-8a216896421b 12328_Statue_v1_L2.obj]]
    set mesh_data [load_normalized_obj $obj_path 5.6]
    set data_ptr [gcl::floatArray $mesh_data]
    
    # 4. Generate VBO
    set vbo_ptr [gcl::malloc 4]
    gcl::glGenBuffers 1 $vbo_ptr
    set vbo [gcl::peek $vbo_ptr 0 int]
    gcl::free $vbo_ptr
    
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $mesh_data] * 4}] $data_ptr $::GL_STATIC_DRAW
    gcl::free $data_ptr
    
    # 5. Generate and Upload Procedural Texture
    set tex_w 256
    set tex_h 256
    set texture_data [generate_marble_texture_rgba $tex_w $tex_h]
    set data_ptr [gcl::floatArray $texture_data]
    
    set tex_ptr [gcl::malloc 4]
    gcl::glGenTextures 1 $tex_ptr
    set texture_id [gcl::peek $tex_ptr 0 int]
    gcl::free $tex_ptr
    
    gcl::glBindTexture $::GL_TEXTURE_2D $texture_id
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_WRAP_S $::GL_REPEAT
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_WRAP_T $::GL_REPEAT
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MIN_FILTER $::GL_LINEAR
    gcl::glTexParameteri $::GL_TEXTURE_2D $::GL_TEXTURE_MAG_FILTER $::GL_LINEAR
    gcl::glTexImage2D $::GL_TEXTURE_2D 0 $::GL_RGBA $tex_w $tex_h 0 $::GL_RGBA $::GL_FLOAT $data_ptr
    gcl::free $data_ptr
    
    gcl::glEnable $::GL_DEPTH_TEST
    gcl::glEnable $::GL_CULL_FACE
}

# --- Render Loop ---
proc on_render {area context} {
    global program vbo vao texture_id angle_x angle_y zoom
    global base_r base_g base_b vein_r vein_g vein_b
    global texture_scale vein_intensity shininess specular ambient diffuse
    global light_angle frame_count
    
    set ptr [gcl::get_ptr $area]
    set w [gtk_ffi::call gtk_widget_get_allocated_width int pointer $ptr]
    set h [gtk_ffi::call gtk_widget_get_allocated_height int pointer $ptr]
    if {$h == 0} { set h 1 }
    
    gcl::glViewport 0 0 $w $h
    
    # Dark gallery museum hall background
    gcl::glClearColor 0.03 0.04 0.07 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    if {$program == 0} return
    
    gcl::glUseProgram $program
    gcl::glBindVertexArray $vao
    
    # Texture bind
    gcl::glBindTexture $::GL_TEXTURE_2D $texture_id
    
    # Matrices
    set aspect [expr {double($w)/$h}]
    set proj_mat [gcl::math::perspective 45.0 $aspect 1.0 100.0]
    set view_mat [gcl::math::translate [gcl::math::identity] 0.0 0.0 $zoom]
    
    set model_mat [gcl::math::identity]
    set model_mat [gcl::math::rotate $model_mat $angle_x 1 0 0]
    set model_mat [gcl::math::rotate $model_mat $angle_y 0 1 0]
    set model_mat [gcl::math::rotate $model_mat -90.0 1 0 0]
    
    # Orbiting Light Source coords
    set rad [expr {$light_angle * 0.01745329}]
    set lx [expr {4.0 * cos($rad)}]
    set ly [expr {1.5 * sin($rad)}]
    set lz [expr {4.0 * sin($rad)}]
    
    # Upload Uniforms
    gcl::glUniformMatrix4fv [gcl::glGetUniformLocation $program "projection"] 1 0 $proj_mat
    gcl::glUniformMatrix4fv [gcl::glGetUniformLocation $program "view"] 1 0 $view_mat
    gcl::glUniformMatrix4fv [gcl::glGetUniformLocation $program "model"] 1 0 $model_mat
    
    gcl::glUniform3f [gcl::glGetUniformLocation $program "lightPos"] $lx $ly $lz
    gcl::glUniform3f [gcl::glGetUniformLocation $program "lightColor"] 1.0 1.0 0.95
    gcl::glUniform3f [gcl::glGetUniformLocation $program "viewPos"] 0.0 0.0 [expr {-$zoom}]
    
    gcl::glUniform3f [gcl::glGetUniformLocation $program "baseColor"] $base_r $base_g $base_b
    gcl::glUniform3f [gcl::glGetUniformLocation $program "veinColor"] $vein_r $vein_g $vein_b
    
    gcl::glUniform1f [gcl::glGetUniformLocation $program "ambientStrength"] $ambient
    gcl::glUniform1f [gcl::glGetUniformLocation $program "diffuseStrength"] $diffuse
    gcl::glUniform1f [gcl::glGetUniformLocation $program "specularStrength"] $specular
    gcl::glUniform1f [gcl::glGetUniformLocation $program "shininess"] $shininess
    
    gcl::glUniform1i [gcl::glGetUniformLocation $program "uTexture"] 0
    gcl::glUniform1f [gcl::glGetUniformLocation $program "textureScale"] $texture_scale
    gcl::glUniform1f [gcl::glGetUniformLocation $program "veinIntensity"] $vein_intensity
    
    # Vertices Layout
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glEnableVertexAttribArray 0 ;# aPos
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 32 0
    gcl::glEnableVertexAttribArray 1 ;# aNormal
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 32 12
    gcl::glEnableVertexAttribArray 2 ;# aTexCoord
    gcl::glVertexAttribPointer 2 2 $::GL_FLOAT 0 32 24
    
    # Draw loaded mesh
    gcl::glDrawArrays $::GL_TRIANGLES 0 $::total_vertices
    
    incr frame_count
}

proc on_realize {area} {
    set ptr [gcl::get_ptr $area]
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
        # Delete texture
        set p [gcl::malloc 4]; gcl::poke $p 0 int $texture_id
        gtk_ffi::call glDeleteTextures void int 1 pointer $p
        gcl::free $p; set texture_id 0
    }
}

# --- UI Layout ---
proc build_main_window {} {
    global gla
    set win [gcl::window -width 750 -height 650 -useHeaderBar 0]
    
    set hb [gcl::headerBar -title "Gtk4Tcl — Marble Venus de Milo"]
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
    global speed_x speed_y zoom texture_scale vein_intensity shininess specular light_speed
    global scScale scVein scShine scSpec
    
    set win [gcl::window -title "Sculpture Gallery Controls" -width 330 -height 550]
    $win configure -onClose { exit }
    
    gcl::apply_css $win {
        window {
            background-color: #0b0d13;
            
            label {
                font-family: "Outfit", "Inter", sans-serif;
                color: #cbd5e1;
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
            
            dropdown {
                background-color: #1e293b;
                color: #f1f5f9;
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
    
    # 1. Preset Dropdown
    $controls add [gcl::label -text "MARBLE STONE PRESET" -classes {title}]
    set presets {"Carrara White" "Verde Antico (Green)" "Portoro (Black & Gold)" "Rose Aurora (Pink)" "Siena Yellow"}
    set drp [gcl::dropDown -model $presets -enableSearch 0 -selected 0 -onChanged {
        global base_r base_g base_b vein_r vein_g vein_b
        global texture_scale vein_intensity shininess specular
        global scScale scVein scShine scSpec
        
        set sel [%W getSelectedString]
        switch -exact -- $sel {
            "Carrara White" {
                set base_r 0.95; set base_g 0.95; set base_b 0.95
                set vein_r 0.40; set vein_g 0.42; set vein_b 0.46
                set texture_scale 1.8
                set vein_intensity 0.85
                set shininess 24.0
                set specular 0.7
            }
            "Verde Antico (Green)" {
                set base_r 0.05; set base_g 0.15; set base_b 0.08
                set vein_r 0.35; set vein_g 0.65; set vein_b 0.45
                set texture_scale 2.0
                set vein_intensity 0.95
                set shininess 48.0
                set specular 0.8
            }
            "Portoro (Black & Gold)" {
                set base_r 0.03; set base_g 0.03; set base_b 0.03
                set vein_r 0.95; set vein_g 0.65; set vein_b 0.15
                set texture_scale 2.5
                set vein_intensity 0.90
                set shininess 64.0
                set specular 0.9
            }
            "Rose Aurora (Pink)" {
                set base_r 0.95; set base_g 0.82; set base_b 0.84
                set vein_r 0.60; set vein_g 0.40; set vein_b 0.42
                set texture_scale 1.8
                set vein_intensity 0.75
                set shininess 32.0
                set specular 0.6
            }
            "Siena Yellow" {
                set base_r 0.85; set base_g 0.65; set base_b 0.25
                set vein_r 0.25; set vein_g 0.15; set vein_b 0.08
                set texture_scale 2.2
                set vein_intensity 0.80
                set shininess 20.0
                set specular 0.5
            }
        }
        
        # Update sliders to reflect preset
        $scScale set $texture_scale
        $scVein set $vein_intensity
        $scShine set $shininess
        $scSpec set $specular
    }]
    $controls add $drp
    
    # 2. Camera Controls
    $controls add [gcl::label -text "SCULPTURE DISPLAY" -classes {title}]
    
    $controls add [gcl::label -text "Orbit Rotation Speed:"]
    $controls add [gcl::scale -orientation horizontal -from -3.0 -to 3.0 -value $speed_y -variable speed_y -roundDigits 2]
    
    $controls add [gcl::label -text "Camera Zoom:"]
    $controls add [gcl::scale -orientation horizontal -from -12.0 -to -4.0 -value $zoom -variable zoom -roundDigits 1]
    
    # 3. Texture Mapping Lab
    $controls add [gcl::label -text "TEXTURE MAPPING LAB" -classes {title}]
    
    $controls add [gcl::label -text "Texture Scale / Tiling:"]
    set scScale [gcl::scale -orientation horizontal -from 0.5 -to 5.0 -value $texture_scale -variable texture_scale -roundDigits 1]
    $controls add $scScale
    
    $controls add [gcl::label -text "Vein Contrast / Intensity:"]
    set scVein [gcl::scale -orientation horizontal -from 0.0 -to 1.0 -value $vein_intensity -variable vein_intensity -roundDigits 2]
    $controls add $scVein
    
    # 4. Lighting & Finish
    $controls add [gcl::label -text "POLISH & LIGHTING" -classes {title}]
    
    $controls add [gcl::label -text "Specular Gloss:"]
    set scSpec [gcl::scale -orientation horizontal -from 0.0 -to 1.5 -value $specular -variable specular -roundDigits 2]
    $controls add $scSpec
    
    $controls add [gcl::label -text "Specular Shininess:"]
    set scShine [gcl::scale -orientation horizontal -from 4.0 -to 128.0 -value $shininess -variable shininess -roundDigits 0]
    $controls add $scShine
    
    $controls add [gcl::label -text "Spotlight Orbit Speed:"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 3.0 -value $light_speed -variable light_speed -roundDigits 2]
    
    # 5. Reset
    $controls add [gcl::button -text "RESET GALERY DISPLAY" -onClicked {
        set speed_y 0.5; set zoom -6.5; set light_speed 1.0
        $drp configure -selected 0
    } -style "margin-top: 15px;"]
    
    $win show
    return $win
}

# --- Entry Point ---
build_main_window
build_dashboard_window

gcl::mainLoop
