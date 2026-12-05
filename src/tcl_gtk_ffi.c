/*
 * Gtk4Tcl - A modern GTK4 bridge for Tcl.
 * Copyright 2026 William Giddings <gtk4tcl@gmail.com>
 * 
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 3 of the License, or
 * (at your option) any later version.
 * 
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 * 
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
 * MA 02110-1301, USA.
 */

#ifndef _WIN32
#define _GNU_SOURCE
#endif
#include <tcl.h>
#include <ffi.h>
#include <stdint.h>
#include <stddef.h>
#include <gtk/gtk.h>
#include <string.h>
#include <stdlib.h>
#include <stdio.h>

#if TCL_MAJOR_VERSION < 9
typedef int Tcl_Size;
#endif

#ifdef _WIN32
#  include <epoxy/gl.h>
#  include "../win32/platform_win.h"
#else
#  ifndef HAVE_X11
#    define HAVE_X11 1
#  endif
#  ifndef HAVE_VTE
#    define HAVE_VTE 1
#  endif
#  define GCL_EXPORT __attribute__((visibility("default")))
#  define GL_GLEXT_PROTOTYPES
#  include <GL/gl.h>
#  include <dlfcn.h>
#  ifdef HAVE_VTE
#    include <vte/vte.h>
#  endif
#  ifdef HAVE_X11
#    include <X11/Xlib.h>
#  endif
#endif

#ifndef _WIN32
static void *gtk_handle = NULL;
static void *gobject_handle = NULL;
static void *gio_handle = NULL;
static void *webkit_handle = NULL;
static void *rsvg_handle = NULL;
static void *cairo_handle = NULL;

#ifdef HAVE_X11
static int GtkFfi_IgnoreXErrors(Display *display, XErrorEvent *event) {
    return 0;
}
#endif
#endif

static void GtkFfi_InitHandles() {
#ifdef _WIN32
    gcl_win_init_modules();
#else
    if (gtk_handle) return;
    gtk_handle = dlopen("libgtk-4.so.1", RTLD_NOW | RTLD_GLOBAL);
    if (!gtk_handle) gtk_handle = dlopen("libgtk-4.so", RTLD_NOW | RTLD_GLOBAL);
    webkit_handle = dlopen("libwebkitgtk-6.0.so.4", RTLD_NOW | RTLD_GLOBAL);
    gobject_handle = dlopen("libgobject-2.0.so.0", RTLD_NOW | RTLD_GLOBAL);
    gio_handle = dlopen("libgio-2.0.so.0", RTLD_NOW | RTLD_GLOBAL);
    rsvg_handle = dlopen("librsvg-2.so.2", RTLD_NOW | RTLD_GLOBAL);
    if (!rsvg_handle) rsvg_handle = dlopen("librsvg-2.so", RTLD_NOW | RTLD_GLOBAL);
    cairo_handle = dlopen("libcairo.so.2", RTLD_NOW | RTLD_GLOBAL);
    if (!cairo_handle) cairo_handle = dlopen("libcairo.so", RTLD_NOW | RTLD_GLOBAL);
#ifdef HAVE_X11
    XSetErrorHandler(GtkFfi_IgnoreXErrors);
#endif
#endif
}

typedef struct {
	Tcl_Interp *interp;
	Tcl_Obj *script;
} TclSignalData;

static void GlibTimerProc ( ClientData data )
{
	g_main_context_iteration ( NULL, FALSE );
	Tcl_CreateTimerHandler ( 20, GlibTimerProc, data );
}

/* Helper to convert type string to ffi_type */
static ffi_type* GetFfiType ( const char *typeName )
{
	if ( strcmp ( typeName, "void" ) == 0 ) return &ffi_type_void;
	if ( strcmp ( typeName, "int" ) == 0 ) return &ffi_type_sint;
	if ( strcmp ( typeName, "uint" ) == 0 ) return &ffi_type_uint;
	if ( strcmp ( typeName, "long" ) == 0 ) return &ffi_type_slong;
	if ( strcmp ( typeName, "ulong" ) == 0 ) return &ffi_type_ulong;
	if ( strcmp ( typeName, "float" ) == 0 ) return &ffi_type_float;
	if ( strcmp ( typeName, "double" ) == 0 ) return &ffi_type_double;
	if ( strcmp ( typeName, "string" ) == 0 ) return &ffi_type_pointer;
	if ( strcmp ( typeName, "pointer" ) == 0 ) return &ffi_type_pointer;
	if ( strcmp ( typeName, "bool" ) == 0 ) return &ffi_type_sint;
	if ( strcmp ( typeName, "int64" ) == 0 ) return &ffi_type_sint64;
	if ( strcmp ( typeName, "uint64" ) == 0 ) return &ffi_type_uint64;
	if ( strcmp ( typeName, "gtype" ) == 0 ) return (sizeof(GType) == 8 ? &ffi_type_uint64 : &ffi_type_uint32);
	if ( strcmp ( typeName, "size" ) == 0 ) return (sizeof(size_t) == 8 ? &ffi_type_uint64 : &ffi_type_uint32);
	if ( strcmp ( typeName, "ssize" ) == 0 ) return (sizeof(ptrdiff_t) == 8 ? &ffi_type_sint64 : &ffi_type_sint32);
	return &ffi_type_void;
}

/* Internal marker types */
#define TYPE_VOID 0
#define TYPE_INT 1
#define TYPE_DOUBLE 2
#define TYPE_POINTER 3
#define TYPE_STRING 4
#define TYPE_INT64 5
#define TYPE_LONG 6
#define TYPE_ULONG 7
#define TYPE_UINT64 8

static int GetInternalType ( const char *name )
{
	if ( strcmp ( name, "void" ) == 0 ) return TYPE_VOID;
	if ( strcmp ( name, "uint" ) == 0 ) return TYPE_INT;
	if ( strcmp ( name, "int" ) == 0 ) return TYPE_INT;
	if ( strcmp ( name, "ulong" ) == 0 ) return TYPE_ULONG;
	if ( strcmp ( name, "long" ) == 0 ) return TYPE_LONG;
	if ( strcmp ( name, "bool" ) == 0 ) return TYPE_INT;
	if ( strcmp ( name, "double" ) == 0 ) return TYPE_DOUBLE;
	if ( strcmp ( name, "float" ) == 0 ) return TYPE_DOUBLE;
	if ( strcmp ( name, "pointer" ) == 0 ) return TYPE_POINTER;
	if ( strcmp ( name, "string" ) == 0 ) return TYPE_STRING;
	if ( strcmp ( name, "int64" ) == 0 ) return TYPE_INT64;
	if ( strcmp ( name, "uint64" ) == 0 ) return TYPE_UINT64;
	if ( strcmp ( name, "gtype" ) == 0 ) return (sizeof(GType) == 8 ? TYPE_UINT64 : TYPE_INT);
	if ( strcmp ( name, "size" ) == 0 ) return (sizeof(size_t) == 8 ? TYPE_UINT64 : TYPE_INT);
	if ( strcmp ( name, "ssize" ) == 0 ) return (sizeof(ptrdiff_t) == 8 ? TYPE_INT64 : TYPE_INT);
	return TYPE_VOID;
}

static int is_pango_tag ( const char *tagName )
{
	if ( tagName == NULL ) return 0;
	int i = strlen ( tagName ) ;
	if ( i < 2 ) return 0;
	if ( tagName[0] == '<' && tagName[i - 1] == '>' ) return 1;
	return 0;
}

static char* get_pango_name ( GtkTextTag *tag )
{
	char *name = NULL;
	g_object_get ( G_OBJECT ( tag ), "name", &name, NULL );

	if ( name && is_pango_tag ( name ) ) {
		return name; /* Return allocated string */
	}
	if ( name ) g_free ( name );

	/* Check attributes for anonymous tags */
	int weight = 0, style = 0, underline = 0, strikethrough = 0;
	g_object_get ( G_OBJECT ( tag ), "weight", &weight, "style", &style, "underline", &underline, "strikethrough", &strikethrough, NULL );

	if ( weight == 700 ) return g_strdup ( "<b>" );
	if ( style == 2 ) return g_strdup ( "<i>" );
	if ( underline == 1 ) return g_strdup ( "<u>" );
	if ( strikethrough ) return g_strdup ( "<s>" );

	return NULL;
}

static int GtkFfi_GetMarkupObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] )
{
	if ( objc != 4 ) {
		Tcl_WrongNumArgs ( interp, 1, objv, "buffer_ptr start_iter_ptr end_iter_ptr" );
		return TCL_ERROR;
	}

	Tcl_WideInt buf_ptr, start_ptr, end_ptr;
	Tcl_GetWideIntFromObj ( interp, objv[1], &buf_ptr );
	Tcl_GetWideIntFromObj ( interp, objv[2], &start_ptr );
	Tcl_GetWideIntFromObj ( interp, objv[3], &end_ptr );

	GtkTextBuffer *buffer = ( GtkTextBuffer * ) buf_ptr;
	GtkTextIter *start = ( GtkTextIter * ) start_ptr;
	GtkTextIter *end = ( GtkTextIter * ) end_ptr;

	GtkTextIter iter, iter2;
	GList *ON_TAGS_LIST = NULL;
	GString *markUpString = g_string_new ( "" );

	iter = *start;
	iter2 = *start;

	/* Initial tags */
	GSList *initial_tags = gtk_text_iter_get_tags ( start );
	for ( GSList *l = initial_tags; l != NULL; l = l->next ) {
		char *pName = get_pango_name ( GTK_TEXT_TAG ( l->data ) );
		if ( pName ) {
			ON_TAGS_LIST = g_list_append ( ON_TAGS_LIST, pName );
			g_string_append ( markUpString, pName );
		}
	}
	g_slist_free ( initial_tags );

	while ( !gtk_text_iter_equal ( &iter, end ) ) {
		GSList *offList = gtk_text_iter_get_toggled_tags ( &iter, FALSE );
		GSList *onList = gtk_text_iter_get_toggled_tags ( &iter, TRUE );

		/* Handle OFF tags */
		if ( offList != NULL ) {
			for ( GList *q = g_list_last ( ON_TAGS_LIST ); q != NULL; q = q->prev ) {
				const char *tagName = ( const char * ) q->data;
				if ( strncmp ( tagName, "<span", 5 ) == 0 ) g_string_append ( markUpString, "</span>" );
				else { g_string_append ( markUpString, "</" ); g_string_append ( markUpString, tagName + 1 ); }
			}
			for ( GSList *q = offList; q != NULL; q = q->next ) {
				char *pName = get_pango_name ( GTK_TEXT_TAG ( q->data ) );
				if ( pName ) {
					GList *found = g_list_find_custom ( ON_TAGS_LIST, pName, ( GCompareFunc ) strcmp );
					if ( found ) { g_free ( found->data ); ON_TAGS_LIST = g_list_delete_link ( ON_TAGS_LIST, found ); }
					g_free ( pName );
				}
			}
			for ( GList *q = ON_TAGS_LIST; q != NULL; q = q->next ) g_string_append ( markUpString, ( const char * ) q->data );
			g_slist_free ( offList );
		}

		/* Handle ON tags */
		if ( onList != NULL ) {
			for ( GSList *l = onList; l != NULL; l = l->next ) {
				char *pName = get_pango_name ( GTK_TEXT_TAG ( l->data ) );
				if ( pName ) {
					int found = 0;
					for ( GList *m = ON_TAGS_LIST; m != NULL; m = m->next ) {
						if ( strcmp ( m->data, pName ) == 0 ) { found = 1; break; }
					}
					if ( !found ) {
						ON_TAGS_LIST = g_list_append ( ON_TAGS_LIST, pName );
						g_string_append ( markUpString, pName );
					} else g_free ( pName );
				}
			}
			g_slist_free ( onList );
		}

		gtk_text_iter_forward_cursor_position ( &iter2 );
		char *ch = gtk_text_buffer_get_text ( buffer, &iter, &iter2, FALSE );
		if ( ch ) {
			char *escaped = g_markup_escape_text ( ch, -1 );
			g_string_append ( markUpString, escaped );
			g_free ( escaped );
			g_free ( ch );
		}
		gtk_text_iter_forward_cursor_position ( &iter );
		iter2 = iter;
	}

	for ( GList *q = g_list_last ( ON_TAGS_LIST ); q != NULL; q = q->prev ) {
		const char *tagName = ( const char * ) q->data;
		if ( strncmp ( tagName, "<span", 5 ) == 0 ) g_string_append ( markUpString, "</span>" );
		else { g_string_append ( markUpString, "</" ); g_string_append ( markUpString, tagName + 1 ); }
	}

	Tcl_SetObjResult ( interp, Tcl_NewStringObj ( markUpString->str, -1 ) );
	g_list_free_full ( ON_TAGS_LIST, g_free );
	g_string_free ( markUpString, TRUE );
	return TCL_OK;
}

