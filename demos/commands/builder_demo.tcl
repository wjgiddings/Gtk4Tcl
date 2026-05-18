#!/usr/bin/tclsh
# Gtk4Tcl Demo: Simplified GtkBuilder
# Demonstrates the one-line UI loading approach

set auto_path [linsert $auto_path 0 [file normalize [file join [file dirname [info script]] .. ..]]]
package require Gtk4Tcl

gcl::init

set ui {
<?xml version="1.0" encoding="UTF-8"?>
<interface>
  <object class="GtkBox" id="main_box">
    <property name="orientation">vertical</property>
    <property name="spacing">20</property>
    <property name="margin-start">40</property>
    <property name="margin-end">40</property>
    <property name="margin-top">40</property>
    <property name="margin-bottom">40</property>
    <child>
      <object class="GtkLabel" id="title">
        <property name="label">GtkBuilder Interface</property>
        <style>
          <class name="title-label"/>
        </style>
      </object>
    </child>
    <child>
      <object class="GtkButton" id="action_btn">
        <property name="label">Trigger Action</property>
        <property name="halign">center</property>
      </object>
    </child>
  </object>
</interface>
}

set win [gcl::window -title "Builder Demo" -width 400 -height 300]

# Single line to load all objects into a dictionary
set wids [gcl::builder -xml $ui]

puts ~~~~~~~~~~~~~~~~~~~~
puts $wids
puts ~~~~~~~~~~~~~~~~~~~~

# Now we can access them by ID directly!
set main_box [dict get $wids main_box]
set action_btn [dict get $wids action_btn]
set title_lbl [dict get $wids title]

$win add $main_box

gcl::apply_css [$win pointer] "
    .title-label { font-size: 24px; font-weight: bold; color: #3b82f6; }
    button { padding: 10px 20px; background-color: #f8fafc; border-radius: 8px; }
"

$action_btn configure -onClicked {
    global title_lbl
    $title_lbl configure -text "Action Triggered!"
}

$win show
gcl::mainLoop
