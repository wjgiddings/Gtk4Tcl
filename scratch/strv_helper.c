int GtkFfi_GetStrvItemObjCmd ( ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[] )
{
	if ( objc != 3 ) { Tcl_WrongNumArgs ( interp, 1, objv, "ptr index" ); return TCL_ERROR; }
	void *ptr; int index;
	if ( Tcl_GetWideIntFromObj ( interp, objv[1], (Tcl_WideInt*)&ptr ) != TCL_OK ) return TCL_ERROR;
	if ( Tcl_GetIntFromObj ( interp, objv[2], &index ) != TCL_OK ) return TCL_ERROR;
	if ( ptr == NULL ) { Tcl_SetObjResult ( interp, Tcl_NewStringObj ( "", -1 ) ); return TCL_OK; }
	char **strv = (char**)ptr;
	if ( strv[index] == NULL ) { Tcl_SetObjResult ( interp, Tcl_NewStringObj ( "", -1 ) ); return TCL_OK; }
	Tcl_SetObjResult ( interp, Tcl_NewStringObj ( strv[index], -1 ) );
	return TCL_OK;
}