static int GtkFfi_DumpObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] )
{
	if ( objc != 2 ) { Tcl_WrongNumArgs ( interp, 1, objv, "buffer_ptr" ); return TCL_ERROR; }
	Tcl_WideInt buf_ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &buf_ptr );
	GtkTextBuffer *buffer = ( GtkTextBuffer * ) buf_ptr;
	GtkTextIter iter, next;
	gtk_text_buffer_get_start_iter ( buffer, &iter );
	Tcl_Obj *resList = Tcl_NewListObj ( 0, NULL );
	while ( !gtk_text_iter_is_end ( &iter ) ) {
		next = iter;
		if ( !gtk_text_iter_forward_to_tag_toggle ( &next, NULL ) ) gtk_text_buffer_get_end_iter ( buffer, &next );
		char *text = gtk_text_buffer_get_text ( buffer, &iter, &next, FALSE );
		GSList *tags = gtk_text_iter_get_tags ( &iter );
		Tcl_Obj *tagList = Tcl_NewListObj ( 0, NULL );
		for ( GSList *l = tags; l != NULL; l = l->next ) {
			char *pName = get_pango_name ( GTK_TEXT_TAG ( l->data ) );
			if ( pName ) { Tcl_ListObjAppendElement ( interp, tagList, Tcl_NewStringObj ( pName, -1 ) ); g_free ( pName ); }
		}
		g_slist_free ( tags );
		Tcl_Obj *pair = Tcl_NewListObj ( 0, NULL );
		Tcl_ListObjAppendElement ( interp, pair, Tcl_NewStringObj ( text, -1 ) );
		Tcl_ListObjAppendElement ( interp, pair, tagList );
		Tcl_ListObjAppendElement ( interp, resList, pair );
		g_free ( text );
		iter = next;
	}
	Tcl_SetObjResult ( interp, resList );
	return TCL_OK;
}

static int GtkFfi_CallObjCmd ( ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[] )
{
	if ( objc < 3 || ( objc - 3 ) % 2 != 0 ) { Tcl_WrongNumArgs ( interp, 1, objv, "symbolName returnType ?argType argValue ...?" ); return TCL_ERROR; }
	const char *symbolName = Tcl_GetString ( objv[1] );
	const char *retTypeName = Tcl_GetString ( objv[2] );
#ifdef _WIN32
	int is_indirect = 0;
	void *funcPtr = gcl_win_resolve_symbol ( symbolName, &is_indirect );
	(void)is_indirect;
#else
	void *funcPtr = dlsym ( webkit_handle, symbolName ); if ( !funcPtr ) funcPtr = dlsym ( gtk_handle, symbolName ); if ( !funcPtr ) funcPtr = dlsym ( gobject_handle, symbolName ); if ( !funcPtr ) funcPtr = dlsym ( gio_handle, symbolName ); if ( !funcPtr ) funcPtr = dlsym ( rsvg_handle, symbolName ); if ( !funcPtr ) funcPtr = dlsym ( cairo_handle, symbolName ); if ( !funcPtr ) funcPtr = dlsym ( RTLD_DEFAULT, symbolName );
	if ( !funcPtr ) funcPtr = dlsym ( gtk_handle, symbolName );
	if ( !funcPtr ) funcPtr = dlsym ( gobject_handle, symbolName );
	if ( !funcPtr ) funcPtr = dlsym ( gio_handle, symbolName );
#endif
	if ( !funcPtr ) { Tcl_SetObjResult ( interp, Tcl_ObjPrintf ( "could not resolve symbol: %s", symbolName ) ); return TCL_ERROR; }
	int nargs = ( objc - 3 ) / 2;
	ffi_type **argTypes = malloc ( sizeof ( ffi_type* ) * ( nargs > 0 ? nargs : 1 ) );
	void **argValues = malloc ( sizeof ( void* ) * ( nargs > 0 ? nargs : 1 ) );
	void **values = malloc ( sizeof ( void* ) * ( nargs > 0 ? nargs : 1 ) );
	ffi_type *retType = GetFfiType ( retTypeName );
	for ( int i = 0; i < nargs; i++ ) {
		const char *argTypeName = Tcl_GetString ( objv[3 + i * 2] );
		Tcl_Obj *argValObj = objv[4 + i * 2];
		argTypes[i] = GetFfiType ( argTypeName );
		void *p = calloc ( 1, 64 ); values[i] = p;
		if ( strcmp ( argTypeName, "int" ) == 0 ) { int val = 0; Tcl_GetIntFromObj ( interp, argValObj, &val ); * ( int* ) p = val; argValues[i] = p; }
		else if ( strcmp ( argTypeName, "uint" ) == 0 ) { int val = 0; Tcl_GetIntFromObj ( interp, argValObj, &val ); * ( unsigned int* ) p = ( unsigned int ) val; argValues[i] = p; }
		else if ( strcmp ( argTypeName, "long" ) == 0 ) { Tcl_WideInt val = 0; Tcl_GetWideIntFromObj ( interp, argValObj, &val ); * ( long* ) p = (long)val; argValues[i] = p; }
		else if ( strcmp ( argTypeName, "ulong" ) == 0 ) { Tcl_WideInt val = 0; Tcl_GetWideIntFromObj ( interp, argValObj, &val ); * ( unsigned long* ) p = ( unsigned long ) val; argValues[i] = p; }
		else if ( strcmp ( argTypeName, "float" ) == 0 ) { double val = 0.0; Tcl_GetDoubleFromObj ( interp, argValObj, &val ); * ( float* ) p = ( float ) val; argValues[i] = p; }
		else if ( strcmp ( argTypeName, "double" ) == 0 ) { double val = 0.0; Tcl_GetDoubleFromObj ( interp, argValObj, &val ); * ( double* ) p = val; argValues[i] = p; }
		else if ( strcmp ( argTypeName, "string" ) == 0 ) { char *val = Tcl_GetString ( argValObj ); * ( char** ) p = val; argValues[i] = p; }
		else if ( strcmp ( argTypeName, "pointer" ) == 0 ) {
			Tcl_WideInt val = 0;
			if ( Tcl_GetWideIntFromObj ( NULL, argValObj, &val ) == TCL_OK ) {
				* ( void** ) p = ( void* )( intptr_t ) val;
			} else {
				const char *str = Tcl_GetString ( argValObj );
				if ( str[0] == '0' && ( str[1] == 'x' || str[1] == 'X' ) ) {
					* ( void** ) p = ( void* )( uintptr_t ) strtoull ( str, NULL, 16 );
				} else {
					Tcl_Size len;
					unsigned char *bytes = Tcl_GetByteArrayFromObj ( argValObj, &len );
					* ( void** ) p = ( void* ) bytes;
				}
			}
			argValues[i] = p;
		}
		else if ( strcmp ( argTypeName, "bool" ) == 0 ) { int val = 0; Tcl_GetBooleanFromObj ( interp, argValObj, &val ); * ( int* ) p = val; argValues[i] = p; }
		else if ( strcmp ( argTypeName, "int64" ) == 0 ) { Tcl_WideInt val = 0; Tcl_GetWideIntFromObj ( interp, argValObj, &val ); * ( int64_t* ) p = ( int64_t ) val; argValues[i] = p; }
		else if ( strcmp ( argTypeName, "uint64" ) == 0 ) { Tcl_WideInt val = 0; Tcl_GetWideIntFromObj ( interp, argValObj, &val ); * ( uint64_t* ) p = ( uint64_t ) val; argValues[i] = p; }
		else if ( strcmp ( argTypeName, "gtype" ) == 0 ) { Tcl_WideInt val = 0; Tcl_GetWideIntFromObj ( interp, argValObj, &val ); * ( GType* ) p = ( GType ) val; argValues[i] = p; }
		else if ( strcmp ( argTypeName, "size" ) == 0 ) { Tcl_WideInt val = 0; Tcl_GetWideIntFromObj ( interp, argValObj, &val ); * ( size_t* ) p = ( size_t ) val; argValues[i] = p; }
		else if ( strcmp ( argTypeName, "ssize" ) == 0 ) { Tcl_WideInt val = 0; Tcl_GetWideIntFromObj ( interp, argValObj, &val ); * ( ptrdiff_t* ) p = ( ptrdiff_t ) val; argValues[i] = p; }
	}
	ffi_cif cif;
	if ( ffi_prep_cif ( &cif, FFI_DEFAULT_ABI, nargs, retType, argTypes ) != FFI_OK ) {
		for ( int i = 0; i < nargs; i++ ) free ( values[i] );
		free ( argTypes ); free ( argValues ); free ( values );
		Tcl_SetObjResult ( interp, Tcl_NewStringObj ( "ffi_prep_cif failed", -1 ) ); return TCL_ERROR;
	}
	void *rc = calloc ( 1, 64 ); ffi_call ( &cif, FFI_FN ( funcPtr ), rc, argValues );
	int intRetType = GetInternalType ( retTypeName );
	if ( intRetType == TYPE_VOID ) Tcl_ResetResult ( interp );
	else if (intRetType == TYPE_POINTER) {
		Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt )( intptr_t ) * ( void** ) rc ) );
	}
	else if ( intRetType == TYPE_LONG ) {
		Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) * ( long* ) rc ) );
	}
	else if ( intRetType == TYPE_ULONG ) {
		Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) * ( unsigned long* ) rc ) );
	}
	else if ( intRetType == TYPE_INT ) {
        if (retType == &ffi_type_uint || retType == &ffi_type_uint32) Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) * ( unsigned int* ) rc ) );
        else Tcl_SetObjResult ( interp, Tcl_NewIntObj ( * ( int* ) rc ) );
    }
	else if ( intRetType == TYPE_DOUBLE ) {
		if ( retType == &ffi_type_float ) Tcl_SetObjResult ( interp, Tcl_NewDoubleObj ( * ( float* ) rc ) );
		else Tcl_SetObjResult ( interp, Tcl_NewDoubleObj ( * ( double* ) rc ) );
	}
	else if ( intRetType == TYPE_STRING ) { char *s = * ( char** ) rc; Tcl_SetObjResult ( interp, Tcl_NewStringObj ( s ? s : "", -1 ) ); }
	else if ( intRetType == TYPE_INT64 ) Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) * ( int64_t* ) rc ) );
	else if ( intRetType == TYPE_UINT64 ) Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) * ( uint64_t* ) rc ) );
	for ( int i = 0; i < nargs; i++ ) free ( values[i] );
	free ( argTypes ); free ( argValues ); free ( values ); free ( rc );
	return TCL_OK;
}


