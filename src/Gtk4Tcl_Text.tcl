# Gtk4Tcl_Text.tcl
# Tcl wrappers for GtkTextBuffer and GtkTextIter
package require TclOO

namespace eval ::gcl {

    # TextIter class for proper memory management of GtkTextIter
    oo::class create TextIter {
        variable ptr
        
        constructor {{iter_ptr ""}} {
            if {$iter_ptr eq ""} {
                set ptr [gcl::malloc 80]
            } else {
                set ptr $iter_ptr
            }
        }
        
        destructor {
            if {$ptr != 0} {
                gcl::free $ptr
            }
        }
        
        method ptr {} {
            return $ptr
        }
        
        method getOffset {} {
            return [gtk_ffi::call gtk_text_iter_get_offset int pointer $ptr]
        }
        
        method getLine {} {
            return [gtk_ffi::call gtk_text_iter_get_line int pointer $ptr]
        }
        
        method getLineOffset {} {
            return [gtk_ffi::call gtk_text_iter_get_line_offset int pointer $ptr]
        }
        
        method getChar {} {
            return [gtk_ffi::call gtk_text_iter_get_char int pointer $ptr]
        }
        
        method forwardChar {} {
            return [gtk_ffi::call gtk_text_iter_forward_char bool pointer $ptr]
        }
        
        method backwardChar {} {
            return [gtk_ffi::call gtk_text_iter_backward_char bool pointer $ptr]
        }
        
        method forwardLine {} {
            return [gtk_ffi::call gtk_text_iter_forward_line bool pointer $ptr]
        }
        
        method backwardLine {} {
            return [gtk_ffi::call gtk_text_iter_backward_line bool pointer $ptr]
        }
        
        method forwardSearch {pattern flags} {
            set match_start [::gcl::TextIter new ""]
            set match_end [::gcl::TextIter new ""]
            set found [gtk_ffi::call gtk_text_iter_forward_search bool pointer $ptr string $pattern int $flags pointer [$match_start ptr] pointer [$match_end ptr] pointer 0]
            if {$found} {
                return [list $match_start $match_end]
            } else {
                $match_start destroy
                $match_end destroy
                return ""
            }
        }
    }

    # TextBuffer class wrapper
    oo::class create TextBuffer {
        variable buf
        
        constructor {buffer_ptr} {
            set buf $buffer_ptr
        }
        
        method ptr {} {
            return $buf
        }
        
        method getStartIter {} {
            set it [::gcl::TextIter new ""]
            gtk_ffi::call gtk_text_buffer_get_start_iter void pointer $buf pointer [$it ptr]
            return $it
        }
        
        method getEndIter {} {
            set it [::gcl::TextIter new ""]
            gtk_ffi::call gtk_text_buffer_get_end_iter void pointer $buf pointer [$it ptr]
            return $it
        }
        
        method getText {start_iter end_iter {include_hidden_chars 0}} {
            set text [gtk_ffi::call gtk_text_buffer_get_text string pointer $buf pointer [$start_iter ptr] pointer [$end_iter ptr] bool $include_hidden_chars]
            return $text
        }
        
        method insert {iter text} {
            gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer [$iter ptr] string $text int -1
        }
        
        method insertAtCursor {text} {
            gtk_ffi::call gtk_text_buffer_insert_at_cursor void pointer $buf string $text int -1
        }
        
        method undo {} {
            gtk_ffi::call gtk_text_buffer_undo void pointer $buf
        }
        
        method redo {} {
            gtk_ffi::call gtk_text_buffer_redo void pointer $buf
        }
        
        method cutClipboard {clipboard {default_editable 1}} {
            gtk_ffi::call gtk_text_buffer_cut_clipboard void pointer $buf pointer $clipboard bool $default_editable
        }
        
        method copyClipboard {clipboard} {
            gtk_ffi::call gtk_text_buffer_copy_clipboard void pointer $buf pointer $clipboard
        }
        
        method pasteClipboard {clipboard {override_location 0} {default_editable 1}} {
            gtk_ffi::call gtk_text_buffer_paste_clipboard void pointer $buf pointer $clipboard pointer $override_location bool $default_editable
        }
        
        method applyTag {tag_name start_iter end_iter} {
            gtk_ffi::call gtk_text_buffer_apply_tag_by_name void pointer $buf string $tag_name pointer [$start_iter ptr] pointer [$end_iter ptr]
        }
        
        method removeTag {tag_name start_iter end_iter} {
            gtk_ffi::call gtk_text_buffer_remove_tag_by_name void pointer $buf string $tag_name pointer [$start_iter ptr] pointer [$end_iter ptr]
        }
    }

