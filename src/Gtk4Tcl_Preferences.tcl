## @file Gtk4Tcl_Preferences.tcl
## @brief Standardized, crash-resistant Preferences Dialog megawidget for Gtk4Tcl.
##
## Implements Section 10 (Preferences Dialogs) of CONZE_UI_STYLEGUIDE.md as a
## reusable, schema-driven TclOO megawidget (`::gcl::PreferencesDialog` /
## `gcl::preferencesDialog`) with escape hatches for custom rows and pages.
##
## @section crash_safety Crash & Segfault Prevention Invariants
## - **Guarded, deferred teardown:** `closing` is set before `gtk_window_destroy`,
##   turning late widget callbacks into no-ops; `my destroy` is scheduled via
##   `after idle` so Tcl never frees the object inside a GTK signal frame.
## - **Re-entrancy guard:** `syncing` suppresses widget change handlers during
##   initial population and Restore Defaults.
## - **Safe transient parent:** `-parent` is validated before calling
##   `gtk_window_set_transient_for`.
## - **Defensive widget syncing:** Out-of-range spin values, unknown dropdown
##   choices, and empty/malformed font or color strings fall back safely to
##   schema defaults.
## - **Exception isolation:** User callbacks (`-onApply`, `-onHelp`, `validate`,
##   `action`, `builder`) are wrapped in `catch` so Tcl errors never unwind
##   across the GTK4 C boundary.
##
## Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>

namespace eval gcl {}

if {[info commands ::gcl::PreferencesDialog] ne ""} {
    catch { ::gcl::PreferencesDialog destroy }
}

