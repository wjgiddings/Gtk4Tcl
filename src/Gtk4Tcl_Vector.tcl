# Gtk4Tcl_Vector.tcl - Vector graphics integration for Gtk4Tcl
# Provides utilities for generating SVG strings from various document formats using dvisvgm and graphviz.

namespace eval gcl {

    ##
    # @brief Generates raw SVG string data from a LaTeX math string.
    # @param math_string The LaTeX equation (without the \[ \] delimiters).
    # @return Raw SVG XML string data.
    #
    proc svg_fromLatex {math_string args} {
        # Currently ignores args like -fg -bg since SVG colors can be styled via CSS or canvas directly,
        # but could be extended to inject color into the tex file if needed.
        
        set hash_hex [format "%08x" [zlib crc32 $math_string]]
        set cache_dir [gcl::temp_dir gcl_svg_cache]
        if {![file exists $cache_dir]} {
            file mkdir $cache_dir
        }
        
        set cached_svg [file join $cache_dir "${hash_hex}.svg"]
        
        if {![file exists $cached_svg]} {
            # We need to compile
            set tex_file [file join $cache_dir "${hash_hex}.tex"]
            if {[catch {
                set fd [open $tex_file "w"]
                puts $fd "\\documentclass\[12pt\]{article}"
                puts $fd "\\usepackage{amsmath}"
                puts $fd "\\usepackage{amssymb}"
                puts $fd "\\pagestyle{empty}"
                puts $fd "\\begin{document}"
                puts $fd "\\\[ $math_string \\\]"
                puts $fd "\\end{document}"
                close $fd
            } err]} {
                error "Failed to write LaTeX source: $err"
            }
            
            # Run latex
            if {[catch {exec latex -interaction=nonstopmode -output-directory=$cache_dir $tex_file} err]} {
                # Ignore errors if DVI is generated anyway (common with latex)
            }
            
            set dvi_file [file join $cache_dir "${hash_hex}.dvi"]
            
            # Run dvisvgm with exact bounding box (-e) and converting fonts to paths (-n)
            catch {exec dvisvgm -n -e -o $cached_svg $dvi_file}
            if {![file exists $cached_svg]} {
                error "dvisvgm failed. Please ensure 'dvisvgm' is installed on your system."
            }
        }
        
        set fd [open $cached_svg "r"]
        set svg_data [read $fd]
        close $fd
        
        return $svg_data
    }

    ##
    # @brief Generates raw SVG string data from a PDF file using dvisvgm.
    # @param pdf_file Path to the input PDF file.
    # @param page Page number to extract (default 1).
    # @return Raw SVG XML string data.
    #
    proc svg_fromPdf {pdf_file {page 1}} {
        set hash_hex [format "%08x" [zlib crc32 "$pdf_file|$page"]]
        set cache_dir [gcl::temp_dir gcl_svg_cache]
        if {![file exists $cache_dir]} { file mkdir $cache_dir }
        
        set cached_svg [file join $cache_dir "${hash_hex}.svg"]
        
        if {![file exists $cached_svg]} {
            catch {exec dvisvgm --pdf -n -p $page -o $cached_svg [file normalize $pdf_file]}
            if {![file exists $cached_svg]} {
                error "dvisvgm PDF conversion failed. Please ensure 'dvisvgm' is installed with Ghostscript support."
            }
        }
        
        set fd [open $cached_svg "r"]
        set svg_data [read $fd]
        close $fd
        return $svg_data
    }

    ##
    # @brief Generates raw SVG string data from an EPS file using dvisvgm.
    # @param eps_file Path to the input EPS file.
    # @return Raw SVG XML string data.
    #
    proc svg_fromEps {eps_file} {
        set hash_hex [format "%08x" [zlib crc32 "$eps_file"]]
        set cache_dir [gcl::temp_dir gcl_svg_cache]
        if {![file exists $cache_dir]} { file mkdir $cache_dir }
        
        set cached_svg [file join $cache_dir "${hash_hex}.svg"]
        
        if {![file exists $cached_svg]} {
            catch {exec dvisvgm --eps -n -o $cached_svg [file normalize $eps_file]}
            if {![file exists $cached_svg]} {
                error "dvisvgm EPS conversion failed. Please ensure 'dvisvgm' is installed with Ghostscript support."
            }
        }
        
        set fd [open $cached_svg "r"]
        set svg_data [read $fd]
        close $fd
        return $svg_data
    }

    ##
    # @brief Generates raw SVG string data from a Graphviz DOT string.
    # @param dot_string The DOT format string.
    # @param engine Graphviz engine to use (dot, neato, fdp, etc. Default: dot).
    # @return Raw SVG XML string data.
    #
    proc svg_fromDot {dot_string {engine "dot"}} {
        # Graphviz supports SVG natively via -Tsvg
        if {[catch {
            set cmd [list exec $engine -Tsvg << $dot_string]
            set svg_data [eval $cmd]
        } err]} {
            error "Graphviz ($engine) SVG rendering failed: $err"
        }
        return $svg_data
    }

}