static int GtkFfi_SetPropObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] )
{
	if ( objc != 5 ) { Tcl_WrongNumArgs ( interp, 1, objv, "pointer propertyName type value" ); return TCL_ERROR; }
	Tcl_WideInt ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr );
	const char *prop = Tcl_GetString ( objv[2] );
	const char *type = Tcl_GetString ( objv[3] );
	GValue val = G_VALUE_INIT;
	if ( strcmp ( type, "string" ) == 0 ) { g_value_init ( &val, G_TYPE_STRING ); g_value_set_string ( &val, Tcl_GetString ( objv[4] ) ); }
	else if ( strcmp ( type, "int" ) == 0 ) { int v; Tcl_GetIntFromObj ( interp, objv[4], &v ); g_value_init ( &val, G_TYPE_INT ); g_value_set_int ( &val, v ); }
	else if ( strcmp ( type, "uint" ) == 0 ) { int v; Tcl_GetIntFromObj ( interp, objv[4], &v ); g_value_init ( &val, G_TYPE_UINT ); g_value_set_uint ( &val, ( unsigned int ) v ); }
	else if ( strcmp ( type, "ulong" ) == 0 ) { Tcl_WideInt v; Tcl_GetWideIntFromObj ( interp, objv[4], &v ); g_value_init ( &val, G_TYPE_ULONG ); g_value_set_ulong ( &val, ( unsigned long ) v ); }
	else if ( strcmp ( type, "bool" ) == 0 ) { int v; Tcl_GetBooleanFromObj ( interp, objv[4], &v ); g_value_init ( &val, G_TYPE_BOOLEAN ); g_value_set_boolean ( &val, v ); }
	else if ( strcmp ( type, "double" ) == 0 ) { double v; Tcl_GetDoubleFromObj ( interp, objv[4], &v ); g_value_init ( &val, G_TYPE_DOUBLE ); g_value_set_double ( &val, v ); }
	else if ( strcmp ( type, "float" ) == 0 ) { double v; Tcl_GetDoubleFromObj ( interp, objv[4], &v ); g_value_init ( &val, G_TYPE_FLOAT ); g_value_set_float ( &val, ( float ) v ); }
	else if ( strcmp ( type, "pointer" ) == 0 ) { Tcl_WideInt v; Tcl_GetWideIntFromObj ( interp, objv[4], &v ); g_value_init ( &val, G_TYPE_POINTER ); g_value_set_pointer ( &val, ( void* ) v ); }
	else if ( strcmp ( type, "strv" ) == 0 ) {
		Tcl_Size objc2;
		Tcl_Obj **objv2;
		Tcl_ListObjGetElements ( interp, objv[4], &objc2, &objv2 );
		char **strv = g_new0 ( char *, objc2 + 1 );
		for ( Tcl_Size i = 0; i < objc2; i++ ) strv[i] = g_strdup ( Tcl_GetString ( objv2[i] ) );
		g_value_init ( &val, G_TYPE_STRV );
		g_value_set_static_boxed ( &val, strv );
		g_object_set_property ( G_OBJECT ( (gpointer)(intptr_t)ptr ), prop, &val );
		g_strfreev ( strv );
		g_value_unset ( &val );
		return TCL_OK;
	}
	else if ( strcmp ( type, "object" ) == 0 ) { Tcl_WideInt v; Tcl_GetWideIntFromObj ( interp, objv[4], &v ); g_value_init ( &val, G_TYPE_OBJECT ); g_value_set_object ( &val, ( void* ) v ); }
	else if ( strcmp ( type, "rgba" ) == 0 ) {
		GdkRGBA color;
		const char *s = Tcl_GetString ( objv[4] );
		if ( gdk_rgba_parse ( &color, s ) ) {
			g_value_init ( &val, gdk_rgba_get_type () );
			g_value_set_boxed ( &val, &color );
		} else {
			Tcl_SetObjResult ( interp, Tcl_ObjPrintf ( "could not parse color: %s", s ) );
			return TCL_ERROR;
		}
	}
	g_object_set_property ( G_OBJECT ( (gpointer)(intptr_t)ptr ), prop, &val );
	g_value_unset ( &val );
	return TCL_OK;
}

static int GtkFfi_GetPropObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] )
{
	if ( objc != 4 ) { Tcl_WrongNumArgs ( interp, 1, objv, "pointer propertyName type" ); return TCL_ERROR; }
	Tcl_WideInt ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr );
	const char *prop = Tcl_GetString ( objv[2] );
	const char *type = Tcl_GetString ( objv[3] );
	GValue val = G_VALUE_INIT;
	if ( strcmp ( type, "string" ) == 0 ) g_value_init ( &val, G_TYPE_STRING );
	else if ( strcmp ( type, "int" ) == 0 ) g_value_init ( &val, G_TYPE_INT );
	else if ( strcmp ( type, "uint" ) == 0 ) g_value_init ( &val, G_TYPE_UINT );
	else if ( strcmp ( type, "ulong" ) == 0 ) g_value_init ( &val, G_TYPE_ULONG );
	else if ( strcmp ( type, "bool" ) == 0 ) g_value_init ( &val, G_TYPE_BOOLEAN );
	else if ( strcmp ( type, "double" ) == 0 ) g_value_init ( &val, G_TYPE_DOUBLE );
	else if ( strcmp ( type, "pointer" ) == 0 ) g_value_init ( &val, G_TYPE_POINTER );
	else if ( strcmp ( type, "object" ) == 0 ) g_value_init ( &val, G_TYPE_OBJECT );
	else if ( strcmp ( type, "rgba" ) == 0 ) g_value_init ( &val, gdk_rgba_get_type () );
	g_object_get_property ( G_OBJECT ( (gpointer)(intptr_t)ptr ), prop, &val );
	if ( G_VALUE_HOLDS_STRING ( &val ) ) Tcl_SetObjResult ( interp, Tcl_NewStringObj ( g_value_get_string ( &val ), -1 ) );
	else if ( G_VALUE_HOLDS_INT ( &val ) ) Tcl_SetObjResult ( interp, Tcl_NewIntObj ( g_value_get_int ( &val ) ) );
	else if ( G_VALUE_HOLDS_UINT ( &val ) ) Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) g_value_get_uint ( &val ) ) );
	else if ( G_VALUE_HOLDS_ULONG ( &val ) ) Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) g_value_get_ulong ( &val ) ) );
	else if ( G_VALUE_HOLDS_BOOLEAN ( &val ) ) Tcl_SetObjResult ( interp, Tcl_NewBooleanObj ( g_value_get_boolean ( &val ) ) );
	else if ( G_VALUE_HOLDS_DOUBLE ( &val ) ) Tcl_SetObjResult ( interp, Tcl_NewDoubleObj ( g_value_get_double ( &val ) ) );
	else if ( G_VALUE_HOLDS_POINTER ( &val ) ) Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) g_value_get_pointer ( &val ) ) );
	else if ( G_VALUE_HOLDS_OBJECT ( &val ) ) Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) g_value_get_object ( &val ) ) );
	else if ( G_VALUE_HOLDS ( &val, GDK_TYPE_RGBA ) ) {
		GdkRGBA *color = g_value_get_boxed ( &val );
		char *s = gdk_rgba_to_string ( color );
		Tcl_SetObjResult ( interp, Tcl_NewStringObj ( s, -1 ) );
		g_free ( s );
	}
	g_value_unset ( &val );
	return TCL_OK;
}

static int GtkFfi_HasPropObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] )
{
	if ( objc != 3 ) { Tcl_WrongNumArgs ( interp, 1, objv, "pointer propertyName" ); return TCL_ERROR; }
	Tcl_WideInt ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr );
	const char *prop = Tcl_GetString ( objv[2] );
	GObjectClass *class = G_OBJECT_GET_CLASS ( G_OBJECT ( (gpointer)(intptr_t)ptr ) );
	GParamSpec *spec = g_object_class_find_property ( class, prop );
	Tcl_SetObjResult ( interp, Tcl_NewBooleanObj ( spec != NULL ) );
	return TCL_OK;
}

static int GtkFfi_MallocObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) { int size; Tcl_GetIntFromObj ( interp, objv[1], &size ); Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) calloc ( 1, size ) ) ); return TCL_OK; }
static int GtkFfi_FreeObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) { Tcl_WideInt ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr ); free ( ( void* ) ptr ); return TCL_OK; }
static int GtkFfi_MemsetObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    if ( objc != 5 ) { Tcl_WrongNumArgs ( interp, 1, objv, "pointer offset type value" ); return TCL_ERROR; }
    Tcl_WideInt ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr );
    int offset; Tcl_GetIntFromObj ( interp, objv[2], &offset );
    const char *type = Tcl_GetString ( objv[3] );
    void *addr = ( void * ) ( ptr + offset );
    if ( strcmp ( type, "float" ) == 0 ) { double v; Tcl_GetDoubleFromObj ( interp, objv[4], &v ); * ( float * ) addr = ( float ) v; }
    else if ( strcmp ( type, "int" ) == 0 ) { int v; Tcl_GetIntFromObj ( interp, objv[4], &v ); * ( int * ) addr = v; }
    else if ( strcmp ( type, "uint" ) == 0 ) { Tcl_WideInt v; Tcl_GetWideIntFromObj ( interp, objv[4], &v ); * ( unsigned int * ) addr = ( unsigned int ) v; }
    else if ( strcmp ( type, "short" ) == 0 ) { int v; Tcl_GetIntFromObj ( interp, objv[4], &v ); * ( short * ) addr = ( short ) v; }
    else if ( strcmp ( type, "char" ) == 0 ) { int v; Tcl_GetIntFromObj ( interp, objv[4], &v ); * ( char * ) addr = ( char ) v; }
    else if ( strcmp ( type, "bool" ) == 0 ) { int v; Tcl_GetBooleanFromObj ( interp, objv[4], &v ); * ( int * ) addr = v; }
    else if ( strcmp ( type, "double" ) == 0 ) { double v; Tcl_GetDoubleFromObj ( interp, objv[4], &v ); * ( double * ) addr = v; }
    else if ( strcmp ( type, "pointer" ) == 0 ) { Tcl_WideInt v; Tcl_GetWideIntFromObj ( interp, objv[4], &v ); * ( void ** ) addr = ( void * ) v; }
    else if ( strcmp ( type, "int64" ) == 0 ) { Tcl_WideInt v; Tcl_GetWideIntFromObj ( interp, objv[4], &v ); * ( int64_t * ) addr = ( int64_t ) v; }
    return TCL_OK;
}


