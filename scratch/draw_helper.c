static void GtkFfi_DrawCallback ( GtkDrawingArea *drawing_area, cairo_t *cr, int width, int height, gpointer user_data ) {
	TclSignalData *sd = ( TclSignalData * ) user_data;
	Tcl_Obj *cmd = Tcl_DuplicateObj ( sd->script ); Tcl_IncrRefCount ( cmd );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewLongObj ( ( long ) drawing_area ) );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewLongObj ( ( long ) cr ) );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewIntObj ( width ) );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewIntObj ( height ) );
	if ( Tcl_EvalObjEx ( sd->interp, cmd, TCL_EVAL_GLOBAL ) != TCL_OK ) {
		fprintf ( stderr, "Tcl Error in draw callback: %s\n", Tcl_GetStringResult ( sd->interp ) );
	}
	Tcl_DecrRefCount ( cmd );
}

static void GtkFfi_DrawCallbackFree ( gpointer data ) {
	TclSignalData *sd = ( TclSignalData * ) data;
	Tcl_DecrRefCount ( sd->script );
	free ( sd );
}

static int GtkFfi_SetDrawFuncObjCmd ( ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[] ) {
	if ( objc != 3 ) { Tcl_WrongNumArgs ( interp, 1, objv, "drawingAreaPointer script" ); return TCL_ERROR; }
	long ptrVal; Tcl_GetLongFromObj ( interp, objv[1], &ptrVal );
	TclSignalData *sd = malloc ( sizeof ( TclSignalData ) ); sd->interp = interp; sd->script = objv[2]; Tcl_IncrRefCount ( sd->script );
	gtk_drawing_area_set_draw_func ( ( GtkDrawingArea* ) ptrVal, GtkFfi_DrawCallback, sd, GtkFfi_DrawCallbackFree );
	return TCL_OK;
}
