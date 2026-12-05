# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

#REF: Gtk4Tcl_GL.tcl
# Modular OpenGL and 3D Math extension for Gtk4Tcl
# puts "LOADING GL MODULE FROM: [info script]"

namespace eval gcl {
    # --- Load OpenGL Libraries ---
    foreach lib {libepoxy.so.0 libGL.so.1 libGL.so} {
        if {![catch {gtk_ffi::dlopen $lib}]} { break }
    }

    # --- GL Constants ---
    namespace eval const {
        variable COLOR_BUFFER_BIT 0x00004000
        variable DEPTH_BUFFER_BIT 0x00000100
        variable STENCIL_BUFFER_BIT 0x00000400
        variable TRIANGLES 0x0004
        variable TRIANGLE_STRIP 0x0005
        variable TRIANGLE_FAN 0x0006
        variable QUADS 0x0007
        variable QUAD_STRIP 0x0008
        variable DEPTH_TEST 0x0B71
        variable LIGHTING 0x0B50
        variable LIGHT0 0x4000
        variable POSITION 0x1203
        variable DIFFUSE 0x1201
        variable SPECULAR 0x1202
        variable SHININESS 0x1203
        variable SMOOTH 0x1D01
        variable FLAT 0x1D00
        variable PROJECTION 0x1701
        variable MODELVIEW 0x1700
        variable FRONT 0x0404
        variable AMBIENT_AND_DIFFUSE 0x1602
        variable NORMALIZE 0x0BA1
        variable CULL_FACE 0x0B44
        variable VERTEX_SHADER 0x8B31
        variable FRAGMENT_SHADER 0x8B30
        variable ARRAY_BUFFER 0x8892
        variable ELEMENT_ARRAY_BUFFER 0x8893
        variable STATIC_DRAW 0x88E4
        variable FLOAT 0x1406
        variable UNSIGNED_SHORT 0x1403
        variable COMPILE_STATUS 0x8B81
        variable LINK_STATUS 0x8B82
        variable TEXTURE_2D 0x0DE1
        variable TEXTURE_WRAP_S 0x2802
        variable TEXTURE_WRAP_T 0x2803
        variable TEXTURE_MIN_FILTER 0x2801
        variable TEXTURE_MAG_FILTER 0x2800
        variable REPEAT 0x2901
        variable NEAREST 0x2600
        variable LINEAR 0x2601
        variable RGBA 0x1908
        variable UNSIGNED_BYTE 0x1401
        variable BLEND 0x0BE2
        variable SRC_ALPHA 0x0302
        variable ONE_MINUS_SRC_ALPHA 0x0303
    }
    
    # Export GL constants to global namespace
    gcl::export_constants GL_

    # --- OpenGL Helpers ---
    proc glClearColor {r g b a} { gtk_ffi::call glClearColor void float $r float $g float $b float $a }
    proc glClear {mask} { gtk_ffi::call glClear void uint $mask }
    proc glFlush {} { gtk_ffi::call glFlush void }
    
    # Modern GL (Shaders)
    proc glCreateShader {type} { return [gtk_ffi::call glCreateShader uint uint $type] }
    proc glShaderSource {shader source} {
        set sptr [gtk_ffi::call g_strdup pointer string $source]
        set ptrptr [gcl::malloc 8]
        gtk_ffi::memset $ptrptr 0 pointer $sptr
        gtk_ffi::call glShaderSource void uint $shader int 1 pointer $ptrptr pointer 0
        gtk_ffi::call g_free void pointer $sptr
        gcl::free $ptrptr
    }
    proc glCompileShader {shader} { gtk_ffi::call glCompileShader void uint $shader }
    proc glGetShaderInfoLog {shader maxLength lengthPtr infoLogPtr} { gtk_ffi::call glGetShaderInfoLog void uint $shader int $maxLength pointer $lengthPtr pointer $infoLogPtr }
    proc glGetProgramInfoLog {program maxLength lengthPtr infoLogPtr} { gtk_ffi::call glGetProgramInfoLog void uint $program int $maxLength pointer $lengthPtr pointer $infoLogPtr }
    proc glGetShaderiv {shader prop ptr} { gtk_ffi::call glGetShaderiv void uint $shader uint $prop pointer $ptr }
    proc glGetProgramiv {program prop ptr} { gtk_ffi::call glGetProgramiv void uint $program uint $prop pointer $ptr }
    proc glCreateProgram {} { return [gtk_ffi::call glCreateProgram uint] }
    proc glAttachShader {program shader} { gtk_ffi::call glAttachShader void uint $program uint $shader }
    proc glLinkProgram {program} { gtk_ffi::call glLinkProgram void uint $program }
    proc glUseProgram {program} { gtk_ffi::call glUseProgram void uint $program }
    
