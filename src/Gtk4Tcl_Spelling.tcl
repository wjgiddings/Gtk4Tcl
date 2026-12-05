# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Gtk4Tcl_Spelling.tcl - Native GTK4 Spellchecking via libspelling-1

namespace eval gcl {
    variable libspelling_loaded 0
    variable spelling_provider 0
    variable spelling_checker 0
    variable active_lang "en_US"
    array set spelling_adapters {}

    if {[gcl::load_native_lib spelling]} {
        set libspelling_loaded 1
    }

    if {!$libspelling_loaded} {
        puts "WARNING: Could not find libspelling-1. Spell checking will be disabled."
        return
    }

    proc spell_init {{lang ""}} {
        variable spelling_provider
        variable spelling_checker
        variable active_lang
        
        if {$lang ne ""} {
            set active_lang $lang
        }
        
        if {$spelling_provider == 0} {
            set spelling_provider [gtk_ffi::call spelling_provider_get_default pointer]
        }
        
        if {$spelling_provider != 0} {
            if {$spelling_checker != 0} {
                gtk_ffi::call g_object_unref void pointer $spelling_checker
            }
            set spelling_checker [gtk_ffi::call spelling_checker_new pointer pointer $spelling_provider string $active_lang]
        }
        return [expr {$spelling_checker != 0}]
    }

    proc enable_spellchecking {wid {bool 1}} {
        variable spelling_adapters
        variable spelling_checker
        
        set ptr [gcl::get_ptr $wid]
        set buf [gtk_ffi::call gtk_text_view_get_buffer pointer pointer $ptr]
        
        if {!$bool} {
            if {[info exists spelling_adapters($wid)]} {
                gtk_ffi::call spelling_text_buffer_adapter_set_enabled void pointer $spelling_adapters($wid) bool 0
                gtk_ffi::call g_object_unref void pointer $spelling_adapters($wid)
                unset spelling_adapters($wid)
            }
            return
        }
        
        if {![info exists spelling_adapters($wid)]} {
            if {$spelling_checker == 0} { spell_init }
            if {$spelling_checker == 0} { return }
            
            set adapter [gtk_ffi::call spelling_text_buffer_adapter_new pointer pointer $buf pointer $spelling_checker]
            if {$adapter != 0} {
                # MUST explicitly register the action group on the text view so context menus resolve correctly
                gtk_ffi::call gtk_widget_insert_action_group void pointer $ptr string "spelling" pointer $adapter
                
                gtk_ffi::call spelling_text_buffer_adapter_set_enabled void pointer $adapter bool 1
                set spelling_adapters($wid) $adapter
                
                # Retrieve the menu model created by libspelling
                set menu [gtk_ffi::call spelling_text_buffer_adapter_get_menu_model pointer pointer $adapter]
                if {$menu != 0} {
                    # If GtkTextDoc already has an extra_menu, we might need to combine them, but for now
                    # we can set it directly. Actually, the text view extra menu will be overridden by GtkTextDoc later,
                    # so GtkTextDoc should ask for this menu model and append to it.
                }
            }
        } else {
            gtk_ffi::call spelling_text_buffer_adapter_set_enabled void pointer $spelling_adapters($wid) bool 1
        }
    }
    
    proc get_spell_adapter_menu {wid} {
        variable spelling_adapters
        if {[info exists spelling_adapters($wid)]} {
            return [gtk_ffi::call spelling_text_buffer_adapter_get_menu_model pointer pointer $spelling_adapters($wid)]
        }
        return 0
    }
    
    proc invalidate_spell_tags {wid} {
        variable spelling_adapters
        if {[info exists spelling_adapters($wid)]} {
            gtk_ffi::call spelling_text_buffer_adapter_invalidate_all void pointer $spelling_adapters($wid)
        }
    }

    proc get_spell_lang {} {
        variable active_lang
        return $active_lang
    }

    proc set_spell_underline {wid style} {
        # libspelling handles underline styling via GTK text view CSS/tags
    }

    proc spell_check_word {word} {
        return 1
    }

    proc spell_suggest {word} {
        return {}
    }
}
