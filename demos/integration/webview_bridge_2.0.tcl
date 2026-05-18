set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl
gcl::init

# 1. Setup the UI using Stable IDs
set win [gcl::window -title "WebView Bridge 2.0" -width 600 -height 400]
rename $win ::mainWin
set web [gcl::webView]
::mainWin add $web

# 2. Add Message Handler (CLEAN API)
# The library now handles manager registration and JSCValue conversion automatically
::mainWin add $web
$web addMessageHandler tcl {apply {manager msg} {
    puts "BRIDGE RECEIVED: $msg"
    if {[string match "eval:*" $msg]} {
        set cmd [string range $msg 5 end]
        uplevel #0 $cmd
    }
}}

# 3. Impactful Modification Procedure
proc apply_visual_impact {} {
    ::mainWin configure -title "★ BRIDGE 2.0 ACTIVE ★"
    gcl::apply_css [::mainWin pointer] "window { background: linear-gradient(to bottom, #1a2a6c, #b21f1f, #fdbb2d); transition: background 2s ease; }"
    puts "VISUAL IMPACT APPLIED"
}

# 4. Create HTML with Bridge Calls
set html {
    <!DOCTYPE html>
    <html>
    <head>
        <style>
            body { 
                background: rgba(0,0,0,0.1); color: white; font-family: sans-serif;
                display: flex; align-items: center; justify-content: center; height: 100vh; margin: 0;
            }
            .card {
                background: rgba(255, 255, 255, 0.1); padding: 40px; border-radius: 20px;
                backdrop-filter: blur(10px); text-align: center; border: 1px solid rgba(255,255,255,0.2);
            }
            button {
                background: #4facfe; border: none; color: white; padding: 15px 30px;
                margin: 10px; border-radius: 30px; font-weight: bold; cursor: pointer;
                transition: transform 0.2s; min-width: 200px;
            }
            button:hover { transform: scale(1.05); background: #00f2fe; }
        </style>
    </head>
    <body>
        <div class="card">
            <h1>WebView Bridge 2.0</h1>
            <p>Using the new high-level addMessageHandler API</p>
            <button onclick="window.webkit.messageHandlers.tcl.postMessage('eval:::gcl::alert -message {Bridge 2.0 Success} -parent ::mainWin')">
                Test Bridge
            </button>
            <button onclick="window.webkit.messageHandlers.tcl.postMessage('eval:apply_visual_impact')">
                Visual Impact
            </button>
        </div>
    </body>
    </html>
}

$web loadHtml $html

# 5. Automated Verification
after 2000 {
    puts "TRIGGERING AUTOMATED TEST..."
    $web evaluate "window.webkit.messageHandlers.tcl.postMessage('eval:puts {*** BRIDGE 2.0 VERIFIED ***}')"
}

::mainWin show
gcl::mainLoop
