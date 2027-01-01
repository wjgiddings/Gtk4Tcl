# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

#REF: Gtk4Tcl_Web.tcl
# Modular Web extension for Gtk4Tcl (WebKitGTK)
puts "LOADING WEB MODULE FROM: [info script]"

namespace eval gcl {
    variable _eval_sync_counter 0
    variable webview_console_cb
    variable webview_console_hooked
    variable webview_rgba_buf ""

    # --- Reusable GdkRGBA background color setter (avoids malloc/free per call) ---
    proc webview_set_bg_color {ptr val} {
        variable webview_rgba_buf
        if {$webview_rgba_buf eq "" || $webview_rgba_buf == 0} {
            set webview_rgba_buf [gtk_ffi::malloc 16]
        }
        if {[gtk_ffi::call gdk_rgba_parse bool pointer $webview_rgba_buf string $val]} {
            gtk_ffi::call webkit_web_view_set_background_color void pointer $ptr pointer $webview_rgba_buf
            return 1
        }
        puts stderr "Gtk4Tcl Warning: Failed to parse color '$val' for -backgroundColor"
        return 0
    }

    # --- WebView Widget Constructor ---
    proc webView {args} { 
        if {[gcl::is_windows]} {
            error "gcl::webView is not supported on Windows (WebKitGTK 6.0 unavailable)."
        }
        # Create user content manager explicitly at construction time
        set manager [gtk_ffi::call webkit_user_content_manager_new pointer]
        
        # Get WebView GType
        set type_id [gtk_ffi::call webkit_web_view_get_type gtype]
        
        # Instantiate webview with user-content-manager property using g_object_new
        set ptr [gtk_ffi::call g_object_new pointer gtype $type_id string "user-content-manager" pointer $manager pointer 0]
        
        set cmd [gcl::new_id web]
        gcl::create_widget_command $cmd $ptr webView
        $cmd configure {*}$args
        return $cmd 
    }

    # --- Helper Procedures ---