static int GtkFfi_PutDataObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    if ( objc != 3 ) { Tcl_WrongNumArgs ( interp, 1, objv, "pointer data" ); return TCL_ERROR; }
    Tcl_WideInt ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr );
    Tcl_Size len; unsigned char *bin = Tcl_GetByteArrayFromObj ( objv[2], &len );
    memcpy ( ( void * )( intptr_t ) ptr, bin, ( size_t ) len );
    return TCL_OK;
}

static int GtkFfi_PeekObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    if ( objc != 4 ) { Tcl_WrongNumArgs ( interp, 1, objv, "pointer offset type" ); return TCL_ERROR; }
    Tcl_WideInt ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr );
    int offset; Tcl_GetIntFromObj ( interp, objv[2], &offset );
    const char *type = Tcl_GetString ( objv[3] );
    void *addr = ( void * ) ( ptr + offset );
    if ( strcmp ( type, "float" ) == 0 ) { Tcl_SetObjResult ( interp, Tcl_NewDoubleObj ( ( double ) * ( float * ) addr ) ); }
    else if ( strcmp ( type, "int" ) == 0 ) { Tcl_SetObjResult ( interp, Tcl_NewIntObj ( * ( int * ) addr ) ); }
    else if ( strcmp ( type, "double" ) == 0 ) { Tcl_SetObjResult ( interp, Tcl_NewDoubleObj ( * ( double * ) addr ) ); }
    else if ( strcmp ( type, "pointer" ) == 0 ) { Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) * ( void ** ) addr ) ); }
    else if ( strcmp ( type, "int64" ) == 0 ) { Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( * ( int64_t * ) addr ) ); }
    return TCL_OK;
}


static int GtkFfi_GetTypeNameObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) { Tcl_WideInt ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr ); if ( !ptr ) return TCL_ERROR; Tcl_SetObjResult ( interp, Tcl_NewStringObj ( g_type_name ( ( ( GTypeInstance* ) ptr )->g_class->g_type ), -1 ) ); return TCL_OK; }
static int GtkFfi_GetTextObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) { Tcl_WideInt ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr ); GtkTextBuffer *buf = ( GtkTextBuffer * ) ptr; GtkTextIter s, e; gtk_text_buffer_get_start_iter ( buf, &s ); gtk_text_buffer_get_end_iter ( buf, &e ); char *t = gtk_text_buffer_get_text ( buf, &s, &e, FALSE ); Tcl_SetObjResult ( interp, Tcl_NewStringObj ( t, -1 ) ); g_free ( t ); return TCL_OK; }

static int GtkFfi_GetStrvItemObjCmd ( ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[] ) {
    if ( objc != 3 ) { Tcl_WrongNumArgs ( interp, 1, objv, "strvPtr index" ); return TCL_ERROR; }
    Tcl_WideInt ptrVal; Tcl_GetWideIntFromObj ( interp, objv[1], &ptrVal );
    int idx; Tcl_GetIntFromObj ( interp, objv[2], &idx );
    char **strv = ( char** ) ptrVal;
    if ( strv && strv[idx] ) {
        Tcl_SetObjResult ( interp, Tcl_NewStringObj ( strv[idx], -1 ) );
    } else {
        Tcl_SetObjResult ( interp, Tcl_NewStringObj ( "", -1 ) );
    }
    return TCL_OK;
}

static int GtkFfi_DlopenObjCmd ( ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[] ) {
    if ( objc != 2 ) { Tcl_WrongNumArgs ( interp, 1, objv, "path" ); return TCL_ERROR; }
    const char *path = Tcl_GetString ( objv[1] );
#ifdef _WIN32
    void *handle = gcl_win_dlopen ( path );
#else
    void *handle = dlopen ( path, RTLD_NOW | RTLD_GLOBAL );
#endif
    if ( !handle ) return TCL_ERROR;
    Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt )( intptr_t ) handle ) );
    return TCL_OK;
}

static gboolean GtkFfi_TickCallback ( GtkWidget *widget, GdkFrameClock *frame_clock, gpointer user_data ) {
	TclSignalData *sd = ( TclSignalData * ) user_data;
	Tcl_Obj *cmd = Tcl_DuplicateObj ( sd->script ); Tcl_IncrRefCount ( cmd );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewWideIntObj ( ( Tcl_WideInt ) widget ) );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewWideIntObj ( ( Tcl_WideInt ) frame_clock ) );
	if ( Tcl_EvalObjEx ( sd->interp, cmd, TCL_EVAL_GLOBAL ) != TCL_OK ) {
		Tcl_DecrRefCount ( cmd );
		return G_SOURCE_REMOVE;
	}
	int res = 1;
	Tcl_GetBooleanFromObj ( sd->interp, Tcl_GetObjResult ( sd->interp ), &res );
	Tcl_DecrRefCount ( cmd );
	return res ? G_SOURCE_CONTINUE : G_SOURCE_REMOVE;
}

static void GtkFfi_TickCallbackFree ( gpointer data ) {
	TclSignalData *sd = ( TclSignalData * ) data;
	Tcl_DecrRefCount ( sd->script );
	free ( sd );
}

static int GtkFfi_AddTickCallbackObjCmd ( ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[] ) {
	if ( objc != 3 ) { Tcl_WrongNumArgs ( interp, 1, objv, "widgetPointer script" ); return TCL_ERROR; }
	Tcl_WideInt ptrVal; Tcl_GetWideIntFromObj ( interp, objv[1], &ptrVal );
	TclSignalData *sd = malloc ( sizeof ( TclSignalData ) ); sd->interp = interp; sd->script = objv[2]; Tcl_IncrRefCount ( sd->script );
	guint id = gtk_widget_add_tick_callback ( ( GtkWidget* ) ptrVal, GtkFfi_TickCallback, sd, GtkFfi_TickCallbackFree );
	Tcl_SetObjResult ( interp, Tcl_NewIntObj ( id ) );
	return TCL_OK;
}

static Tcl_Obj* GtkFfi_GValueToObj ( Tcl_Interp *interp, const GValue *v ) {
	if ( v == NULL ) return Tcl_NewObj();
	GType type = G_VALUE_TYPE ( v );
	if ( type == G_TYPE_STRING ) return Tcl_NewStringObj ( g_value_get_string ( v ), -1 );
	if ( type == G_TYPE_INT ) return Tcl_NewIntObj ( g_value_get_int ( v ) );
	if ( type == G_TYPE_UINT ) return Tcl_NewWideIntObj ( ( Tcl_WideInt ) g_value_get_uint ( v ) );
	if ( type == G_TYPE_BOOLEAN ) return Tcl_NewBooleanObj ( g_value_get_boolean ( v ) );
	if ( type == G_TYPE_DOUBLE ) return Tcl_NewDoubleObj ( g_value_get_double ( v ) );
	if ( type == G_TYPE_FLOAT ) return Tcl_NewDoubleObj ( ( double ) g_value_get_float ( v ) );
	if ( g_type_is_a ( type, G_TYPE_OBJECT ) ) {
		GObject *obj = g_value_get_object ( v );
		if ( obj == NULL ) return Tcl_NewObj();
		return Tcl_NewWideIntObj ( ( Tcl_WideInt ) obj );
	}
	if ( type == G_TYPE_BOXED ) {
		gpointer p = g_value_get_boxed ( v );
		if ( p == NULL ) return Tcl_NewObj();
		if ( G_VALUE_HOLDS ( v, G_TYPE_BYTES ) ) {
			size_t len = 0;
			const char *data = g_bytes_get_data ( ( GBytes * ) p, &len );
			return Tcl_NewStringObj ( data, len );
		}
		if ( G_VALUE_HOLDS ( v, G_TYPE_STRV ) ) {
			char **strv = ( char ** ) p;
			Tcl_Obj *list = Tcl_NewListObj ( 0, NULL );
			for ( int i = 0; strv[i] != NULL; i++ ) {
				Tcl_ListObjAppendElement ( interp, list, Tcl_NewStringObj ( strv[i], -1 ) );
			}
			return list;
		}
		if ( G_VALUE_HOLDS ( v, GDK_TYPE_FILE_LIST ) ) {
			GSList *files = gdk_file_list_get_files ( ( GdkFileList * ) p );
			Tcl_Obj *list = Tcl_NewListObj ( 0, NULL );
			for ( GSList *l = files; l != NULL; l = l->next ) {
				char *path = g_file_get_path ( G_FILE ( l->data ) );
				if ( path ) {
					Tcl_ListObjAppendElement ( interp, list, Tcl_NewStringObj ( path, -1 ) );
					g_free ( path );
				}
			}
			return list;
		}
	}
	return Tcl_NewObj();
}

static int GtkFfi_ContentFormatsNewObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	if ( objc != 2 ) { Tcl_WrongNumArgs ( interp, 1, objv, "mimeTypeList" ); return TCL_ERROR; }
	Tcl_Size listObjc; Tcl_Obj **listObjv;
	if ( Tcl_ListObjGetElements ( interp, objv[1], &listObjc, &listObjv ) != TCL_OK ) return TCL_ERROR;
	GdkContentFormatsBuilder *builder = gdk_content_formats_builder_new ();
	for ( Tcl_Size i = 0; i < listObjc; i++ ) {
		gdk_content_formats_builder_add_mime_type ( builder, Tcl_GetString ( listObjv[i] ) );
	}
	GdkContentFormats *formats = gdk_content_formats_builder_free_to_formats ( builder );
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) formats ) );
	return TCL_OK;
}

static int GtkFfi_GTypeObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	if ( objc != 2 ) { Tcl_WrongNumArgs ( interp, 1, objv, "typeName" ); return TCL_ERROR; }
	const char *name = Tcl_GetString ( objv[1] );
	GType type = g_type_from_name ( name );
	if ( type == 0 ) {
		if ( strcmp ( name, "string" ) == 0 ) type = G_TYPE_STRING;
		else if ( strcmp ( name, "int" ) == 0 ) type = G_TYPE_INT;
		else if ( strcmp ( name, "bool" ) == 0 ) type = G_TYPE_BOOLEAN;
		else if ( strcmp ( name, "double" ) == 0 ) type = G_TYPE_DOUBLE;
		else if ( strcmp ( name, "filelist" ) == 0 ) type = GDK_TYPE_FILE_LIST;
		else if ( strcmp ( name, "strv" ) == 0 ) type = G_TYPE_STRV;
	}
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) type ) );
	return TCL_OK;
}

static int GtkFfi_ContentFormatsNewForTypeObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	if ( objc != 2 ) { Tcl_WrongNumArgs ( interp, 1, objv, "typeName" ); return TCL_ERROR; }
	const char *name = Tcl_GetString ( objv[1] );
	GType type = g_type_from_name ( name );
	if ( type == 0 ) {
		if ( strcmp ( name, "string" ) == 0 ) type = G_TYPE_STRING;
		else if ( strcmp ( name, "int" ) == 0 ) type = G_TYPE_INT;
		else if ( strcmp ( name, "bool" ) == 0 ) type = G_TYPE_BOOLEAN;
		else if ( strcmp ( name, "double" ) == 0 ) type = G_TYPE_DOUBLE;
	}
	if ( type == 0 ) { Tcl_SetObjResult ( interp, Tcl_NewStringObj ( "Unknown GType name", -1 ) ); return TCL_ERROR; }
	GdkContentFormats *formats = gdk_content_formats_new_for_gtype ( type );
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) formats ) );
	return TCL_OK;
}

