#!/usr/bin/tclsh
# render3d.tcl - 3D Animation Renderer Demo using Gtk4Tcl, OpenGL, and C Compiled Extension.

set project_root [file normalize [file join [file dirname [info script]] .. .. ..]]
set auto_path [linsert $auto_path 0 $project_root]
package require Gtk4Tcl

gcl::init

# Load compiled C extension
set ext_dir [file dirname [file normalize [info script]]]
set ext_path [file join $ext_dir "render3d_ext.so"]
if {[catch {load $ext_path Render3d_ext} err]} {
    puts "Error loading C extension: $err"
    exit 1
}

# --- Load GL Constants ---
if {![info exists ::GL_VERTEX_SHADER]} {
    catch {gcl::glGetError}
}

# --- Application State ---
set cur_frame 0
set max_frames 120
set anim_fps 24.0
set is_playing 1
set loop_playback 1

set zoom -6.0
set pitch 20.0
set yaw 45.0

# Material Shading Properties (Slate Blue / Gold presets)
set theme_preset "Golden Teapot"
set obj_r 0.90
set obj_g 0.72
set obj_b 0.20

set ambient 0.20
set diffuse 0.70
set specular 0.60
set shininess 32.0

# Light Orbit & Coordinates
set light_pitch 45.0
set light_yaw 45.0

# Handles
set scene_ptr 0
set clip_ptr 0
set program 0
set gla ""

# Locations
set loc_mvp -1
set loc_model -1
set loc_normal -1
set loc_light_pos -1
set loc_light_col -1
set loc_view_pos -1
set loc_obj_col -1
set loc_amb -1
set loc_dif -1
set loc_spec -1
set loc_shiny -1

# Paths
set obj_path [file join $ext_dir "assets" "teapot.obj"]
set anim_path [file join $ext_dir "assets" "teapot.anim"]

# --- Shaders ---
set v_shader_src {#version 300 es
precision mediump float;
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec3 aNormal;

uniform mat4 modelViewProjection;
uniform mat4 modelMatrix;

out vec3 FragPos;
out vec3 Normal;

void main() {
    FragPos = vec3(modelMatrix * vec4(aPos, 1.0));
    Normal = normalize(mat3(modelMatrix) * aNormal);
    gl_Position = modelViewProjection * vec4(aPos, 1.0);
}
}

set f_shader_src {#version 300 es
precision mediump float;
out vec4 FragColor;

in vec3 FragPos;
in vec3 Normal;

uniform vec3 lightPos;
uniform vec3 lightColor;
uniform vec3 viewPos;
uniform vec3 objectColor;

uniform float ambientStrength;
uniform float diffuseStrength;
uniform float specularStrength;
uniform float shininess;

void main() {
    // Ambient
    vec3 ambient = ambientStrength * lightColor;
    
    // Diffuse
    vec3 norm = normalize(Normal);
    vec3 lightDir = normalize(lightPos - FragPos);
    float diff = max(dot(norm, lightDir), 0.0);
    vec3 diffuse = diff * diffuseStrength * lightColor;
    
    // Specular (Blinn-Phong)
    vec3 viewDir = normalize(viewPos - FragPos);
    vec3 halfDir = normalize(lightDir + viewDir);
    float spec = pow(max(dot(norm, halfDir), 0.0), shininess);
    vec3 specular = specularStrength * spec * lightColor;
    
    vec3 result = (ambient + diffuse + specular) * objectColor;
    FragColor = vec4(result, 1.0);
}
}

