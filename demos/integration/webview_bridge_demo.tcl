set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl
gcl::init

set ::env(WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS) 1

# 1. Setup the UI
set win [gcl::window -title "WebView Bridge Demo" -width 600 -height 400]
rename $win ::mainWin
set web [gcl::webView]
::mainWin add $web

# 2. Add Message Handler (High-Level API)
# This creates window.webkit.messageHandlers.tcl in the browser context
$web addMessageHandler tcl {apply {manager msg} {
    puts "BRIDGE RECEIVED: $msg"
    if {[string match "eval:*" $msg]} {
        set cmd [string range $msg 5 end]
        uplevel #0 $cmd
    }
}}

set big 0

# 3. Impactful Modification Procedure
proc apply_visual_impact {} {
    ::mainWin configure -title "★ IMPACTFUL CHANGE ★"
    # Resize window
    if {$::big == 0 } { 
    ::mainWin configure -title "★ IMPACTFUL CHANGE - BIG ★"
		gtk_ffi::call gtk_window_set_default_size void pointer [::mainWin pointer] int 900 int 400 
		set ::big 1
	} else {
		    ::mainWin configure -title "★ IMPACTFUL CHANGE - SMALL ★"
	    gtk_ffi::call gtk_window_set_default_size void pointer [::mainWin pointer] int 600 int 400 
		set ::big 0
	}
    
    # Apply a temporary splash of color via CSS
    gcl::apply_css [::mainWin pointer] "window { background: linear-gradient(to bottom, #4b0082, #000); transition: background 1s ease; }"
    puts "VISUAL IMPACT APPLIED"
}

# 4. Create HTML with Bridge Calls and Tooltips
set html {
    <!DOCTYPE html>
    <html>
    <head>
        <style>
            body { 
                background: linear-gradient(135deg, #1e1e2f, #2d2d44);
                color: white;
                font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
                display: flex;
                flex-direction: column;
                align-items: center;
                justify-content: center;
                height: 100vh;
                margin: 0;
            }
            .card {
                background: rgba(255, 255, 255, 0.1);
                padding: 40px;
                border-radius: 20px;
                backdrop-filter: blur(15px);
                box-shadow: 0 10px 40px rgba(0,0,0,0.5);
                text-align: center;
                border: 1px solid rgba(255,255,255,0.1);
            }
            h1 { margin-bottom: 5px; background: linear-gradient(to right, #4facfe, #00f2fe); -webkit-background-clip: text; -webkit-text-fill-color: transparent; }
            p { margin-bottom: 30px; opacity: 0.8; }
            button {
                background: #4facfe;
                background-image: linear-gradient(to right, #4facfe 0%, #00f2fe 100%);
                border: none;
                color: white;
                padding: 14px 28px;
                margin: 10px;
                border-radius: 30px;
                font-weight: bold;
                cursor: pointer;
                transition: transform 0.2s, box-shadow 0.2s, background 0.3s;
                min-width: 220px;
            }
            button:hover {
                transform: translateY(-3px);
                box-shadow: 0 8px 20px rgba(0,242,254,0.5);
            }
            .btn-alt {
                background-image: linear-gradient(to right, #f093fb 0%, #f5576c 100%);
            }
            .btn-impact {
                background-image: linear-gradient(120deg, #f6d365 0%, #fda085 100%);
            }
        </style>
    </head>
    <body>
        <div class="card">
            <h1>Tcl Bridge 2.0</h1>
            <p>Interactive Browser-to-Desktop Integration</p>
            
            <button title="Launch a modern GTK 4.10+ Alert Dialog" 
                    onclick="window.webkit.messageHandlers.tcl.postMessage('eval:::gcl::alert -message {Modern Alert} -detail {Using GtkAlertDialog API} -parent ::mainWin')">
                Modern Alert
            </button>
            
            <button title="Show a legacy GTK 4.0 Message Dialog" class="btn-alt"
                    onclick="window.webkit.messageHandlers.tcl.postMessage('eval:set ::dlg \[::gcl::message_dialog -message {Legacy Dialog Verified} -parent ::mainWin\]; after 1000 { ::gcl::signalEmit \$::dlg response int -6 }')">
                Legacy Dialog
            </button>
            
            <button title="Trigger an impactful visual change across the entire window" class="btn-impact"
                    onclick="window.webkit.messageHandlers.tcl.postMessage('eval:apply_visual_impact')">
                Modify Window
            </button>
        </div>
    </body>
    </html>
}

$web loadHtml $html

# 5. Automated Verification
after 2000 {
    puts "SENDING TEST MESSAGE FROM JS..."
    set js "window.webkit.messageHandlers.tcl.postMessage('eval:::gcl::alert -message {*** AUTOMATED BRIDGE TEST SUCCESSFUL ***} -detail {Modern GtkAlertDialog verified.} -parent ::mainWin')"
    $web evaluate $js
}

::mainWin show
gcl::mainLoop
