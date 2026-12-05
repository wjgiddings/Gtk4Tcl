#!/usr/bin/tclsh
# gllighting_demo.tcl - Interactive 3D OpenGL Shaders & Lighting Demo for Gtk4Tcl
# Procedural Torus, Phong Reflection, Cyber Grid, Rim Lighting, Orbiting Light & Real-Time Controls.

set project_root [file normalize [file join [file dirname [info script]] .. ..]]
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# --- On-Demand GL Load ---
if {![info exists ::GL_VERTEX_SHADER]} {
    catch {gcl::glGetError}
}

# --- Application State ---
set angle_x 15.0
set angle_y 35.0
set speed_x 0.8
set speed_y 1.2
set zoom -6.0

# Material & Lighting settings
set shininess 32.0
set ambient 0.15
set diffuse 0.75
set specular 0.9
set light_speed 1.5
set light_angle 0.0

# Base Material Color (Gold default)
set obj_r 1.0
set obj_g 0.84
set obj_b 0.0

# Shader Mode: 0 = Phong, 1 = Neon Grid, 2 = Normals, 3 = Hologram Rim, 4 = Emissive Light
set shader_type 0

# OpenGL Resources
set program 0
set vbo 0
set vao 0
set frame_count 0
set gla ""

# --- Procedural Torus Geometry Generator ---
# Generates a smooth torus (donut) mesh with precise vertex normals for specular highlights.
# Each vertex has 6 floats: position (x, y, z) + normal (nx, ny, nz)
proc generate_torus {R r num_theta num_phi} {
    set pi 3.141592653589793
    set vertices {}
    
    for {set i 0} {$i < $num_theta} {incr i} {
        set theta1 [expr {2.0 * $pi * $i / $num_theta}]
        set theta2 [expr {2.0 * $pi * ($i + 1) / $num_theta}]
        
        for {set j 0} {$j < $num_phi} {incr j} {
            set phi1 [expr {2.0 * $pi * $j / $num_phi}]
            set phi2 [expr {2.0 * $pi * ($j + 1) / $num_phi}]
            
            # Helper to calculate vertex coordinates & normal vectors
            proc get_vertex {theta phi R r} {
                set cos_t [expr {cos($theta)}]
                set sin_t [expr {sin($theta)}]
                set cos_p [expr {cos($phi)}]
                set sin_p [expr {sin($phi)}]
                
                # Position
                set x [expr {($R + $r * $cos_p) * $cos_t}]
                set y [expr {($R + $r * $cos_p) * $sin_t}]
                set z [expr {$r * $sin_p}]
                
                # Normal vector pointing outward from the tube center
                set nx [expr {$cos_p * $cos_t}]
                set ny [expr {$cos_p * $sin_t}]
                set nz $sin_p
                
                return [list $x $y $z $nx $ny $nz]
            }
            
            set v00 [get_vertex $theta1 $phi1 $R $r]
            set v10 [get_vertex $theta2 $phi1 $R $r]
            set v01 [get_vertex $theta1 $phi2 $R $r]
            set v11 [get_vertex $theta2 $phi2 $R $r]
            
            # Triangle 1
            lappend vertices {*}$v00 {*}$v10 {*}$v01
            # Triangle 2
            lappend vertices {*}$v10 {*}$v11 {*}$v01
        }
    }
    return $vertices
}

# --- Shader Sources ---
set v_shader_src {
    #version 300 es
    precision mediump float;
    layout(location = 0) in vec3 aPos;
    layout(location = 1) in vec3 aNormal;

    uniform mat4 model;
    uniform mat4 view;
    uniform mat4 projection;

    out vec3 FragPos;
    out vec3 Normal;

    void main() {
        FragPos = vec3(model * vec4(aPos, 1.0));
        Normal = normalize(mat3(model) * aNormal);
        gl_Position = projection * view * vec4(FragPos, 1.0);
    }
}

