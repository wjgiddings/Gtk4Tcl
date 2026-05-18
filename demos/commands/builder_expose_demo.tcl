#!/usr/bin/tclsh
# Gtk4Tcl Demo: GtkBuilder Expose feature
# Demonstrates using -expose to map XML IDs directly to global Tcl commands.

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set ui {
<?xml version="1.0" encoding="UTF-8"?>
<interface>
  <object class="GtkBox" id="box">
    <property name="orientation">vertical</property>
    <property name="spacing">10</property>
    <child>
      <object class="GtkLabel" id="lbl_status">
        <property name="label">Ready...</property>
      </object>
    </child>
    <child>
      <object class="GtkButton" id="btn_click">
        <property name="label">Click Me</property>
      </object>
    </child>
  </object>
</interface>
}

set win [gcl::window -title "Builder Expose Demo" -width 300 -height 200]

# Load and expose!
gcl::builder -xml $ui -expose

# Now we can use 'box', 'lbl_status', and 'btn_click' as commands!
$win add box

btn_click configure -onClicked {
    lbl_status configure -text "Button clicked at [clock format [clock seconds] -format %H:%M:%S]"
}

$win show
gcl::mainLoop
