#ifndef GCL_PLATFORM_WIN_H
#define GCL_PLATFORM_WIN_H

#ifdef _WIN32
#  define GCL_EXPORT __declspec(dllexport)
#else
#  define GCL_EXPORT __attribute__((visibility("default")))
#endif

#ifdef _WIN32
#include <gdk/gdk.h>

void gcl_win_init_modules(void);
void *gcl_win_dlopen(const char *utf8_path);
void *gcl_win_resolve_symbol(const char *symbol_name, int *is_indirect);
void gcl_win_move_surface(GdkSurface *surface, int x, int y);
int gcl_win_get_cursor_pos(int *x, int *y);
unsigned long long gcl_win_memory_kb(void);
#endif

#endif /* GCL_PLATFORM_WIN_H */
