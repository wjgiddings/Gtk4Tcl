#!/usr/bin/env tclsh
# assistant_demo.tcl
# Gtk4Tcl port of the CONZE project-creation assistant.
# Demonstrates gcl::assistant as a drop-in replacement for gnocl::assistant.
#
# Original: /home/wjgiddings/CONZE/assistant_documented.tcl (Gnocl 2.24)
# Ported to: Gtk4Tcl gcl::assistant
#
# Key API changes from Gnocl:
#   gnocl::assistant    -> gcl::assistant
#   %/bug.png           -> bug.png        (no percent-path prefix)
#   %?$pb($n)           -> $pb($n)        (no percent-ref prefix)
#   gnocl::setStyle ... -> (removed)
#   gnocl::pixBuf new   -> gcl::image     (sidebar images via labels)


# --- Development: prefer the source tree over the installed package ---
set _demo_dir  [file dirname [file normalize [info script]]]
set _src_root  [file normalize [file join $_demo_dir ../..]]
if {[file exists [file join $_src_root pkgIndex.tcl]]} {
    set ::auto_path [linsert $::auto_path 0 $_src_root]
}
unset _demo_dir _src_root

package require Gtk4Tcl


# -------------------------------------------------------------------
# createSideBarImages
# Renders per-page sidebar images with all step labels on a dark
# background and the current page highlighted.
# In Gtk4Tcl we build a dict of gcl::image commands keyed by page index.
# The actual pixel rendering is handled by the CSS-styled label fallback
# inside gcl::assistant, but the caller still supplies -sidebarImage for
# compat.  Here we return an array of gcl::label commands styled via CSS.
# -------------------------------------------------------------------
proc createSideBarImages {captions args} {
    array set titles $captions

    set highlightColor yellow
    set baseColor      grey
    set prefix         pb

    foreach {o v} $args { set [string trim $o -] $v }

    global $prefix

    foreach item [array names titles] {
        # Create a styled label for each page slot
        set lbl [gcl::label -text $titles($item) -xalign 0.0]
        set ${prefix}($item) $lbl
    }
}

# -------------------------------------------------------------------
# Page headings: {index type title ...}
# -------------------------------------------------------------------
set pageHeadings {
    0  intro   "Create New Conze Project"
    1  content "Project Location, Name and Source Files"
    2  content "Additional Resources and Storage"
    3  content "Metadata"
    4  content "References"
    5  confirm "Create Project — Your choices are:"
    6  summary "Complete"
}

# Sidebar step labels
set titles {
    0 "Welcome"
    1 "Project"
    2 "Storage"
    3 "Metadata"
    4 "References"
    5 "Confirm"
    6 "Summary"
}

# Page content creator procs (called when building the assistant)
set creators {
    0  intro
    1  content_sourceFile
    2  content_directories
    3  content_metadata
    4  content_references
    5  confirm
    6  summary
}

# Project state
array set prj {
    dir  ""
    sfd  ""
    pn   ""
    slf  ""
    tlf  ""
    ref  ""
}
set prj(dir) [file join $::env(HOME) Documents]
set prj(sfd) ""
set prj(pn)  "DemoProject"

# -------------------------------------------------------------------
# Build sidebar image commands (styled labels)
# -------------------------------------------------------------------
createSideBarImages $titles -prefix pb

# -------------------------------------------------------------------
# Page content procs (unchanged from original)
# -------------------------------------------------------------------

proc intro {{intro ""}} {
    set intro {
<b>Welcome!</b>

This assistant will help you create a new Conze translation project.

Some default settings are obtained from the current user account but
you will be required to provide some additional basic information.

No attempt will be made to overwrite an existing project.

You will be asked to confirm project creation.

If in doubt, <b>Cancel</b> the assistant at any point.
    }
    return [gcl::label -useMarkup 1 -xalign 0.0 -wrap 1 \
        -maxWidthChars 50 -text $intro]
}