# --- OpenGL Initialization ---
proc init_gl {area_ptr} {
    global program scene_ptr clip_ptr obj_path anim_path v_shader_src f_shader_src max_frames anim_fps
    global loc_mvp loc_model loc_normal loc_light_pos loc_light_col loc_view_pos loc_obj_col loc_amb loc_dif loc_spec loc_shiny
    
    # 1. Compile Shaders
    set vs [gcl::glCreateShader $::GL_VERTEX_SHADER]
    gcl::glShaderSource $vs $v_shader_src
    gcl::glCompileShader $vs
    
    # Check compilation status
    set status_ptr [gcl::malloc 4]
    gcl::glGetShaderiv $vs $::GL_COMPILE_STATUS $status_ptr
    set status [gcl::peek $status_ptr 0 int]
    gcl::free $status_ptr
    if {!$status} {
        puts "Vertex Shader compile failed."
        set len_ptr [gcl::malloc 4]
        gcl::glGetShaderiv $vs $::GL_INFO_LOG_LENGTH $len_ptr
        set len [gcl::peek $len_ptr 0 int]
        gcl::free $len_ptr
        if {$len > 0} {
            set log_ptr [gcl::malloc $len]
            gtk_ffi::call glGetShaderInfoLog void uint $vs int $len pointer 0 pointer $log_ptr
            puts "VS Compiler Log:\n[gcl::peek $log_ptr 0 string]"
            gcl::free $log_ptr
        }
    }

    set fs [gcl::glCreateShader $::GL_FRAGMENT_SHADER]
    gcl::glShaderSource $fs $f_shader_src
    gcl::glCompileShader $fs
    
    set status_ptr [gcl::malloc 4]
    gcl::glGetShaderiv $fs $::GL_COMPILE_STATUS $status_ptr
    set status [gcl::peek $status_ptr 0 int]
    gcl::free $status_ptr
    if {!$status} {
        puts "Fragment Shader compile failed."
        set len_ptr [gcl::malloc 4]
        gcl::glGetShaderiv $fs $::GL_INFO_LOG_LENGTH $len_ptr
        set len [gcl::peek $len_ptr 0 int]
        gcl::free $len_ptr
        if {$len > 0} {
            set log_ptr [gcl::malloc $len]
            gtk_ffi::call glGetShaderInfoLog void uint $fs int $len pointer 0 pointer $log_ptr
            puts "FS Compiler Log:\n[gcl::peek $log_ptr 0 string]"
            gcl::free $log_ptr
        }
    }
    
    set program [gcl::glCreateProgram]
    gcl::glAttachShader $program $vs
    gcl::glAttachShader $program $fs
    gcl::glLinkProgram $program
    
    # Check link status
    set link_status_ptr [gcl::malloc 4]
    gcl::glGetProgramiv $program $::GL_LINK_STATUS $link_status_ptr
    set linked [gcl::peek $link_status_ptr 0 int]
    gcl::free $link_status_ptr
    if {!$linked} {
        puts "Shader Program Link failed."
        set len_ptr [gcl::malloc 4]
        gcl::glGetProgramiv $program $::GL_INFO_LOG_LENGTH $len_ptr
        set len [gcl::peek $len_ptr 0 int]
        gcl::free $len_ptr
        if {$len > 0} {
            set log_ptr [gcl::malloc $len]
            gtk_ffi::call glGetProgramInfoLog void uint $program int $len pointer 0 pointer $log_ptr
            puts "Linker Log:\n[gcl::peek $log_ptr 0 string]"
            gcl::free $log_ptr
        }
    }
    
    # 2. Get Uniform Locations
    set loc_mvp [gcl::glGetUniformLocation $program "modelViewProjection"]
    set loc_model [gcl::glGetUniformLocation $program "modelMatrix"]
    set loc_light_pos [gcl::glGetUniformLocation $program "lightPos"]
    set loc_light_col [gcl::glGetUniformLocation $program "lightColor"]
    set loc_view_pos [gcl::glGetUniformLocation $program "viewPos"]
    set loc_obj_col [gcl::glGetUniformLocation $program "objectColor"]
    set loc_amb [gcl::glGetUniformLocation $program "ambientStrength"]
    set loc_dif [gcl::glGetUniformLocation $program "diffuseStrength"]
    set loc_spec [gcl::glGetUniformLocation $program "specularStrength"]
    set loc_shiny [gcl::glGetUniformLocation $program "shininess"]
    
    # 3. Load 3D Scene Assets
    puts "Loading scene: $obj_path"
    set scene_ptr [render3d::scene_load $obj_path]
    puts "Scene handle: $scene_ptr"
    
    # Realize VAO/VBO to GPU
    render3d::scene_realize $scene_ptr
    puts "Geometry realized on GPU."
    
    # 4. Load Animation Script
    puts "Loading animation: $anim_path"
    set clip_ptr [render3d::anim_load $anim_path]
    puts "Animation handle: $clip_ptr"
    
    # Fetch animation info
    if {$clip_ptr != 0} {
        set info [render3d::anim_info $clip_ptr]
        set max_frames [dict get $info frames]
        set anim_fps [dict get $info fps]
        puts "Animation clip loaded: $max_frames frames at $anim_fps FPS"
    }

    gcl::glEnable $::GL_DEPTH_TEST
}

