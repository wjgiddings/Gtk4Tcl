namespace eval gcl {
    # --- Stage 8.2: Developer Experience (DX) Tools ---
    
    ## @brief Pre-flight check for system dependencies and script syntax.
    proc lint {{script_path ""}} {
        puts "--- Gtk4Tcl Pre-flight Lint ---"
        set errors 0
        
        # 1. Check Libraries
        foreach {lib name} {gtk4 "GTK4 Core" libadwaita-1 "LibAdwaita"} {
            set status [catch {exec pkg-config --exists $lib} err]
            if {$status == 0} {
                puts "\[OK\] $name found ([exec pkg-config --modversion $lib])"
            } else {
                puts "\[ERROR\] $name NOT FOUND via pkg-config"
                incr errors
            }
        }
        
        # 2. Check FFI Library
        set libpath [file join $::gcl::project_root src gtk4tcl.so]
        if {[file exists $libpath]} {
            puts "\[OK\] Gtk4Tcl FFI binary found: $libpath"
        } else {
            puts "\[ERROR\] Gtk4Tcl FFI binary MISSING: $libpath"
            incr errors
        }
        
        # 3. Script Syntax Check (if provided)
        if {$script_path ne ""} {
            if {![file exists $script_path]} {
                puts "\[ERROR\] Script not found: $script_path"
                incr errors
            } else {
                set si [interp create]
                # Setup interp with enough mocks to parse gcl scripts without full execution
                $si eval { 
                    namespace eval gcl { 
                        proc init {args} {} 
                        proc widget {args} {}
                        proc box {args} { return "box" }
                        proc vBox {args} { return "box" }
                        proc hBox {args} { return "box" }
                        proc window {args} { return "win" }
                        proc label {args} { return "lbl" }
                        proc button {args} { return "btn" }
                        proc progressBar {args} { return "prg" }
                        proc treeExpander {args} { return "exp" }
                        proc columnView {args} { return "clv" }
                        proc listStore {args} { return "lst" }
                        proc selectionModel {args} { return "sel" }
                        proc treeListModel {args} { return "tre" }
                    }
                    proc package {args} {} 
                    rename source _source
                    proc source {args} { return "" }
                    proc unknown {args} { return "" }
                }
                if {[catch {$si eval [list _source $script_path]} err]} {
                    puts "\[WARNING\] Syntax Check: $err"
                } else {
                    puts "\[OK\] Script syntax verified"
                }
                interp delete $si
            }
        }
        
        puts "--------------------------------"
        if {$errors == 0} {
            puts "System is ready for Gtk4Tcl development."
            return 1
        } else {
            puts "Found $errors issues. Please resolve before proceeding."
            return 0
        }
    }
}