    # --- Smart Quotes Helper Procedures ---

    ## @brief Resolves a typographic quote style name or custom definition.
    ## @param style string or 4-element list: "english", "german", "french", "cjk", or {openDbl closeDbl openSgl closeSgl}.
    ## @return A 4-element list: [list openDbl closeDbl openSgl closeSgl].
    proc _resolve_quote_pairs {style} {
        ::switch -exact -- [string tolower $style] {
            english {
                return [list "\u201C" "\u201D" "\u2018" "\u2019"]
            }
            german {
                return [list "\u201E" "\u201C" "\u201A" "\u2018"]
            }
            french {
                return [list "\u00AB" "\u00BB" "\u2039" "\u203A"]
            }
            cjk {
                return [list "\u300C" "\u300D" "\u300E" "\u300F"]
            }
            default {
                if {[llength $style] == 4} {
                    return $style
                }
                return [list "\u201C" "\u201D" "\u2018" "\u2019"]
            }
        }
    }

    ## @brief Key-press event callback for smart typographic quotation marks and apostrophes.
    ## Intercepts straight double (\") and single (') quote keystrokes and replaces them with
    ## contextually appropriate curly quotation marks and typographic apostrophes.
    ## Handles selection wrapping, atomic undo transactions, and immediate backspace escape hatch.
    ## @param ptr GtkWidget pointer to GtkTextView / GtkSourceView.
    ## @param controller GtkEventControllerKey pointer.
    ## @param keyval uint key symbol code (e.g. 34 for \", 39 for ', 65288 for Backspace).
    ## @param keycode uint hardware keycode.
    ## @param state uint modifier state bitmask.
    ## @return 1 if event was handled and suppressed from further GTK propagation; 0 otherwise.
    proc _text_on_smart_quote_key {ptr controller keyval keycode state} {
        if {![info exists ::gcl::smart_quotes($ptr)] || !$::gcl::smart_quotes($ptr)} {
            return 0
        }
        # Ignore Ctrl (4) / Alt (8) modifiers
        if {[expr {$state & 12}] != 0} {
            return 0
        }

        # 4.4 Immediate Backspace Correction (Escape Mechanism)
        if {$keyval == 65288} {
            if {[info exists ::gcl::smart_quotes_last_quote($ptr)]} {
                lassign $::gcl::smart_quotes_last_quote($ptr) expected_offset raw_quote inserted_quote
                unset -nocomplain ::gcl::smart_quotes_last_quote($ptr)
                set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
                set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
                set iter [gcl::malloc 80]
                gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark
                set cur_offset [gtk_ffi::call gtk_text_iter_get_offset int pointer $iter]
                set prev_iter [gcl::malloc 80]
                gtk_ffi::call gtk_text_iter_assign void pointer $prev_iter pointer $iter
                set has_prev [gtk_ffi::call gtk_text_iter_backward_char bool pointer $prev_iter]
                if {$has_prev && $cur_offset == ($expected_offset + 1)} {
                    set prev_char_code [gtk_ffi::call gtk_text_iter_get_char int pointer $prev_iter]
                    scan $inserted_quote %c ins_code
                    if {$prev_char_code == $ins_code} {
                        gtk_ffi::call gtk_text_buffer_begin_user_action void pointer $buf
                        gtk_ffi::call gtk_text_buffer_delete void pointer $buf pointer $prev_iter pointer $iter
                        gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $prev_iter string $raw_quote int -1
                        gtk_ffi::call gtk_text_buffer_end_user_action void pointer $buf
                        gcl::free $prev_iter
                        gcl::free $iter
                        return 1
                    }
                }
                gcl::free $prev_iter
                gcl::free $iter
            }
            return 0
        }

        # Any non-quote key clears the immediate backspace escape state
        if {$keyval != 34 && $keyval != 39} {
            unset -nocomplain ::gcl::smart_quotes_last_quote($ptr)
            return 0
        }

        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]

        # Resolve active quote style
        set style "english"
        if {[info exists ::gcl::smart_quote_style($ptr)] && $::gcl::smart_quote_style($ptr) ne ""} {
            set style $::gcl::smart_quote_style($ptr)
        }
        set pairs [::gcl::_resolve_quote_pairs $style]
        lassign $pairs openDbl closeDbl openSgl closeSgl