# --- Draw Frame ---
proc on_render {area context} {
    global program scene_ptr clip_ptr cur_frame
    global zoom pitch yaw light_pitch light_yaw
    global obj_r obj_g obj_b ambient diffuse specular shininess
    global loc_mvp loc_model loc_normal loc_light_pos loc_light_col loc_view_pos loc_obj_col loc_amb loc_dif loc_spec loc_shiny
    
    set ptr [$area pointer]
    set w [gtk_ffi::call gtk_widget_get_allocated_width int pointer $ptr]
    set h [gtk_ffi::call gtk_widget_get_allocated_height int pointer $ptr]
    if {$h == 0} { set h 1 }
    
    gcl::glViewport 0 0 $w $h
    gcl::glClearColor 0.07 0.09 0.15 1.0
    gcl::glClear [expr {$::GL_COLOR_BUFFER_BIT | $::GL_DEPTH_BUFFER_BIT}]
    
    if {$program == 0 || $scene_ptr == 0} return
    
    gcl::glUseProgram $program
    
    # Projection & View matrices computed in Tcl
    set aspect [expr {double($w)/$h}]
    set proj_mat [gcl::math::perspective 45.0 $aspect 0.1 100.0]
    
    set view_mat [gcl::math::identity]
    set view_mat [gcl::math::translate $view_mat 0.0 0.0 $zoom]
    set view_mat [gcl::math::rotate $view_mat $pitch 1 0 0]
    set view_mat [gcl::math::rotate $view_mat $yaw 0 1 0]
    
    set pv_mat [gcl::math::multiply $proj_mat $view_mat]
    
    # Compute camera world coordinates for specular highlights
    set p_rad [expr {$pitch * 0.01745329}]
    set y_rad [expr {$yaw * 0.01745329}]
    set r [expr {-$zoom}]
    set cam_x [expr {$r * sin($y_rad) * cos($p_rad)}]
    set cam_y [expr {-$r * sin($p_rad)}]
    set cam_z [expr {$r * cos($y_rad) * cos($p_rad)}]
    
    # Compute light world coordinates from orbit angles
    set lp_rad [expr {$light_pitch * 0.01745329}]
    set ly_rad [expr {$light_yaw * 0.01745329}]
    set lr 5.0
    set lx [expr {$lr * sin($ly_rad) * cos($lp_rad)}]
    set ly [expr {$lr * sin($lp_rad)}]
    set lz [expr {$lr * cos($ly_rad) * cos($lp_rad)}]
    
    # Upload global shading uniforms
    gcl::glUniform3f $loc_light_pos $lx $ly $lz
    gcl::glUniform3f $loc_light_col 1.0 1.0 0.95
    gcl::glUniform3f $loc_view_pos $cam_x $cam_y $cam_z
    gcl::glUniform3f $loc_obj_col $obj_r $obj_g $obj_b
    
    gcl::glUniform1f $loc_amb $ambient
    gcl::glUniform1f $loc_dif $diffuse
    gcl::glUniform1f $loc_spec $specular
    gcl::glUniform1f $loc_shiny $shininess
    
    # Perform drawing inside C library to bypass Tcl list parsing for nodes
    render3d::scene_draw $scene_ptr $loc_mvp $loc_model $loc_normal $pv_mat
}

proc on_realize {area} {
    set ptr [$area pointer]
    gtk_ffi::call gtk_gl_area_make_current void pointer $ptr
    init_gl $ptr
}