## @class ::gcl::PreferencesDialog
## @brief Master-detail preferences dialog backed by `gcl::stackSidebar` and `gcl::stack`.
oo::class create ::gcl::PreferencesDialog {
    variable win headerBar rootBox contentBox sidebar stack bottomBar
    variable btnHelp btnReset btnCancel btnApply btnSave statusLbl
    variable parentWin title defaultWidth defaultHeight
    variable onApplyCmd onCancelCmd onHelpCmd onCloseCmd onValidateCmd

    # State & safety guards
    variable originalPrefs workingPrefs defaultPrefs
    variable syncing closing isDirty isValid
    variable rowsMeta widgetsByKey choiceValuesByKey
    variable colorDialogs fontDialogs
    variable pageCount

    ## @brief Construct a new PreferencesDialog instance.
    ## @param args Option/value pairs:
    ##   - `-title`         Window title (default: `"Preferences"`).
    ##   - `-parent`        Parent `gcl::window` for `transient_for` (alias: `-transient`).
    ##   - `-prefs`         Initial preferences dict snapshot.
    ##   - `-defaultWidth`  Initial window width in px (default: `760`).
    ##   - `-defaultHeight` Initial window height in px (default: `540`).
    ##   - `-onApply`       Command prefix invoked as `{*}$cmd $workingPrefs` on Apply/Save.
    ##   - `-onCancel`      Command prefix invoked as `{*}$cmd $originalPrefs` on Cancel.
    ##   - `-onHelp`        Command prefix invoked as `{*}$cmd $dlg` on Help / `F1`.
    ##   - `-onClose`       Command prefix invoked when the dialog closes.
    ##   - `-onValidate`    Cross-field validator `{*}$cmd $workingPrefs` returning `""`/`1`/`ok` or an error string.
    constructor {args} {
        set win ""
        set parentWin ""
        set title "Preferences"
        set defaultWidth 760
        set defaultHeight 540
        set onApplyCmd ""
        set onCancelCmd ""
        set onHelpCmd ""
        set onCloseCmd ""
        set onValidateCmd ""

        set originalPrefs [dict create]
        set workingPrefs  [dict create]
        set defaultPrefs  [dict create]

        set syncing 0
        set closing 0
        set isDirty 0
        set isValid 1

        set rowsMeta [dict create]
        set widgetsByKey [dict create]
        set choiceValuesByKey [dict create]
        set colorDialogs [list]
        set fontDialogs [list]
        set pageCount 0

        set initialPrefs [dict create]

        foreach {opt val} $args {
            switch -- $opt {
                "-title"         { set title $val }
                "-parent" -
                "-transient"     { set parentWin $val }
                "-prefs"         { set initialPrefs $val }
                "-defaultWidth"  { set defaultWidth $val }
                "-defaultHeight" { set defaultHeight $val }
                "-onApply"       { set onApplyCmd $val }
                "-onCancel"      { set onCancelCmd $val }
                "-onHelp"        { set onHelpCmd $val }
                "-onClose"       { set onCloseCmd $val }
                "-onValidate"    { set onValidateCmd $val }
                default {
                    error "gcl::preferencesDialog: unknown option \"$opt\""
                }
            }
        }

        set originalPrefs $initialPrefs
        set workingPrefs  $initialPrefs

        my BuildShell
    }

    destructor {
        set closing 1
        set syncing 1
        if {$win ne "" && [info commands $win] ne ""} {
            catch { $win destroy }
        }
        set win ""
    }

    # ------------------------------------------------------------------
    # Shell Construction (Section 10 Layout)
    # ------------------------------------------------------------------

    method BuildShell {} {
        set win [gcl::window \
            -title $title \
            -defaultWidth $defaultWidth \
            -defaultHeight $defaultHeight \
            -modal 1 \
            -resizable 1 \
            -onClose [list [self] onCancel] \
            -onKeyPress [list [self] onKeyPress %k %s]]

        # Safely attach transient parent if valid
        if {$parentWin ne "" && [info commands $parentWin] ne ""} {
            set pPtr 0
            catch { set pPtr [gcl::get_ptr $parentWin] }
            if {$pPtr ne "" && $pPtr ne "0"} {
                catch {
                    gtk_ffi::call gtk_window_set_transient_for void \
                        pointer [gcl::get_ptr $win] pointer $pPtr
                }
            }
        }

        set headerBar [gcl::headerBar -showTitleButtons 1]
        $win configure -titlebar $headerBar

        set rootBox [gcl::box -orientation vertical -spacing 0 -hexpand 1 -vexpand 1]

        # 1. Master-Detail Content Area
        set contentBox [gcl::box -orientation horizontal -spacing 0 -hexpand 1 -vexpand 1]
        set sidebar [gcl::stackSidebar -hexpand 0 -widthRequest 180]
        set stack   [gcl::stack -transitionType crossfade -hexpand 1 -vexpand 1]
        $sidebar configure -stack $stack

        $contentBox add $sidebar
        $contentBox add [gcl::separator -orientation vertical]
        $contentBox add $stack
        $rootBox add $contentBox

        # 2. Footer Divider
        $rootBox add [gcl::separator -orientation horizontal]

        # 3. Bottom Action Bar
        set bottomBar [gcl::box -orientation horizontal -spacing 10 -margin 12 -hexpand 1]

        set btnHelp [gcl::button \
            -label "Help" \
            -tooltip "Open Preferences documentation (F1)" \
            -onClicked [list [self] onHelp]]
        if {$onHelpCmd eq ""} {
            $btnHelp configure -visible 0
        }
        $bottomBar add $btnHelp

        set btnReset [gcl::button \
            -label "Restore Defaults" \
            -tooltip "Reset all settings to factory defaults (does not save until Applied)" \
            -onClicked [list [self] onRestoreDefaults]]
        $bottomBar add $btnReset

        # Inline validation status message in middle spacer
        set statusLbl [gcl::label \
            -text "" \
            -useMarkup 1 \
            -halign start \
            -ellipsize end \
            -hexpand 1]
        $bottomBar add $statusLbl

        set btnCancel [gcl::button \
            -label "Cancel" \
            -tooltip "Discard uncommitted changes and close (Escape)" \
            -onClicked [list [self] onCancel]]
        $bottomBar add $btnCancel

        set btnApply [gcl::button \
            -label "Apply" \
            -sensitive 0 \
            -tooltip "Save and apply changes without closing" \
            -onClicked [list [self] onApply]]
        $bottomBar add $btnApply

        set btnSave [gcl::button \
            -label "Save & Close" \
            -classes "suggested-action" \
            -tooltip "Save and apply changes, then close" \
            -onClicked [list [self] onSaveAndClose]]
        $bottomBar add $btnSave

        $rootBox add $bottomBar
        $win configure -child $rootBox
    }

    # ------------------------------------------------------------------
    # Public API: Pages & Rows
    # ------------------------------------------------------------------

    ## @brief Add a schema-driven preferences page to the navigation rail and stack.
    ## @param id Unique page identifier used by `gcl::stack`.
    ## @param pageTitle Label displayed in the sidebar and page header.
    ## @param args Option/value pairs: `-subtitle <text>`, `-rows <rowSpecList>`.
    ## @return The inner vertical `gcl::box` container of the page.
    method addPage {id pageTitle args} {
        set subtitle ""
        set rows [list]
        foreach {opt val} $args {
            switch -- $opt {
                "-subtitle" { set subtitle $val }
                "-rows"     { set rows $val }
                default     { error "addPage: unknown option \"$opt\"" }
            }
        }

        lassign [my CreatePageContainer $id $pageTitle $subtitle] scroll pageBox

        set grid [gcl::grid -rowSpacing 10 -columnSpacing 14 -margin 4 -hexpand 1]
        set rowIdx 0

        set syncing 1
        try {
            foreach rowSpec $rows {
                my BuildRow $grid $rowIdx $rowSpec
                incr rowIdx
            }
        } finally {
            set syncing 0
        }

        $pageBox add $grid
        incr pageCount
        my UpdateDirtyAndValidState
        return $pageBox
    }

    ## @brief Add a custom-built preferences page inside the standard scrollable shell.
    ## @param id Unique page identifier.
    ## @param pageTitle Label displayed in the sidebar and page header.
    ## @param args Either a single builder command prefix, or `-subtitle <text> -builder <cmd>`.
    ##             The builder is invoked as `{*}$builderCmd $dlg $pageBox`.
    ## @return The inner vertical `gcl::box` container of the page.
    method addCustomPage {id pageTitle args} {
        set subtitle ""
        set builderCmd ""
        if {[llength $args] == 1} {
            set builderCmd [lindex $args 0]
        } else {
            foreach {opt val} $args {
                switch -- $opt {
                    "-subtitle" { set subtitle $val }
                    "-builder"  { set builderCmd $val }
                    default     { error "addCustomPage: unknown option \"$opt\"" }
                }
            }
        }

        lassign [my CreatePageContainer $id $pageTitle $subtitle] scroll pageBox
        if {$builderCmd ne ""} {
            if {[catch { uplevel #0 [list {*}$builderCmd [self] $pageBox] } err]} {
                puts stderr "gcl::preferencesDialog addCustomPage ($id) error: $err"
            }
        }
        incr pageCount
        my UpdateDirtyAndValidState
        return $pageBox
    }

    method CreatePageContainer {id pageTitle subtitle} {
        set scroll [gcl::scrolledWindow \
            -hscrollbarPolicy never \
            -vscrollbarPolicy automatic \
            -hexpand 1 -vexpand 1]
        set pageBox [gcl::box -orientation vertical -spacing 12 -margin 18 -hexpand 1]

        $pageBox add [gcl::label \
            -text "<b><big>[my EscapeMarkup $pageTitle]</big></b>" \
            -useMarkup 1 -halign start]

        if {$subtitle ne ""} {
            $pageBox add [gcl::label \
                -text "<small>[my EscapeMarkup $subtitle]</small>" \
                -useMarkup 1 -halign start -wrap 1]
        }

        $scroll configure -child $pageBox
        $stack add $scroll -name $id -title $pageTitle
        return [list $scroll $pageBox]
    }

    # ------------------------------------------------------------------
    # Row Builders
    # ------------------------------------------------------------------

    method BuildRow {grid rowIdx spec} {
        set type [expr {[dict exists $spec type] ? [dict get $spec type] : "entry"}]

        if {$type eq "separator"} {
            $grid attach [gcl::separator -orientation horizontal -hexpand 1] 0 $rowIdx 2 1
            return
        }

        if {$type eq "heading"} {
            set text [expr {[dict exists $spec text] ? [dict get $spec text] : ""}]
            $grid attach [gcl::label \
                -text "<b>[my EscapeMarkup $text]</b>" \
                -useMarkup 1 -halign start -marginTop 6] 0 $rowIdx 2 1
            return
        }

        set key     [dict get $spec key]
        set label   [expr {[dict exists $spec label]   ? [dict get $spec label]   : "${key}:"}]
        set defVal  [expr {[dict exists $spec default] ? [dict get $spec default] : ""}]
        set tooltip [expr {[dict exists $spec tooltip] ? [dict get $spec tooltip] : ""}]

        dict set defaultPrefs $key $defVal
        if {![dict exists $originalPrefs $key]} {
            dict set originalPrefs $key $defVal
        }
        if {![dict exists $workingPrefs $key]} {
            dict set workingPrefs $key $defVal
        }
        set curVal [dict get $workingPrefs $key]

        dict set rowsMeta $key $spec

        # Column 0: Right-aligned label
        set lbl [gcl::label -text $label -halign end]
        if {$tooltip ne ""} {
            $lbl configure -tooltip $tooltip
        }
        $grid attach $lbl 0 $rowIdx 1 1

        # Column 1: Control widget
        set w ""
        switch -- $type {
            "switch" {
                set active [expr {$curVal ? 1 : 0}]
                set w [gcl::switch -active $active -halign start]
                $w signalConnect "notify::active" {pointer pointer} [list [self] onWidgetChanged $key]
            }
            "entry" {
                set placeholder [expr {[dict exists $spec placeholder] ? [dict get $spec placeholder] : ""}]
                set w [gcl::entry -text $curVal -placeholder $placeholder -hexpand 1]
                $w configure -onChanged [list [self] onWidgetChanged $key]
            }
            "password" {
                set pEnt [gcl::passwordEntry -showPeekIcon 1 -hexpand 1]
                catch { gtk_ffi::call gtk_editable_set_text void pointer [gcl::get_ptr $pEnt] string $curVal }
                $pEnt configure -onChanged [list [self] onWidgetChanged $key]

                if {[dict exists $spec action]} {
                    lassign [dict get $spec action] actLabel actCmd
                    set box [gcl::box -orientation horizontal -spacing 6 -hexpand 1]
                    $box add $pEnt
                    set actBtn [gcl::button -label $actLabel -onClicked [list [self] onRowAction $key $actCmd]]
                    $box add $actBtn
                    set w $pEnt
                    $grid attach $box 1 $rowIdx 1 1
                    dict set widgetsByKey $key $w
                    if {$tooltip ne ""} { catch { $w configure -tooltip $tooltip } }
                    return
                } else {
                    set w $pEnt
                }
            }
            "spin" {
                set minVal [expr {[dict exists $spec min]    ? [dict get $spec min]    : 0}]
                set maxVal [expr {[dict exists $spec max]    ? [dict get $spec max]    : 100}]
                set step   [expr {[dict exists $spec step]   ? [dict get $spec step]   : 1}]
                set digits [expr {[dict exists $spec digits] ? [dict get $spec digits] : 0}]
                set numVal [my ClampNumeric $curVal $minVal $maxVal $defVal]
                set w [gcl::spinButton -lower $minVal -upper $maxVal -step $step -digits $digits -value $numVal -halign start]
                $w configure -onChanged [list [self] onWidgetChanged $key]
            }
            "choice" {
                set pairs [expr {[dict exists $spec values] ? [dict get $spec values] : {}}]
                set labels [list]
                set vals   [list]
                foreach {cLbl cVal} $pairs {
                    lappend labels $cLbl
                    lappend vals   $cVal
                }
                dict set choiceValuesByKey $key $vals
                set model [gcl::stringList $labels]
                set w [gcl::dropDown -model $model -hexpand 1]
                set idx [my SafeChoiceIndex $vals $curVal $defVal]
                if {[llength $vals] > 0} {
                    catch { $w configure -selected $idx }
                }
                $w configure -onChanged [list [self] onWidgetChanged $key]
            }
            "font" {
                set safeFont [my SanitizeFont $curVal $defVal]
                set fd [gcl::fontDialog -title "Select Font"]
                lappend fontDialogs $fd
                set w [gcl::fontDialogButton -dialog $fd -font $safeFont -useFont 1 -useSize 1 -hexpand 1]
                $w configure -onChanged [list [self] onWidgetChanged $key]
            }
            "color" {
                set safeColor [my SanitizeColor $curVal $defVal]
                set cd [gcl::colorDialog -title "Select Color"]
                lappend colorDialogs $cd
                set w [gcl::colorDialogButton -dialog $cd -halign start]
                my SetColorButtonHex $w $safeColor
                $w signalConnect "notify::rgba" {pointer pointer} [list [self] onWidgetChanged $key]
            }
            "file" -
            "dir" {
                set box [gcl::box -orientation horizontal -spacing 6 -hexpand 1]
                set ent [gcl::entry -text $curVal -hexpand 1]
                $ent configure -onChanged [list [self] onWidgetChanged $key]
                $box add $ent
                set browseBtn [gcl::button -label "Browse…" -onClicked [list [self] onBrowsePath $key $type]]
                $box add $browseBtn
                set w $ent
                $grid attach $box 1 $rowIdx 1 1
                dict set widgetsByKey $key $w
                if {$tooltip ne ""} { catch { $w configure -tooltip $tooltip } }
                return
            }
            "custom" {
                set builder [dict get $spec builder]
                set w [uplevel #0 [list {*}$builder [self] $key $curVal]]
            }
            default {
                error "gcl::preferencesDialog: unsupported row type \"$type\" for key \"$key\""
            }
        }

        if {$w ne ""} {
            if {$tooltip ne ""} {
                catch { $w configure -tooltip $tooltip }
            }
            $grid attach $w 1 $rowIdx 1 1
            dict set widgetsByKey $key $w
        }
    }

    # ------------------------------------------------------------------
    # Widget <-> Dict Synchronization
    # ------------------------------------------------------------------

    method ReadWidgetValue {key} {
        if {![dict exists $widgetsByKey $key] || ![dict exists $rowsMeta $key]} {
            return ""
        }
        set w    [dict get $widgetsByKey $key]
        set spec [dict get $rowsMeta $key]
        set type [dict get $spec type]

        switch -- $type {
            "switch" {
                return [expr {[$w cget -active] ? 1 : 0}]
            }
            "entry" -
            "file" -
            "dir" {
                return [$w cget -text]
            }
            "password" {
                return [gtk_ffi::call gtk_editable_get_text string pointer [gcl::get_ptr $w]]
            }
            "spin" {
                set digits [expr {[dict exists $spec digits] ? [dict get $spec digits] : 0}]
                set v [$w cget -value]
                if {$digits == 0} {
                    return [expr {int(round($v))}]
                }
                return $v
            }
            "choice" {
                set vals [dict get $choiceValuesByKey $key]
                set idx [$w cget -selected]
                if {[string is integer -strict $idx] && $idx >= 0 && $idx < [llength $vals]} {
                    return [lindex $vals $idx]
                }
                return [dict get $defaultPrefs $key]
            }
            "font" {
                set fptr 0
                catch { set fptr [$w cget -fontDesc] }
                if {$fptr ne "" && $fptr != 0} {
                    set fstr ""
                    catch { set fstr [gtk_ffi::call pango_font_description_to_string string pointer $fptr] }
                    if {$fstr ne ""} { return $fstr }
                }
                return [dict get $workingPrefs $key]
            }
            "color" {
                return [my GetColorButtonHex $w [dict get $workingPrefs $key]]
            }
            "custom" {
                return [dict get $workingPrefs $key]
            }
        }
        return ""
    }

    method WriteWidgetValue {key val} {
        if {![dict exists $widgetsByKey $key] || ![dict exists $rowsMeta $key]} {
            return
        }
        set w      [dict get $widgetsByKey $key]
        set spec   [dict get $rowsMeta $key]
        set type   [dict get $spec type]
        set defVal [dict get $defaultPrefs $key]

        switch -- $type {
            "switch" {
                catch { $w configure -active [expr {$val ? 1 : 0}] }
            }
            "entry" -
            "file" -
            "dir" {
                catch { $w configure -text $val }
            }
            "password" {
                catch { gtk_ffi::call gtk_editable_set_text void pointer [gcl::get_ptr $w] string $val }
            }
            "spin" {
                set minVal [expr {[dict exists $spec min] ? [dict get $spec min] : 0}]
                set maxVal [expr {[dict exists $spec max] ? [dict get $spec max] : 100}]
                set numVal [my ClampNumeric $val $minVal $maxVal $defVal]
                catch { $w configure -value $numVal }
            }
            "choice" {
                set vals [dict get $choiceValuesByKey $key]
                set idx [my SafeChoiceIndex $vals $val $defVal]
                if {[llength $vals] > 0} {
                    catch { $w configure -selected $idx }
                }
            }
            "font" {
                set safeFont [my SanitizeFont $val $defVal]
                catch { $w configure -font $safeFont }
            }
            "color" {
                set safeColor [my SanitizeColor $val $defVal]
                my SetColorButtonHex $w $safeColor
            }
            "custom" {
                if {[dict exists $spec onSync]} {
                    catch { uplevel #0 [list {*}[dict get $spec onSync] [self] $w $val] }
                }
            }
        }
    }

    ## @brief Synchronize all registered row widgets from `workingPrefs` under the `syncing` guard.
    method syncWidgetsFromPrefs {} {
        if {$closing} { return }
        set syncing 1
        try {
            dict for {key _} $rowsMeta {
                if {[dict exists $workingPrefs $key]} {
                    my WriteWidgetValue $key [dict get $workingPrefs $key]
                }
            }
        } finally {
            set syncing 0
        }
        my UpdateDirtyAndValidState
    }

    # ------------------------------------------------------------------
    # Event Handlers & Lifecycle
    # ------------------------------------------------------------------

    method onWidgetChanged {key args} {
        if {$closing || $syncing} { return }
        set val [my ReadWidgetValue $key]
        dict set workingPrefs $key $val
        my UpdateDirtyAndValidState
    }

    method onRowAction {key cmd} {
        if {$closing} { return }
        set val [my getPref $key]
        if {[catch { uplevel #0 [list {*}$cmd [self] $key $val] } err]} {
            my SetStatusError "Action failed: $err"
        }
    }

    method onBrowsePath {key mode} {
        if {$closing} { return }
        set spec [dict get $rowsMeta $key]
        set dlgTitle [expr {[dict exists $spec title] ? [dict get $spec title] : "Select Path"}]
        set action [expr {$mode eq "dir" ? "selectFolder" : "open"}]
        set path ""
        catch {
            set path [gcl::fileDialog -title $dlgTitle -parent $win -action $action]
        }
        my onBrowsePathComplete $key $path
    }

    method onBrowsePathComplete {key path} {
        if {$closing || $path eq ""} { return }
        my setPref $key $path
    }

    method onKeyPress {keyval state} {
        if {$closing} { return 0 }
        # Escape (0xff1b / 65307) -> Cancel
        if {$keyval == 65307} {
            my onCancel
            return 1
        }
        # F1 (0xffbe / 65470) -> Help
        if {$keyval == 65470 && $onHelpCmd ne ""} {
            my onHelp
            return 1
        }
        return 0
    }

    method onHelp {} {
        if {$closing || $onHelpCmd eq ""} { return }
        if {[catch { uplevel #0 [list {*}$onHelpCmd [self]] } err]} {
            puts stderr "gcl::preferencesDialog -onHelp error: $err"
        }
    }

    method onRestoreDefaults {} {
        if {$closing} { return }
        dict for {k v} $defaultPrefs {
            dict set workingPrefs $k $v
        }
        my syncWidgetsFromPrefs
    }

    ## @brief Validate, persist via `-onApply`, and checkpoint `originalPrefs = $workingPrefs`.
    ## @return `1` if applied successfully, `0` if validation or `-onApply` failed.
    method onApply {} {
        if {$closing} { return 0 }
        if {![my ValidateAll]} { return 0 }

        if {$onApplyCmd ne ""} {
            if {[catch { uplevel #0 [list {*}$onApplyCmd $workingPrefs] } err]} {
                my SetStatusError "Apply failed: $err"
                return 0
            }
        }

        # Checkpoint: Cancel after Apply only discards changes made since this Apply
        set originalPrefs $workingPrefs
        my UpdateDirtyAndValidState
        return 1
    }

    ## @brief Apply changes and close the dialog if Apply succeeds.
    method onSaveAndClose {} {
        if {$closing} { return }
        if {[my onApply]} {
            my close
        }
    }

    ## @brief Discard uncommitted changes since construction or last Apply and close.
    ## @return `1` to indicate GTK `close-request` was handled.
    method onCancel {} {
        if {$closing} { return 1 }
        if {$onCancelCmd ne ""} {
            catch { uplevel #0 [list {*}$onCancelCmd $originalPrefs] }
        }
        my close
        return 1
    }

    ## @brief Safely tear down the GTK window and schedule deferred TclOO destruction.
    method close {} {
        if {$closing} { return }
        set closing 1
        set syncing 1

        if {$onCloseCmd ne ""} {
            catch { uplevel #0 [list {*}$onCloseCmd] }
        }

        set targetWin $win
        set win ""
        if {$targetWin ne "" && [info commands $targetWin] ne ""} {
            catch { $targetWin destroy }
        }

        # Defer TclOO destruction until GTK signal dispatch frame unwinds
        after idle [list catch [list [self] destroy]]
    }

    # ------------------------------------------------------------------
    # State, Validation & Accessors
    # ------------------------------------------------------------------

    method show {} {
        if {!$closing && $win ne ""} {
            $win show
        }
    }

    method present {} {
        my show
    }

    method getPrefs {} {
        return $workingPrefs
    }

    method getPref {key {fallback ""}} {
        if {[dict exists $workingPrefs $key]} {
            return [dict get $workingPrefs $key]
        }
        return $fallback
    }

    method setPref {key val} {
        if {$closing} { return }
        dict set workingPrefs $key $val
        set syncing 1
        try {
            my WriteWidgetValue $key $val
        } finally {
            set syncing 0
        }
        my UpdateDirtyAndValidState
    }

    method getWindow {} {
        return $win
    }

    method getWidget {key} {
        if {[dict exists $widgetsByKey $key]} {
            return [dict get $widgetsByKey $key]
        }
        return ""
    }

    method UpdateDirtyAndValidState {} {
        if {$closing} { return }
        set isDirty [expr {[my CanonicalDict $workingPrefs] ne [my CanonicalDict $originalPrefs]}]
        set isValid [my ValidateAll]

        if {[info commands $btnApply] ne ""} {
            $btnApply configure -sensitive [expr {$isDirty && $isValid}]
        }
        if {[info commands $btnSave] ne ""} {
            $btnSave configure -sensitive $isValid
        }
    }

    method ValidateAll {} {
        set firstErr ""
        dict for {key spec} $rowsMeta {
            set w [expr {[dict exists $widgetsByKey $key] ? [dict get $widgetsByKey $key] : ""}]
            set rowErr ""
            if {[dict exists $spec validate]} {
                set vCmd [dict get $spec validate]
                set val  [my getPref $key]
                if {[catch { set res [uplevel #0 [list {*}$vCmd $val $workingPrefs]] } err]} {
                    set rowErr $err
                } elseif {$res ne "" && $res ne "1" && $res ne "ok"} {
                    set rowErr $res
                }
            }
            if {$w ne "" && [info commands $w] ne ""} {
                if {$rowErr ne ""} {
                    catch { gtk_ffi::call gtk_widget_add_css_class void pointer [gcl::get_ptr $w] string "error" }
                } else {
                    catch { gtk_ffi::call gtk_widget_remove_css_class void pointer [gcl::get_ptr $w] string "error" }
                }
            }
            if {$rowErr ne "" && $firstErr eq ""} {
                set firstErr $rowErr
            }
        }

        if {$firstErr eq "" && $onValidateCmd ne ""} {
            if {[catch { set res [uplevel #0 [list {*}$onValidateCmd $workingPrefs]] } err]} {
                set firstErr $err
            } elseif {$res ne "" && $res ne "1" && $res ne "ok"} {
                set firstErr $res
            }
        }

        if {$firstErr ne ""} {
            my SetStatusError $firstErr
            return 0
        }
        my ClearStatus
        return 1
    }

    method SetStatusError {msg} {
        if {$closing || [info commands $statusLbl] eq ""} { return }
        catch {
            $statusLbl configure -text "<span foreground='#e01b24'><small>[my EscapeMarkup $msg]</small></span>"
        }
    }

    method ClearStatus {} {
        if {$closing || [info commands $statusLbl] eq ""} { return }
        catch { $statusLbl configure -text "" }
    }

    # ------------------------------------------------------------------
    # Defensive Helpers
    # ------------------------------------------------------------------

    method CanonicalDict {d} {
        set out [list]
        foreach k [lsort [dict keys $d]] {
            lappend out $k [dict get $d $k]
        }
        return $out
    }

    method EscapeMarkup {str} {
        return [string map {& &amp; < &lt; > &gt;} $str]
    }

    method ClampNumeric {val minVal maxVal fallback} {
        if {![string is double -strict $val]} {
            set val [expr {[string is double -strict $fallback] ? $fallback : $minVal}]
        }
        if {$val < $minVal} { return $minVal }
        if {$val > $maxVal} { return $maxVal }
        return $val
    }

    method SafeChoiceIndex {vals curVal defVal} {
        if {[llength $vals] == 0} { return 0 }
        set idx [lsearch -exact $vals $curVal]
        if {$idx >= 0} { return $idx }
        set idx [lsearch -exact $vals $defVal]
        if {$idx >= 0} { return $idx }
        return 0
    }

    method SanitizeFont {val fallback} {
        set v [string trim $val]
        if {$v ne ""} { return $v }
        set f [string trim $fallback]
        if {$f ne ""} { return $f }
        return "Sans 11"
    }

    method SanitizeColor {val fallback} {
        set v [string trim $val]
        if {[regexp {^#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})$} $v]} {
            return $v
        }
        set f [string trim $fallback]
        if {[regexp {^#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})$} $f]} {
            return $f
        }
        return "#d35400"
    }

    method SetColorButtonHex {btn hex} {
        if {$btn eq "" || [info commands $btn] eq ""} { return }
        catch { $btn configure -rgba $hex }
    }

    method GetColorButtonHex {btn fallback} {
        if {$btn eq "" || [info commands $btn] eq ""} { return $fallback }
        set val ""
        catch { set val [$btn cget -rgba] }
        if {$val ne ""} { return $val }
        return $fallback
    }
}

    ## @brief Factory proc creating a new `::gcl::PreferencesDialog` instance.
    ## @param args Passed directly to `::gcl::PreferencesDialog new`.
    ## @return TclOO object handle for the new preferences dialog.
proc gcl::preferencesDialog {args} {
    return [::gcl::PreferencesDialog new {*}$args]
}