    # Buffers
    proc glGenBuffers {n ptr} { gtk_ffi::call glGenBuffers void int $n pointer $ptr }
    proc glBindBuffer {target buffer} { gtk_ffi::call glBindBuffer void uint $target uint $buffer }
    proc glBufferData {target size data usage} { gtk_ffi::call glBufferData void uint $target long $size pointer $data uint $usage }
    
    # Vertex Attributes
    proc glEnableVertexAttribArray {index} { gtk_ffi::call glEnableVertexAttribArray void uint $index }
    proc glVertexAttribPointer {index size type normalized stride pointer} { gtk_ffi::call glVertexAttribPointer void uint $index int $size uint $type bool $normalized int $stride pointer $pointer }
    proc glGetAttribLocation {program name} { return [gtk_ffi::call glGetAttribLocation int uint $program string $name] }
    
    # Drawing
    proc glDrawArrays {mode first count} { gtk_ffi::call glDrawArrays void uint $mode int $first int $count }
    proc glDrawElements {mode count type indices} { gtk_ffi::call glDrawElements void uint $mode int $count uint $type pointer $indices }
    
    # Uniforms
    proc glGetUniformLocation {program name} { return [gtk_ffi::call glGetUniformLocation int uint $program string $name] }
    proc glUniform1f {loc v0} { gtk_ffi::call glUniform1f void int $loc float $v0 }
    proc glUniform2f {loc v0 v1} { gtk_ffi::call glUniform2f void int $loc float $v0 float $v1 }
    proc glUniform3f {loc v0 v1 v2} { gtk_ffi::call glUniform3f void int $loc float $v0 float $v1 float $v2 }
    proc glUniform4f {loc v0 v1 v2 v3} { gtk_ffi::call glUniform4f void int $loc float $v0 float $v1 float $v2 float $v3 }
    proc glUniform1i {loc v0} { gtk_ffi::call glUniform1i void int $loc int $v0 }
    proc glUniform2i {loc v0 v1} { gtk_ffi::call glUniform2i void int $loc int $v0 int $v1 }
    proc glUniform3i {loc v0 v1 v2} { gtk_ffi::call glUniform3i void int $loc int $v0 int $v1 int $v2 }
    proc glUniform4i {loc v0 v1 v2 v3} { gtk_ffi::call glUniform4i void int $loc int $v0 int $v1 int $v2 int $v3 }
    
    # States & Capability
    proc glEnable {cap} { gtk_ffi::call glEnable void uint $cap }
    proc glDisable {cap} { gtk_ffi::call glDisable void uint $cap }
    proc glBlendFunc {sfactor dfactor} { gtk_ffi::call glBlendFunc void uint $sfactor uint $dfactor }
    proc glGetString {name} {
        set ptr [gtk_ffi::call glGetString pointer uint $name]
        if {$ptr != 0} { return [gtk_ffi::call g_strdup string pointer $ptr] }
        return ""
    }
    proc glGetError {} { return [gtk_ffi::call glGetError uint] }
    proc glGetIntegerv {pname params} { gtk_ffi::call glGetIntegerv void uint $pname pointer $params }
    proc glDepthFunc {func} { gtk_ffi::call glDepthFunc void uint $func }
    proc glCullFace {mode} { gtk_ffi::call glCullFace void uint $mode }
    proc glPolygonMode {face mode} { gtk_ffi::call glPolygonMode void uint $face uint $mode }
    proc glLineWidth {width} { gtk_ffi::call glLineWidth void float $width }

    # VAOs
    proc glGenVertexArrays {n ptr} { gtk_ffi::call glGenVertexArrays void int $n pointer $ptr }
    proc glBindVertexArray {vao} { gtk_ffi::call glBindVertexArray void uint $vao }
    proc glDeleteVertexArrays {n ptr} { gtk_ffi::call glDeleteVertexArrays void int $n pointer $ptr }