set f_shader_src {
    #version 300 es
    precision mediump float;

    in vec3 FragPos;
    in vec3 Normal;

    out vec4 FragColor;

    uniform vec3 viewPos;
    uniform vec3 lightPos;
    uniform vec3 lightColor;
    uniform vec3 objectColor;

    // Material controls
    uniform float ambientStrength;
    uniform float diffuseStrength;
    uniform float specularStrength;
    uniform float shininess;

    // Shader style: 0 = Phong, 1 = Neon Grid, 2 = Normals, 3 = Hologram, 4 = Solid Emissive
    uniform int shaderType;
    uniform float time;

    void main() {
        if (shaderType == 4) {
            // Emissive rendering for orbiting light source
            FragColor = vec4(lightColor, 1.0);
            return;
        }
        
        vec3 norm = normalize(Normal);
        vec3 lightDir = normalize(lightPos - FragPos);
        
        // Ambient component
        vec3 ambient = ambientStrength * lightColor;
        
        // Diffuse component
        float diff = max(dot(norm, lightDir), 0.0);
        vec3 diffuse = diff * diffuseStrength * lightColor;
        
        // Specular component
        vec3 viewDir = normalize(viewPos - FragPos);
        vec3 reflectDir = reflect(-lightDir, norm);
        float spec = pow(max(dot(viewDir, reflectDir), 0.0), shininess);
        vec3 specular = specularStrength * spec * lightColor;
        
        vec3 baseColor = objectColor;
        
        if (shaderType == 1) {
            // Animated Cyber Grid Shader
            float stripe = sin(FragPos.x * 6.0 + time) * cos(FragPos.y * 6.0 + time) * sin(FragPos.z * 6.0 + time);
            stripe = step(0.18, stripe);
            vec3 neonColor = vec3(0.0, 1.0, 0.75) * (0.3 + 0.7 * abs(sin(time * 1.5)));
            baseColor = mix(vec3(0.06, 0.06, 0.10), neonColor, stripe);
        } else if (shaderType == 2) {
            // Normal Mapping Visualizer Shader
            FragColor = vec4(norm * 0.5 + 0.5, 1.0);
            return;
        } else if (shaderType == 3) {
            // Sci-Fi Hologram Rim Light Shader
            float rim = 1.0 - max(dot(viewDir, norm), 0.0);
            rim = pow(rim, 3.0);
            vec3 glow = vec3(0.0, 0.6, 1.0) * rim * 2.5;
            FragColor = vec4(glow, rim + 0.15);
            return;
        }
        
        vec3 result = (ambient + diffuse) * baseColor + specular;
        FragColor = vec4(result, 1.0);
    }
}

# --- OpenGL Resource Setup ---
proc init_gl {area_ptr} {
    global program vbo vao v_shader_src f_shader_src
    
    # 1. Compile vertex shader
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $v_shader_src
    gcl::glCompileShader $vs
    
    # 2. Compile fragment shader
    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $f_shader_src
    gcl::glCompileShader $fs
    
    # 3. Link program
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram $program
    
    # 4. Generate VAO
    set vao_ptr [gcl::malloc 4]
    gcl::glGenVertexArrays 1 $vao_ptr
    set vao [gcl::peek $vao_ptr 0 int]
    gcl::free $vao_ptr
    gcl::glBindVertexArray $vao
    
    # 5. Generate procedurally modeled Torus (Major Radius=1.5, Minor Radius=0.5)
    set data_list [generate_torus 1.5 0.5 40 20]
    set data [gcl::floatArray $data_list]
    
    # 6. Generate VBO
    set vbo_ptr [gcl::malloc 4]
    gcl::glGenBuffers 1 $vbo_ptr
    set vbo [gcl::peek $vbo_ptr 0 int]
    gcl::free $vbo_ptr
    
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glBufferData $::GL_ARRAY_BUFFER [expr {[llength $data_list] * 4}] $data $::GL_STATIC_DRAW
    gcl::free $data
    
    gcl::glEnable $::GL_DEPTH_TEST
    gcl::glEnable $::GL_CULL_FACE
}