# --- Cleanup ---
proc cleanup_gl {} {
    global program scene_ptr clip_ptr
    if {$program != 0} {
        gcl::glDeleteProgram $program
        set program 0
    }
    if {$scene_ptr != 0} {
        render3d::scene_destroy $scene_ptr
        set scene_ptr 0
    }
    if {$clip_ptr != 0} {
        render3d::anim_destroy $clip_ptr
        set clip_ptr 0
    }
}

# --- Build UI Windows ---
proc build_main_window {} {
    global gla
    set win [gcl::window -width 850 -height 700 -useHeaderBar 0]
    set hb [gcl::headerBar -title "Deterministic 3D Animation Renderer"]
    $win configure -titlebar $hb
    $win configure -onClose { exit }
    $win configure -onDestroy { cleanup_gl; exit }
    
    set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W" -hasDepthBuffer 1]
    
    set overlay [gcl::overlay]
    $overlay configure -child $gla
    $win configure -child $overlay
    $win show
    
    # Frame clock tick
    $gla tick {
        global cur_frame max_frames is_playing loop_playback gla
        if {$gla eq ""} return
        if {$is_playing} {
            set cur_frame [expr {$cur_frame + 1}]
            if {$cur_frame > $max_frames} {
                if {$loop_playback} {
                    set cur_frame 0
                } else {
                    set cur_frame $max_frames
                    set is_playing 0
                }
            }
            # Update timeline slider
            if {[info exists ::timeline_scale]} {
                $::timeline_scale set $cur_frame
            }
            # Evaluate frame coordinates in native C
            if {$::clip_ptr != 0 && $::scene_ptr != 0} {
                render3d::anim_eval $::clip_ptr $::scene_ptr $cur_frame
            }
            $gla queue_render
        }
    }
    return $win
}