    # Textures
    proc glActiveTexture {texture} { gtk_ffi::call glActiveTexture void uint $texture }
    proc glGenTextures {n ptr} { gtk_ffi::call glGenTextures void int $n pointer $ptr }
    proc glBindTexture {target texture} { gtk_ffi::call glBindTexture void uint $target uint $texture }
    proc glTexParameteri {target pname param} { gtk_ffi::call glTexParameteri void uint $target uint $pname int $param }
    proc glTexImage2D {target level internalformat width height border format type data} { gtk_ffi::call glTexImage2D void uint $target int $level int $internalformat int $width int $height int $border uint $format uint $type pointer $data }
    proc glTexSubImage2D {target level xoffset yoffset width height format type data} { gtk_ffi::call glTexSubImage2D void uint $target int $level int $xoffset int $yoffset int $width int $height uint $format uint $type pointer $data }
    proc glCopyTexImage2D {target level internalformat x y width height border} { gtk_ffi::call glCopyTexImage2D void uint $target int $level uint $internalformat int $x int $y int $width int $height int $border }
    
    # Framebuffers & Renderbuffers
    proc glGenFramebuffers {n buffers} { gtk_ffi::call glGenFramebuffers void int $n pointer $buffers }
    proc glBindFramebuffer {target framebuffer} { gtk_ffi::call glBindFramebuffer void uint $target uint $framebuffer }
    proc glDeleteFramebuffers {n buffers} { gtk_ffi::call glDeleteFramebuffers void int $n pointer $buffers }
    proc glGenRenderbuffers {n buffers} { gtk_ffi::call glGenRenderbuffers void int $n pointer $buffers }
    proc glBindRenderbuffer {target renderbuffer} { gtk_ffi::call glBindRenderbuffer void uint $target uint $renderbuffer }
    proc glDeleteRenderbuffers {n buffers} { gtk_ffi::call glDeleteRenderbuffers void int $n pointer $buffers }
    proc glRenderbufferStorageMultisample {target samples internalformat width height} { gtk_ffi::call glRenderbufferStorageMultisample void uint $target int $samples uint $internalformat int $width int $height }
    proc glFramebufferRenderbuffer {target attachment renderbuffertarget renderbuffer} { gtk_ffi::call glFramebufferRenderbuffer void uint $target uint $attachment uint $renderbuffertarget uint $renderbuffer }
    proc glBlitFramebuffer {srcX0 srcY0 srcX1 srcY1 dstX0 dstY0 dstX1 dstY1 mask filter} { gtk_ffi::call glBlitFramebuffer void int $srcX0 int $srcY0 int $srcX1 int $srcY1 int $dstX0 int $dstY0 int $dstX1 int $dstY1 uint $mask uint $filter }
    proc glCheckFramebufferStatus {target} { return [gtk_ffi::call glCheckFramebufferStatus uint uint $target] }
    
    proc glGenerateMipmap {target} { gtk_ffi::call glGenerateMipmap void uint $target }
    proc glPixelStorei {pname param} { gtk_ffi::call glPixelStorei void uint $pname int $param }

    # Blending
    proc glBlendFunc {sfactor dfactor} { gtk_ffi::call glBlendFunc void uint $sfactor uint $dfactor }

    # Clean up
    proc glDeleteBuffers {n ptr} { gtk_ffi::call glDeleteBuffers void int $n pointer $ptr }
    proc glDeleteProgram {program} { gtk_ffi::call glDeleteProgram void uint $program }
    proc glDeleteShader {shader} { gtk_ffi::call glDeleteShader void uint $shader }
    
    # Transformation (Legacy but useful for reference)
    proc glPushMatrix {} { gtk_ffi::call glPushMatrix void }
    proc glPopMatrix {} { gtk_ffi::call glPopMatrix void }
    proc glRotatef {a x y z} { gtk_ffi::call glRotatef void float $a float $x float $y float $z }
    proc glTranslatef {x y z} { gtk_ffi::call glTranslatef void float $x float $y float $z }
    proc glScalef {x y z} { gtk_ffi::call glScalef void float $x float $y float $z }
    
    # Primitives (Legacy)
    proc glBegin {mode} { gtk_ffi::call glBegin void uint $mode }
    proc glEnd {} { gtk_ffi::call glEnd void }
    proc glVertex3f {x y z} { gtk_ffi::call glVertex3f void float $x float $y float $z }
    proc glNormal3f {x y z} { gtk_ffi::call glNormal3f void float $x float $y float $z }
    proc glColor3f {r g b} { gtk_ffi::call glColor3f void float $r float $g float $b }

    # Lighting & Materials
    proc glShadeModel {mode} { gtk_ffi::call glShadeModel void uint $mode }
    proc glLightfv {light prop valPtr} { gtk_ffi::call glLightfv void uint $light uint $prop pointer $valPtr }
    proc glMaterialfv {face prop valPtr} { gtk_ffi::call glMaterialfv void uint $face uint $prop pointer $valPtr }

