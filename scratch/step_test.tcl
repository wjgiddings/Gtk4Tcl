package require Gtk4Tcl
set win [gcl::window]
set web [gcl::webView]
$win add $web
$win show
puts "Step 1: Get Manager"
set manager [gtk_ffi::call webkit_web_view_get_user_content_manager pointer pointer [$web pointer]]
puts "Manager: $manager"
puts "Step 2: Register Handler"
gtk_ffi::call webkit_user_content_manager_register_script_message_handler bool pointer $manager string "tcl"
puts "Step 3: Signal Connect"
gtk_ffi::signal_connect $manager "script-message-received" {pointer} {puts "RECEIVED"}
puts "Step 4: Evaluate"
$web evaluate "console.log('test')"
puts "DONE"
exit
