#!/usr/bin/tclsh
# Test GtkBuilder signal connection

set auto_path [linsert $auto_path 0 .]
package require Gtk4Tcl

gcl::init

set ui {
<?xml version="1.0" encoding="UTF-8"?>
<interface>
  <object class="GtkBox" id="box">
    <child>
      <object class="GtkButton" id="btn_test">
        <property name="label">Click Me</property>
        <signal name="clicked" handler="on_btn_clicked" swapped="no"/>
      </object>
    </child>
  </object>
</interface>
}

namespace eval my_ns {
    proc on_btn_clicked {wid val args} {
        puts "SUCCESS: Signal connected to my_ns::on_btn_clicked"
        puts "WIDGET: $wid"
        puts "VALUE:  $val"
        exit
    }
}

set win [gcl::window -title "Builder Signal Test"]
# Try to connect with namespace prefix
gcl::builder -xml $ui -expose -connect "my_ns::"

$win add box
$win show

after 500 { gcl::signalEmit btn_test clicked }

puts "Waiting for signal..."
gcl::mainLoop
