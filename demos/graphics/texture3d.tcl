namespace eval texture3d {

    variable GL_TEXTURE_2D 0x0DE1
    variable GL_TEXTURE_MIN_FILTER 0x2801
    variable GL_TEXTURE_MAG_FILTER 0x2800
    variable GL_LINEAR 0x2601
    variable GL_LINEAR_MIPMAP_LINEAR 0x2703
    variable GL_NEAREST 0x2600
    variable GL_RGB 0x1907
    variable GL_RGBA 0x1908
    variable GL_UNSIGNED_BYTE 0x1401
    variable GL_TEXTURE_WRAP_S 0x2802
    variable GL_TEXTURE_WRAP_T 0x2803
    variable GL_REPEAT 0x2901

    # Load an image and return an OpenGL texture ID
    proc load_texture {filename {filter "linear"} {mipmap 1}} {
        if {![file exists $filename]} {
            error "Texture file not found: $filename"
        }

        # 1. Load Pixbuf
        set errPtr [gcl::malloc 8]
        gcl::poke $errPtr 0 pointer 0
        set pixbuf [gtk_ffi::call gdk_pixbuf_new_from_file pointer string $filename pointer $errPtr]
        
        if {$pixbuf == 0} {
            error "Failed to load pixbuf from $filename"
        }

        set w [gtk_ffi::call gdk_pixbuf_get_width int pointer $pixbuf]
        set h [gtk_ffi::call gdk_pixbuf_get_height int pointer $pixbuf]
        set channels [gtk_ffi::call gdk_pixbuf_get_n_channels int pointer $pixbuf]
        set pixels [gtk_ffi::call gdk_pixbuf_get_pixels pointer pointer $pixbuf]

        set format $::texture3d::GL_RGB
        if {$channels == 4} {
            set format $::texture3d::GL_RGBA
        }

        # 2. Generate OpenGL Texture
        set texPtr [gcl::malloc 4]
        gcl::glGenTextures 1 $texPtr
        set texID [gcl::peek $texPtr 0 int]
        gcl::free $texPtr

        gcl::glBindTexture $::texture3d::GL_TEXTURE_2D $texID

        # 3. Set parameters
        gcl::glTexParameteri $::texture3d::GL_TEXTURE_2D $::texture3d::GL_TEXTURE_WRAP_S $::texture3d::GL_REPEAT
        gcl::glTexParameteri $::texture3d::GL_TEXTURE_2D $::texture3d::GL_TEXTURE_WRAP_T $::texture3d::GL_REPEAT

        if {$filter eq "nearest"} {
            gcl::glTexParameteri $::texture3d::GL_TEXTURE_2D $::texture3d::GL_TEXTURE_MIN_FILTER $::texture3d::GL_NEAREST
            gcl::glTexParameteri $::texture3d::GL_TEXTURE_2D $::texture3d::GL_TEXTURE_MAG_FILTER $::texture3d::GL_NEAREST
        } else {
            if {$mipmap} {
                gcl::glTexParameteri $::texture3d::GL_TEXTURE_2D $::texture3d::GL_TEXTURE_MIN_FILTER $::texture3d::GL_LINEAR_MIPMAP_LINEAR
            } else {
                gcl::glTexParameteri $::texture3d::GL_TEXTURE_2D $::texture3d::GL_TEXTURE_MIN_FILTER $::texture3d::GL_LINEAR
            }
            gcl::glTexParameteri $::texture3d::GL_TEXTURE_2D $::texture3d::GL_TEXTURE_MAG_FILTER $::texture3d::GL_LINEAR
        }

        # 4. Upload data
        # glPixelStorei(GL_UNPACK_ALIGNMENT, 1) to handle odd widths correctly
        # GL_UNPACK_ALIGNMENT is 0x0CF5
        gcl::glPixelStorei 0x0CF5 1

        gcl::glTexImage2D $::texture3d::GL_TEXTURE_2D 0 $format $w $h 0 $format $::texture3d::GL_UNSIGNED_BYTE $pixels

        if {$mipmap} {
            gcl::glGenerateMipmap $::texture3d::GL_TEXTURE_2D
        }
        
        # Free pixbuf (g_object_unref)
        gtk_ffi::call g_object_unref void pointer $pixbuf
        gcl::free $errPtr

        return $texID
    }
}