# --- Render Loop Callback ---
proc on_render {area context} {
    global program vbo vao angle_x angle_y zoom
    global shininess ambient diffuse specular light_speed light_angle shader_type frame_count
    global obj_r obj_g obj_b
    
    set ptr [$area pointer]
    set w [gtk_ffi::call gtk_widget_get_allocated_width int pointer $ptr]
    set h [gtk_ffi::call gtk_widget_get_allocated_height int pointer $ptr]
    if {$h == 0} { set h 1 }
    
    gcl::glViewport 0 0 $w $h
    
    # Sleek cybernetic dark background
    gcl::glClearColor 0.04 0.05 0.08 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    if {$program == 0} { return 1 }
    
    gcl::glUseProgram $program
    gcl::glBindVertexArray $vao
    
    # Projection & View Matrices
    set aspect [expr {double($w)/$h}]
    set proj_mat [gcl::math::perspective 45.0 $aspect 1.0 100.0]
    
    set view_mat [gcl::math::identity]
    set view_mat [gcl::math::translate $view_mat 0.0 0.0 $zoom]
    
    # Calculate orbiting light coordinates
    set rad [expr {$light_angle * 0.01745329}]
    set lx [expr {3.0 * cos($rad)}]
    set ly [expr {0.5 * sin($rad)}]
    set lz [expr {3.0 * sin($rad)}]
    
    # Upload uniforms
    set loc_view [gcl::glGetUniformLocation $program "view"]
    set loc_proj [gcl::glGetUniformLocation $program "projection"]
    gcl::glUniformMatrix4fv $loc_view 1 0 $view_mat
    gcl::glUniformMatrix4fv $loc_proj 1 0 $proj_mat
    
    # Light characteristics
    set loc_lpos [gcl::glGetUniformLocation $program "lightPos"]
    set loc_lcol [gcl::glGetUniformLocation $program "lightColor"]
    set loc_vpos [gcl::glGetUniformLocation $program "viewPos"]
    gcl::glUniform3f $loc_lpos $lx $ly $lz
    gcl::glUniform3f $loc_lcol 1.0 1.0 1.0 ;# White light
    gcl::glUniform3f $loc_vpos 0.0 0.0 0.0 ;# Viewer sits at origin in view space
    
    # Material dynamic parameters
    set loc_amb [gcl::glGetUniformLocation $program "ambientStrength"]
    set loc_diff [gcl::glGetUniformLocation $program "diffuseStrength"]
    set loc_spec [gcl::glGetUniformLocation $program "specularStrength"]
    set loc_shine [gcl::glGetUniformLocation $program "shininess"]
    set loc_ocol [gcl::glGetUniformLocation $program "objectColor"]
    set loc_stype [gcl::glGetUniformLocation $program "shaderType"]
    set loc_time [gcl::glGetUniformLocation $program "time"]
    
    gcl::glUniform1f $loc_amb $ambient
    gcl::glUniform1f $loc_diff $diffuse
    gcl::glUniform1f $loc_spec $specular
    gcl::glUniform1f $loc_shine $shininess
    gcl::glUniform3f $loc_ocol $obj_r $obj_g $obj_b
    gcl::glUniform1i $loc_stype $shader_type
    gcl::glUniform1f $loc_time [expr {$frame_count * 0.03}]
    
    # Define attribute arrays
    gcl::glBindBuffer $::GL_ARRAY_BUFFER $vbo
    gcl::glEnableVertexAttribArray 0 ;# aPos
    gcl::glVertexAttribPointer 0 3 $::GL_FLOAT 0 [expr {6 * 4}] 0
    gcl::glEnableVertexAttribArray 1 ;# aNormal
    gcl::glVertexAttribPointer 1 3 $::GL_FLOAT 0 [expr {6 * 4}] [expr {3 * 4}]
    
    # --- Part 1: Draw the Torus Mesh ---
    set model_mat [gcl::math::identity]
    set model_mat [gcl::math::rotate $model_mat $angle_x 1 0 0]
    set model_mat [gcl::math::rotate $model_mat $angle_y 0 1 0]
    
    set loc_model [gcl::glGetUniformLocation $program "model"]
    gcl::glUniformMatrix4fv $loc_model 1 0 $model_mat
    
    # Draw Torus (1600 triangles * 3 = 4800 vertices)
    gcl::glDrawArrays $::GL_TRIANGLES 0 4800
    
    # --- Part 2: Draw the Orbiting Light Source ---
    # Re-use the Torus geometry drawn at a very small scale to represent the light bulb!
    set light_model [gcl::math::identity]
    set light_model [gcl::math::translate $light_model $lx $ly $lz]
    set light_model [gcl::math::scale $light_model 0.08 0.08 0.08]
    
    gcl::glUniformMatrix4fv $loc_model 1 0 $light_model
    gcl::glUniform1i $loc_stype 4 ;# Force solid emissive rendering
    
    gcl::glDrawArrays $::GL_TRIANGLES 0 4800
    
    incr frame_count
    return 1
}

