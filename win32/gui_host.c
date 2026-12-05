#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include <stdlib.h>
#include <string.h>
#include <tcl.h>

static char *wide_to_utf8(const wchar_t *wstr) {
    if (!wstr) return NULL;
    int len = WideCharToMultiByte(CP_UTF8, 0, wstr, -1, NULL, 0, NULL, NULL);
    if (len <= 0) return NULL;
    char *out = (char *)malloc((size_t)len);
    if (!out) return NULL;
    WideCharToMultiByte(CP_UTF8, 0, wstr, -1, out, len, NULL, NULL);
    return out;
}

static int Gtk4Tcl_AppInit(Tcl_Interp *interp) {
    if (Tcl_Init(interp) == TCL_ERROR) {
        return TCL_ERROR;
    }
    return TCL_OK;
}

int WINAPI wWinMain(HINSTANCE hInstance, HINSTANCE hPrevInstance, LPWSTR lpCmdLine, int nCmdShow) {
    (void)hInstance;
    (void)hPrevInstance;
    (void)lpCmdLine;
    (void)nCmdShow;

    int argc = 0;
    LPWSTR *wargv = CommandLineToArgvW(GetCommandLineW(), &argc);
    if (!wargv || argc <= 0) {
        return 1;
    }

    char **argv = (char **)calloc((size_t)argc + 1, sizeof(char *));
    if (!argv) {
        LocalFree(wargv);
        return 1;
    }

    for (int i = 0; i < argc; i++) {
        argv[i] = wide_to_utf8(wargv[i]);
        if (!argv[i]) {
            argv[i] = _strdup("");
        }
    }
    argv[argc] = NULL;
    LocalFree(wargv);

    Tcl_Main(argc, argv, Gtk4Tcl_AppInit);

    for (int i = 0; i < argc; i++) {
        free(argv[i]);
    }
    free(argv);
    return 0;
}
