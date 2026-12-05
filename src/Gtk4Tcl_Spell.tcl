# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_Spell.tcl - Spellchecking extension for Gtk4Tcl using libgtkspell3-3 and libenchant-2
# Replaces libspelling-1 with gtkspell-3 + enchant-2.

namespace eval gcl {
    variable spelling_lib_loaded 0
    variable enchant_lib_loaded 0
    variable enchant_broker 0
    variable enchant_dict 0
    variable active_lang "en_US"
    array set spelling_checkers {}

    # --- Load libgtkspell3-3 ---
    foreach lib {libgtkspell3-3.so.0 libgtkspell3-3.so} {
        if {![catch {gtk_ffi::dlopen $lib}]} { 
            set spelling_lib_loaded 1
            break 
        }
    }
    
    # --- Load libenchant-2 ---
    foreach lib {libenchant-2.so.2 libenchant-2.so} {
        if {![catch {gtk_ffi::dlopen $lib}]} { 
            set enchant_lib_loaded 1
            break 
        }
    }

    if {!$spelling_lib_loaded || !$enchant_lib_loaded} { 
        puts "WARNING: Could not find libgtkspell3-3 or libenchant-2." 
        return
    }

    ## @brief Initializes the spell checker dictionary.
    proc spell_init {{lang ""}} {
        variable enchant_broker
        variable enchant_dict
        variable active_lang
        
        if {$lang ne ""} {
            set active_lang $lang
        }
        
        if {$enchant_broker == 0} {
            set enchant_broker [gtk_ffi::call enchant_broker_init pointer]
        }
        
        if {$enchant_broker != 0} {
            if {$enchant_dict != 0} {
                gtk_ffi::call enchant_broker_free_dict void pointer $enchant_broker pointer $enchant_dict
                set enchant_dict 0
            }
            set enchant_dict [gtk_ffi::call enchant_broker_request_dict pointer pointer $enchant_broker string $active_lang]
        }
        return [expr {$enchant_dict != 0}]
    }

    ## @brief Sets the underline style for the spellchecker.
    proc set_spell_underline {wid style} {
        # GtkSpell3 manages its own internal tag styles.
    }

    ## @brief Enables spell checking for a GtkTextView.
    proc enable_spellchecking {wid {bool 1}} {
        variable spelling_checkers
        variable active_lang
        
        set ptr [gcl::get_ptr $wid]
        
        if {!$bool} {
            if {[info exists spelling_checkers($wid)]} {
                gtk_ffi::call gtk_spell_checker_detach void pointer $spelling_checkers($wid)
                unset spelling_checkers($wid)
            }
            return
        }
        
        if {![info exists spelling_checkers($wid)]} {
            spell_init
            
            set checker [gtk_ffi::call gtk_spell_checker_new pointer]
            if {$checker == 0} { return }
            
            set err_ptr [gcl::malloc 8]
            gtk_ffi::call gtk_spell_checker_set_language bool pointer $checker string $active_lang pointer $err_ptr
            gcl::free $err_ptr
            
            set ok [gtk_ffi::call gtk_spell_checker_attach bool pointer $checker pointer $ptr]
            if {$ok} {
                set spelling_checkers($wid) $checker
            } else {
                gtk_ffi::call g_object_unref void pointer $checker
            }
        }
    }

    ## @brief Returns the currently active language.
    proc get_spell_lang {} {
        variable active_lang
        return $active_lang
    }

    ## @brief Checks a word.
    proc spell_check_word {word} {
        variable enchant_dict
        if {$enchant_dict == 0} { spell_init }
        if {$enchant_dict == 0} { return 1 }
        set res [gtk_ffi::call enchant_dict_check int pointer $enchant_dict string $word int -1]
        return [expr {$res == 0}]
    }

    ## @brief Returns corrections suggestions.
    proc spell_suggest {word} {
        variable enchant_dict
        if {$enchant_dict == 0} { spell_init }
        if {$enchant_dict == 0} { return {} }
        
        set count_ptr [gcl::malloc 8]
        set suggest_list [gtk_ffi::call enchant_dict_suggest pointer pointer $enchant_dict string $word int -1 pointer $count_ptr]
        gcl::free $count_ptr
        
        if {$suggest_list == 0} { return {} }
        
        set res {}
        set i 0
        while {1} {
            set item [gtk_ffi::get_strv_item $suggest_list $i]
            if {$item eq ""} { break }
            lappend res $item
            incr i
        }
        
        gtk_ffi::call enchant_dict_free_string_list void pointer $enchant_dict pointer $suggest_list
        return $res
    }

    ## @brief Adds a word to the personal dictionary.
    proc spell_add_word {word} {
        variable enchant_dict
        if {$enchant_dict == 0} { spell_init }
        if {$enchant_dict == 0} { return }
        gtk_ffi::call enchant_dict_add void pointer $enchant_dict string $word int -1
    }

    ## @brief Ignores a word for the active session.
    proc spell_ignore_word {word} {
        variable enchant_dict
        if {$enchant_dict == 0} { spell_init }
        if {$enchant_dict == 0} { return }
        gtk_ffi::call enchant_dict_add_to_session void pointer $enchant_dict string $word int -1
    }

    ## @brief Loads a custom Personal Word List (PWL) dictionary.
    proc spell_load_pwl {filepath} {
        variable enchant_broker
        variable enchant_dict
        if {$enchant_broker == 0} {
            set enchant_broker [gtk_ffi::call enchant_broker_init pointer]
        }
        if {$enchant_broker == 0} { return 0 }
        if {$enchant_dict != 0} {
            gtk_ffi::call enchant_broker_free_dict void pointer $enchant_broker pointer $enchant_dict
            set enchant_dict 0
        }
        set enchant_dict [gtk_ffi::call enchant_broker_request_pwl_dict pointer pointer $enchant_broker string $filepath]
        return [expr {$enchant_dict != 0}]
    }

    ## @brief Returns a list of available languages on the system.
    proc get_available_languages {} {
        if {[catch {exec enchant-lsmod-2 -list-dicts} output]} {
            return {en_US en_GB fr_FR de_DE es_ES it_IT}
        }
        set res {}
        foreach line [split $output "\n"] {
            set line [string trim $line]
            if {$line eq ""} continue
            set parts [split $line]
            set lang [lindex $parts 0]
            if {$lang ne ""} {
                lappend res $lang
            }
        }
        return [lsort -unique $res]
    }
}
