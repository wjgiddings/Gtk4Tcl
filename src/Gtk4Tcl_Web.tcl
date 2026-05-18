# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright 2026 William Giddings <gtk4tcl@gmail.com>
# 
# This program is free software; you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation; either version 3 of the License, or
# (at your option) any later version.
# 
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# 
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
# MA 02110-1301, USA.

#REF: Gtk4Tcl_Web.tcl
# Modular Web extension for Gtk4Tcl (WebKitGTK)
puts "LOADING WEB MODULE FROM: [info script]"

namespace eval gcl {
    # --- WebView Widget Constructor ---
    proc webView {args} { 
        set ptr [gtk_ffi::call webkit_web_view_new pointer]
        set cmd [gcl::new_id web]
        gcl::create_widget_command $cmd $ptr webView
        $cmd configure {*}$args
        return $cmd 
    }

    # --- Helper Procedures ---

    ## @brief Registers a message handler for JavaScript-to-Tcl communication.
    proc add_message_handler {ptr name script} {
        set manager [gtk_ffi::call webkit_web_view_get_user_content_manager pointer pointer $ptr]
        if {$manager == 0} { return "" }
        set res [gtk_ffi::call webkit_user_content_manager_register_script_message_handler bool pointer $manager string $name]
        
        set wrapper [list apply {{script manager obj} {
            # Extract values using available WebKit API variants
            set val $obj
            catch { set val [gtk_ffi::call webkit_script_message_get_value pointer pointer $obj] }
            catch { set val [gtk_ffi::call webkit_javascript_result_get_value pointer pointer $obj] }
            
            if {$val != 0} {
                if {![catch {set str [gtk_ffi::call jsc_value_to_string string pointer $val]}]} {
                    uplevel #0 $script [list $manager $str]
                } else {
                    # Fallback: if it's already a string or we can't convert, just pass it
                    uplevel #0 $script [list $manager $val]
                }
            }
        }} $script]
        
        # Connect signal for message reception
        gtk_ffi::signal_connect $manager "script-message-received" {pointer pointer} $wrapper
        return $manager
    }

    ## @brief Evaluates JavaScript code in the context of the WebView.
    proc evaluate_javascript {ptr js} {
        if {[catch {gtk_ffi::call webkit_web_view_evaluate_javascript void pointer $ptr string $js int -1 pointer 0 pointer 0 pointer 0} err]} {
             catch {gtk_ffi::call webkit_web_view_run_javascript void pointer $ptr string $js pointer 0 pointer 0 pointer 0}
        }
    }
}