static int GtkFfi_ContentFormatsNewUnionObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	if ( objc < 2 ) { Tcl_WrongNumArgs ( interp, 1, objv, "formats1 formats2 ..." ); return TCL_ERROR; }
	Tcl_WideInt p1 = 0; Tcl_GetWideIntFromObj ( interp, objv[1], &p1 );
	GdkContentFormatsBuilder *builder = gdk_content_formats_builder_new ();
	gdk_content_formats_builder_add_formats ( builder, ( GdkContentFormats * ) p1 );
	for ( int i = 2; i < objc; i++ ) {
		Tcl_WideInt p2 = 0; Tcl_GetWideIntFromObj ( interp, objv[i], &p2 );
		gdk_content_formats_builder_add_formats ( builder, ( GdkContentFormats * ) p2 );
	}
	GdkContentFormats *formats = gdk_content_formats_builder_free_to_formats ( builder );
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) formats ) );
	return TCL_OK;
}

static int GtkFfi_ContentProviderNewForStringObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	if ( objc != 2 ) { Tcl_WrongNumArgs ( interp, 1, objv, "text" ); return TCL_ERROR; }
	const char *text = Tcl_GetString ( objv[1] );
	GValue value = G_VALUE_INIT;
	g_value_init ( &value, G_TYPE_STRING );
	g_value_set_string ( &value, text );
	GdkContentProvider *provider = gdk_content_provider_new_for_value ( &value );
	g_value_unset ( &value );
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) provider ) );
	return TCL_OK;
}

static int GtkFfi_ContentProviderNewForBytesObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	if ( objc != 3 ) { Tcl_WrongNumArgs ( interp, 1, objv, "mimeType data" ); return TCL_ERROR; }
	const char *mime = Tcl_GetString ( objv[1] );
	Tcl_Size len = 0;
	const char *data_ptr = Tcl_GetStringFromObj ( objv[2], &len );
	GBytes *bytes = g_bytes_new ( data_ptr, ( gsize ) len );
	GdkContentProvider *provider = gdk_content_provider_new_for_bytes ( mime, bytes );
	g_bytes_unref ( bytes );
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt )( intptr_t ) provider ) );
	return TCL_OK;
}

static void TclSignalMarshal ( GClosure *closure, GValue *return_value, guint n_param_values, const GValue *param_values, gpointer invocation_hint, gpointer marshal_data ) {
	TclSignalData *sd = ( TclSignalData * ) closure->data;
	Tcl_Size script_objc; Tcl_Obj **script_objv;
	Tcl_ListObjGetElements ( sd->interp, sd->script, &script_objc, &script_objv );
	// fprintf ( stderr, "TCL_SIGNAL_MARSHAL: Executing script: %s\n", Tcl_GetString ( sd->script ) );
	Tcl_Size total_objc = script_objc + n_param_values;
	Tcl_Obj **objv = ( Tcl_Obj ** ) malloc ( sizeof ( Tcl_Obj * ) * total_objc );
	for ( Tcl_Size i = 0; i < script_objc; i++ ) objv[i] = script_objv[i];

	for ( guint i = 0; i < n_param_values; i++ ) {
		Tcl_Obj *arg = NULL;
		GType ptype = G_VALUE_TYPE ( &param_values[i] );
		(void)ptype;

		if ( G_VALUE_HOLDS_POINTER ( &param_values[i] ) || G_VALUE_HOLDS_OBJECT ( &param_values[i] ) ) {
			gpointer ptr = G_VALUE_HOLDS_POINTER ( &param_values[i] ) ? g_value_get_pointer ( &param_values[i] ) : g_value_get_object ( &param_values[i] );
			Tcl_Obj *ptrObj = Tcl_NewWideIntObj ( ( Tcl_WideInt ) ptr );
			const char *ptrKey = Tcl_GetString ( ptrObj );
			Tcl_Obj *cmdObj = Tcl_GetVar2Ex ( sd->interp, "gcl::ptr_to_cmd", ptrKey, TCL_NAMESPACE_ONLY | TCL_GLOBAL_ONLY );
			if ( cmdObj ) { arg = Tcl_DuplicateObj ( cmdObj ); } else { arg = ptrObj; }
		}
		else if ( G_VALUE_HOLDS_INT ( &param_values[i] ) ) arg = Tcl_NewIntObj ( g_value_get_int ( &param_values[i] ) );
		else if ( G_VALUE_HOLDS_UINT ( &param_values[i] ) ) arg = Tcl_NewWideIntObj ( (Tcl_WideInt) g_value_get_uint ( &param_values[i] ) );
		else if ( G_VALUE_HOLDS_ENUM ( &param_values[i] ) ) arg = Tcl_NewIntObj ( g_value_get_enum ( &param_values[i] ) );
		else if ( G_VALUE_HOLDS_FLAGS ( &param_values[i] ) ) arg = Tcl_NewWideIntObj ( (Tcl_WideInt) g_value_get_flags ( &param_values[i] ) );
		else if ( G_VALUE_HOLDS_DOUBLE ( &param_values[i] ) ) arg = Tcl_NewDoubleObj ( g_value_get_double ( &param_values[i] ) );
		else if ( G_VALUE_HOLDS_FLOAT ( &param_values[i] ) ) arg = Tcl_NewDoubleObj ( (double)g_value_get_float ( &param_values[i] ) );
		else if ( G_VALUE_HOLDS_STRING ( &param_values[i] ) ) arg = Tcl_NewStringObj ( g_value_get_string ( &param_values[i] ), -1 );
		else if ( G_VALUE_HOLDS ( &param_values[i], G_TYPE_VALUE ) ) {
			arg = GtkFfi_GValueToObj ( sd->interp, (GValue*)g_value_peek_pointer ( &param_values[i] ) );
		}
		else if ( G_VALUE_HOLDS ( &param_values[i], G_TYPE_BOXED ) ) {
			arg = Tcl_NewWideIntObj ( ( Tcl_WideInt ) g_value_get_boxed ( &param_values[i] ) );
		}
		else arg = Tcl_NewObj();
		objv[script_objc + i] = arg;
	}
	Tcl_Obj *cmd = Tcl_NewListObj ( total_objc, objv );
	Tcl_IncrRefCount ( cmd );
	if ( Tcl_EvalObjEx ( sd->interp, cmd, TCL_EVAL_GLOBAL ) != TCL_OK ) {
	}
	Tcl_DecrRefCount ( cmd );
	free ( objv );
	if ( return_value ) {
		GType rtype = G_VALUE_TYPE ( return_value );
		// fprintf ( stderr, "TCL_SIGNAL_MARSHAL: rtype=%s (%lu)\n", g_type_name(rtype), (unsigned long)rtype );
		if ( rtype == G_TYPE_BOOLEAN ) {
			int val = 1; 
			if ( Tcl_GetCharLength ( Tcl_GetObjResult ( sd->interp ) ) > 0 ) {
				Tcl_GetBooleanFromObj ( NULL, Tcl_GetObjResult ( sd->interp ), &val );
			}
			g_value_set_boolean ( return_value, val );
		}
		else if ( rtype == G_TYPE_INT ) {
			int val = 0; Tcl_GetIntFromObj ( NULL, Tcl_GetObjResult ( sd->interp ), &val );
			g_value_set_int ( return_value, val );
		}
		else if ( G_TYPE_IS_ENUM ( rtype ) ) {
			int val = 0; Tcl_GetIntFromObj ( NULL, Tcl_GetObjResult ( sd->interp ), &val );
			g_value_set_enum ( return_value, val );
		}
		else if ( G_TYPE_IS_FLAGS ( rtype ) ) {
			int val = 1; 
			if ( Tcl_GetCharLength ( Tcl_GetObjResult ( sd->interp ) ) > 0 ) {
				Tcl_GetIntFromObj ( NULL, Tcl_GetObjResult ( sd->interp ), &val );
			}
			g_value_set_flags ( return_value, val );
		}
		else if ( g_type_is_a ( rtype, G_TYPE_OBJECT ) ) {
			Tcl_WideInt val = 0; 
			const char *res_str = Tcl_GetString ( Tcl_GetObjResult ( sd->interp ) );
			(void)res_str;
			// fprintf ( stderr, "TCL_SIGNAL_MARSHAL: Raw result from Tcl: '%s'\n", res_str );
			if ( Tcl_GetWideIntFromObj ( NULL, Tcl_GetObjResult ( sd->interp ), &val ) != TCL_OK ) {
				// fprintf ( stderr, "TCL_SIGNAL_MARSHAL: Error converting result to WideInt\n" );
			}
			// fprintf ( stderr, "TCL_SIGNAL_MARSHAL: Setting object result: %p\n", (void*)val );
			g_value_set_object ( return_value, ( GObject * ) val );
		}
	}
}

static int GtkFfi_GValueInfoObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	if ( objc != 2 ) { Tcl_WrongNumArgs ( interp, 1, objv, "gvaluePtr" ); return TCL_ERROR; }
	Tcl_WideInt ptr = 0; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr );
	GValue *v = ( GValue * ) ptr;
	if ( v == NULL ) { Tcl_SetObjResult ( interp, Tcl_NewStringObj ( "NULL", -1 ) ); return TCL_OK; }
	Tcl_Obj *res = Tcl_NewListObj ( 0, NULL );
	Tcl_ListObjAppendElement ( interp, res, Tcl_NewStringObj ( "type", -1 ) );
	Tcl_ListObjAppendElement ( interp, res, Tcl_NewStringObj ( g_type_name ( G_VALUE_TYPE ( v ) ), -1 ) );
	Tcl_ListObjAppendElement ( interp, res, Tcl_NewStringObj ( "value", -1 ) );
	Tcl_ListObjAppendElement ( interp, res, GtkFfi_GValueToObj ( interp, v ) );
	Tcl_SetObjResult ( interp, res );
	return TCL_OK;
}

/* --- TclBuilderScope Implementation --- */

#define TCL_TYPE_BUILDER_SCOPE (tcl_builder_scope_get_type ())
G_DECLARE_FINAL_TYPE (TclBuilderScope, tcl_builder_scope, TCL, BUILDER_SCOPE, GObject)

struct _TclBuilderScope {
	GObject parent_instance;
	Tcl_Interp *interp;
	char *prefix;
};

static void TclSignalDataFinalize ( gpointer data, GClosure *closure ) { TclSignalData *sd = ( TclSignalData * ) data; Tcl_DecrRefCount ( sd->script ); free ( sd ); }

