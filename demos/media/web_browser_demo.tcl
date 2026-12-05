#!/usr/bin/tclsh
# Gtk4Tcl Multimedia & Web Showcase

# Disable WebKit sandbox for restricted environments
set ::env(WEBKIT_FORCE_SANDBOX) 0
set ::env(WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS) 1
set ::env(WEBKIT_DISABLE_COMPOSITING_MODE) 1

set scriptDir [file dirname [file normalize [info script]]]
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

# CSS for Multimedia Demo
set css {
    progressbar.vis-bar trough {
        background: transparent;
        border: none;
        min-height: 120px;
    }
    progressbar.vis-bar progress {
        background-color: #00ff00;
        background-image: none;
        border: none;
        border-radius: 0;
        box-shadow: 0 0 10px #00ff00;
    }
    .vis-box {
        background: black;
        padding: 5px;
        border: 1px solid #444;
        border-radius: 4px;
        margin-bottom: 20px;
    }
}

set win [gcl::window -title "Web Browser" -defaultSize {1024 768} -style $css]
set ::running 1
$win configure -onClose { set ::running 0; exit }

set main_box [gcl::box -orientation vertical -spacing 10]
$win add $main_box

# --- Header ---
set header [gcl::box -orientation horizontal -spacing 10 -style "box { background: #333; padding: 10px; }"]
set title_lbl [gcl::label -markup "<span color='white' size='x-large' weight='bold'>Gtk4Tcl Web Browser</span>"]
$header add $title_lbl
$main_box add $header

# --- Web Browser Window Content ---
set web_box [gcl::box -orientation vertical -spacing 5]
set url_box [gcl::box -orientation horizontal -spacing 5]
set url_ent [gcl::entry -text "https://www.google.com" -hexpand 1]
set go_btn [gcl::button -text "Go"]

$url_box add $url_ent -expand 1 -fill 1
$url_box add $go_btn

set web [gcl::webView -hexpand 1 -vexpand 1]
$web_box add $url_box
$web_box add $web -expand 1 -fill 1

$go_btn configure -onClicked {
    set url [$url_ent get]
    $web loadUri $url
}

$web loadUri "https://www.wikipedia.org"

$main_box add $web_box -expand 1 -fill 1

$win show
gcl::mainLoop