proc on_realize {area} {
    set ptr [$area pointer]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    init_gl $ptr
}

# --- Cleanup Resources ---
proc cleanup_gl_resources {} {
    global program vbo vao
    if {$program != 0} {
        gcl::glDeleteProgram $program
        set program 0
    }
    if {$vbo != 0} {
        set ptr [gcl::malloc 4]
        gcl::poke $ptr 0 int $vbo
        gcl::glDeleteBuffers 1 $ptr
        gcl::free $ptr
        set vbo 0
    }
    if {$vao != 0} {
        set ptr [gcl::malloc 4]
        gcl::poke $ptr 0 int $vao
        gcl::glDeleteVertexArrays 1 $ptr
        gcl::free $ptr
        set vao 0
    }
}

# --- Interface Setup ---
proc build_main_window {} {
    global gla
    set win [gcl::window -width 700 -height 550 -useHeaderBar 0]
    
    set hb [gcl::headerBar -title "Gtk4Tcl 3D Lighting Lab"]
    $win configure -titlebar $hb
    
    set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
    
    set overlay [gcl::overlay]
    $overlay configure -child $gla
    $win configure -child $overlay
    
    $win configure -onDestroy { cleanup_gl_resources; exit }
    $win show
    
    # Physics frame step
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
    global speed_x speed_y zoom shininess ambient diffuse specular light_speed shader_type
    global obj_r obj_g obj_b
    
    set win [gcl::window -title "Material Laboratory" -width 340 -height 560]
    
    # Modern Nested CSS Styling!
    gcl::apply_css $win {
        window {
            background-color: #0b0f19;
            
            label {
                font-family: "Outfit", "Inter", sans-serif;
                color: #e2e8f0;
                font-size: 13px;
                
                &.title {
                    color: #38bdf8;
                    font-weight: bold;
                    font-size: 15px;
                    margin-top: 15px;
                    margin-bottom: 5px;
                }
            }
            
            scale {
                margin: 4px 0px;
            }
            
            button {
                background-color: #1e293b;
                color: #f1f5f9;
                border: 1px solid #334155;
                border-radius: 8px;
                padding: 8px 12px;
                font-weight: bold;
                
                &:hover {
                    background-color: #334155;
                    border-color: #38bdf8;
                }
                
                &.color-gold {
                    background-color: #fbbf24;
                    color: #0b0f19;
                    &:hover { background-color: #f59e0b; }
                }
                
                &.color-ruby {
                    background-color: #ef4444;
                    color: #ffffff;
                    &:hover { background-color: #dc2626; }
                }
                
                &.color-cyan {
                    background-color: #06b6d4;
                    color: #0b0f19;
                    &:hover { background-color: #0891b2; }
                }
                
                &.color-emerald {
                    background-color: #10b981;
                    color: #ffffff;
                    &:hover { background-color: #059669; }
                }
            }
            
            dropdown {
                background-color: #1e293b;
                color: #f1f5f9;
                border-radius: 8px;
                padding: 6px;
                border: 1px solid #334155;
            }
        }
    }
    
    set scroll [gcl::scrolledWindow -hPolicy never -vPolicy automatic]
    $win add $scroll
    
    set controls [gcl::box -orientation vertical -spacing 8 -margin 20]
    $scroll add $controls
    
    # 1. Shader Selection
    $controls add [gcl::label -text "RENDER SHADER STYLE" -classes {title}]
    set shaders {"Classic Phong Lighting" "Cyber Neon Grid" "Normal Vector Map" "Hologram Glow"}
    set drp [gcl::dropDown -model $shaders -enableSearch 0 -selected 0 -onChanged {
        global shader_type
        set sel [%W getSelectedString]
        if {$sel eq "Classic Phong Lighting"} { set shader_type 0 }
        if {$sel eq "Cyber Neon Grid"} { set shader_type 1 }
        if {$sel eq "Normal Vector Map"} { set shader_type 2 }
        if {$sel eq "Hologram Glow"} { set shader_type 3 }
    }]
    $controls add $drp
    
    # 2. Material Preset Colors
    $controls add [gcl::label -text "MATERIAL COLOR PRESETS" -classes {title}]
    set color_box [gcl::box -orientation horizontal -spacing 6]
    $controls add $color_box
    
    $color_box add [gcl::button -text "Gold" -classes {color-gold} -onClicked {
        set obj_r 1.0; set obj_g 0.84; set obj_b 0.0
    }]
    $color_box add [gcl::button -text "Ruby" -classes {color-ruby} -onClicked {
        set obj_r 0.9; set obj_g 0.1; set obj_b 0.2
    }]
    $color_box add [gcl::button -text "Cyan" -classes {color-cyan} -onClicked {
        set obj_r 0.0; set obj_g 0.8; set obj_b 1.0
    }]
    $color_box add [gcl::button -text "Emerald" -classes {color-emerald} -onClicked {
        set obj_r 0.1; set obj_g 0.8; set obj_b 0.3
    }]
    
    # 3. Dynamic Rotation Control
    $controls add [gcl::label -text "ORBITAL DYNAMICS" -classes {title}]
    
    $controls add [gcl::label -text "Mesh Spin X Speed:"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 5.0 -value $speed_x -variable speed_x -roundDigits 1]
    
    $controls add [gcl::label -text "Mesh Spin Y Speed:"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 5.0 -value $speed_y -variable speed_y -roundDigits 1]
    
    $controls add [gcl::label -text "Light Source Orbit Speed:"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 5.0 -value $light_speed -variable light_speed -roundDigits 1]
    
    # 4. Phong Lighting Laboratory
    $controls add [gcl::label -text "PHONG REFLECTION LAB" -classes {title}]
    
    $controls add [gcl::label -text "Specular Shininess:"]
    $controls add [gcl::scale -orientation horizontal -from 2.0 -to 128.0 -value $shininess -variable shininess -roundDigits 0]
    
    $controls add [gcl::label -text "Ambient Strength:"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 1.0 -value $ambient -variable ambient -roundDigits 2]
    
    $controls add [gcl::label -text "Diffuse Strength:"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 1.0 -value $diffuse -variable diffuse -roundDigits 2]
    
    $controls add [gcl::label -text "Specular Strength:"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 1.0 -value $specular -variable specular -roundDigits 2]
    
    # 5. Zoom Depth
    $controls add [gcl::label -text "PERSPECTIVE CAMERA" -classes {title}]
    $controls add [gcl::scale -orientation horizontal -from -15.0 -to -3.0 -value $zoom -variable zoom -roundDigits 1]
    
    # Reset
    $controls add [gcl::button -text "RESET EXPERIMENT" -onClicked {
        set speed_x 0.8; set speed_y 1.2; set zoom -6.0
        set shininess 32.0; set ambient 0.15; set diffuse 0.75; set specular 0.9; set light_speed 1.5
        set obj_r 1.0; set obj_g 0.84; set obj_b 0.0
        $drp configure -selected 0
    } -style "margin-top: 15px;"]
    
    $win show
    return $win
}

# --- Entry Point ---
build_main_window
build_dashboard_window

gcl::mainLoop
