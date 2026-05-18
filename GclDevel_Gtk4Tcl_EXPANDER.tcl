## #  <untitled>
#  
#  Copyright 2026 William J Giddings <wjgiddings@Beelink-Mini>
#  
#  This program is free software; you can redistribute it and/or modify
#  it under the terms of the GNU General Public License as published by
#  the Free Software Foundation; either version 2 of the License, or
#  (at your option) any later version.
#  
#  This program is distributed in the hope that it will be useful,
#  but WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#  GNU General Public License for more details.
#  
#  You should have received a copy of the GNU General Public License
#  along with this program; if not, write to the Free Software
#  Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
#  MA 02110-1301, USA.
#  
#  

# 01/06/2022

# !/bin/sh
# the next line restarts using tclsh \
exec tclsh "$0" "$@"

lappend auto_path [pwd]
package require Gtk4Tcl
# gcl::init is called by package load

namespace eval wdg {}
namespace eval pkg {
    # Project root is assumed to be the current directory
    set root [pwd]
    set home [file join $root src]
    set DATE [clock format [clock seconds] -format %d-%m-%y]
    set progress ""

    # Package metadata
    set PACKAGE_NAME Gtk4Tcl
    set VERSION 0.1
    set SUFFIX ""
    set NEWVERSION [clock format [clock seconds] -format %y.%m.%d]
    set DATE [clock format [clock seconds] -format %d-%m-%y]

    set TGZDIR ${PACKAGE_NAME}-${VERSION}${SUFFIX}
    set TGZFILE ${PACKAGE_NAME}-${VERSION}${SUFFIX}-${DATE}.tar.bz2
    set TGZBINARYFILE ${PACKAGE_NAME}-BINARY-${VERSION}${SUFFIX}-${DATE}.tar.bz2
    
    set TGZFILE_STABLE ${PACKAGE_NAME}-${NEWVERSION}-STABLE.tar.bz2
    set TGZBINARYFILE_STABLE ${PACKAGE_NAME}-${NEWVERSION}-STABLE-BINARY.tar.bz2
}

# --- Procs ---

proc pkg::prog {str} {
    append ::pkg::progress $str\n
    gcl::update
}

proc pkg::make { args } {
    puts "Building Gtk4Tcl..."
    cd $::pkg::root
    exec make &
}

proc pkg::clean { args } {
    puts "Cleaning Gtk4Tcl..."
    cd $::pkg::root
    exec make clean &
}

proc pkg::install { args } {
    puts "Installing Gtk4Tcl..."
	cd $::pkg::root
	exec echo karuna | sudo -S -k make reinstall &      
}

