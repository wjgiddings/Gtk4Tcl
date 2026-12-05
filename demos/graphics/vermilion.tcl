package provide vermilion 1.0

namespace eval vermilion {
    variable libpath [file join [file dirname [info script]] .. .. lib libvermilion.so]
    
    proc init {} {
        variable libpath
        if {![file exists $libpath]} {
            error "libvermilion.so not found at $libpath"
        }
        
        # We need a dummy handle for the DLL to load it into memory globally
        gtk_ffi::call dlopen pointer string $libpath int 258 ;# RTLD_NOW | RTLD_GLOBAL
        
        # Initialize OpenGL function pointers within the library
        gtk_ffi::call vbm_init_gl3w int
    }
    
    proc load_vbm {filename {vertexIndex 0} {normalIndex 1} {texCoord0Index 2}} {
        set obj [gtk_ffi::call vbm_create pointer]
        if {$obj eq "0" || $obj eq ""} { return 0 }
        
        set success [gtk_ffi::call vbm_load int pointer $obj string $filename int $vertexIndex int $normalIndex int $texCoord0Index]
        if {$success == 0} {
            gtk_ffi::call vbm_destroy void pointer $obj
            return 0
        }
        return $obj
    }
    
    proc render {obj {frame 0} {instances 0}} {
        gtk_ffi::call vbm_render void pointer $obj uint $frame uint $instances
    }
    
    proc bind_vao {obj} {
        gtk_ffi::call vbm_bind_vao void pointer $obj
    }
    
    proc free {obj} {
        gtk_ffi::call vbm_free void pointer $obj
        gtk_ffi::call vbm_destroy void pointer $obj
    }
    
    proc get_vertex_count {obj {frame 0}} {
        return [gtk_ffi::call vbm_get_vertex_count uint pointer $obj uint $frame]
    }
    
    # Texture loaders
    # GLuint vglLoadTexture(const char* filename, GLuint texture, vglImageData* image)
    proc load_texture {filename {texture 0}} {
        return [gtk_ffi::call vglLoadTexture uint string $filename uint $texture pointer 0]
    }
}