    # Legacy Matrix management
    proc glMatrixMode {mode} { gtk_ffi::call glMatrixMode void uint $mode }
    proc glLoadIdentity {} { gtk_ffi::call glLoadIdentity void }
    proc glFrustum {l r b t n f} { gtk_ffi::call glFrustum void double $l double $r double $b double $t double $n double $f }

    # Legacy/Misc
    proc glViewport {x y w h} { gtk_ffi::call glViewport void int $x int $y int $w int $h }

    # --- 3D Math Helpers (Matrix 4x4) ---
    namespace eval math {
        proc identity {} { return {1.0 0.0 0.0 0.0  0.0 1.0 0.0 0.0  0.0 0.0 1.0 0.0  0.0 0.0 0.0 1.0} }
        proc translate {m x y z} {
            set t [identity]
            lset t 12 $x; lset t 13 $y; lset t 14 $z
            return [multiply $m $t]
        }
        proc scale {m x y z} {
            set s [identity]
            lset s 0 $x; lset s 5 $y; lset s 10 $z
            return [multiply $m $s]
        }
        proc rotate {m angle x y z} {
            set s [expr {sin($angle * 0.01745329)}]
            set c [expr {cos($angle * 0.01745329)}]
            set n [expr {sqrt($x*$x + $y*$y + $z*$z)}]
            if {$n == 0} { return $m }
            set x [expr {$x/$n}]; set y [expr {$y/$n}]; set z [expr {$z/$n}]
            set ic [expr {1.0 - $c}]
            set r [list \
                [expr {$c + $x*$x*$ic}] [expr {$y*$x*$ic + $z*$s}] [expr {$z*$x*$ic - $y*$s}] 0.0 \
                [expr {$x*$y*$ic - $z*$s}] [expr {$c + $y*$y*$ic}] [expr {$z*$y*$ic + $x*$s}] 0.0 \
                [expr {$x*$z*$ic + $y*$s}] [expr {$y*$z*$ic - $x*$s}] [expr {$c + $z*$z*$ic}] 0.0 \
                0.0 0.0 0.0 1.0 \
            ]
            return [multiply $m $r]
        }
        proc perspective {fovy aspect near far} {
            set f [expr {1.0 / tan($fovy * 0.0087266)}]
            set nf [expr {1.0 / ($near - $far)}]
            return [list \
                [expr {$f / $aspect}] 0.0 0.0 0.0 \
                0.0 $f 0.0 0.0 \
                0.0 0.0 [expr {($far + $near) * $nf}] -1.0 \
                0.0 0.0 [expr {(2.0 * $far * $near) * $nf}] 0.0 \
            ]
        }
        proc multiply {a b} {
            set res {0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0 0.0}
            for {set i 0} {$i < 4} {incr i} {
                for {set j 0} {$j < 4} {incr j} {
                    set sum 0.0
                    for {set k 0} {$k < 4} {incr k} {
                        set va [lindex $a [expr {$k*4 + $j}]]
                        set vb [lindex $b [expr {$i*4 + $k}]]
                        set sum [expr {$sum + $va * $vb}]
                    }
                    lset res [expr {$i*4 + $j}] $sum
                }
            }
            return $res
        }
        proc ortho {left right bottom top near far} {
            set rl [expr {$right - $left}]; set tb [expr {$top - $bottom}]; set fn [expr {$far - $near}]
            return [list \
                [expr {2.0 / $rl}] 0.0 0.0 0.0 \
                0.0 [expr {2.0 / $tb}] 0.0 0.0 \
                0.0 0.0 [expr {-2.0 / $fn}] 0.0 \
                [expr {-($right + $left) / $rl}] [expr {-($top + $bottom) / $tb}] [expr {-($far + $near) / $fn}] 1.0 \
            ]
        }
        proc lookAt {eye center up} {
            set eyeX [lindex $eye 0]; set eyeY [lindex $eye 1]; set eyeZ [lindex $eye 2]
            set centerX [lindex $center 0]; set centerY [lindex $center 1]; set centerZ [lindex $center 2]
            set upX [lindex $up 0]; set upY [lindex $up 1]; set upZ [lindex $up 2]
            set fx [expr {$centerX - $eyeX}]; set fy [expr {$centerY - $eyeY}]; set fz [expr {$centerZ - $eyeZ}]
            set rlen [expr {sqrt($fx*$fx + $fy*$fy + $fz*$fz)}]
            set fx [expr {$fx/$rlen}]; set fy [expr {$fy/$rlen}]; set fz [expr {$fz/$rlen}]
            set sx [expr {$fy*$upZ - $fz*$upY}]; set sy [expr {$fz*$upX - $fx*$upZ}]; set sz [expr {$fx*$upY - $fy*$upX}]
            set rlen [expr {sqrt($sx*$sx + $sy*$sy + $sz*$sz)}]
            set sx [expr {$sx/$rlen}]; set sy [expr {$sy/$rlen}]; set sz [expr {$sz/$rlen}]
            set ux [expr {$sy*$fz - $sz*$fy}]; set uy [expr {$sz*$fx - $sx*$fz}]; set uz [expr {$sx*$fy - $sy*$fx}]
            return [list \
                $sx $ux [expr {-$fx}] 0.0 \
                $sy $uy [expr {-$fy}] 0.0 \
                $sz $uz [expr {-$fz}] 0.0 \
                [expr {-($sx*$eyeX + $sy*$eyeY + $sz*$eyeZ)}] [expr {-($ux*$eyeX + $uy*$eyeY + $uz*$eyeZ)}] [expr {$fx*$eyeX + $fy*$eyeY + $fz*$eyeZ}] 1.0 \
            ]
        }
        proc inverseTranspose {m} {
            set a00 [lindex $m 0]; set a01 [lindex $m 1]; set a02 [lindex $m 2]
            set a10 [lindex $m 4]; set a11 [lindex $m 5]; set a12 [lindex $m 6]
            set a20 [lindex $m 8]; set a21 [lindex $m 9]; set a22 [lindex $m 10]
            set b01 [expr {$a22*$a11 - $a12*$a21}]; set b11 [expr {-$a22*$a10 + $a12*$a20}]; set b21 [expr {$a21*$a10 - $a11*$a20}]
            set det [expr {$a00*$b01 + $a01*$b11 + $a02*$b21}]
            if {$det == 0} { return {1 0 0  0 1 0  0 0 1} }
            set idet [expr {1.0 / $det}]
            return [list \
                [expr {$b01*$idet}] [expr {$b11*$idet}] [expr {$b21*$idet}] \
                [expr {(-$a22*$a01 + $a02*$a21)*$idet}] [expr {($a22*$a00 - $a02*$a20)*$idet}] [expr {(-$a21*$a00 + $a01*$a20)*$idet}] \
                [expr {($a12*$a01 - $a02*$a11)*$idet}] [expr {(-$a12*$a00 + $a02*$a10)*$idet}] [expr {($a11*$a00 - $a01*$a10)*$idet}] \
            ]
        }
        proc normalMatrix {m} { return [inverseTranspose $m] }
    }
    # --- Fast C-Array Memory Bridge ---
    namespace eval carray {
        proc float {list} {
            set bin [binary format f* $list]
            set ptr [gtk_ffi::malloc [string length $bin]]
            gtk_ffi::put_data $ptr $bin
            return $ptr
        }
        proc int {list} {
            set bin [binary format i* $list]
            set ptr [gtk_ffi::malloc [string length $bin]]
            gtk_ffi::put_data $ptr $bin
            return $ptr
        }
        proc short {list} {
            set bin [binary format s* $list]
            set ptr [gtk_ffi::malloc [string length $bin]]
            gtk_ffi::put_data $ptr $bin
            return $ptr
        }
        proc free {ptr} {
            gtk_ffi::free $ptr
        }
    }

    # Uniform upload helpers
    proc glUniformMatrix4fv {loc count transpose matList} {
        set ptr [gcl::carray::float $matList]
        gtk_ffi::call glUniformMatrix4fv void int $loc int $count bool $transpose pointer $ptr
        gcl::carray::free $ptr
    }
    proc glUniformMatrix3fv {loc count transpose matList} {
        set ptr [gcl::carray::float $matList]
        gtk_ffi::call glUniformMatrix3fv void int $loc int $count bool $transpose pointer $ptr
        gcl::carray::free $ptr
    }

    # --- GL Widget Constructor ---
    proc glArea {args} { 
        set ptr [gtk_ffi::call gtk_gl_area_new pointer]
        set cmd [gcl::new_id gla]
        gcl::create_widget_command $cmd $ptr glArea
        $cmd configure {*}$args
        return $cmd 
    }
}