proc pkg::astyle { args } {
    puts "Formatting C code..."
    cd $::pkg::home
    exec astyle -A3 -p -o -T4 -n -r -S -K -P -F ./*.c &
}

proc pkg::gcldocs { args } {
    puts "Generating Docs..."
    cd $::pkg::root
    exec tclsh scripts/generate_docs.tcl &
}

proc pkg::viewgcldocs { args } {
    cd $::pkg::root
    exec yelp docs/index.html &
}

proc pkg::dashboard { args } {
    puts "Launching Dashboard Demo..."
    cd $::pkg::root
    if {[file exists Gtk4Tcl_Dashboard.tcl]} {
        exec tclsh Gtk4Tcl_Dashboard.tcl &
    }
}

proc pkg::viewdocs { args } {
    puts "Viewing GTK4 Developer Documentation..."
   	exec yelp ./devdocs/index.html &
}

proc pkg::doxygen { args } {
    cd $::pkg::root
    exec doxygen &
}

proc pkg::doxywizard { args } {
    cd $::pkg::root
    exec doxywizard Doxyfile &
}

proc pkg::geany { args } { exec geany & }
proc pkg::meld { args } { exec meld & }
proc pkg::devhelp { args } { exec devhelp & }
proc pkg::gtk4-demo { args } { exec gtk4-demo & }

proc pkg::archive { opt1 {opt2 ""} } {
    switch $opt1 {
        Sources { pkg::backup $opt2 }
        Binary  { pkg::binary $opt2 }
        UploadNB { puts "Uploading to Notebook (Placeholder)..." }
        UploadDist { puts "Uploading Distribution (Placeholder)..." }
    }
}

proc pkg::backup { opt } {
    puts [info level 0]
    cd $::pkg::root

    set win [gcl::window \
        -child [gcl::label -useMarkup 1 -variable ::pkg::progress] \
        -setSize 0.2 -title "Creating Backup"]
    
    gcl::update
    
    pkg::prog "<b>1) CREATING DIRECTORIES</b>"
    file delete -force $::pkg::TGZDIR 
    file mkdir $::pkg::TGZDIR
    file mkdir [file join $::pkg::TGZDIR demos]
    file mkdir [file join $::pkg::TGZDIR src]
    file mkdir [file join $::pkg::TGZDIR scripts]
    
    pkg::prog "2) ADDING CONTENTS"
    pkg::prog "\tREADME &amp; LICENCE"
    if {[file exists README.md]} { file copy README.md $::pkg::TGZDIR }
    if {[file exists license.terms]} { file copy license.terms $::pkg::TGZDIR }
    file copy Makefile $::pkg::TGZDIR
    file copy pkgIndex.tcl $::pkg::TGZDIR
    
    pkg::prog "\tSOURCE FILES"
    foreach f [glob -nocomplain src/*] { file copy $f [file join $::pkg::TGZDIR src] }
    
    pkg::prog "\tDEMONSTRATION FILES"
    foreach f [glob -nocomplain demos/*] { file copy $f [file join $::pkg::TGZDIR demos] }

    pkg::prog "\tSCRIPTS"
    foreach f [glob -nocomplain scripts/*] { file copy $f [file join $::pkg::TGZDIR scripts] }
    
    pkg::prog "3) CREATING ARCHIVE\n"
    set TS [clock format [clock seconds] -format %d-%m-%y_%H%M]
    set target "${::pkg::PACKAGE_NAME}-${::pkg::VERSION}${::pkg::SUFFIX}-${TS}.tar.bz2"
    
    if { $opt == "STABLE" } {
        pkg::prog "\tSTABLE"
        set target "${::pkg::PACKAGE_NAME}-${::pkg::NEWVERSION}-STABLE-${TS}.tar.bz2"
    }
    
    exec tar -cjf $target $::pkg::TGZDIR
    pkg::prog "<b>Done!</b>"
    file delete -force $::pkg::TGZDIR
    after 1000
    $win destroy
}

proc pkg::binary { opt } {
    puts [info level 0]
    cd $::pkg::root

    file delete -force $::pkg::TGZDIR 
    file mkdir $::pkg::TGZDIR
    
    puts "ADDING CONTENTS"
    if {[file exists README.md]} { file copy README.md $::pkg::TGZDIR }
    if {[file exists license.terms]} { file copy license.terms $::pkg::TGZDIR }
    file copy pkgIndex.tcl $::pkg::TGZDIR
    
    puts "\tBINARY AND SUPPORT SCRIPTS"
    file copy src/gtk4tcl.so $::pkg::TGZDIR
    file copy src/Gtk4Tcl.tcl $::pkg::TGZDIR
    
    puts "CREATING ARCHIVE"
    set target $::pkg::TGZBINARYFILE
    if { $opt == "STABLE" } {
        set target $::pkg::TGZBINARYFILE_STABLE
    }
    exec tar -cjf $target $::pkg::TGZDIR
    file delete -force $::pkg::TGZDIR 
    puts "Done"
}

proc wdg::expander {} {
    set scr [gcl::scrolledWindow]
    set container [gcl::box -orientation vertical]
    set alignment left

    # Build Group
    set box1 [gcl::box -orientation vertical]
    set exp1 [gcl::expander -label "Build" -child $box1 -expanded 1]
    foreach item {Make Install Clean Astyle Geany Meld} {
        $box1 add [gcl::button -text $item -onClicked "pkg::[string tolower $item]"]
    }

    # Documentation Group
    set box2 [gcl::box -orientation vertical]
    set exp2 [gcl::expander -label "Documentation" -child $box2 -expanded 1]
    foreach item {GclDocs ViewGclDocs Dashboard Devhelp Gtk4-demo ViewDocs Doxygen Doxywizard} {
        $box2 add [gcl::button -text $item -onClicked "pkg::[string tolower $item]"]
    }

    # Backup Group
    set box3 [gcl::box -orientation vertical]
    set exp3 [gcl::expander -label "Backup Sources" -child $box3]
    foreach item {Sources UploadNB} {
        $box3 add [gcl::button -text $item -onClicked "pkg::archive $item"]
    }

    # Distribution Group
    set box4 [gcl::box -orientation vertical]
    set exp4 [gcl::expander -label "Stable Distribution" -child $box4]
    foreach item {Sources Binary UploadDist} {
        $box4 add [gcl::button -text $item -onClicked "pkg::archive $item STABLE"]
    }

    $container add $exp1
    $container add $exp2
    $container add $exp3
    $container add $exp4
    
    $scr configure -child $container 
    return $scr
}

set win [gcl::window -child [wdg::expander] -width 250 -height 600 -title "Gtk4Tcl Develop" -onDelete { exit } ]
$win show
