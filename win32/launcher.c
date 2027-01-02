#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include <stdio.h>
#include <wchar.h>
#include <stdlib.h>

static void append_quoted_arg(wchar_t *dst, size_t dst_cap, const wchar_t *arg) {
    size_t cur = wcslen(dst);
    if (cur > 0 && cur + 1 < dst_cap) {
        wcscat_s(dst, dst_cap, L" ");
    }
    wcscat_s(dst, dst_cap, L"\"");
    for (const wchar_t *p = arg; *p; p++) {
        if (*p == L'"') {
            wcscat_s(dst, dst_cap, L"\\\"");
        } else {
            size_t len = wcslen(dst);
            if (len + 2 < dst_cap) {
                dst[len] = *p;
                dst[len + 1] = L'\0';
            }
        }
    }
    wcscat_s(dst, dst_cap, L"\"");
}

static int dir_exists(const wchar_t *path) {
    DWORD attr = GetFileAttributesW(path);
    return (attr != INVALID_FILE_ATTRIBUTES && (attr & FILE_ATTRIBUTE_DIRECTORY));
}

static int is_valid_std_handle(HANDLE h) {
    return (h != NULL && h != INVALID_HANDLE_VALUE && GetFileType(h) != FILE_TYPE_UNKNOWN);
}

static HANDLE open_inheritable_nul(DWORD desired_access) {
    SECURITY_ATTRIBUTES sa;
    ZeroMemory(&sa, sizeof(sa));
    sa.nLength = sizeof(sa);
    sa.bInheritHandle = TRUE;
    return CreateFileW(
        L"NUL",
        desired_access,
        FILE_SHARE_READ | FILE_SHARE_WRITE,
        &sa,
        OPEN_EXISTING,
        FILE_ATTRIBUTE_NORMAL,
        NULL
    );
}