proc content_directories {} {
    set container [gcl::box -orientation horizontal -spacing 12]

    set box1 [gcl::box -orientation vertical -spacing 4]
    $box1 add [gcl::label -text "── Basic ──────────" -xalign 0.0]
    $box1 add [gcl::checkButton -text "Backup"      -variable dir(bac) -value 1]
    $box1 add [gcl::checkButton -text "Export"      -variable dir(exp) -value 1]
    $box1 add [gcl::checkButton -text "Source"      -variable dir(src) -value 1]
    $box1 add [gcl::checkButton -text "Translation" -variable dir(trs) -value 1]
    $box1 add [gcl::checkButton -text "Scribble"    -variable dir(scr) -value 1]
    $box1 add [gcl::checkButton -text "Concordance" -variable dir(conc) -value 1]

    set box2 [gcl::box -orientation vertical -spacing 4]
    $box2 add [gcl::label -text "── Extended ──────────" -xalign 0.0]
    $box2 add [gcl::checkButton -text "Essay"         -variable dir(ess) -value 1]
    $box2 add [gcl::checkButton -text "References"    -variable dir(ref) -value 1]
    $box2 add [gcl::checkButton -text "Versions"      -variable dir(ver) -value 1]
    $box2 add [gcl::checkButton -text "Bibliography"  -variable dir(bib) -value 1]
    $box2 add [gcl::checkButton -text "Abbreviations" -variable dir(abr) -value 1]
    $box2 add [gcl::checkButton -text "Glossary"      -variable dir(gls) -value 1]

    $container add $box1 -expand 1 -fill 1
    $container add $box2 -expand 1 -fill 1
    return $container
}

proc content_sourceFile {} {
    set container [gcl::box -orientation vertical -spacing 8]
    set tab       [gcl::grid]

    # Home directory
    set lab1 [gcl::label -text "Home Directory" -xalign 1.0]
    set ent1 [gcl::entry -variable ::prj(dir)]

    # Project name
    set lab2 [gcl::label -text "Project Name" -xalign 1.0]
    set ent2 [gcl::entry -variable ::prj(pn)]

    # Source files list
    set lab3 [gcl::label -text "Source File(s)" -xalign 1.0]
    set ::srcs [gcl::label -text "(no files selected)" -xalign 0.0 -wrap 1]

    set vbox [gcl::box -orientation vertical -spacing 4]
    set addBtn [gcl::button -text "Add" -onClicked {
        set res [gcl::fileDialog -action open -title "Choose Source File"]
        if {$res ne ""} {
            append ::prj(slf) "[file tail $res]\n"
            $::srcs configure -text $::prj(slf)
        }
    }]
    set rmBtn [gcl::button -text "Clear" -onClicked {
        set ::prj(slf) ""
        $::srcs configure -text "(no files selected)"
    }]
    $vbox add $addBtn
    $vbox add $rmBtn

    $tab add $lab1   -column 0 -row 0
    $tab add $ent1   -column 1 -row 0
    $tab add $lab2   -column 0 -row 1
    $tab add $ent2   -column 1 -row 1
    $tab add $lab3   -column 0 -row 2
    $tab add $::srcs -column 1 -row 2
    $tab add $vbox   -column 2 -row 2

    $container add $tab -expand 1 -fill 1
    return $container
}

proc content_metadata {} {
    set container [gcl::box -orientation vertical -spacing 4]
    set ::meta [gcl::text -vexpand 1 -hexpand 1]
    $container add $::meta -expand 1 -fill 1
    return $container
}

proc content_references {} {
    set container [gcl::box -orientation vertical -spacing 4]
    set ::refs [gcl::label -text "(no references)" -xalign 0.0 -wrap 1]

    set hbox [gcl::box -orientation horizontal -spacing 4]
    set addBtn [gcl::button -text "Add" -onClicked {
        set res [gcl::fileDialog -action open -title "Choose Reference File"]
        if {$res ne ""} {
            lappend ::prj(ref) $res
            $::refs configure -text [join $::prj(ref) "\n"]
        }
    }]
    set rmBtn [gcl::button -text "Clear" -onClicked {
        set ::prj(ref) {}
        $::refs configure -text "(no references)"
    }]
    $hbox add $addBtn
    $hbox add $rmBtn

    $container add $::refs -expand 1 -fill 1
    $container add $hbox   -expand 0 -fill {1 0}
    return $container
}

