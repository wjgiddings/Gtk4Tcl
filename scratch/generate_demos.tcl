#!/usr/bin/tclsh
# generate_demos.tcl - Creates a demo script for each Gtk4Tcl widget class

set demo_dir "demos"
file mkdir $demo_dir

set widgets {
    window {
        set win [gcl::window -title "Window Demo" -defaultWidth 400 -defaultHeight 300]
        set label [gcl::label -text "This is a top-level window."]
        $win add $label
        $win show
    }
    button {
        set win [gcl::window -title "Button Demo"]
        set btn [gcl::button -text "Click Me!" -onClicked { puts "Button clicked!" }]
        $win add $btn
        $win show
    }
    label {
        set win [gcl::window -title "Label Demo"]
        set lbl [gcl::label -text "<b>Rich Text</b> <span color='red'>Support</span>" -useMarkup 1]
        $win add $lbl
        $win show
    }
    box {
        set win [gcl::window -title "Box Layout Demo"]
        set box [gcl::box -orientation vertical -spacing 10]
        $box add [gcl::button -text "Top"]
        $box add [gcl::button -text "Bottom"]
        $win add $box
        $win show
    }
    entry {
        set win [gcl::window -title "Entry Demo"]
        set box [gcl::box -orientation vertical -spacing 10]
        set ent [gcl::entry -text "Type here..."]
        set btn [gcl::button -text "Get Text" -onClicked { puts [$ent get] }]
        $box add $ent
        $box add $btn
        $win add $box
        $win show
    }
    image {
        set win [gcl::window -title "Image Demo"]
        set img [gcl::image -iconName "system-search"]
        $win add $img
        $win show
    }
    checkButton {
        set win [gcl::window -title "CheckButton Advanced Demo"]
        set box [gcl::box -orientation vertical -spacing 10]
        
        # Variable sync demo
        set ::status "NO"
        set cb [gcl::checkButton -text "Toggle Feature" \
            -variable ::status \
            -onValue "YES" \
            -offValue "NO" \
            -activeBackgroundColor "lightgreen" \
            -onToggled { puts "Current Status: $::status" }]
            
        set btn [gcl::button -text "Check Variable" -onClicked { puts "Variable ::status is: $::status" }]
        
        $box add $cb
        $box add $btn
        $win add $box
        $win show
    }
    colorButton {
        set win [gcl::window -title "ColorButton Demo"]
        set cb [gcl::colorButton -color "blue"]
        $win add $cb
        $win show
    }
    comboBox {
        set win [gcl::window -title "ComboBox Demo"]
        set cb [gcl::comboBox -items {Option1 Option2 Option3}]
        $win add $cb
        $win show
    }
    progressBar {
        set win [gcl::window -title "ProgressBar Demo"]
        set pb [gcl::progressBar -fraction 0.5 -text "50% Complete"]
        $win add $pb
        $win show
    }
    switch {
        set win [gcl::window -title "Switch Demo"]
        set sw [gcl::switch -active 1]
        $win add $sw
        $win show
    }
    text {
        set win [gcl::window -title "Text Editor Demo"]
        set box [gcl::box -orientation vertical]
        set scr [gcl::scrolledWindow]
        set txt [gcl::text -text "Edit this text..."]
        $scr add $txt
        $box add $scr -expand 1 -fill 1
        $win add $box
        $win show
    }
    scale {
        set win [gcl::window -title "Scale Demo"]
        set sc [gcl::scale -orientation horizontal -value 50 -drawValue 1]
        $win add $sc
        $win show
    }
    spinner {
        set win [gcl::window -title "Spinner Demo"]
        set sp [gcl::spinner -active 1]
        $win add $sp
        $win show
    }
    grid {
        set win [gcl::window -title "Grid Layout Demo"]
        set grid [gcl::grid -columnSpacing 10 -rowSpacing 10]
        $grid add [gcl::button -text "0,0"] 0 0
        $grid add [gcl::button -text "1,0"] 1 0
        $grid add [gcl::button -text "0,1"] 0 1
        $grid add [gcl::button -text "1,1"] 1 1
        $win add $grid
        $win show
    }
    notebook {
        set win [gcl::window -title "Notebook Demo"]
        set nb [gcl::notebook]
        $nb add [gcl::label -text "Content of Page 1"] -label "Page 1"
        $nb add [gcl::label -text "Content of Page 2"] -label "Page 2"
        $win add $nb
        $win show
    }
    paned {
        set win [gcl::window -title "Paned Demo" -defaultWidth 400]
        set pan [gcl::paned -orientation horizontal]
        $pan add [gcl::label -text "Left Side"]
        $pan add [gcl::label -text "Right Side"]
        $win add $pan
        $win show
    }
    stack {
        set win [gcl::window -title "Stack Demo"]
        set box [gcl::box -orientation vertical]
        set st [gcl::stack -transitionType slide-left-right]
        $st add [gcl::label -text "Page 1"] -name "p1" -title "First Page"
        $st add [gcl::label -text "Page 2"] -name "p2" -title "Second Page"
        
        # Add a switcher
        set sw [gcl::stackSwitcher -stack $st]
        $box add $sw
        $box add $st -expand 1 -fill 1
        $win add $box
        $win show
    }
}

foreach {class code} $widgets {
    set filename [file join $demo_dir "${class}_demo.tcl"]
    set f [open $filename w]
    puts $f "#!/usr/bin/tclsh"
    puts $f "# Gtk4Tcl Demo: $class"
    puts $f ""
    puts $f "lappend auto_path \[file normalize \[file join \[file dirname \[info script\]\] ..\]\]"
    puts $f "package require Gtk4Tcl"
    puts $f ""
    puts $f "gcl::init"
    puts $f ""
    puts $f $code
    puts $f ""
    puts $f "gcl::mainLoop"
    close $f
    file attributes $filename -permissions 0755
    puts "Generated: $filename"
}