proc build_dashboard_window {} {
    global pitch yaw zoom theme_preset obj_r obj_g obj_b ambient diffuse specular shininess max_frames cur_frame is_playing light_yaw
    
    set win [gcl::window -title "Animator Panel" -width 350 -height 660]
    $win configure -onClose { exit }
    
    gcl::apply_css $win {
        window {
            background-color: #0b0f19;
            
            label {
                font-family: "Outfit", "Inter", sans-serif;
                color: #94a3b8;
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
            
            checkbutton {
                color: #38bdf8;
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
                color: #38bdf8;
                border: 1px solid #334155;
                border-radius: 8px;
                padding: 8px 12px;
                font-weight: bold;
                
                &:hover {
                    background-color: #334155;
                    border-color: #38bdf8;
                }
                
                &.play {
                    background-color: #0369a1;
                    color: #f8fafc;
                    border-color: #0284c7;
                    &:hover {
                        background-color: #0284c7;
                    }
                }
            }
        }
    }
    
    set scroll [gcl::scrolledWindow -hPolicy never -vPolicy automatic]
    $win add $scroll
    
    set controls [gcl::box -orientation vertical -spacing 8 -margin 20]
    $scroll add $controls
    
    # 1. Timeline Controls
    $controls add [gcl::label -text "TIMELINE & PLAYBACK" -classes {title}]
    
    set play_btn [gcl::button -text "PAUSE" -classes {play} -onClicked {
        global is_playing
        if {$is_playing} {
            set is_playing 0
            %W configure -text "PLAY"
        } else {
            set is_playing 1
            %W configure -text "PAUSE"
        }
    }]
    
    set stop_btn [gcl::button -text "STOP / REWIND" -onClicked {
        global cur_frame is_playing
        set cur_frame 0
        $::timeline_scale set 0
        if {$::clip_ptr != 0 && $::scene_ptr != 0} {
            render3d::anim_eval $::clip_ptr $::scene_ptr 0
        }
        $::gla queue_render
    }]
    
    set btn_box [gcl::box -orientation horizontal -spacing 8 -homogeneous 1]
    $btn_box add $play_btn
    $btn_box add $stop_btn
    $controls add $btn_box
    
    set loop_chk [gcl::checkButton -label "Loop Playback" -active 1 -onToggled {
        set ::loop_playback [%W cget -active]
    }]
    $controls add $loop_chk
    
    $controls add [gcl::label -text "Timeline Frame:"]
    set ::timeline_scale [gcl::scale -orientation horizontal -from 0 -to $max_frames -value $cur_frame -roundDigits 0]
    # Connect slider value change
    # Wait, simple dynamic scale adjustment
    # Note: Tcl standard binding syntax for scale change
    $::timeline_scale configure -onChanged {
        global cur_frame clip_ptr scene_ptr gla
        set val [expr {int([%W get])}]
        if {$val != $cur_frame} {
            set cur_frame $val
            if {$clip_ptr != 0 && $scene_ptr != 0} {
                render3d::anim_eval $clip_ptr $scene_ptr $cur_frame
            }
            $gla queue_render
        }
    }
    $controls add $::timeline_scale
    
    # 2. Camera Controls
    $controls add [gcl::label -text "CAMERA VIEWPORT" -classes {title}]
    
    $controls add [gcl::label -text "Zoom Distance:"]
    $controls add [gcl::scale -orientation horizontal -from -15.0 -to -2.5 -value $zoom -variable zoom -roundDigits 1 -onChanged {$::gla queue_render}]
    
    $controls add [gcl::label -text "Camera Pitch:"]
    $controls add [gcl::scale -orientation horizontal -from -90.0 -to 90.0 -value $pitch -variable pitch -roundDigits 1 -onChanged {$::gla queue_render}]
    
    $controls add [gcl::label -text "Camera Yaw:"]
    $controls add [gcl::scale -orientation horizontal -from -180.0 -to 180.0 -value $yaw -variable yaw -roundDigits 1 -onChanged {$::gla queue_render}]
    
    # 3. Material presets
    $controls add [gcl::label -text "MATERIAL SHADING" -classes {title}]
    set theme_presets {"Golden Teapot" "Steel Grey" "Ruby Glaze" "Jade Green"}
    set drp [gcl::dropDown -model $theme_presets -enableSearch 0 -selected 0 -onChanged {
        global obj_r obj_g obj_b theme_preset
        set sel [%W getSelectedString]
        set theme_preset $sel
        switch -exact -- $sel {
            "Golden Teapot" {
                set obj_r 0.90; set obj_g 0.72; set obj_b 0.20
            }
            "Steel Grey" {
                set obj_r 0.60; set obj_g 0.65; set obj_b 0.70
            }
            "Ruby Glaze" {
                set obj_r 0.85; set obj_g 0.15; set obj_b 0.20
            }
            "Jade Green" {
                set obj_r 0.15; set obj_g 0.75; set obj_b 0.40
            }
        }
        $::gla queue_render
    }]
    $controls add $drp
    
    # 4. Phong Lights Shading Laboratory
    $controls add [gcl::label -text "LIGHTING PROPERTIES" -classes {title}]
    
    $controls add [gcl::label -text "Ambient Intensity:"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 1.0 -value $ambient -variable ambient -roundDigits 2 -onChanged {$::gla queue_render}]
    
    $controls add [gcl::label -text "Diffuse Intensity:"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 1.0 -value $diffuse -variable diffuse -roundDigits 2 -onChanged {$::gla queue_render}]
    
    $controls add [gcl::label -text "Specular Highlight Intensity:"]
    $controls add [gcl::scale -orientation horizontal -from 0.0 -to 1.5 -value $specular -variable specular -roundDigits 2 -onChanged {$::gla queue_render}]
    
    $controls add [gcl::label -text "Shininess Factor:"]
    $controls add [gcl::scale -orientation horizontal -from 2.0 -to 128.0 -value $shininess -variable shininess -roundDigits 0 -onChanged {$::gla queue_render}]
    
    $controls add [gcl::label -text "Light Yaw Angle:"]
    $controls add [gcl::scale -orientation horizontal -from -180.0 -to 180.0 -value $light_yaw -variable light_yaw -roundDigits 1 -onChanged {$::gla queue_render}]
    
    $win show
    return $win
}

# --- Entry Point ---
build_main_window
build_dashboard_window

gcl::mainLoop