proc confirm {} {
    set ::res ""
    return [gcl::scrolledWindow -child \
        [gcl::label -useMarkup 1 -variable ::res -wrap 1 -xalign 0.0]]
}

proc summary {} {
    set ::res2 ""
    return [gcl::label -useMarkup 1 -variable ::res2 -xalign 0.5 -wrap 1]
}

# -------------------------------------------------------------------
# _prepPage procs: called by onPrepare before each page is shown.
# These are identical in structure to the original.
# -------------------------------------------------------------------

proc _prepPage0 {wid} {
    $wid page configure 0 -complete 1
}

proc _prepPage1 {wid} {
    $wid page configure 1 -complete 1
}

proc _prepPage2 {wid} {
    $wid page configure 2 -complete 1
}

proc _prepPage3 {wid} {
    $wid page configure 3 -complete 1
}

proc _prepPage4 {wid} {
    puts "Metadata content: [$::meta get]"
    $wid page configure 4 -complete 1
}

proc _prepPage5 {wid} {
    global prj res
    set res ""
    append res "<b>Project Directory:</b>\n\t$prj(dir)\n"
    append res "\n<b>Project Name:</b>\n\t$prj(pn)\n"
    append res "\n<b>Source Files:</b>\n\t$prj(slf)\n"
    append res "\n<b>References:</b>\n"
    foreach item $prj(ref) { append res "\t$item\n" }

    set path "$::prj(dir)/$::prj(pn)"
    if {[file exists $path]} {
        gcl::dialog \
            -title "Project Exists" \
            -text  "Project <b>$path</b> already exists.\n\nRestart to give an alternative name or Cancel to quit." \
            -buttons { Restart 1  Cancel 2 } \
            -onResponse { doExecuteResponse $wid %r }
    }

    $wid page configure 5 -complete 1
}

proc _prepPage6 {wid} {
    global res2
    execute
    set res2 "<big><b>Congratulations!</b></big>\n\nProject created successfully."
    $wid page configure 6 -complete 1
}

# -------------------------------------------------------------------
# doExecuteResponse — called from dialog in _prepPage5
# -------------------------------------------------------------------
proc doExecuteResponse {wid val} {
    switch $val {
        1 { $wid page set 1 }
        2 { exit }
    }
}

# -------------------------------------------------------------------
# execute — performs the actual project creation
# -------------------------------------------------------------------
proc execute {} {
    global prj dir
    set path "$prj(dir)/$prj(pn)"
    if {$prj(pn) eq ""} { return }

    catch { file mkdir $path }

    foreach flag {bac exp src trs scr conc ess ref ver bib abr gls} {
        if {[info exists dir($flag)] && $dir($flag)} {
            set subdir [dict get {
                bac .bak  exp export  src source  trs translation
                scr scribble  conc concordance  ess essay  ref references
                ver versions  bib bibliography  abr abbreviations  gls glossary
            } $flag]
            catch { file mkdir "$path/$subdir" }
        }
    }

    catch {
        set fp [open "$path/readme.txt" w]
        if {[info commands $::meta] ne ""} {
            puts $fp [$::meta get]
        }
        close $fp
    }
    puts "Project created: $path"
    catch { exec notify-send "Project Created" "The project files have been successfully created at:\n$path" --icon=dialog-information }
}

# -------------------------------------------------------------------
# Build and show the assistant
# -------------------------------------------------------------------
proc assistant {} {
    set ::wid [gcl::assistant \
        -title         "Conze Project Assistant" \
        -linear        1 \
        -resizable     1 \
        -modal         1 \
        -widthRequest  750 \
        -heightRequest 450 \
        -onDelete      { exit } \
        -onCancel      { exit } \
        -onClose       { exit } \
        -onPrepare     { _prepPage%n %w } \
        -onApply       { puts "Apply: page %n" }]

    # Add pages (type + header title)
    foreach {page type str} $::pageHeadings {
        $::wid addPage $type -title $str
    }

    # Set content widgets and sidebar images for each page
    foreach {page proc} $::creators {
        $::wid page configure $page \
            -child        [$proc] \
            -sidebarImage $::pb($page)
    }

    # Show the window, navigate to page 0
    $::wid show
}

assistant
gcl::mainLoop
