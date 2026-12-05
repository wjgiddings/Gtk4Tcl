after 2000 {
    set w 800; set h 600
    set buf [gcl::malloc [expr {$w*$h*4}]]
    gtk_ffi::call glReadPixels void int 0 int 0 int $w int $h uint 0x1908 uint 0x1401 pointer $buf
    set bin [gtk_ffi::get_data $buf [expr {$w*$h*4}]]
    gcl::free $buf
    set fd [open /tmp/fb.txt w]
    puts $fd "$w $h"
    binary scan $bin c* bytes
    puts $fd $bytes
    close $fd
    exit
}
source redbook_06_load_texture.tcl
