# test_bridge.tcl
set ::env(G_MESSAGES_DEBUG) all
set env(WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS) 1
set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl
gcl::init

set win [gcl::window -title "Test Bridge" -width 400 -height 400]
rename $win ::mainWin

set web [gcl::webView]
::mainWin add $web

# Enable Developer Extras and Console writing to stdout
set settings [gtk_ffi::call webkit_web_view_get_settings pointer pointer [$web pointer]]
gtk_ffi::call webkit_settings_set_enable_developer_extras void pointer $settings int 1
gtk_ffi::call webkit_settings_set_enable_write_console_messages_to_stdout void pointer $settings int 1

# Register message handler using the high-level API
$web addMessageHandler tcl [list apply {{web manager msg} {
    puts "DEBUG_BRIDGE: Received message: '$msg'"
    if {$msg eq "load_notebooklm"} {
        puts "DEBUG_BRIDGE: Success, loading URL..."
        $web loadUri "https://notebooklm.google.com/"
    }
}} $web]

set local_html {
<!DOCTYPE html>
<html>
<body>
    <script>
        console.log("ONLOAD: window.webkit is " + typeof window.webkit);
        if (window.webkit) {
            console.log("ONLOAD: window.webkit.messageHandlers is " + typeof window.webkit.messageHandlers);
            if (window.webkit.messageHandlers.tcl) {
                console.log("ONLOAD: window.webkit.messageHandlers.tcl is " + typeof window.webkit.messageHandlers.tcl);
            }
        }
    </script>
    <button onclick="window.webkit.messageHandlers.tcl.postMessage('load_notebooklm')">Launch</button>
</body>
</html>
}

# Write HTML to local file in current directory
set html_file [file normalize [file join [file dirname [info script]] temp.html]]
set fp [open $html_file w]
puts -nonewline $fp $local_html
close $fp

# Start Python HTTP server in background
puts "DEBUG_BRIDGE: Starting local HTTP server on port 8089..."
set server_pid [exec python3 -m http.server 8089 &]
puts "DEBUG_BRIDGE: HTTP server started with PID: $server_pid"

# Schedule HTML loading after window realization and server spin up
after 1000 {
    puts "DEBUG_BRIDGE: Loading HTTP page from local server..."
    $web loadUri "http://localhost:8089/demos/integration/temp.html"
}

# Wait 3.5 seconds to ensure page is loaded, then evaluate Javascript to click button and check environment
after 3500 {
    puts "DEBUG_BRIDGE: Checking JS environment and clicking button..."
    $web evaluate "
        try {
            var status = 'webkit: ' + (typeof window.webkit) + 
                         ' | handlers: ' + (typeof window.webkit.messageHandlers) + 
                         ' | tcl: ' + (typeof (window.webkit.messageHandlers ? window.webkit.messageHandlers.tcl : undefined));
            document.title = status;
            // Click button to send message
            document.querySelector('button').click();
        } catch(e) {
            document.title = 'ERROR: ' + e.message;
        }
    "
}

# Print the Title after JS evaluation
after 4500 {
    set title [gtk_ffi::get_property [$web pointer] "title" string]
    puts "DEBUG_BRIDGE: Web Page Title is: '$title'"
    # Clean up temp file
    file delete -force $html_file
    # Terminate HTTP server
    puts "DEBUG_BRIDGE: Terminating HTTP server (PID $server_pid)..."
    catch { exec kill $server_pid }
}

# Auto-exit after 5000ms
after 5000 {
    puts "DEBUG_BRIDGE: Exiting test."
    exit
}

::mainWin show
gcl::mainLoop
