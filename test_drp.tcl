package require Gtk4Tcl; puts "Creating model..."; set sl [gcl::stringList {A B C}]; puts "Creating dropDown..."; set drp [gcl::dropDown -model $sl]; puts "Created: $drp"
