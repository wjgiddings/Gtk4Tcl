#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include <wchar.h>
#include <tcl.h>

static void Gtk4Tcl_PreloadBundledDlls(void) {
    wchar_t exe_path[MAX_PATH * 2];
    DWORD n = GetModuleFileNameW(NULL, exe_path, (DWORD)(sizeof(exe_path) / sizeof(exe_path[0])));
    if (n == 0 || n >= sizeof(exe_path) / sizeof(exe_path[0])) {
        return;
    }
    wchar_t *last_sep = wcsrchr(exe_path, L'\\');
    if (!last_sep) {
        return;
    }
    *last_sep = L'\0';

    /* Prefer the bundle's bin\ directory over System32 for third-party DLLs. */
    SetDllDirectoryW(exe_path);

    /* Explicitly preload the bundled vulkan-1.dll so libgtk-4-1.dll binds to it
     * instead of an older C:\Windows\System32\vulkan-1.dll that may lack
     * Vulkan 1.1+ exports such as vkBindImageMemory2. */
    wchar_t vulkan_path[MAX_PATH * 2];
    swprintf_s(vulkan_path, sizeof(vulkan_path) / sizeof(vulkan_path[0]), L"%s\\vulkan-1.dll", exe_path);
    if (GetFileAttributesW(vulkan_path) != INVALID_FILE_ATTRIBUTES) {
        LoadLibraryW(vulkan_path);
    }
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

    Gtk4Tcl_PreloadBundledDlls();

    int argc = 0;
    LPWSTR *wargv = CommandLineToArgvW(GetCommandLineW(), &argc);
    if (!wargv || argc <= 0) {
        return 1;
    }

    Tcl_Main(argc, wargv, Gtk4Tcl_AppInit);

    LocalFree(wargv);
    return 0;
}
