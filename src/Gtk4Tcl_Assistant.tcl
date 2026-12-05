# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_Assistant.tcl
# Pure-Tcl multi-page wizard widget, replacing the removed GtkAssistant.
# API is designed for drop-in compatibility with Gnocl 2.24 gnocl::assistant
# usage patterns (see assistant_documented.tcl for the reference application).

namespace eval gcl {

    # -----------------------------------------------------------------------
    # Default CSS applied once per session to style the assistant chrome.
    # -----------------------------------------------------------------------
    variable _asst_css_loaded 0
    variable _asst_css {
        .gcl-asst-sidebar {
            background-color: #2c2c2c;
        }
        .gcl-asst-sidebar-item {
            color: #888888;
            padding: 4px 10px;
        }
        .gcl-asst-sidebar-active {
            color: #ffff00;
            font-weight: bold;
            padding: 4px 10px;
        }
        .gcl-asst-header {
            background-color: #3c3c3c;
            padding: 8px 12px;
        }
        .gcl-asst-title {
            font-size: 14pt;
            font-weight: bold;
            color: #ffffff;
        }
        .gcl-asst-buttons {
            padding: 8px 12px;
        }
    }

    # -----------------------------------------------------------------------
    # PUBLIC: gcl::assistant ?options?
    #
    # Constructor.  Returns an instance command handle (e.g. gcl_ast1).
    #
    # Supported options:
    #   -title str         Window title               (default: "Assistant")
    #   -widthRequest  N   Window width               (default: 750)
    #   -heightRequest N   Window height              (default: 450)
    #   -modal bool        Modal window               (default: 1)
    #   -resizable bool    Allow user resize          (default: 1)
    #   -keepAbove bool    Keep above other windows   (default: 0)
    #   -linear bool       Sequential navigation      (default: 1)
    #   -onPrepare script  Before each page; %n=index %w=handle
    #   -onApply   script  On confirm/summary Next;   %w %n
    #   -onCancel  script  On Cancel;                 %w
    #   -onClose   script  On window close;           %w
    #   -onDelete  script  Alias for -onClose
    # -----------------------------------------------------------------------
    proc assistant {args} {
        variable _asst_css_loaded
        variable _asst_css

        # Load shared CSS once per session
        if {!$_asst_css_loaded} {
            catch { gcl::apply_global_css $_asst_css }
            set _asst_css_loaded 1
        }

        # --- Parse options ---
        set title       "Assistant"
        set width       750
        set height      450
        set modal       1
        set resizable   1
        set keepAbove   0
        set linear      1
        set onPrepare   ""
        set onApply     ""
        set onCancel    ""
        set onClose     ""

        foreach {opt val} $args {
            ::switch -- $opt {
                -title         { set title $val }
                -widthRequest  { set width $val }
                -heightRequest { set height $val }
                -modal         { set modal $val }
                -resizable     { set resizable $val }
                -keepAbove     { set keepAbove $val }
                -linear        { set linear $val }
                -onPrepare     { set onPrepare $val }
                -onApply       { set onApply $val }
                -onCancel      { set onCancel $val }
                -onClose       -
                -onDelete      { set onClose $val }
            }
        }

        # --- Generate unique instance ID ---
        set id [gcl::new_id ast]

        # --- Initialise instance data dict ---
        set ::gcl::assistant_data($id) [dict create \
            pages       {} \
            current     0  \
            win         "" \
            stack       "" \
            sidebar     "" \
            titleLabel  "" \
            headerImage "" \
            backBtn     "" \
            nextBtn     "" \
            cancelBtn   "" \
            linear      $linear \
            onPrepare   $onPrepare \
            onApply     $onApply \
            onCancel    $onCancel \
            onClose     $onClose \
        ]

        # --- Build widget hierarchy ---
        gcl::_asst_create_layout $id $title $width $height $modal $resizable $keepAbove

        # --- Create the instance command ---
        proc ::$id {sub args} [subst -nocommands {
            gcl::_asst_dispatch {$id} \$sub {*}\$args
        }]

        return $id
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Build the full widget tree.
    # -----------------------------------------------------------------------
    proc _asst_create_layout {id title width height modal resizable keepAbove} {

        # --- Top-level window ---
        set win [gcl::window \
            -title       $title \
            -resizable   $resizable \
            -widthRequest  $width \
            -heightRequest $height]

        if {$modal}     { catch { $win configure -modal 1 } }
        if {$keepAbove} { catch { $win configure -keepAbove 1 } }

        $win configure -onClose [list gcl::_asst_close $id]

        # --- Outer horizontal split: sidebar | right panel ---
        set outer [gcl::box -orientation horizontal -spacing 0]

        # --- Sidebar (vertical box for step labels/images) ---
        set sidebar [gcl::box -orientation vertical -spacing 0]
        catch { gcl::apply_css $sidebar ".gcl-asst-sidebar { background-color: #2c2c2c; }" }
        catch { $sidebar configure -widthRequest 160 -vexpand 1 }
        $outer add $sidebar -expand 0 -fill {0 1}

        # --- Right panel ---
        set right [gcl::box -orientation vertical -spacing 0]
        $outer add $right -expand 1 -fill 1

        # --- Header row (image + title) ---
        set header [gcl::box -orientation horizontal -spacing 8]
        catch { gcl::apply_css $header ".gcl-asst-header { background-color: #3c3c3c; padding: 8px 12px; }" }

        set hdrImg  [gcl::image]
        set hdrLbl  [gcl::label -text "" -xalign 0.0]
        catch { gcl::apply_css $hdrLbl ".gcl-asst-title { font-size: 14pt; font-weight: bold; color: white; }" }
        $hdrLbl configure -hexpand 1

        $header add $hdrImg  -expand 0 -fill 0
        $header add $hdrLbl  -expand 1 -fill 1
        $right add $header -expand 0 -fill {1 0}

        # --- Separator ---
        set sep1 [gcl::separator -orientation horizontal]
        $right add $sep1 -expand 0 -fill {1 0}

        # --- Content stack (one named slot per page) ---
        set stack [gcl::stack]
        $stack configure -vexpand 1 -hexpand 1
        set scroller [gcl::scrolledWindow -child $stack]
        $scroller configure -vexpand 1 -hexpand 1
        $right add $scroller -expand 1 -fill 1

        # --- Bottom separator ---
        set sep2 [gcl::separator -orientation horizontal]
        $right add $sep2 -expand 0 -fill {1 0}

        # --- Button row ---
        set btnRow [gcl::box -orientation horizontal -spacing 8]
        catch { $btnRow configure -halign fill -hexpand 1 }
        catch { gcl::apply_css $btnRow ".gcl-asst-buttons { padding: 8px 12px; }" }

        set cancelBtn [gcl::button -text "Cancel" \
            -onClicked [list gcl::_asst_cancel $id]]
        set backBtn   [gcl::button -text "Back" \
            -onClicked [list gcl::_asst_navigate $id back]]
        set nextBtn   [gcl::button -text "Next" \
            -onClicked [list gcl::_asst_navigate $id next]]

        # Spacer pushes Back/Next to the right
        set spacer [gcl::box -orientation horizontal -hexpand 1]
        $btnRow add $cancelBtn -expand 0 -fill 0
        $btnRow add $spacer    -expand 1 -fill 1
        $btnRow add $backBtn   -expand 0 -fill 0
        $btnRow add $nextBtn   -expand 0 -fill 0

        $right add $btnRow -expand 0 -fill {1 0}

        # --- Set window child ---
        $win add $outer

        # --- Commit all handles to instance data ---
        dict set ::gcl::assistant_data($id) win         $win
        dict set ::gcl::assistant_data($id) stack       $stack
        dict set ::gcl::assistant_data($id) sidebar     $sidebar
        dict set ::gcl::assistant_data($id) titleLabel  $hdrLbl
        dict set ::gcl::assistant_data($id) headerImage $hdrImg
        dict set ::gcl::assistant_data($id) backBtn     $backBtn
        dict set ::gcl::assistant_data($id) nextBtn     $nextBtn
        dict set ::gcl::assistant_data($id) cancelBtn   $cancelBtn
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Main instance command dispatcher.
    # -----------------------------------------------------------------------
    proc _asst_dispatch {id sub args} {
        ::switch -- $sub {
            addPage   { return [gcl::_asst_addPage   $id {*}$args] }
            page      { return [gcl::_asst_page_cmd  $id {*}$args] }
            configure { return [gcl::_asst_configure $id {*}$args] }
            show      { gcl::_asst_show    $id }
            hide      { gcl::_asst_winop   $id hide }
            destroy   { gcl::_asst_destroy $id }
            default {
                error "gcl::assistant: unknown sub-command '$sub'.\
                    Valid: addPage page configure show hide destroy"
            }
        }
    }

    # -----------------------------------------------------------------------
    # PUBLIC: addPage type ?options?
    #
    # type = intro | content | confirm | summary
    # options:
    #   -title       str   Page heading shown in header bar
    #   -headerImage img   Path to an image shown in the header for this page
    #   -sidebarImage img  Widget cmd (gcl::image) or file path for the sidebar
    # Returns the 0-based page index.
    # -----------------------------------------------------------------------
    proc _asst_addPage {id type args} {
        set title        ""
        set headerImage  ""
        set sidebarImage ""

        foreach {opt val} $args {
            ::switch -- $opt {
                -title        { set title $val }
                -headerImage  { set headerImage $val }
                -sidebarImage { set sidebarImage $val }
            }
        }

        set pages [dict get $::gcl::assistant_data($id) pages]
        set N     [llength $pages]
        set sname "page_$N"

        # Build the page record
        set pageRec [dict create \
            type         $type \
            title        $title \
            child        "" \
            sidebarImage $sidebarImage \
            headerImage  $headerImage \
            complete     0 \
            stackName    $sname \
        ]

        lappend pages $pageRec
        dict set ::gcl::assistant_data($id) pages $pages

        # Create a persistent wrapper box for this page slot in the stack.
        # All content swaps happen by clearing and re-adding inside this wrapper,
        # so the stack slot name is registered exactly once.
        set stack   [dict get $::gcl::assistant_data($id) stack]
        set wrapper [gcl::box -orientation vertical]
        $wrapper configure -vexpand 1 -hexpand 1
        $stack add $wrapper -name $sname -title $title
        dict set ::gcl::assistant_data($id) wrapper_$N $wrapper

        # Add a sidebar entry
        gcl::_asst_add_sidebar_entry $id $N $title $sidebarImage

        return $N
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Add one sidebar label/image widget for page N.
    # -----------------------------------------------------------------------
    proc _asst_add_sidebar_entry {id N title sidebarImage} {
        set sidebar [dict get $::gcl::assistant_data($id) sidebar]

        if {$sidebarImage ne ""} {
            # Caller supplied a pre-rendered image command
            if {[info commands $sidebarImage] ne ""} {
                $sidebar add $sidebarImage -expand 0 -fill {1 0}
                dict set ::gcl::assistant_data($id) sidebar_widget_$N $sidebarImage
                return
            }
            # Treat as a file path
            set img [gcl::image -file $sidebarImage]
            $sidebar add $img -expand 0 -fill {1 0}
            dict set ::gcl::assistant_data($id) sidebar_widget_$N $img
            return
        }

        # Fallback: styled label
        set lbl [gcl::label -text $title -xalign 0.0]
        catch { $lbl configure -cssClasses {gcl-asst-sidebar-item} }
        $sidebar add $lbl -expand 0 -fill {1 0}
        dict set ::gcl::assistant_data($id) sidebar_widget_$N $lbl
    }

    # -----------------------------------------------------------------------
    # PUBLIC: page sub-commands
    #   page configure N ?options?
    #   page set N
    # -----------------------------------------------------------------------
    proc _asst_page_cmd {id sub args} {
        ::switch -- $sub {
            configure {
                set N [lindex $args 0]
                gcl::_asst_page_configure $id $N {*}[lrange $args 1 end]
            }
            set {
                set N [lindex $args 0]
                gcl::_asst_show_page $id $N
            }
            default {
                error "gcl::assistant page: unknown sub-command '$sub'. Valid: configure set"
            }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: page configure N ?options?
    # Options:
    #   -child widget     Content widget for this page
    #   -complete bool    Enable/disable Next for this page
    #   -title string     Override page title
    #   -sidebarImage img Replace sidebar widget
    #   -headerImage img  Replace per-page header image
    # -----------------------------------------------------------------------
    proc _asst_page_configure {id N args} {
        set pages [dict get $::gcl::assistant_data($id) pages]
        if {$N < 0 || $N >= [llength $pages]} {
            error "gcl::assistant page configure: page index $N out of range"
        }
        set rec [lindex $pages $N]
        set needButtonUpdate 0

        foreach {opt val} $args {
            ::switch -- $opt {
                -child {
                    # Content swap: clear the wrapper box for this page and
                    # add the new child widget inside it.
                    # The wrapper was created at addPage time, so the stack
                    # slot name is already registered — no duplicate-name risk.
                    set wrapKey "wrapper_$N"
                    if {[dict exists $::gcl::assistant_data($id) $wrapKey]} {
                        set wrapper [dict get $::gcl::assistant_data($id) $wrapKey]
                        catch { $wrapper clear }
                        $wrapper add $val -expand 1 -fill 1
                    }
                    dict set rec child $val
                }
                -complete {
                    dict set rec complete $val
                    # Flag that we need a button refresh after write-back.
                    # We cannot call _asst_update_buttons here because the
                    # updated rec has not been committed to assistant_data yet,
                    # so _asst_update_buttons would still read complete=0.
                    set needButtonUpdate 1
                }
                -title {
                    dict set rec title $val
                }
                -sidebarImage {
                    dict set rec sidebarImage $val
                }
                -headerImage {
                    dict set rec headerImage $val
                }
            }
        }

        # Commit the modified record before any button refresh
        lset pages $N $rec
        dict set ::gcl::assistant_data($id) pages $pages

        # Now safe to refresh buttons — the new complete value is committed
        if {$needButtonUpdate} {
            set cur [dict get $::gcl::assistant_data($id) current]
            if {$N == $cur} {
                gcl::_asst_update_buttons $id $N
            }
        }
    }


    # -----------------------------------------------------------------------
    # PUBLIC: configure — top-level options after construction
    # -----------------------------------------------------------------------
    proc _asst_configure {id args} {
        foreach {opt val} $args {
            ::switch -- $opt {
                -title {
                    set win [dict get $::gcl::assistant_data($id) win]
                    $win configure -title $val
                }
                -onPrepare { dict set ::gcl::assistant_data($id) onPrepare $val }
                -onApply   { dict set ::gcl::assistant_data($id) onApply   $val }
                -onCancel  { dict set ::gcl::assistant_data($id) onCancel  $val }
                -onClose   -
                -onDelete  { dict set ::gcl::assistant_data($id) onClose   $val }
            }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Show the assistant window and navigate to page 0.
    # -----------------------------------------------------------------------
    proc _asst_show {id} {
        set win [dict get $::gcl::assistant_data($id) win]
        $win show
        gcl::_asst_show_page $id 0
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Navigate to page N.
    # Fires onPrepare, updates header, sidebar, and buttons.
    # -----------------------------------------------------------------------
    proc _asst_show_page {id N} {
        set pages [dict get $::gcl::assistant_data($id) pages]
        if {$N < 0 || $N >= [llength $pages]} { return }

        dict set ::gcl::assistant_data($id) current $N
        set rec [lindex $pages $N]

        set stack      [dict get $::gcl::assistant_data($id) stack]
        set titleLabel [dict get $::gcl::assistant_data($id) titleLabel]
        set hdrImg     [dict get $::gcl::assistant_data($id) headerImage]

        # Switch visible page in stack
        set sname [dict get $rec stackName]
        catch { $stack configure -visibleChild $sname }

        # Update header title
        catch { $titleLabel configure -text [dict get $rec title] }

        # Update header image (per-page override or blank)
        set imgPath [dict get $rec headerImage]
        if {$imgPath ne ""} {
            catch { $hdrImg configure -file $imgPath }
        }

        # Update sidebar highlights
        gcl::_asst_update_sidebar $id $N

        # Update navigation buttons
        gcl::_asst_update_buttons $id $N

        # Fire onPrepare callback
        set script [dict get $::gcl::assistant_data($id) onPrepare]
        if {$script ne ""} {
            gcl::_asst_fire $id $script [list %n $N %w $id]
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Update button labels and sensitivity for page N.
    # -----------------------------------------------------------------------
    proc _asst_update_buttons {id N} {
        set pages     [dict get $::gcl::assistant_data($id) pages]
        set nPages    [llength $pages]
        set rec       [lindex $pages $N]
        set type      [dict get $rec type]
        set complete  [dict get $rec complete]

        set backBtn   [dict get $::gcl::assistant_data($id) backBtn]
        set nextBtn   [dict get $::gcl::assistant_data($id) nextBtn]
        set cancelBtn [dict get $::gcl::assistant_data($id) cancelBtn]

        # --- Determine button labels and visibility ---
        ::switch -- $type {
            intro {
                catch { $backBtn   configure -sensitive 0 }
                catch { $nextBtn   configure -text "Next" -sensitive $complete }
                catch { $cancelBtn configure -sensitive 1 }
                catch { $cancelBtn show }
            }
            content {
                catch { $backBtn   configure -sensitive [expr {$N > 0}] }
                catch { $nextBtn   configure -text "Next" -sensitive $complete }
                catch { $cancelBtn configure -sensitive 1 }
                catch { $cancelBtn show }
            }
            confirm {
                catch { $backBtn   configure -sensitive 1 }
                catch { $nextBtn   configure -text "Apply" -sensitive $complete }
                catch { $cancelBtn configure -sensitive 1 }
                catch { $cancelBtn show }
            }
            summary {
                catch { $backBtn   configure -sensitive 0 }
                catch { $nextBtn   configure -text "Close" -sensitive 1 }
                catch { $cancelBtn configure -sensitive 0 }
                catch { $cancelBtn hide }
            }
            default {
                # Treat unknown types as content
                catch { $backBtn   configure -sensitive [expr {$N > 0}] }
                catch { $nextBtn   configure -text "Next" -sensitive $complete }
                catch { $cancelBtn configure -sensitive 1 }
                catch { $cancelBtn show }
            }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Update sidebar highlight for current page N.
    # -----------------------------------------------------------------------
    proc _asst_update_sidebar {id N} {
        set pages  [dict get $::gcl::assistant_data($id) pages]
        set nPages [llength $pages]

        for {set i 0} {$i < $nPages} {incr i} {
            set key "sidebar_widget_$i"
            if {![dict exists $::gcl::assistant_data($id) $key]} { continue }
            set w [dict get $::gcl::assistant_data($id) $key]

            if {$i == $N} {
                # Active style
                catch { $w configure -cssClasses {gcl-asst-sidebar-active} }
            } else {
                # Inactive style
                catch { $w configure -cssClasses {gcl-asst-sidebar-item} }
            }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Handle Back/Next button clicks.
    # -----------------------------------------------------------------------
    proc _asst_navigate {id direction} {
        set pages   [dict get $::gcl::assistant_data($id) pages]
        set current [dict get $::gcl::assistant_data($id) current]
        set nPages  [llength $pages]
        set rec     [lindex $pages $current]
        set type    [dict get $rec type]

        ::switch -- $direction {
            back {
                set target [expr {$current - 1}]
                if {$target < 0} { return }
                gcl::_asst_show_page $id $target
            }
            next {
                set complete [dict get $rec complete]

                # summary: "Close" button
                if {$type eq "summary"} {
                    gcl::_asst_apply $id $current
                    after 0 [list gcl::_asst_destroy $id]
                    return
                }

                # confirm: "Apply" button — fire onApply then advance
                if {$type eq "confirm"} {
                    if {!$complete} { return }
                    gcl::_asst_apply $id $current
                    set target [expr {$current + 1}]
                    if {$target < $nPages} {
                        gcl::_asst_show_page $id $target
                    }
                    return
                }

                # Normal content/intro: gate on complete flag
                if {!$complete} { return }
                set target [expr {$current + 1}]
                if {$target < $nPages} {
                    gcl::_asst_show_page $id $target
                }
            }
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Fire the onApply script.
    # -----------------------------------------------------------------------
    proc _asst_apply {id N} {
        set script [dict get $::gcl::assistant_data($id) onApply]
        if {$script ne ""} {
            gcl::_asst_fire $id $script [list %n $N %w $id]
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Cancel button handler.
    # -----------------------------------------------------------------------
    proc _asst_cancel {id} {
        set script [dict get $::gcl::assistant_data($id) onCancel]
        if {$script ne ""} {
            gcl::_asst_fire $id $script [list %w $id]
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Window close handler.
    # -----------------------------------------------------------------------
    proc _asst_close {id} {
        set script [dict get $::gcl::assistant_data($id) onClose]
        if {$script ne ""} {
            gcl::_asst_fire $id $script [list %w $id]
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Fire a user callback script with substitutions.
    # subs is a flat list of {token value} pairs, e.g. {%n 2 %w gcl_ast1}
    # -----------------------------------------------------------------------
    proc _asst_fire {id script subs} {
        if {[catch { gcl::eval_callback $script $subs } err]} {
            puts stderr "gcl::assistant callback error: $err"
            puts stderr $::errorInfo
        }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Destroy the assistant — clean up all state.
    # -----------------------------------------------------------------------
    proc _asst_destroy {id} {
        if {![info exists ::gcl::assistant_data($id)]} { return }

        set win [dict get $::gcl::assistant_data($id) win]

        # Destroy the window (deferred to avoid GTK event-handler destruction)
        catch { $win hide }
        after 100 [list catch [list $win destroy]]

        # Remove all instance data
        unset -nocomplain ::gcl::assistant_data($id)

        # Remove the instance command
        catch { rename ::$id "" }
    }

    # -----------------------------------------------------------------------
    # INTERNAL: Generic window operation pass-through.
    # -----------------------------------------------------------------------
    proc _asst_winop {id op} {
        set win [dict get $::gcl::assistant_data($id) win]
        $win $op
    }

    # --- Documentation and Schema Metadata ---
    set options(assistant) {
        -title         {special window_title string}
        -widthRequest  {property width-request int}
        -heightRequest {property height-request int}
        -modal         {property modal bool}
        -resizable     {property resizable bool}
        -keepAbove     {special window_keep_above bool}
        -linear        {special assistant_linear bool}
        -onPrepare     {special assistant_prepare script}
        -onApply       {special assistant_apply script}
        -onCancel      {special assistant_cancel script}
        -onClose       {special assistant_close script}
        -onDelete      {special assistant_delete script}
    }
    set commands(assistant) {configure cget show hide destroy addPage page}
    set subCommands(assistant,page) {configure set}

    set descriptions(assistant) "A multi-step assistant/wizard dialog container."
    set descriptions(assistant,-title) "The window title of the assistant."
    set descriptions(assistant,-widthRequest) "The initial width request of the assistant window."
    set descriptions(assistant,-heightRequest) "The initial height request of the assistant window."
    set descriptions(assistant,-modal) "Whether the assistant window is modal."
    set descriptions(assistant,-resizable) "Whether the assistant window is resizable by the user."
    set descriptions(assistant,-keepAbove) "Whether the assistant window should stay on top of other windows."
    set descriptions(assistant,-linear) "Whether the assistant enforces linear step-by-step navigation."
    set descriptions(assistant,-onPrepare) "Callback script executed before a page is displayed. Substitutions: %n (page index), %w (assistant widget ID)."
    set descriptions(assistant,-onApply) "Callback script executed when the 'Apply' or 'Forward' button is clicked on the final confirmation/apply page."
    set descriptions(assistant,-onCancel) "Callback script executed when the 'Cancel' button is clicked."
    set descriptions(assistant,-onClose) "Callback script executed when the 'Close' button is clicked or window is closed."
    set descriptions(assistant,-onDelete) "Callback script executed when the window close/delete event is triggered."

}
# --- End of Gtk4Tcl_Assistant.tcl ---