static GClosure * tcl_builder_scope_create_closure ( GtkBuilderScope *scope, GtkBuilder *builder, const char *function_name, GtkBuilderClosureFlags flags, GObject *object, GError **error ) {
	TclBuilderScope *self = TCL_BUILDER_SCOPE ( scope );
	Tcl_Obj *script;
	if ( self->prefix && strlen ( self->prefix ) > 0 ) {
		char *full_name = g_strdup_printf ( "%s%s", self->prefix, function_name );
		script = Tcl_NewStringObj ( full_name, -1 );
		g_free ( full_name );
	} else {
		script = Tcl_NewStringObj ( function_name, -1 );
	}
	Tcl_IncrRefCount ( script );
	TclSignalData *sd = malloc ( sizeof ( TclSignalData ) );
	sd->interp = self->interp;
	sd->script = script;
	GClosure *closure = g_closure_new_simple ( sizeof ( GClosure ), sd );
	g_closure_set_marshal ( closure, TclSignalMarshal );
	g_closure_add_finalize_notifier ( closure, sd, TclSignalDataFinalize );
	return closure;
}

static void tcl_builder_scope_scope_init ( GtkBuilderScopeInterface *iface ) {
	iface->create_closure = tcl_builder_scope_create_closure;
}

G_DEFINE_TYPE_WITH_CODE ( TclBuilderScope, tcl_builder_scope, G_TYPE_OBJECT, G_IMPLEMENT_INTERFACE ( GTK_TYPE_BUILDER_SCOPE, tcl_builder_scope_scope_init ) )

static void tcl_builder_scope_finalize ( GObject *object ) {
	TclBuilderScope *self = TCL_BUILDER_SCOPE ( object );
	g_free ( self->prefix );
	G_OBJECT_CLASS ( tcl_builder_scope_parent_class )->finalize ( object );
}

static void tcl_builder_scope_init ( TclBuilderScope *self ) {
	self->prefix = NULL;
}

static void tcl_builder_scope_class_init ( TclBuilderScopeClass *klass ) {
	G_OBJECT_CLASS ( klass )->finalize = tcl_builder_scope_finalize;
}

static int GtkFfi_BuilderSetTclScopeObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	if ( objc < 2 || objc > 3 ) { Tcl_WrongNumArgs ( interp, 1, objv, "builderPointer ?prefix?" ); return TCL_ERROR; }
	Tcl_WideInt ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr );
	GtkBuilder *builder = ( GtkBuilder * ) ptr;
	TclBuilderScope *scope = g_object_new ( TCL_TYPE_BUILDER_SCOPE, NULL );
	scope->interp = interp;
	scope->prefix = ( objc == 3 ) ? g_strdup ( Tcl_GetString ( objv[2] ) ) : NULL;
	gtk_builder_set_scope ( builder, GTK_BUILDER_SCOPE ( scope ) );
	g_object_unref ( scope );
	return TCL_OK;
}

static int GtkFfi_BuilderGetObjectsObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	if ( objc != 2 ) { Tcl_WrongNumArgs ( interp, 1, objv, "builderPointer" ); return TCL_ERROR; }
	Tcl_WideInt ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr );
	GtkBuilder *builder = ( GtkBuilder * ) ptr;
	GSList *objs = gtk_builder_get_objects ( builder );
	Tcl_Obj *res = Tcl_NewDictObj();
	for ( GSList *l = objs; l != NULL; l = l->next ) {
		GObject *obj = ( GObject * ) l->data;
		if ( GTK_IS_BUILDABLE ( obj ) ) {
			const char *id = gtk_buildable_get_buildable_id ( GTK_BUILDABLE ( obj ) );
			if ( id ) {
				Tcl_DictObjPut ( interp, res, Tcl_NewStringObj ( id, -1 ), Tcl_NewWideIntObj ( ( Tcl_WideInt ) obj ) );
			}
		}
	}
	g_slist_free ( objs );
	Tcl_SetObjResult ( interp, res );
	return TCL_OK;
}

static int GtkFfi_MonitorGeometryObjCmd ( ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[] ) {
    if ( objc < 2 ) return TCL_ERROR;
    Tcl_WideInt ptrVal; if ( Tcl_GetWideIntFromObj ( interp, objv[1], &ptrVal ) != TCL_OK ) return TCL_ERROR;
    void *monitor = ( void * ) ptrVal;
    if ( !monitor ) return TCL_ERROR;
    GdkRectangle rect;
    gdk_monitor_get_geometry ( monitor, &rect );
    Tcl_Obj *res = Tcl_NewListObj ( 0, NULL );
    Tcl_ListObjAppendElement ( interp, res, Tcl_NewIntObj ( rect.x ) );
    Tcl_ListObjAppendElement ( interp, res, Tcl_NewIntObj ( rect.y ) );
    Tcl_ListObjAppendElement ( interp, res, Tcl_NewIntObj ( rect.width ) );
    Tcl_ListObjAppendElement ( interp, res, Tcl_NewIntObj ( rect.height ) );
    Tcl_SetObjResult ( interp, res );
    return TCL_OK;
}

static int GtkFfi_SignalConnectObjCmd ( ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[] ) {
	if ( objc < 5 ) { Tcl_WrongNumArgs ( interp, 1, objv, "pointer signalName argTypes script ?returnType?" ); return TCL_ERROR; }
	Tcl_WideInt ptrVal; Tcl_GetWideIntFromObj ( interp, objv[1], &ptrVal );
	const char *signalName = Tcl_GetString ( objv[2] );
	TclSignalData *sd = malloc ( sizeof ( TclSignalData ) ); sd->interp = interp; sd->script = objv[4]; Tcl_IncrRefCount ( sd->script );
	GClosure *closure = g_closure_new_simple ( sizeof ( GClosure ), sd ); g_closure_set_marshal ( closure, TclSignalMarshal ); g_closure_add_finalize_notifier ( closure, sd, TclSignalDataFinalize );
	
	if ( objc == 6 ) {
		/* Return type provided, but we resolve it dynamically in the marshaller 
		   via the return_value GValue provided by GLib. */
	}

	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) g_signal_connect_closure ( ( GObject* ) ptrVal, signalName, closure, FALSE ) ) ); return TCL_OK;
}

#ifdef _WIN32
static gboolean GclWinTclPumpCb(gpointer data) {
	(void)data;
	while (Tcl_DoOneEvent(TCL_ALL_EVENTS | TCL_DONT_WAIT)) {}
	return G_SOURCE_CONTINUE;
}
#endif

static void GtkFfi_MainLoopProc() {
#ifdef _WIN32
	guint pump_id = g_timeout_add(16, GclWinTclPumpCb, NULL);
	while (1) {
		g_main_context_iteration(NULL, TRUE);
		while (Tcl_DoOneEvent(TCL_ALL_EVENTS | TCL_DONT_WAIT)) {}
	}
	g_source_remove(pump_id);
#else
	while ( 1 ) { g_main_context_iteration ( NULL, TRUE ); while ( Tcl_DoOneEvent ( TCL_ALL_EVENTS | TCL_DONT_WAIT ) ); }
#endif
}
static int GtkFfi_SetMainLoopObjCmd ( ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[] ) { Tcl_SetMainLoop ( GtkFfi_MainLoopProc ); return TCL_OK; }

static void get_tag_names_cb ( GtkTextTag *tag, gpointer data ) {
	Tcl_Obj *list = ( Tcl_Obj * ) data;
	char *name;
	g_object_get ( tag, "name", &name, NULL );
	if ( name ) {
		Tcl_ListObjAppendElement ( NULL, list, Tcl_NewStringObj ( name, -1 ) );
		g_free ( name );
	}
}

static int GtkFfi_GetTagNamesObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	if ( objc != 2 ) { Tcl_WrongNumArgs ( interp, 1, objv, "tablePointer" ); return TCL_ERROR; }
	Tcl_WideInt ptr; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr );
	Tcl_Obj *res = Tcl_NewListObj ( 0, NULL );
	gtk_text_tag_table_foreach ( ( GtkTextTagTable * ) ptr, get_tag_names_cb, res );
	Tcl_SetObjResult ( interp, res );
	return TCL_OK;
}

static void GtkFfi_AsyncReadyCallback ( GObject *source, GAsyncResult *res, gpointer data ) {
	TclSignalData *sd = ( TclSignalData * ) data;
	Tcl_Obj *cmd = Tcl_DuplicateObj ( sd->script ); Tcl_IncrRefCount ( cmd );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewWideIntObj ( ( Tcl_WideInt ) source ) );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewWideIntObj ( ( Tcl_WideInt ) res ) );
	Tcl_EvalObjEx ( sd->interp, cmd, TCL_EVAL_GLOBAL );
	Tcl_DecrRefCount ( cmd );
	Tcl_DecrRefCount ( sd->script );
	free ( sd );
}

static GListModel * GtkFfi_TreeListModel_CreateFunc ( gpointer item, gpointer user_data ) {
	TclSignalData *sd = ( TclSignalData * ) user_data;
	Tcl_Obj *cmd = Tcl_DuplicateObj ( sd->script ); Tcl_IncrRefCount ( cmd );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewWideIntObj ( ( Tcl_WideInt ) item ) );
	if ( Tcl_EvalObjEx ( sd->interp, cmd, TCL_EVAL_GLOBAL ) != TCL_OK ) {
		Tcl_DecrRefCount ( cmd );
		return NULL;
	}
	Tcl_WideInt resPtr = 0;
	Tcl_GetWideIntFromObj ( sd->interp, Tcl_GetObjResult ( sd->interp ), &resPtr );
	Tcl_DecrRefCount ( cmd );
	return ( GListModel * ) resPtr;
}

static int GtkFfi_GetTreeCBObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) GtkFfi_TreeListModel_CreateFunc ) );
	return TCL_OK;
}

static GtkWidget * GtkFfi_FlowBox_CreateWidgetFunc ( gpointer item, gpointer user_data ) {
	TclSignalData *sd = ( TclSignalData * ) user_data;
	Tcl_Obj *cmd = Tcl_DuplicateObj ( sd->script ); Tcl_IncrRefCount ( cmd );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewWideIntObj ( ( Tcl_WideInt ) item ) );
	if ( Tcl_EvalObjEx ( sd->interp, cmd, TCL_EVAL_GLOBAL ) != TCL_OK ) {
		Tcl_DecrRefCount ( cmd );
		return NULL;
	}
	Tcl_WideInt resPtr = 0;
	Tcl_GetWideIntFromObj ( sd->interp, Tcl_GetObjResult ( sd->interp ), &resPtr );
	Tcl_DecrRefCount ( cmd );
	return ( GtkWidget * ) resPtr;
}

static int GtkFfi_GetFlowCBObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) GtkFfi_FlowBox_CreateWidgetFunc ) );
	return TCL_OK;
}

static int GtkFfi_GetAsyncCBObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) GtkFfi_AsyncReadyCallback ) );
	return TCL_OK;
}

static int GtkFfi_CompareFunc ( gconstpointer a, gconstpointer b, gpointer user_data ) {
	TclSignalData *sd = ( TclSignalData * ) user_data;
	Tcl_Obj *cmd = Tcl_DuplicateObj ( sd->script ); Tcl_IncrRefCount ( cmd );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewWideIntObj ( ( Tcl_WideInt ) a ) );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewWideIntObj ( ( Tcl_WideInt ) b ) );
	if ( Tcl_EvalObjEx ( sd->interp, cmd, TCL_EVAL_GLOBAL ) != TCL_OK ) {
		Tcl_DecrRefCount ( cmd );
		return 0;
	}
	int res = 0;
	Tcl_GetIntFromObj ( sd->interp, Tcl_GetObjResult ( sd->interp ), &res );
	Tcl_DecrRefCount ( cmd );
	return res;
}

