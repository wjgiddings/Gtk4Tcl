#!/usr/bin/tclsh
# Gtk4Tcl Demo: text (LaTeX Rendering)

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# Helper to suggest installation command based on available package manager
proc get_latex_install_cmd {} {
    if {![catch {exec which apt-get}]} {
        return "sudo apt-get install texlive-latex-base dvipng"
    } elseif {![catch {exec which dnf}]} {
        return "sudo dnf install texlive-scheme-basic dvipng"
    } elseif {![catch {exec which pacman}]} {
        return "sudo pacman -S texlive-core dvipng"
    } elseif {![catch {exec which zypper}]} {
        return "sudo zypper install texlive-latex dvipng"
    } elseif {![catch {exec which brew}]} {
        return "brew install basictex dvipng"
    } else {
        return "Install 'texlive-latex-base' and 'dvipng' using your package manager."
    }
}

set win [gcl::window -title "LaTeX Rendering Demo" -width 600 -height 400]
set box [gcl::box -orientation vertical -spacing 10 -style "box { padding: 10px; }"]
$win add $box

# InfoBar for missing LaTeX dependencies
set alert [gcl::infoBar -messageType 3 -showCloseButton 1]
set alert_box [gcl::box -orientation vertical -spacing 5]

set label [gcl::label -text "<b>Warning:</b> LaTeX is required to render equations as images. Falling back to raw text rendering.\nRun the following command in your terminal to install the dependencies:" -useMarkup 1]
$alert_box add $label

set install_cmd [get_latex_install_cmd]
set cmd_entry [gcl::entry -text $install_cmd -editable 0]
$alert_box add $cmd_entry

$alert child $alert_box
$box add $alert
$alert hide

# Main TextView for LaTeX
set view [gcl::text -style "text { padding: 15px; font-size: 14pt; }"]
set scrolled [gcl::scrolledWindow -child $view -hexpand 1 -vexpand 1]
$box add $scrolled

$view insert "insert" "Welcome to the Gtk4Tcl LaTeX Rendering Demo!\n\n"

$view insert "insert" "Einstein's mass-energy equivalence:\n"
if {[catch {$view insertLatex "E = mc^2" "insert" -fg "#e06c75"} err options]} {
    puts "DEBUG 1: $err"
    if {[dict get $options -errorcode] eq "MISSING_LATEX"} {
        $alert show
    }
}
$view insert "insert" "\n\n"

$view insert "insert" "The Pythagorean theorem:\n"
if {[catch {$view insertLatex "a^2 + b^2 = c^2" "insert" -fg "#61afef"} err options]} {
    puts "DEBUG 2: $err"
    if {[dict get $options -errorcode] eq "MISSING_LATEX"} {
        $alert show
    }
}
$view insert "insert" "\n\n"

$view insert "insert" "A more complex integral (using default text color):\n"
if {[catch {$view insertLatex "\\int_{a}^{b} x^2 \\,dx = \\frac{b^3}{3} - \\frac{a^3}{3}" "insert"} err options]} {
    if {[dict get $options -errorcode] eq "MISSING_LATEX"} {
        $alert show
    }
}

$view insert "insert" "\n"

$view insert "insert" "Proppian Formula:\n"
if {[catch {$view insertLatex "\\alpha\\;a\\;A\\;H\\;I\\;K\\;W" "insert" -fg "#ffffff"} err options]} {
    # It's a good idea to print the error so you can see if LaTeX fails to compile it!
    puts "DEBUG 4: $err" 
    if {[dict get $options -errorcode] eq "MISSING_LATEX"} {
        $alert show
    }
}


$view insert "insert" "\n"

$win show
gcl::mainLoop
