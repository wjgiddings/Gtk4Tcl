# Simplified query GtkSourceView languages and schemes
set auto_path [linsert $auto_path 0 [file normalize [pwd]]]
package require Gtk4Tcl

gcl::init

# Query specific languages
set lm [gtk_ffi::call gtk_source_language_manager_get_default pointer]
foreach lang_id {gcl tcl python c html xml} {
    set lang [gtk_ffi::call gtk_source_language_manager_get_language pointer pointer $lm string $lang_id]
    if {$lang != 0} {
        puts "Language '$lang_id': FOUND (pointer: $lang)"
    } else {
        puts "Language '$lang_id': NOT FOUND"
    }
}

# Query specific schemes
set sm [gtk_ffi::call gtk_source_style_scheme_manager_get_default pointer]
foreach scheme_id {oblivion classic cobalt tango solarized-dark solarized-light Kate} {
    set scheme [gtk_ffi::call gtk_source_style_scheme_manager_get_scheme pointer pointer $sm string $scheme_id]
    if {$scheme != 0} {
        puts "Scheme '$scheme_id': FOUND (pointer: $scheme)"
    } else {
        puts "Scheme '$scheme_id': NOT FOUND"
    }
}

exit 0
