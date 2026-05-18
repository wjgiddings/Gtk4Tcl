# Gtk4Tcl FFI & Dynamic Marshalling Architecture Report

Gtk4Tcl utilizes a highly optimized, low-overhead Foreign Function Interface (FFI) bridge that binds the Tcl scripting environment directly to the native C APIs of GTK4, GLib, GObject, GIO, Cairo, and librsvg. 

This report provides an in-depth breakdown of Gtk4Tcl's FFI architecture, dynamic symbol dispatching, callback closure system, and bi-directional data marshalling.

---

## 1. Architectural Blueprint Overview

The FFI system consists of two tightly integrated components:
1.  **A Compiled C Extension (`src/tcl_gtk_ffi.c`)**: Compiles to `gtk4tcl.so` and exposes the `gtk_ffi` namespace. It leverages POSIX dynamic linking (`dlopen`, `dlsym`) and `libffi` (Foreign Function Interface library) to perform runtime type binding and call execution.
2.  **A Tcl Loader & Configuration Layer (`src/Gtk4Tcl_Core.tcl`)**: Registers wrappers, initializes GTK4, manages the event loop, and translates high-level Tcl widget commands into FFI pointer addresses.

---

## 2. Dynamic Dispatching (`gtk_ffi::call`)

The core of the FFI bridge is the C-implemented command `gtk_ffi::call`. Unlike static bindings (which map each C function to a dedicated wrapper), Gtk4Tcl uses a single **dynamic dispatch dispatcher**. 

### Signature:
```tcl
gtk_ffi::call symbolName returnType ?argType argValue argType argValue ...?
```

### How the Dispatcher Executes a Call:
1.  **Symbol Resolution**: The symbol name (e.g. `gtk_window_new`) is looked up at runtime using `dlsym()` across all loaded GTK4 shared libraries (`libgtk-4.so`, `libgobject-2.0.so`, `libgio-2.0.so`, `libcairo.so`, `librsvg.2.so`):
    ```c
    void *funcPtr = dlsym(gtk_handle, symbolName);
    if (!funcPtr) funcPtr = dlsym(gobject_handle, symbolName);
    ```
2.  **CIF Preparation (libffi)**: An array of `ffi_type` pointers for the arguments and return type is allocated. Gtk4Tcl dynamically maps Tcl-friendly type names to core `libffi` type representations:
    *   `"int"` $\rightarrow$ `&ffi_type_sint`
    *   `"double"` / `"float"` $\rightarrow$ `&ffi_type_double` / `&ffi_type_float`
    *   `"string"` $\rightarrow$ `&ffi_type_pointer` (null-terminated char array)
    *   `"pointer"` $\rightarrow$ `&ffi_type_pointer` (void* address)
3.  **Argument Marshalling**: Tcl objects (`Tcl_Obj`) are converted to their corresponding C datatypes and aligned into aligned memory cells:
    ```c
    if (strcmp(argTypeName, "int") == 0) {
        int val; Tcl_GetIntFromObj(interp, argValObj, &val);
        *(int*)p = val;
    }
    ```
4.  **Call Dispatch**: The function is executed dynamically via `ffi_call()` using the prepared Call Interface Function (`ffi_cif`):
    ```c
    ffi_prep_cif(&cif, FFI_DEFAULT_ABI, nargs, retType, argTypes);
    ffi_call(&cif, FFI_FN(funcPtr), rc, argValues);
    ```
5.  **Return Value Wrapping**: The return value is read from the result buffer `rc` and converted into an appropriate Tcl Object (`Tcl_Obj`) returned to the script:
    *   `TYPE_POINTER` $\rightarrow$ converted to a `Tcl_WideInt` decimal string representing the raw memory address (e.g. `102511371582528`).

---

## 3. Bi-directional Signal Marshalling (`gtk_ffi::signal_connect`)

GTK4 relies extensively on callback signals (e.g., `"clicked"`, `"close-request"`). Gtk4Tcl implements an elegant, bi-directional marshalling engine in `TclSignalMarshal` to bridge native GObject signals to Tcl callbacks.

