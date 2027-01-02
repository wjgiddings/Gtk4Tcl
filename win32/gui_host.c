#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include <stdio.h>
#include <wchar.h>
#include <tcl.h>

static int Gtk4Tcl_IsValidHandle(HANDLE h) {
    return (h != NULL && h != INVALID_HANDLE_VALUE && GetFileType(h) != FILE_TYPE_UNKNOWN);
}

/* GUI-subsystem (-mwindows) binaries start without a console, so Win32 standard
 * handles are NULL unless redirected by the parent. Tcl 8.6 omits registering
 * the stdout/stderr channels when those handles are missing, causing any script
 * that calls `puts` to fail silently with "can not find channel named stdout".
 * Bind missing handles to NUL while preserving any valid redirected handles. */
static void Gtk4Tcl_EnsureStdHandle(DWORD std_id, DWORD desired_access, FILE *crt_stream, const char *crt_mode) {
    HANDLE h = GetStdHandle(std_id);
    if (Gtk4Tcl_IsValidHandle(h)) {
        return;
    }
    if (crt_stream) {
        FILE *reopened = freopen("NUL", crt_mode, crt_stream);
        (void)reopened;
    }
    h = GetStdHandle(std_id);
    if (!Gtk4Tcl_IsValidHandle(h)) {
        SECURITY_ATTRIBUTES sa;
        ZeroMemory(&sa, sizeof(sa));
        sa.nLength = sizeof(sa);
        sa.bInheritHandle = TRUE;
        HANDLE h_nul = CreateFileW(
            L"NUL",
            desired_access,
            FILE_SHARE_READ | FILE_SHARE_WRITE,
            &sa,
            OPEN_EXISTING,
            FILE_ATTRIBUTE_NORMAL,
            NULL
        );
        if (h_nul != INVALID_HANDLE_VALUE) {
            SetStdHandle(std_id, h_nul);
        }
    }
}

static void Gtk4Tcl_EnsureStdHandles(void) {
    Gtk4Tcl_EnsureStdHandle(STD_INPUT_HANDLE, GENERIC_READ, stdin, "r");
    Gtk4Tcl_EnsureStdHandle(STD_OUTPUT_HANDLE, GENERIC_WRITE, stdout, "w");
    Gtk4Tcl_EnsureStdHandle(STD_ERROR_HANDLE, GENERIC_WRITE, stderr, "w");
}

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
    Gtk4Tcl_EnsureStdHandles();

    int argc = 0;
    LPWSTR *wargv = CommandLineToArgvW(GetCommandLineW(), &argc);
    if (!wargv || argc <= 0) {
        return 1;
    }

    Tcl_Main(argc, wargv, Gtk4Tcl_AppInit);

    LocalFree(wargv);
    return 0;
}
