int Gtk4tcl_Init ( Tcl_Interp *interp )
{
	if ( Tcl_InitStubs ( interp, "8.6", 0 ) == NULL ) return TCL_ERROR;
    
    GtkFfi_InitHandles();
	dlopen ( "libgdk-4.so", RTLD_NOW | RTLD_GLOBAL );
	dlopen ( "libGL.so.1", RTLD_NOW | RTLD_GLOBAL );
	dlopen ( "libGL.so", RTLD_NOW | RTLD_GLOBAL );
	dlopen ( "libOpenGL.so.0", RTLD_NOW | RTLD_GLOBAL );
	dlopen ( "libOpenGL.so", RTLD_NOW | RTLD_GLOBAL );
	dlopen ( "libGLESv2.so.2", RTLD_NOW | RTLD_GLOBAL );
	dlopen ( "libGLESv2.so", RTLD_NOW | RTLD_GLOBAL );
	dlopen ( "libX11.so.6", RTLD_NOW | RTLD_GLOBAL );

	Tcl_CreateNamespace ( interp, "gtk_ffi", NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::call", GtkFfi_CallObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::dlopen", GtkFfi_DlopenObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::set_main_loop", GtkFfi_SetMainLoopObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::signal_connect", GtkFfi_SignalConnectObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::set_property", GtkFfi_SetPropObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_property", GtkFfi_GetPropObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_type_name", GtkFfi_GetTypeNameObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_text", GtkFfi_GetTextObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_markup", GtkFfi_GetMarkupObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_tag_names", GtkFfi_GetTagNamesObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_tree_cb", GtkFfi_GetTreeCBObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_flow_cb", GtkFfi_GetFlowCBObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_compare_cb", GtkFfi_GetCompareCBObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_filter_cb", GtkFfi_GetFilterCBObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_async_cb", GtkFfi_GetAsyncCBObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_free_cb", GtkFfi_GetFreeCBObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::malloc", GtkFfi_MallocObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::free", GtkFfi_FreeObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::memset", GtkFfi_MemsetObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::put_data", GtkFfi_PutDataObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::peek", GtkFfi_PeekObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::new_string_object_sorter", GtkFfi_NewStringObjectSorterObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::new_async_data", GtkFfi_NewAsyncDataObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::dump", GtkFfi_DumpObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::monitor_geometry", GtkFfi_MonitorGeometryObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_builder_objects", GtkFfi_BuilderGetObjectsObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::builder_set_tcl_scope", GtkFfi_BuilderSetTclScopeObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::add_tick_callback", GtkFfi_AddTickCallbackObjCmd, NULL, NULL );
	Tcl_CreateTimerHandler ( 20, GlibTimerProc, NULL );
	Tcl_CreateObjCommand ( interp, "gcl::glUniform1f", GtkFfi_GlUniform1fObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gcl::glUniformMatrix4fv", GtkFfi_GlUniformMatrix4fvObjCmd, NULL, NULL );
	Tcl_PkgProvide ( interp, "gtk4tcl", "1.0.0" );
	return TCL_OK;
}