        # 4.1 Handle Selection Wrapping
        set wrapSel 1
        if {[info exists ::gcl::smart_quotes_wrap($ptr)]} {
            set wrapSel $::gcl::smart_quotes_wrap($ptr)
        }
        if {$wrapSel} {
            set s_iter [gcl::malloc 80]; set e_iter [gcl::malloc 80]
            set has_sel [gtk_ffi::call gtk_text_buffer_get_selection_bounds bool pointer $buf pointer $s_iter pointer $e_iter]
            if {$has_sel} {
                set qOpen  [expr {$keyval == 34 ? $openDbl : $openSgl}]
                set qClose [expr {$keyval == 34 ? $closeDbl : $closeSgl}]
                set start_offset [gtk_ffi::call gtk_text_iter_get_offset int pointer $s_iter]
                set end_offset [gtk_ffi::call gtk_text_iter_get_offset int pointer $e_iter]
                gtk_ffi::call gtk_text_buffer_begin_user_action void pointer $buf
                gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $e_iter string $qClose int -1
                gtk_ffi::call gtk_text_buffer_get_iter_at_offset void pointer $buf pointer $s_iter int $start_offset
                gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $s_iter string $qOpen int -1
                gtk_ffi::call gtk_text_buffer_end_user_action void pointer $buf
                gcl::free $s_iter; gcl::free $e_iter
                unset -nocomplain ::gcl::smart_quotes_last_quote($ptr)
                return 1
            }
            gcl::free $s_iter; gcl::free $e_iter
        } else {
            set s_iter [gcl::malloc 80]; set e_iter [gcl::malloc 80]
            set has_sel [gtk_ffi::call gtk_text_buffer_get_selection_bounds bool pointer $buf pointer $s_iter pointer $e_iter]
            if {$has_sel} {
                gtk_ffi::call gtk_text_buffer_delete void pointer $buf pointer $s_iter pointer $e_iter
            }
            gcl::free $s_iter; gcl::free $e_iter
        }

        # 4.2 Cursor Insertion Heuristic (Open vs. Close)
        set mark [gtk_ffi::call gtk_text_buffer_get_insert pointer pointer $buf]
        set iter [gcl::malloc 80]
        gtk_ffi::call gtk_text_buffer_get_iter_at_mark void pointer $buf pointer $iter pointer $mark
        set insert_offset [gtk_ffi::call gtk_text_iter_get_offset int pointer $iter]

        set is_open 1
        set prev_iter [gcl::malloc 80]
        gtk_ffi::call gtk_text_iter_assign void pointer $prev_iter pointer $iter
        if {[gtk_ffi::call gtk_text_iter_backward_char bool pointer $prev_iter]} {
            set c [gtk_ffi::call gtk_text_iter_get_char int pointer $prev_iter]
            # Open delimiters: whitespace, opening punctuation and brackets
            set openDelims {9 10 13 32 160 8201 8239 12288 40 91 123 8211 8212 171 8249 8222 8218 12300 12302}
            scan $openDbl %c openDblCode
            scan $openSgl %c openSglCode
            if {$keyval == 39 && $c == $openDblCode} {
                set is_open 1
            } elseif {$keyval == 34 && $c == $openSglCode} {
                set is_open 1
            } elseif {[lsearch -exact $openDelims $c] < 0} {
                set is_open 0
            }
        }
        gcl::free $prev_iter

        set rawQuote [expr {$keyval == 34 ? "\"" : "'"}]
        set charToInsert ""
        if {$keyval == 34} {
            set charToInsert [expr {$is_open ? $openDbl : $closeDbl}]
        } else {
            set charToInsert [expr {$is_open ? $openSgl : $closeSgl}]
        }

        # 4.3 Insert and Place Cursor atomically within user action
        gtk_ffi::call gtk_text_buffer_begin_user_action void pointer $buf
        gtk_ffi::call gtk_text_buffer_insert void pointer $buf pointer $iter string $charToInsert int -1
        gtk_ffi::call gtk_text_buffer_end_user_action void pointer $buf
        gcl::free $iter

        set ::gcl::smart_quotes_last_quote($ptr) [list $insert_offset $rawQuote $charToInsert]
        return 1
    }
}