### 🔄 The Signal Pathway:
```
[GTK4 GObject Signal] 
       │
       ▼ (Fires with GValue Array)
[TclSignalMarshal (C)] ── (Resolves pointers to Gcl Commands)
       │
       ▼ (Evaluates)
[Tcl_EvalObjEx (Tcl)]
       │
       ▼ (Reads Result)
[TclSignalMarshal (C)] ── (Converts result to GValue return)
       │
       ▼ (Returns to GTK Engine)
[GTK4 Layout/Action Loop]
```

### Core Implementation Highlights:
*   **Simple GClosure Bindings**: For every signal connection, a `TclSignalData` structure is allocated to store the Tcl interpreter state and the script callback `Tcl_Obj`. A custom `GClosure` is created and bound to the generic `TclSignalMarshal` dispatcher:
    ```c
    TclSignalData *sd = malloc(sizeof(TclSignalData));
    sd->interp = interp; sd->script = objv[4]; Tcl_IncrRefCount(sd->script);
    GClosure *closure = g_closure_new_simple(sizeof(GClosure), sd);
    g_closure_set_marshal(closure, TclSignalMarshal);
    ```
*   **Automatic Finalization**: A finalize notifier is attached to the closure so that when the GObject widget is destroyed, Tcl automatically decrements the callback script's reference count, preventing memory leaks:
    ```c
    g_closure_add_finalize_notifier(closure, sd, TclSignalDataFinalize);
    ```

*   **Pointers to Widget Command Translation**: When marshalling incoming parameters, if a GObject pointer matches an active widget, the marshal looks up the address in the Tcl `gcl::ptr_to_cmd` array. It passes the high-level **Tcl command name** (e.g., `::btn_save`) to the callback script instead of the raw integer address. This allows developer callbacks to write highly readable object-oriented code:
    ```c
    gpointer ptr = g_value_get_object(&param_values[i]);
    Tcl_Obj *cmdObj = Tcl_GetVar2Ex(sd->interp, "gcl::ptr_to_cmd", ptrKey, TCL_GLOBAL_ONLY);
    if (cmdObj) { arg = Tcl_DuplicateObj(cmdObj); } else { arg = ptrObj; }
    ```

*   **Result Interception**: If the signal expects a return value (e.g. returning `TRUE` to stop window destruction on a close request), the marshaller intercepts the Tcl script return value, translates it back into a native `GValue`, and updates the signal frame:
    ```c
    if (rtype == G_TYPE_BOOLEAN) {
        int val = 1;
        Tcl_GetBooleanFromObj(NULL, Tcl_GetObjResult(sd->interp), &val);
        g_value_set_boolean(return_value, val);
    }
    ```

---

## 4. Custom Specialized Callbacks

For performance-critical callbacks or specialized interfaces where `libffi` overhead is unnecessary or callback formats are highly specific, Gtk4Tcl registers dedicated static C callbacks:
1.  **Cairo Drawing Function (`gtk_ffi::set_draw_func`)**: Exposes a direct `GtkDrawingAreaDrawFunc` bridge to evaluate Tcl rendering loops using Cairo commands.
2.  **Asynchronous Operations (`GtkFfi_AsyncReadyCallback`)**: Handles async callbacks such as file choosing dialog results, reading clipboard contents, or spawn events without stalling the main Tcl thread.
3.  **MVC List & Tree Creators (`GtkFfi_TreeListModel_CreateFunc` / `GtkFfi_FlowBox_CreateWidgetFunc`)**: Custom marshalled hooks that allow dynamic generation of row wrappers or item children in list views on demand.

---

## 5. Architectural Benefits
*   **Zero Compilation Overhead**: Adding new GTK4 widgets or options requires no C-level code modification; they are mapped entirely in Tcl configurations via `gtk_ffi::call`.
*   **Complete Lifecycle Safety**: Destructors and signal finalizers cleanly release resources, ensuring robust garbage collection across the FFI boundary.
*   **Intuitive Scripting**: Developers interact with native widgets using high-level Tcl commands, while the FFI dynamically and silently manages C type safety, closures, and pointers under the hood.
