#ifdef _WIN32

#include <windows.h>
#include <psapi.h>
#include <glib.h>
#include <gdk/gdk.h>
#include <gdk/win32/gdkwin32.h>
#include <ctype.h>
#include <string.h>
#include "platform_win.h"

typedef struct {
    void *addr;
    int is_indirect;
} GclSymEntry;

static GPtrArray *gcl_win_modules = NULL;
static GHashTable *gcl_win_sym_cache = NULL;
static HMODULE gcl_epoxy_module = NULL;

static void gcl_win_register_module(HMODULE h) {
    if (!h || !gcl_win_modules) return;
    for (guint i = 0; i < gcl_win_modules->len; i++) {
        if ((HMODULE)g_ptr_array_index(gcl_win_modules, i) == h) {
            return;
        }
    }
    g_ptr_array_add(gcl_win_modules, (gpointer)h);
}

void gcl_win_init_modules(void) {
    if (gcl_win_modules) return;

    gcl_win_modules = g_ptr_array_new();
    gcl_win_sym_cache = g_hash_table_new_full(g_str_hash, g_str_equal, g_free, g_free);

    /* Self-register gtk4tcl.dll so pixbuf helpers and GtkTable symbols resolve */
    HMODULE self_mod = NULL;
    if (GetModuleHandleExA(
            GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
            (LPCSTR)&gcl_win_init_modules,
            &self_mod)) {
        gcl_win_register_module(self_mod);
    }

    static const char *const core_dlls[] = {
        "libgtk-4-1.dll",
        "libglib-2.0-0.dll",
        "libgobject-2.0-0.dll",
        "libgio-2.0-0.dll",
        "libpango-1.0-0.dll",
        "libpangocairo-1.0-0.dll",
        "libgdk_pixbuf-2.0-0.dll",
        "libcairo-2.dll",
        "libgraphene-1.0-0.dll",
        "librsvg-2-2.dll",
        "libepoxy-0.dll",
        "libgtksourceview-5-0.dll",
        "libspelling-1-2.dll",
        "libspelling-1-1.dll",
        NULL
    };

    for (int i = 0; core_dlls[i] != NULL; i++) {
        HMODULE h = GetModuleHandleA(core_dlls[i]);
        if (!h) {
            h = LoadLibraryA(core_dlls[i]);
        }
        if (h) {
            gcl_win_register_module(h);
            if (strcmp(core_dlls[i], "libepoxy-0.dll") == 0) {
                gcl_epoxy_module = h;
            }
        }
    }
}

void *gcl_win_dlopen(const char *utf8_path) {
    if (!utf8_path || !*utf8_path) return NULL;
    gcl_win_init_modules();

    gunichar2 *wpath = g_utf8_to_utf16(utf8_path, -1, NULL, NULL, NULL);
    if (!wpath) return NULL;

    HMODULE h = LoadLibraryW((LPCWSTR)wpath);
    g_free(wpath);

    if (h) {
        gcl_win_register_module(h);
        if (strstr(utf8_path, "epoxy") != NULL && !gcl_epoxy_module) {
            gcl_epoxy_module = h;
        }
    }
    return (void *)h;
}

void *gcl_win_resolve_symbol(const char *symbol_name, int *is_indirect) {
    if (is_indirect) *is_indirect = 0;
    if (!symbol_name || !*symbol_name) return NULL;
    gcl_win_init_modules();

    GclSymEntry *cached = (GclSymEntry *)g_hash_table_lookup(gcl_win_sym_cache, symbol_name);
    if (cached) {
        if (is_indirect) *is_indirect = cached->is_indirect;
        return cached->is_indirect ? *(void **)cached->addr : cached->addr;
    }

    for (guint i = 0; i < gcl_win_modules->len; i++) {
        HMODULE mod = (HMODULE)g_ptr_array_index(gcl_win_modules, i);
        FARPROC proc = GetProcAddress(mod, symbol_name);
        if (proc) {
            GclSymEntry *entry = g_new(GclSymEntry, 1);
            entry->addr = (void *)proc;
            entry->is_indirect = 0;
            g_hash_table_insert(gcl_win_sym_cache, g_strdup(symbol_name), entry);
            return entry->addr;
        }
    }

    /* libepoxy exports epoxy_gl* as function-pointer variables (D symbols) */
    if (gcl_epoxy_module &&
        symbol_name[0] == 'g' &&
        symbol_name[1] == 'l' &&
        isupper((unsigned char)symbol_name[2])) {
        char *epoxy_name = g_strdup_printf("epoxy_%s", symbol_name);
        FARPROC slot = GetProcAddress(gcl_epoxy_module, epoxy_name);
        g_free(epoxy_name);
        if (slot) {
            GclSymEntry *entry = g_new(GclSymEntry, 1);
            entry->addr = (void *)slot;
            entry->is_indirect = 1;
            g_hash_table_insert(gcl_win_sym_cache, g_strdup(symbol_name), entry);
            if (is_indirect) *is_indirect = 1;
            return *(void **)entry->addr;
        }
    }

    return NULL;
}

void gcl_win_move_surface(GdkSurface *surface, int x, int y) {
    if (!surface) return;
    HWND hwnd = (HWND)gdk_win32_surface_get_handle(surface);
    if (hwnd) {
        SetWindowPos(hwnd, NULL, x, y, 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE);
    }
}

int gcl_win_get_cursor_pos(int *x, int *y) {
    POINT pt;
    if (GetCursorPos(&pt)) {
        if (x) *x = (int)pt.x;
        if (y) *y = (int)pt.y;
        return 1;
    }
    return 0;
}

unsigned long long gcl_win_memory_kb(void) {
    PROCESS_MEMORY_COUNTERS pmc;
    if (GetProcessMemoryInfo(GetCurrentProcess(), &pmc, sizeof(pmc))) {
        return (unsigned long long)(pmc.WorkingSetSize / 1024);
    }
    return 0;
}

#endif /* _WIN32 */
