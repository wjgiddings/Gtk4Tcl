import os
import re
import sys
import glob

def extract_shaders(cpp_content, cpp_dir):
    # Find ShaderInfo shaders[] = ...
    shader_blocks = re.findall(r'ShaderInfo\s+\w+\[\]\s*=\s*\{([^}]+)\}', cpp_content, re.DOTALL)
    shaders = []
    if shader_blocks:
        lines = shader_blocks[0].split('\n')
        for line in lines:
            m = re.search(r'\{\s*(GL_\w+)\s*,\s*"([^"]+)"\s*\}', line)
            if m:
                stype, path = m.groups()
                # Resolve path
                # Path is like media/shaders/...
                # Let's read the file content
                base_dir = "/home/wjgiddings/Downloads/OGLPG-9th-Edition/OGLPG-9th-Edition/bin"
                full_path = os.path.join(base_dir, path)
                try:
                    with open(full_path, 'r') as f:
                        shaders.append((stype, f.read()))
                except Exception as e:
                    print(f"Failed to read shader {full_path}: {e}")
    return shaders

def extract_arrays(cpp_content):
    # static const GLfloat vertex_positions[] = { ... };
    arrays = []
    # match arrays
    arr_matches = re.finditer(r'(?:static\s+)?(?:const\s+)?(GLfloat|GLushort)\s+(\w+)(?:\[.*?\])+\s*=\s*\{([^}]*)\}\;', cpp_content, re.DOTALL)
    for m in arr_matches:
        dtype, name, content = m.groups()
        # clean content
        content = re.sub(r'//.*', '', content)
        content = content.replace(',', ' ').replace('f', ' ')
        content = ' '.join(content.split())
        arrays.append((dtype, name, content))
    return arrays

def generate_tcl(cpp_file, out_file):
    with open(cpp_file, 'r') as f:
        content = f.read()
    
    shaders = extract_shaders(content, os.path.dirname(cpp_file))
    arrays = extract_arrays(content)
    
    tcl_content = f"""#!/usr/bin/env tclsh
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. .. src]]]
package require Gtk4Tcl
gcl::init

source [file join [file dirname [info script]] graphene3d.tcl]

"""
    # Append Shaders
    for stype, src in shaders:
        var_name = "vertexShaderSource" if "VERTEX" in stype else "fragmentShaderSource" if "FRAGMENT" in stype else "tcsShaderSource"
        tcl_content += f"set {var_name} {{\n{src}\n}}\n\n"
        
    # Append Arrays
    for dtype, name, vals in arrays:
        tcl_content += f"set {name} {{\n    {vals}\n}}\n\n"
        
    vbm_calls = re.findall(r'LoadFromVBM\s*\(\s*"([^"]+)"\s*,\s*([^,]+),\s*([^,]+),\s*([^)]+)\)', content)
    if vbm_calls:
        tcl_content = tcl_content.replace("package require Gtk4Tcl", "package require Gtk4Tcl\nsource [file join [file dirname [info script]] vermilion.tcl]\nvermilion::init")
        for i, call in enumerate(vbm_calls):
            tcl_content += f"set ::vbm_object_{i} [vermilion::load_vbm \"/home/wjgiddings/Downloads/OGLPG-9th-Edition/OGLPG-9th-Edition/bin/{call[0]}\" {call[1]} {call[2]} {call[3]}]\n"
        tcl_content += "\n"
        
    tex_calls = re.findall(r'vglLoadTexture\s*\(\s*"([^"]+)"\s*,', content)
    if tex_calls:
        for i, call in enumerate(tex_calls):
            tcl_content += f"set ::texture_{i} [vermilion::load_texture \"/home/wjgiddings/Downloads/OGLPG-9th-Edition/OGLPG-9th-Edition/bin/{call}\"]\n"
        tcl_content += "\n"
        
    # Boilerplate check shader
    tcl_content += """proc check_shader {shader type} {
    set status [gcl::malloc 4]
    gcl::glGetShaderiv $shader $::GL_COMPILE_STATUS $status
    if {[gcl::peek $status 0 int] == 0} {
        puts "Shader Compile Error ($type)"
    }
    gcl::free $status
}

proc on_realize {area} {
    $area make_current
    # TODO: Implement shaders and buffer setup
}

proc on_render {area context} {
    $area make_current
    # TODO: Implement draw calls
    return 1
}

set win [gcl::window -title "Red Book Example" -width 800 -height 600]
set gla [gcl::glArea -autoRender 1 -onRender "on_render %W %0" -onRealize "on_realize %W"]
rename $gla .gla
$win configure -child .gla
$win show
.gla tick { .gla queue_render }
gcl::mainLoop
"""
    with open(out_file, 'w') as f:
        f.write(tcl_content)
    print(f"Generated skeleton {out_file}")

if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: python3 transpile.py <cpp_file> <out_tcl_file>")
        sys.exit(1)
    generate_tcl(sys.argv[1], sys.argv[2])