static int GtkFfi_FilterFunc ( gpointer item, gpointer user_data ) {
	TclSignalData *sd = ( TclSignalData * ) user_data;
	Tcl_Obj *cmd = Tcl_DuplicateObj ( sd->script ); Tcl_IncrRefCount ( cmd );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewWideIntObj ( ( Tcl_WideInt ) item ) );
	if ( Tcl_EvalObjEx ( sd->interp, cmd, TCL_EVAL_GLOBAL ) != TCL_OK ) {
		Tcl_DecrRefCount ( cmd );
		return 1;
	}
	int res = 1;
	Tcl_GetBooleanFromObj ( sd->interp, Tcl_GetObjResult ( sd->interp ), &res );
	Tcl_DecrRefCount ( cmd );
	return res;
}

static int GtkFfi_NewStringObjectSorterObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	GtkExpression *expr = gtk_property_expression_new ( GTK_TYPE_STRING_OBJECT, NULL, "string" );
	GtkSorter *sorter = GTK_SORTER ( gtk_string_sorter_new ( expr ) );
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) sorter ) );
	return TCL_OK;
}

static int GtkFfi_GetFilterCBObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) GtkFfi_FilterFunc ) );
	return TCL_OK;
}

static int GtkFfi_GetCompareCBObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) GtkFfi_CompareFunc ) );
	return TCL_OK;
}

static int GtkFfi_GlUniform1fObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    if ( objc != 3 ) { Tcl_WrongNumArgs ( interp, 1, objv, "location value" ); return TCL_ERROR; }
    int loc; double val;
    if ( Tcl_GetIntFromObj ( interp, objv[1], &loc ) != TCL_OK ) return TCL_ERROR;
    if ( Tcl_GetDoubleFromObj ( interp, objv[2], &val ) != TCL_OK ) return TCL_ERROR;
    glUniform1f ( loc, (float)val );
    return TCL_OK;
}

static int GtkFfi_GlUniformMatrix4fvObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    if ( objc != 5 ) { Tcl_WrongNumArgs ( interp, 1, objv, "location count transpose value" ); return TCL_ERROR; }
    int loc, count, transpose;
    Tcl_GetIntFromObj ( interp, objv[1], &loc );
    Tcl_GetIntFromObj ( interp, objv[2], &count );
    Tcl_GetIntFromObj ( interp, objv[3], &transpose );
    if ( count <= 0 ) { Tcl_SetResult ( interp, "Matrix count must be positive", TCL_STATIC ); return TCL_ERROR; }
    Tcl_Obj **listv; Tcl_Size listc;
    if ( Tcl_ListObjGetElements ( interp, objv[4], &listc, &listv ) != TCL_OK ) return TCL_ERROR;
    if ( listc < (Tcl_Size)count * 16 ) { Tcl_SetResult ( interp, "Matrix list too small", TCL_STATIC ); return TCL_ERROR; }
    float *mat = g_new ( float, 16 * count );
    for ( int i = 0; i < (int)listc && i < 16 * count; i++ ) {
        double d; Tcl_GetDoubleFromObj ( interp, listv[i], &d );
        mat[i] = ( float ) d;
    }
    glUniformMatrix4fv ( loc, count, transpose, mat );
    g_free ( mat );
    return TCL_OK;
}

static void GtkFfi_FreeAsyncData ( gpointer data ) {
	TclSignalData *sd = ( TclSignalData * ) data;
	if ( sd ) { Tcl_DecrRefCount ( sd->script ); free ( sd ); }
}

static int GtkFfi_GetFreeCBObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) GtkFfi_FreeAsyncData ) );
	return TCL_OK;
}

static int GtkFfi_NewAsyncDataObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
	if ( objc != 2 ) { Tcl_WrongNumArgs ( interp, 1, objv, "script" ); return TCL_ERROR; }
	TclSignalData *sd = malloc ( sizeof ( TclSignalData ) );
	sd->interp = interp;
	sd->script = objv[1];
	Tcl_IncrRefCount ( sd->script );
	Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) sd ) );
	return TCL_OK;
}

static void GtkFfi_DrawCallback ( GtkDrawingArea *drawing_area, cairo_t *cr, int width, int height, gpointer user_data ) {
	TclSignalData *sd = ( TclSignalData * ) user_data;
	Tcl_Obj *cmd = Tcl_DuplicateObj ( sd->script ); Tcl_IncrRefCount ( cmd );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewWideIntObj ( ( Tcl_WideInt ) drawing_area ) );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewWideIntObj ( ( Tcl_WideInt ) cr ) );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewIntObj ( width ) );
	Tcl_ListObjAppendElement ( sd->interp, cmd, Tcl_NewIntObj ( height ) );
	Tcl_EvalObjEx ( sd->interp, cmd, TCL_EVAL_GLOBAL );
	Tcl_DecrRefCount ( cmd );
}

static void GtkFfi_DrawCallbackFree ( gpointer data ) {
	TclSignalData *sd = ( TclSignalData * ) data;
	Tcl_DecrRefCount ( sd->script );
	free ( sd );
}

static int GtkFfi_SetDrawFuncObjCmd ( ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[] ) {
	if ( objc != 3 ) { Tcl_WrongNumArgs ( interp, 1, objv, "drawingAreaPointer script" ); return TCL_ERROR; }
	Tcl_WideInt ptrVal; Tcl_GetWideIntFromObj ( interp, objv[1], &ptrVal );
	TclSignalData *sd = malloc ( sizeof ( TclSignalData ) ); sd->interp = interp; sd->script = objv[2]; Tcl_IncrRefCount ( sd->script );
	gtk_drawing_area_set_draw_func ( ( GtkDrawingArea* ) ptrVal, GtkFfi_DrawCallback, sd, GtkFfi_DrawCallbackFree );
	return TCL_OK;
}
static int GtkFfi_SizeOfWideIntObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) { Tcl_SetObjResult ( interp, Tcl_NewIntObj ( sizeof ( Tcl_WideInt ) ) ); return TCL_OK; }

static int GtkFfi_InitObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    gtk_init ();
    return TCL_OK;
}

static int GtkFfi_VersionObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    Tcl_Obj *res = Tcl_NewDictObj();
    Tcl_DictObjPut(interp, res, Tcl_NewStringObj("ffi_bridge", -1), Tcl_NewStringObj("1.1.0", -1));
    Tcl_DictObjPut(interp, res, Tcl_NewStringObj("gtk_compiled", -1), Tcl_ObjPrintf("%d.%d.%d", GTK_MAJOR_VERSION, GTK_MINOR_VERSION, GTK_MICRO_VERSION));
    Tcl_DictObjPut(interp, res, Tcl_NewStringObj("gtk_runtime", -1), Tcl_ObjPrintf("%d.%d.%d", gtk_get_major_version(), gtk_get_minor_version(), gtk_get_micro_version()));
    Tcl_SetObjResult(interp, res);
    return TCL_OK;
}

typedef struct {
    Tcl_Interp *interp;
    Tcl_Obj *script;
} DropReadData;

static void DropReadValueReady ( GObject *source_object, GAsyncResult *res, gpointer user_data ) {
    DropReadData *data = ( DropReadData * ) user_data;
    GdkDrop *drop = GDK_DROP ( source_object );
    GError *error = NULL;
    const GValue *value = gdk_drop_read_value_finish ( drop, res, &error );

    Tcl_Obj *arg = NULL;
    if ( error ) {
        arg = Tcl_NewStringObj ( error->message, -1 );
        g_error_free ( error );
    } else if ( value ) {
        arg = GtkFfi_GValueToObj ( data->interp, ( GValue * ) value );
        Tcl_IncrRefCount(arg);
    } else {
        arg = Tcl_NewObj();
    }

    Tcl_Obj *script = Tcl_DuplicateObj ( data->script );
    Tcl_IncrRefCount ( script );
    
    // Simple substitution of %V with the value
    // For more robust substitution, we could use a string map approach
    const char *script_str = Tcl_GetString ( script );
    const char *arg_str = Tcl_GetString ( arg );
    
    // Create a new script with %V replaced
    Tcl_Obj *final_cmd = Tcl_NewStringObj ( "", 0 );
    Tcl_IncrRefCount(final_cmd);
    const char *p = script_str;
    const char *next;
    while ( ( next = strstr ( p, "%V" ) ) != NULL ) {
        Tcl_AppendToObj ( final_cmd, p, next - p );
        Tcl_AppendToObj ( final_cmd, arg_str, -1 );
        p = next + 2;
    }
    Tcl_AppendToObj ( final_cmd, p, -1 );
    
    Tcl_EvalObjEx ( data->interp, final_cmd, TCL_EVAL_GLOBAL );
    
    Tcl_DecrRefCount ( final_cmd );
    Tcl_DecrRefCount ( script );
    if (arg) Tcl_DecrRefCount ( arg );
    Tcl_DecrRefCount ( data->script );
    free ( data );
}

static int GtkFfi_DropReadValueAsyncObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    if ( objc != 4 ) { Tcl_WrongNumArgs ( interp, 1, objv, "dropPtr gtype script" ); return TCL_ERROR; }
    Tcl_WideInt ptr = 0; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr );
    Tcl_WideInt gtype = 0; Tcl_GetWideIntFromObj ( interp, objv[2], &gtype );
    
    DropReadData *drd = ( DropReadData * ) malloc ( sizeof ( DropReadData ) );
    drd->interp = interp;
    drd->script = objv[3];
    Tcl_IncrRefCount ( drd->script );
    
    gdk_drop_read_value_async ( GDK_DROP ( (gpointer)(intptr_t)ptr ), ( GType ) gtype, G_PRIORITY_DEFAULT, NULL, DropReadValueReady, drd );
    return TCL_OK;
}

static int GtkFfi_TerminalSpawnObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
#ifdef HAVE_VTE
    if ( objc != 4 ) { Tcl_WrongNumArgs ( interp, 1, objv, "terminalPtr workingDir argvList" ); return TCL_ERROR; }
    Tcl_WideInt ptr = 0; Tcl_GetWideIntFromObj ( interp, objv[1], &ptr );
    const char *workingDir = Tcl_GetString ( objv[2] );
    Tcl_Size argc; Tcl_Obj **argvv;
    if ( Tcl_ListObjGetElements ( interp, objv[3], &argc, &argvv ) != TCL_OK ) return TCL_ERROR;
    
    char **argv = malloc ( sizeof ( char * ) * ( argc + 1 ) );
    for ( Tcl_Size i = 0; i < argc; i++ ) argv[i] = Tcl_GetString ( argvv[i] );
    argv[argc] = NULL;

    vte_terminal_spawn_async ( VTE_TERMINAL ( (gpointer)(intptr_t)ptr ), VTE_PTY_DEFAULT, 
                               strlen ( workingDir ) > 0 ? workingDir : NULL, 
                               argv, NULL, G_SPAWN_DEFAULT, NULL, NULL, NULL, -1, NULL, NULL, NULL );
    
    // Note: We're leaking argv here for simplicity in this async call, 
    // but in a production bridge we'd handle cleanup in the callback.
    return TCL_OK;
