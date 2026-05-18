set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] ..]]]
package require Gtk4Tcl
gcl::init

# 1. Setup Premium Window
set win [gcl::window -title "Gtk4Tcl Premium WebView Bridge" -width 950 -height 650]
rename $win ::mainWin

# 2. Setup WebView with Bridge
set web [gcl::webView]
::mainWin add $web

# High-level bridge setup: Receive messages from JS and route them to Tcl
$web addMessageHandler tcl {apply {manager msg} {
    puts "BRIDGE SIGNAL: $msg"
    if {[string match "eval:*" $msg]} {
        set cmd [string range $msg 5 end]
        if {[catch {uplevel #0 $cmd} err]} {
            puts "BRIDGE ERROR: $err"
        }
    }
}}

# 3. Visual Impact Procedure
proc apply_visual_impact {} {
    ::mainWin configure -title "PREMIUM BRIDGE ACTIVE"
    gcl::apply_css [::mainWin pointer] "window { background: #0f0c29; transition: all 1s ease; }"
    gcl::alert -message "Visual Impact Mode Activated" -detail "The Tcl side has responded to the JS request with a system alert." -parent ::mainWin
}

# 4. Define Premium HTML/CSS
set bg_path "file:///home/wjgiddings/.gemini/antigravity/brain/f9f9a4c6-337d-4320-abc3-ec7e4747181f/premium_webview_bg_1778602134891.png"

set html [subst -nocommands {
<!DOCTYPE html>
<html>
<head>
    <style>
        @import url('https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;700&display=swap');
        body { 
            margin: 0; padding: 0; height: 100vh; overflow: hidden;
            background: #050505 url('$bg_path') center/cover no-repeat;
            font-family: 'Outfit', sans-serif;
            color: white;
            display: flex; align-items: center; justify-content: center;
        }
        .overlay {
            position: absolute; top: 0; left: 0; width: 100%; height: 100%;
            background: radial-gradient(circle at center, transparent 0%, rgba(0,0,0,0.4) 100%);
            pointer-events: none;
        }
        .card {
            position: relative; z-index: 10;
            background: rgba(255, 255, 255, 0.03);
            backdrop-filter: blur(25px) saturate(180%);
            -webkit-backdrop-filter: blur(25px) saturate(180%);
            border: 1px solid rgba(255, 255, 255, 0.1);
            border-radius: 40px;
            padding: 80px;
            text-align: center;
            box-shadow: 0 25px 50px -12px rgba(0, 0, 0, 0.5);
            max-width: 600px;
            animation: slideUp 1.2s cubic-bezier(0.23, 1, 0.32, 1);
        }
        @keyframes slideUp { 
            from { opacity: 0; transform: translateY(40px) scale(0.95); } 
            to { opacity: 1; transform: translateY(0) scale(1); } 
        }
        h1 { 
            font-size: 4em; margin: 0; font-weight: 700; letter-spacing: -2px;
            background: linear-gradient(to right, #fff, #4facfe, #00f2fe);
            -webkit-background-clip: text; -webkit-text-fill-color: transparent;
        }
        p { font-size: 1.4em; opacity: 0.7; font-weight: 300; margin-top: 10px; }
        .controls { margin-top: 50px; display: flex; gap: 25px; justify-content: center; }
        .btn {
            padding: 18px 45px; border-radius: 100px; border: none;
            font-size: 1.1em; font-weight: 700; cursor: pointer;
            transition: all 0.4s cubic-bezier(0.175, 0.885, 0.32, 1.275);
            text-transform: uppercase; letter-spacing: 1px;
        }
        .btn-primary {
            background: linear-gradient(135deg, #4facfe 0%, #00f2fe 100%);
            color: white; box-shadow: 0 15px 30px rgba(79, 172, 254, 0.4);
        }
        .btn-secondary {
            background: rgba(255,255,255,0.1);
            color: white; border: 1px solid rgba(255,255,255,0.2);
        }
        .btn:hover { transform: scale(1.08) translateY(-8px); box-shadow: 0 20px 40px rgba(0,0,0,0.4); }
        .btn:active { transform: scale(0.96); }
        .btn-primary:hover { filter: brightness(1.1); }
        .badge {
            display: inline-block; padding: 6px 15px; border-radius: 20px;
            background: rgba(79, 172, 254, 0.2); color: #4facfe;
            font-size: 0.8em; font-weight: 700; margin-bottom: 20px;
            border: 1px solid rgba(79, 172, 254, 0.3);
        }
    </style>
</head>
<body>
    <div class="overlay"></div>
    <div class="card">
        <div class="badge">GTK4TCL STABLE BRIDGE</div>
        <h1>WebView 2.0</h1>
        <p>Seamless bidirectional integration with hardware-accelerated rendering.</p>
        <div class="controls">
            <button class="btn btn-primary" onclick="window.webkit.messageHandlers.tcl.postMessage('eval:gcl::alert -message {Bridge Operation Success} -detail {The message was successfully routed from the browser context to Tcl.} -parent ::mainWin')">Test Bridge</button>
            <button class="btn btn-secondary" onclick="window.webkit.messageHandlers.tcl.postMessage('eval:apply_visual_impact')">Impact Mode</button>
        </div>
    </div>
</body>
</html>
}]

# 5. Initialization and Execution
$web loadHtml $html

after 2000 {
    puts "SYSTEM: VERIFYING BRIDGE..."
    $web evaluate "window.webkit.messageHandlers.tcl.postMessage('BRIDGE_OK');"
}

::mainWin show
puts "SYSTEM: ENTERING MAIN LOOP"
gcl::mainLoop