    ## @brief Registers a message handler for JavaScript-to-Tcl communication.
    proc add_message_handler {ptr name script} {
        # Normalize 3-element list starting with 'apply' (missing inner braces for lambda)
        # We only normalize if the third element is NOT a widget command or integer pointer
        if {[lindex $script 0] eq "apply" && [llength $script] == 3} {
            set third [lindex $script 2]
            if {![string match "gcl_*" $third] && ![string is integer -strict $third]} {
                set script [list apply [list [lindex $script 1] $third]]
            }
        }

        set manager [gtk_ffi::call webkit_web_view_get_user_content_manager pointer pointer $ptr]
        if {$manager == 0} { return "" }
        
        # Register the handler in the default/main script world (third argument is NULL pointer)
        set res [gtk_ffi::call webkit_user_content_manager_register_script_message_handler bool pointer $manager string $name pointer 0]
        
        set wrapper [list apply {{script manager obj} {
            # In WebKitGTK 6.0, obj is already a JSCValue*. Try jsc_value_to_string first.
            set val $obj
            set str ""
            set converted 0
            if {![catch {set str [gtk_ffi::call jsc_value_to_string string pointer $val]}]} {
                set converted 1
            } else {
                # Fallbacks for older WebKit2GTK versions
                catch { set val [gtk_ffi::call webkit_script_message_get_value pointer pointer $obj] }
                catch { set val [gtk_ffi::call webkit_javascript_result_get_js_value pointer pointer $obj] }
                catch { set val [gtk_ffi::call webkit_javascript_result_get_value pointer pointer $obj] }
                if {$val != 0 && ![catch {set str [gtk_ffi::call jsc_value_to_string string pointer $val]}]} {
                    set converted 1
                }
            }
            
            if {$converted} {
                if {[catch {uplevel #0 [list {*}$script $manager $str]} err]} {
                    puts "===================================================="
                    puts "ERROR in signal callback ($script)"
                    puts "Error: $err"
                    puts "Traceback: $::errorInfo"
                    puts "===================================================="
                }
            } else {
                # Fallback: if it's already a string or we can't convert, pass as-is
                if {[catch {uplevel #0 [list {*}$script $manager $val]} err]} {
                    puts "===================================================="
                    puts "ERROR in signal callback ($script)"
                    puts "Error: $err"
                    puts "Traceback: $::errorInfo"
                    puts "===================================================="
                }
            }
        }} $script]
        
        # Connect signal for message reception using detailed signal to prevent crosstalk (Bug 2 Fix)
        gtk_ffi::signal_connect $manager "script-message-received::$name" {pointer pointer} $wrapper
        return $manager
    }

    ## @brief Evaluates JavaScript code in the context of the WebView (fire-and-forget, Bug 1 Fix).
    proc evaluate_javascript {ptr js} {
        if {[catch {gtk_ffi::call webkit_web_view_evaluate_javascript void pointer $ptr string $js ssize -1 pointer 0 pointer 0 pointer 0 pointer 0 pointer 0} err]} {
             catch {gtk_ffi::call webkit_web_view_run_javascript void pointer $ptr string $js pointer 0 pointer 0 pointer 0}
        }
    }

    ## @brief Internal helper to finish evaluate_javascript and invoke user callback
    proc _eval_with_result_cb {callback source res} {
        set js_val 0
        catch {
            set js_val [gtk_ffi::call webkit_web_view_evaluate_javascript_finish pointer pointer $source pointer $res pointer 0]
        }
        set res_str ""
        if {$js_val != 0} {
            catch { set res_str [gtk_ffi::call jsc_value_to_string string pointer $js_val] }
            catch { gtk_ffi::call g_object_unref void pointer $js_val }
        }
        if {$callback ne ""} {
            if {[catch {uplevel #0 [list {*}$callback $res_str]} err]} {
                puts stderr "Error in evaluateWithResult callback: $err\n$::errorInfo"
            }
        }
        return $res_str
    }

    ## @brief Evaluates JavaScript code and retrieves the result either synchronously or via callback (FR 1).
    proc evaluate_with_result {ptr js {callback ""}} {
        if {$callback ne ""} {
            # Asynchronous / Callback-driven evaluation
            if {[lindex $callback 0] eq "apply" && [llength $callback] == 3} {
                set third [lindex $callback 2]
                if {![string match "gcl_*" $third] && ![string is integer -strict $third]} {
                    set callback [list apply [list [lindex $callback 1] $third]]
                }
            }
            set cb [gtk_ffi::get_async_cb]
            set data [gtk_ffi::new_async_data [list ::gcl::_eval_with_result_cb $callback]]
            gtk_ffi::call webkit_web_view_evaluate_javascript void pointer $ptr string $js ssize -1 pointer 0 pointer 0 pointer 0 pointer $cb pointer $data
            return ""
        } else {
            # Synchronous evaluation
            variable _eval_sync_counter
            set var_name "::gcl::_eval_sync_[incr _eval_sync_counter]"
            set ${var_name}_done 0
            set ${var_name}_res ""
            set sync_cb [list apply [list {var source res} {
                set js_val 0
                catch {
                    set js_val [gtk_ffi::call webkit_web_view_evaluate_javascript_finish pointer pointer $source pointer $res pointer 0]
                }
                set res_str ""
                if {$js_val != 0} {
                    catch { set res_str [gtk_ffi::call jsc_value_to_string string pointer $js_val] }
                    catch { gtk_ffi::call g_object_unref void pointer $js_val }
                }
                set ${var}_res $res_str
                set ${var}_done 1
            }] $var_name]

            set cb [gtk_ffi::get_async_cb]
            set data [gtk_ffi::new_async_data $sync_cb]
            gtk_ffi::call webkit_web_view_evaluate_javascript void pointer $ptr string $js ssize -1 pointer 0 pointer 0 pointer 0 pointer $cb pointer $data

            while {![set ${var_name}_done]} {
                gtk_ffi::call g_main_context_iteration bool pointer 0 bool 1
            }
            set ret [set ${var_name}_res]
            unset ${var_name}_done
            unset ${var_name}_res
            return $ret
        }
    }

    # --- Custom URI Scheme Handlers (FR 4) ---

    ## @brief Registers an in-process custom URI scheme handler.
    proc register_uri_scheme {scheme script {context 0}} {
        if {[lindex $script 0] eq "apply" && [llength $script] == 3} {
            set third [lindex $script 2]
            if {![string match "gcl_*" $third] && ![string is integer -strict $third]} {
                set script [list apply [list [lindex $script 1] $third]]
            }
        }
        if {$context == 0} {
            set context [gtk_ffi::call webkit_web_context_get_default pointer]
        }
        if {$context == 0} {
            error "Could not obtain WebKitWebContext"
        }

        set wrapper [list apply {{script req} {
            if {[catch {uplevel #0 [list {*}$script $req]} result]} {
                puts stderr "Error in URI scheme handler: $result\n$::errorInfo"
                return 0
            }
            # If the script returned [list mime_type payload], finish the request automatically
            if {[llength $result] == 2} {
                lassign $result mime_type payload
                ::gcl::uri_scheme_request_finish $req $mime_type $payload
            }
            return 1
        }} $script]

        set cb [gtk_ffi::get_filter_cb]
        set data [gtk_ffi::new_async_data $wrapper]
        set free_cb [gtk_ffi::get_free_cb]
        gtk_ffi::call webkit_web_context_register_uri_scheme void pointer $context string $scheme pointer $cb pointer $data pointer $free_cb
    }

    ## @brief Returns the full URI of a WebKitURISchemeRequest.
    proc uri_scheme_request_get_uri {req} {
        return [gtk_ffi::call webkit_uri_scheme_request_get_uri string pointer $req]
    }

    ## @brief Returns the path component of a WebKitURISchemeRequest.
    proc uri_scheme_request_get_path {req} {
        return [gtk_ffi::call webkit_uri_scheme_request_get_path string pointer $req]
    }

    ## @brief Returns the scheme name of a WebKitURISchemeRequest.
    proc uri_scheme_request_get_scheme {req} {
        return [gtk_ffi::call webkit_uri_scheme_request_get_scheme string pointer $req]
    }

    ## @brief Returns the WebKitWebView pointer associated with a WebKitURISchemeRequest.
    proc uri_scheme_request_get_web_view {req} {
        return [gtk_ffi::call webkit_uri_scheme_request_get_web_view pointer pointer $req]
    }

    ## @brief Completes a WebKitURISchemeRequest with mime-type and data payload.
    proc uri_scheme_request_finish {req mime_type data} {
        set len [string length [encoding convertto utf-8 $data]]
        set gbytes [gtk_ffi::call g_bytes_new pointer string $data size $len]
        set stream [gtk_ffi::call g_memory_input_stream_new_from_bytes pointer pointer $gbytes]
        gtk_ffi::call webkit_uri_scheme_request_finish void pointer $req pointer $stream int64 $len string $mime_type
        gtk_ffi::call g_object_unref void pointer $stream
        gtk_ffi::call g_bytes_unref void pointer $gbytes
    }

    # --- Console Log & Error Interception (FR 5) ---

    ## @brief Enables JS console log and error interception for a webView.
    proc enable_console_interception {ptr callback} {
        variable webview_console_cb
        variable webview_console_hooked

        if {[lindex $callback 0] eq "apply" && [llength $callback] == 3} {
            set third [lindex $callback 2]
            if {![string match "gcl_*" $third] && ![string is integer -strict $third]} {
                set callback [list apply [list [lindex $callback 1] $third]]
            }
        }
        set ::gcl::webview_console_cb($ptr) $callback

        if {![info exists ::gcl::webview_console_hooked($ptr)] || !$::gcl::webview_console_hooked($ptr)} {
            set ::gcl::webview_console_hooked($ptr) 1
            
            # Register script message handler __gtk4tcl_console__
            ::gcl::add_message_handler $ptr "__gtk4tcl_console__" [list apply {{ptr manager payload} {
                if {![info exists ::gcl::webview_console_cb($ptr)] || $::gcl::webview_console_cb($ptr) eq ""} { return }
                set level "log"
                set line 0
                set source ""
                set msg $payload
                if {[string first "\x1f" $payload] != -1} {
                    lassign [split $payload "\x1f"] level line source msg
                }
                set cb $::gcl::webview_console_cb($ptr)
                if {[catch {uplevel #0 [list {*}$cb $level $msg $line $source]} err]} {
                    puts stderr "Error in -onConsoleMessage callback: $err\n$::errorInfo"
                }
            }} $ptr]

            # Injected script source
            set js_hook {
                (function() {
                    if (window.__gtk4tcl_console_hooked__) return;
                    window.__gtk4tcl_console_hooked__ = true;
                    function send(level, args, line, source) {
                        try {
                            if (!line && !source) {
                                try {
                                    var stack = (new Error()).stack;
                                    if (stack) {
                                        var lines = stack.split("\n");
                                        var caller = lines[3] || lines[2] || "";
                                        var m = caller.match(/(?:at |@)?(.*):(\d+):(\d+)\)?$/);
                                        if (m) { source = m[1].trim(); line = parseInt(m[2], 10); }
                                    }
                                } catch(e) {}
                            }
                            var msg = Array.prototype.slice.call(args).map(function(a) {
                                if (typeof a === 'object') {
                                    try { return JSON.stringify(a); } catch(e) { return String(a); }
                                }
                                return String(a);
                            }).join(' ');
                            var payload = level + "\x1f" + (line || 0) + "\x1f" + (source || "") + "\x1f" + msg;
                            if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.__gtk4tcl_console__) {
                                window.webkit.messageHandlers.__gtk4tcl_console__.postMessage(payload);
                            }
                        } catch(err) {}
                    }
                    var origLog = console.log;
                    var origWarn = console.warn;
                    var origError = console.error;
                    var origInfo = console.info;
                    var origDebug = console.debug;
                    console.log = function() { send('log', arguments); if (origLog) origLog.apply(console, arguments); };
                    console.warn = function() { send('warn', arguments); if (origWarn) origWarn.apply(console, arguments); };
                    console.error = function() { send('error', arguments); if (origError) origError.apply(console, arguments); };
                    console.info = function() { send('info', arguments); if (origInfo) origInfo.apply(console, arguments); };
                    console.debug = function() { send('debug', arguments); if (origDebug) origDebug.apply(console, arguments); };
                    window.addEventListener('error', function(e) {
                        send('error', [e.message], e.lineno, e.filename);
                    });
                    window.addEventListener('unhandledrejection', function(e) {
                        var reason = e.reason ? (e.reason.stack || e.reason.message || String(e.reason)) : 'Unhandled Promise Rejection';
                        send('error', [reason], 0, '');
                    });
                })();
            }

            # Inject into UserContentManager so future navigations automatically inherit it
            set manager [gtk_ffi::call webkit_web_view_get_user_content_manager pointer pointer $ptr]
            if {$manager != 0} {
                set us [gtk_ffi::call webkit_user_script_new pointer string $js_hook int 0 int 0 pointer 0 pointer 0]
                if {$us != 0} {
                    gtk_ffi::call webkit_user_content_manager_add_script void pointer $manager pointer $us
                    gtk_ffi::call webkit_user_script_unref void pointer $us
                }
            }
            # Also evaluate immediately in case document is already loaded
            ::gcl::evaluate_javascript $ptr $js_hook
        }
    }
}