#else
    (void)data; (void)objc; (void)objv;
    Tcl_SetObjResult ( interp, Tcl_NewStringObj ( "gcl::terminal is not supported on Windows", -1 ) );
    return TCL_ERROR;
#endif
}

#ifdef _WIN32
static int GtkFfi_WinMoveObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    (void)data;
    if ( objc != 4 ) { Tcl_WrongNumArgs ( interp, 1, objv, "surfacePtr x y" ); return TCL_ERROR; }
    Tcl_WideInt ptr = 0;
    int x = 0, y = 0;
    if ( Tcl_GetWideIntFromObj ( interp, objv[1], &ptr ) != TCL_OK ) return TCL_ERROR;
    if ( Tcl_GetIntFromObj ( interp, objv[2], &x ) != TCL_OK ) return TCL_ERROR;
    if ( Tcl_GetIntFromObj ( interp, objv[3], &y ) != TCL_OK ) return TCL_ERROR;
    gcl_win_move_surface ( ( GdkSurface * )( intptr_t ) ptr, x, y );
    return TCL_OK;
}

static int GtkFfi_WinCursorPosObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    (void)data; (void)objv;
    if ( objc != 1 ) { Tcl_WrongNumArgs ( interp, 1, objv, "" ); return TCL_ERROR; }
    int x = 0, y = 0;
    if ( gcl_win_get_cursor_pos ( &x, &y ) ) {
        Tcl_Obj *res = Tcl_NewListObj ( 0, NULL );
        Tcl_ListObjAppendElement ( interp, res, Tcl_NewIntObj ( x ) );
        Tcl_ListObjAppendElement ( interp, res, Tcl_NewIntObj ( y ) );
        Tcl_SetObjResult ( interp, res );
    } else {
        Tcl_SetObjResult ( interp, Tcl_NewStringObj ( "", 0 ) );
    }
    return TCL_OK;
}

static int GtkFfi_MemoryKbObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    (void)data; (void)objv;
    if ( objc != 1 ) { Tcl_WrongNumArgs ( interp, 1, objv, "" ); return TCL_ERROR; }
    Tcl_SetObjResult ( interp, Tcl_NewWideIntObj ( ( Tcl_WideInt ) gcl_win_memory_kb() ) );
    return TCL_OK;
}
#endif


static int gcl_log_suppress = 0;

static int GtkFfi_ParsePtrObj ( Tcl_Obj *obj, void **out ) {
    Tcl_WideInt ptr = 0;
    if ( Tcl_GetWideIntFromObj ( NULL, obj, &ptr ) == TCL_OK ) {
        *out = ( void * )( intptr_t ) ptr;
        return 1;
    }
    const char *str = Tcl_GetString ( obj );
    if ( str && str[0] == '0' && ( str[1] == 'x' || str[1] == 'X' ) ) {
        *out = ( void * )( uintptr_t ) strtoull ( str, NULL, 16 );
        return 1;
    }
    *out = NULL;
    return 0;
}

static int GtkFfi_IsValidGObjectObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    (void)data;
    if ( objc != 2 ) { Tcl_WrongNumArgs ( interp, 1, objv, "pointer" ); return TCL_ERROR; }
    void *ptr = NULL;
    if ( !GtkFfi_ParsePtrObj ( objv[1], &ptr ) || ptr == NULL ) {
        Tcl_SetObjResult ( interp, Tcl_NewBooleanObj ( 0 ) );
        return TCL_OK;
    }
    Tcl_SetObjResult ( interp, Tcl_NewBooleanObj ( G_IS_OBJECT ( ptr ) ? 1 : 0 ) );
    return TCL_OK;
}

static void GtkFfi_WeakNotifyCb ( gpointer data, GObject *where_the_object_was ) {
    (void)where_the_object_was;
    TclSignalData *sd = ( TclSignalData * ) data;
    if ( !sd ) return;
    if ( sd->interp && !Tcl_InterpDeleted ( sd->interp ) ) {
        Tcl_Obj *cmd = Tcl_DuplicateObj ( sd->script );
        Tcl_IncrRefCount ( cmd );
        Tcl_EvalObjEx ( sd->interp, cmd, TCL_EVAL_GLOBAL );
        Tcl_DecrRefCount ( cmd );
    }
    Tcl_DecrRefCount ( sd->script );
    free ( sd );
}

static int GtkFfi_WeakRefObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    (void)data;
    if ( objc != 3 ) { Tcl_WrongNumArgs ( interp, 1, objv, "pointer script" ); return TCL_ERROR; }
    void *ptr = NULL;
    if ( !GtkFfi_ParsePtrObj ( objv[1], &ptr ) || ptr == NULL || !G_IS_OBJECT ( ptr ) ) {
        return TCL_OK;
    }
    TclSignalData *sd = malloc ( sizeof ( TclSignalData ) );
    sd->interp = interp;
    sd->script = objv[2];
    Tcl_IncrRefCount ( sd->script );
    g_object_weak_ref ( G_OBJECT ( ptr ), GtkFfi_WeakNotifyCb, sd );
    return TCL_OK;
}

static int GtkFfi_StringListSpliceObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    (void)data;
    if ( objc != 5 ) { Tcl_WrongNumArgs ( interp, 1, objv, "listPtr pos nRemovals additionsList" ); return TCL_ERROR; }
    void *ptr = NULL;
    if ( !GtkFfi_ParsePtrObj ( objv[1], &ptr ) || ptr == NULL ) {
        Tcl_SetObjResult ( interp, Tcl_NewStringObj ( "invalid GtkStringList pointer", -1 ) );
        return TCL_ERROR;
    }
    int pos = 0, n_rem = 0;
    if ( Tcl_GetIntFromObj ( interp, objv[2], &pos ) != TCL_OK ) return TCL_ERROR;
    if ( Tcl_GetIntFromObj ( interp, objv[3], &n_rem ) != TCL_OK ) return TCL_ERROR;
    Tcl_Size addc = 0; Tcl_Obj **addv = NULL;
    if ( Tcl_ListObjGetElements ( interp, objv[4], &addc, &addv ) != TCL_OK ) return TCL_ERROR;
    const char **strv = g_new0 ( const char *, ( size_t ) addc + 1 );
    for ( Tcl_Size i = 0; i < addc; i++ ) {
        strv[i] = Tcl_GetString ( addv[i] );
    }
    strv[addc] = NULL;
    gtk_string_list_splice ( GTK_STRING_LIST ( ptr ), ( guint ) pos, ( guint ) n_rem, strv );
    g_free ( strv );
    return TCL_OK;
}

static int GtkFfi_LogObjCmd ( ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj * const objv[] ) {
    (void)data;
    if ( objc < 2 || objc > 3 ) { Tcl_WrongNumArgs ( interp, 1, objv, "suppress ?bool?" ); return TCL_ERROR; }
    const char *sub = Tcl_GetString ( objv[1] );
    if ( strcmp ( sub, "suppress" ) == 0 ) {
        if ( objc == 3 ) {
            int val = 0;
            if ( Tcl_GetBooleanFromObj ( interp, objv[2], &val ) != TCL_OK ) return TCL_ERROR;
            gcl_log_suppress = val ? 1 : 0;
        }
        Tcl_SetObjResult ( interp, Tcl_NewBooleanObj ( gcl_log_suppress ) );
        return TCL_OK;
    }
    Tcl_SetObjResult ( interp, Tcl_ObjPrintf ( "unknown log subcommand: %s", sub ) );
    return TCL_ERROR;
}

GCL_EXPORT int Gtk4tcl_Init ( Tcl_Interp *interp ) {
	if ( Tcl_InitStubs ( interp, TCL_VERSION, 0 ) == NULL ) return TCL_ERROR;
	GtkFfi_InitHandles();
	Tcl_CreateObjCommand ( interp, "gtk_ffi::sizeof_wideint", GtkFfi_SizeOfWideIntObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::init", GtkFfi_InitObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::version", GtkFfi_VersionObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::call", GtkFfi_CallObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::content_formats_new", GtkFfi_ContentFormatsNewObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::content_formats_new_for_type", GtkFfi_ContentFormatsNewForTypeObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::content_formats_new_union", GtkFfi_ContentFormatsNewUnionObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::content_provider_new_for_string", GtkFfi_ContentProviderNewForStringObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::content_provider_new_for_bytes", GtkFfi_ContentProviderNewForBytesObjCmd, NULL, NULL );

	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_markup", GtkFfi_GetMarkupObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::dump", GtkFfi_DumpObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::set_property", GtkFfi_SetPropObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_property", GtkFfi_GetPropObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::has_property", GtkFfi_HasPropObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::malloc", GtkFfi_MallocObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::free", GtkFfi_FreeObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::memset", GtkFfi_MemsetObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::put_data", GtkFfi_PutDataObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::peek", GtkFfi_PeekObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_type_name", GtkFfi_GetTypeNameObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::gtype", GtkFfi_GTypeObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_text", GtkFfi_GetTextObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::dlopen", GtkFfi_DlopenObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::add_tick_callback", GtkFfi_AddTickCallbackObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::signal_connect", GtkFfi_SignalConnectObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::set_main_loop", GtkFfi_SetMainLoopObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_tag_names", GtkFfi_GetTagNamesObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_tree_cb", GtkFfi_GetTreeCBObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_flow_cb", GtkFfi_GetFlowCBObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_async_cb", GtkFfi_GetAsyncCBObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_filter_cb", GtkFfi_GetFilterCBObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_compare_cb", GtkFfi_GetCompareCBObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::new_string_object_sorter", GtkFfi_NewStringObjectSorterObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::gl_uniform1f", GtkFfi_GlUniform1fObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::gl_uniform_matrix4fv", GtkFfi_GlUniformMatrix4fvObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::new_async_data", GtkFfi_NewAsyncDataObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_free_cb", GtkFfi_GetFreeCBObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::set_draw_func", GtkFfi_SetDrawFuncObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::builder_set_tcl_scope", GtkFfi_BuilderSetTclScopeObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::builder_get_objects", GtkFfi_BuilderGetObjectsObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::get_strv_item", GtkFfi_GetStrvItemObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::monitor_geometry", GtkFfi_MonitorGeometryObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::gvalue_info", GtkFfi_GValueInfoObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::drop_read_value_async", GtkFfi_DropReadValueAsyncObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::terminal_spawn", GtkFfi_TerminalSpawnObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::is_valid_gobject", GtkFfi_IsValidGObjectObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::weak_ref", GtkFfi_WeakRefObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::string_list_splice", GtkFfi_StringListSpliceObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::log", GtkFfi_LogObjCmd, NULL, NULL );
#ifdef _WIN32
	Tcl_CreateObjCommand ( interp, "gtk_ffi::win_move", GtkFfi_WinMoveObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::win_cursor_pos", GtkFfi_WinCursorPosObjCmd, NULL, NULL );
	Tcl_CreateObjCommand ( interp, "gtk_ffi::memory_kb", GtkFfi_MemoryKbObjCmd, NULL, NULL );
#endif
	Tcl_CreateTimerHandler ( 20, GlibTimerProc, NULL );
	Tcl_PkgProvide ( interp, "Gtk4Tcl", "1.1.0" );
	return TCL_OK;
}