int WINAPI wWinMain(HINSTANCE hInstance, HINSTANCE hPrevInstance, LPWSTR lpCmdLine, int nCmdShow) {
    (void)hInstance;
    (void)hPrevInstance;
    (void)lpCmdLine;
    (void)nCmdShow;

    wchar_t exe_path[MAX_PATH * 2];
    DWORD n = GetModuleFileNameW(NULL, exe_path, (DWORD)(sizeof(exe_path) / sizeof(exe_path[0])));
    if (n == 0 || n >= sizeof(exe_path) / sizeof(exe_path[0])) {
        MessageBoxW(NULL, L"Failed to determine Gtk4Tcl executable path.", L"Gtk4Tcl Error", MB_ICONERROR);
        return 1;
    }

    wchar_t root[MAX_PATH * 2];
    wcscpy_s(root, sizeof(root) / sizeof(root[0]), exe_path);
    wchar_t *last_sep = wcsrchr(root, L'\\');
    if (last_sep) *last_sep = L'\0';

    wchar_t bin_dir[MAX_PATH * 2];
    wchar_t loaders_dir[MAX_PATH * 2];
    wchar_t tcl_lib[MAX_PATH * 2];
    wchar_t xdg_dir[MAX_PATH * 2];
    wchar_t schema_dir[MAX_PATH * 2];
    wchar_t pixbuf_cache[MAX_PATH * 2];
    wchar_t tcllib_path[MAX_PATH * 2];
    wchar_t host_exe[MAX_PATH * 2];
    wchar_t dashboard_tcl[MAX_PATH * 2];

    swprintf_s(bin_dir, sizeof(bin_dir) / sizeof(bin_dir[0]), L"%s\\bin", root);
    swprintf_s(loaders_dir, sizeof(loaders_dir) / sizeof(loaders_dir[0]), L"%s\\lib\\gdk-pixbuf-2.0\\2.10.0\\loaders", root);
    swprintf_s(tcl_lib, sizeof(tcl_lib) / sizeof(tcl_lib[0]), L"%s\\lib\\tcl8.6", root);
    swprintf_s(xdg_dir, sizeof(xdg_dir) / sizeof(xdg_dir[0]), L"%s\\share", root);
    swprintf_s(schema_dir, sizeof(schema_dir) / sizeof(schema_dir[0]), L"%s\\share\\glib-2.0\\schemas", root);
    swprintf_s(pixbuf_cache, sizeof(pixbuf_cache) / sizeof(pixbuf_cache[0]), L"%s\\lib\\gdk-pixbuf-2.0\\2.10.0\\loaders.cache", root);
    swprintf_s(host_exe, sizeof(host_exe) / sizeof(host_exe[0]), L"%s\\bin\\gtk4tcl-gui.exe", root);
    swprintf_s(dashboard_tcl, sizeof(dashboard_tcl) / sizeof(dashboard_tcl[0]), L"%s\\Gtk4Tcl_Dashboard.tcl", root);

    /* Format TCLLIBPATH with forward slashes and braces for paths containing spaces */
    wchar_t root_fwd[MAX_PATH * 2];
    wcscpy_s(root_fwd, sizeof(root_fwd) / sizeof(root_fwd[0]), root);
    for (wchar_t *p = root_fwd; *p; p++) {
        if (*p == L'\\') *p = L'/';
    }
    swprintf_s(tcllib_path, sizeof(tcllib_path) / sizeof(tcllib_path[0]), L"{%s}", root_fwd);

    /* Prepend bundle bin and pixbuf loaders directories to PATH */
    static wchar_t old_path[32768] = L"";
    GetEnvironmentVariableW(L"PATH", old_path, (DWORD)(sizeof(old_path) / sizeof(old_path[0])));
    static wchar_t new_path[32768];
    swprintf_s(new_path, sizeof(new_path) / sizeof(new_path[0]), L"%s;%s;%s", bin_dir, loaders_dir, old_path);
    SetEnvironmentVariableW(L"PATH", new_path);

    if (dir_exists(tcl_lib)) {
        SetEnvironmentVariableW(L"TCL_LIBRARY", tcl_lib);
    }
    SetEnvironmentVariableW(L"TCLLIBPATH", tcllib_path);
    SetEnvironmentVariableW(L"XDG_DATA_DIRS", xdg_dir);
    SetEnvironmentVariableW(L"GSETTINGS_SCHEMA_DIR", schema_dir);
    SetEnvironmentVariableW(L"GDK_PIXBUF_MODULE_FILE", pixbuf_cache);
    SetEnvironmentVariableW(L"GTK_EXE_PREFIX", root);
    SetEnvironmentVariableW(L"GTK_DATA_PREFIX", root);

    /* Default to OpenGL renderer with Vulkan disabled so Windows laptops run
     * hardware-accelerated without vkBindImageMemory2 loader errors. */
    wchar_t existing_env[64];
    if (GetEnvironmentVariableW(L"GDK_DISABLE", existing_env, 64) == 0) {
        SetEnvironmentVariableW(L"GDK_DISABLE", L"vulkan");
    }
    if (GetEnvironmentVariableW(L"GSK_RENDERER", existing_env, 64) == 0) {
        SetEnvironmentVariableW(L"GSK_RENDERER", L"gl");
    }
    if (GetEnvironmentVariableW(L"GTK_CSD", existing_env, 64) == 0) {
        SetEnvironmentVariableW(L"GTK_CSD", L"0");
    }

    int argc = 0;
    LPWSTR *wargv = CommandLineToArgvW(GetCommandLineW(), &argc);

    static wchar_t cmdline[32768] = L"";
    append_quoted_arg(cmdline, sizeof(cmdline) / sizeof(cmdline[0]), host_exe);

    const wchar_t *work_dir = NULL;
    if (wargv && argc > 1) {
        for (int i = 1; i < argc; i++) {
            append_quoted_arg(cmdline, sizeof(cmdline) / sizeof(cmdline[0]), wargv[i]);
        }
    } else {
        append_quoted_arg(cmdline, sizeof(cmdline) / sizeof(cmdline[0]), dashboard_tcl);
        work_dir = root;
    }
    if (wargv) LocalFree(wargv);

    STARTUPINFOW si;
    PROCESS_INFORMATION pi;
    ZeroMemory(&si, sizeof(si));
    ZeroMemory(&pi, sizeof(pi));
    si.cb = sizeof(si);

    /* Forward redirected stdio handles when invoked from a shell/pipe;
     * otherwise gui_host.exe binds missing handles to NUL on startup. */
    HANDLE h_in = GetStdHandle(STD_INPUT_HANDLE);
    HANDLE h_out = GetStdHandle(STD_OUTPUT_HANDLE);
    HANDLE h_err = GetStdHandle(STD_ERROR_HANDLE);
    int has_in = is_valid_std_handle(h_in);
    int has_out = is_valid_std_handle(h_out);
    int has_err = is_valid_std_handle(h_err);

    BOOL inherit_handles = FALSE;
    HANDLE nul_in = INVALID_HANDLE_VALUE;
    HANDLE nul_out = INVALID_HANDLE_VALUE;
    HANDLE nul_err = INVALID_HANDLE_VALUE;

    if (has_in || has_out || has_err) {
        if (has_in) {
            SetHandleInformation(h_in, HANDLE_FLAG_INHERIT, HANDLE_FLAG_INHERIT);
        } else {
            nul_in = open_inheritable_nul(GENERIC_READ);
            h_in = nul_in;
        }
        if (has_out) {
            SetHandleInformation(h_out, HANDLE_FLAG_INHERIT, HANDLE_FLAG_INHERIT);
        } else {
            nul_out = open_inheritable_nul(GENERIC_WRITE);
            h_out = nul_out;
        }
        if (has_err) {
            SetHandleInformation(h_err, HANDLE_FLAG_INHERIT, HANDLE_FLAG_INHERIT);
        } else {
            nul_err = open_inheritable_nul(GENERIC_WRITE);
            h_err = nul_err;
        }
        si.dwFlags |= STARTF_USESTDHANDLES;
        si.hStdInput = h_in;
        si.hStdOutput = h_out;
        si.hStdError = h_err;
        inherit_handles = TRUE;
    }

    BOOL created = CreateProcessW(host_exe, cmdline, NULL, NULL, inherit_handles, CREATE_NO_WINDOW, NULL, work_dir, &si, &pi);
    if (nul_in != INVALID_HANDLE_VALUE) CloseHandle(nul_in);
    if (nul_out != INVALID_HANDLE_VALUE) CloseHandle(nul_out);
    if (nul_err != INVALID_HANDLE_VALUE) CloseHandle(nul_err);

    if (!created) {
        wchar_t msg[MAX_PATH * 3];
        swprintf_s(msg, sizeof(msg) / sizeof(msg[0]), L"Could not start %s (error %lu).", host_exe, GetLastError());
        MessageBoxW(NULL, msg, L"Gtk4Tcl Error", MB_ICONERROR);
        return 1;
    }

    WaitForSingleObject(pi.hProcess, INFINITE);
    DWORD exit_code = 0;
    GetExitCodeProcess(pi.hProcess, &exit_code);
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    return (int)exit_code;
}
