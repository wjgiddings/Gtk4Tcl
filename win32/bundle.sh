#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WIN_DIR="$ROOT_DIR/win32"
VERSION="1.2.4"
STAGE_NAME="Gtk4Tcl-${VERSION}-win64"
DIST_DIR="$WIN_DIR/dist"
STAGE_DIR="$DIST_DIR/$STAGE_NAME"
ZIP_PATH="$DIST_DIR/${STAGE_NAME}-portable.zip"
MINGW_PREFIX="${MINGW_PREFIX:-/ucrt64}"

echo "=== Staging Gtk4Tcl v${VERSION} Windows x64 Portable Bundle ==="
echo "ROOT_DIR=$ROOT_DIR"
echo "MINGW_PREFIX=$MINGW_PREFIX"

rm -rf "$STAGE_DIR" "$ZIP_PATH"
mkdir -p \
    "$STAGE_DIR/bin" \
    "$STAGE_DIR/src/packages" \
    "$STAGE_DIR/lib/gdk-pixbuf-2.0/2.10.0/loaders" \
    "$STAGE_DIR/share/glib-2.0/schemas" \
    "$STAGE_DIR/share/icons" \
    "$STAGE_DIR/share/gtksourceview-5" \
    "$STAGE_DIR/licenses" \
    "$STAGE_DIR/demos" \
    "$STAGE_DIR/resources"

# 1. Root files & launcher
cp "$WIN_DIR/Gtk4Tcl.exe" "$STAGE_DIR/"
cp "$ROOT_DIR/Gtk4Tcl_Dashboard.tcl" "$STAGE_DIR/"
cp "$ROOT_DIR/pkgIndex.tcl" "$STAGE_DIR/"
cp "$ROOT_DIR/README.md" "$STAGE_DIR/"
cp "$ROOT_DIR/LICENSE" "$STAGE_DIR/"
cp "$ROOT_DIR/license.terms" "$STAGE_DIR/"
cp "$ROOT_DIR/changelog" "$STAGE_DIR/"

# Detect tclsh binary name in MINGW_PREFIX/bin (tclsh86.exe or tclsh.exe)
TCLSH_BIN="$(find "$MINGW_PREFIX/bin" -maxdepth 1 -name 'tclsh*.exe' | sort | head -n 1)"
if [[ -z "$TCLSH_BIN" ]]; then
    echo "ERROR: Could not find tclsh*.exe in $MINGW_PREFIX/bin" >&2
    exit 1
fi
TCLSH_NAME="$(basename "$TCLSH_BIN")"
cp "$TCLSH_BIN" "$STAGE_DIR/bin/$TCLSH_NAME"

# Create console CLI wrapper batch file
cat > "$STAGE_DIR/gtk4tcl-cli.bat" <<EOF
@echo off
setlocal
set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\\" set "ROOT=%ROOT:~0,-1%"
set "PATH=%ROOT%\\bin;%ROOT%\\lib\\gdk-pixbuf-2.0\\2.10.0\\loaders;%PATH%"
set "ROOT_FWD=%ROOT:\\=/%"
set "TCLLIBPATH={%ROOT_FWD%}"
if exist "%ROOT%\\lib\\tcl8.6" set "TCL_LIBRARY=%ROOT%\\lib\\tcl8.6"
set "XDG_DATA_DIRS=%ROOT%\\share"
set "GSETTINGS_SCHEMA_DIR=%ROOT%\\share\\glib-2.0\\schemas"
set "GDK_PIXBUF_MODULE_FILE=%ROOT%\\lib\\gdk-pixbuf-2.0\\2.10.0\\loaders.cache"
set "GTK_EXE_PREFIX=%ROOT%"
set "GTK_DATA_PREFIX=%ROOT%"
if not defined GDK_DISABLE set "GDK_DISABLE=vulkan"
if not defined GSK_RENDERER set "GSK_RENDERER=gl"
if not defined GTK_CSD set "GTK_CSD=0"
"%ROOT%\\bin\\${TCLSH_NAME}" %*
EOF

# 2. GUI host & gspawn helpers
cp "$WIN_DIR/gtk4tcl-gui.exe" "$STAGE_DIR/bin/"
for helper in gspawn-win64-helper.exe gspawn-win64-helper-console.exe; do
    if [[ -f "$MINGW_PREFIX/bin/$helper" ]]; then
        cp "$MINGW_PREFIX/bin/$helper" "$STAGE_DIR/bin/"
    else
        echo "WARNING: $helper not found in $MINGW_PREFIX/bin" >&2
    fi
done

# 3. Gtk4Tcl native DLLs & Tcl modules
cp "$ROOT_DIR/src/gtk4tcl.dll" "$STAGE_DIR/src/"
cp "$ROOT_DIR/src/libgclgutter.dll" "$STAGE_DIR/src/"
cp "$ROOT_DIR/src/Gtk4Tcl.tcl" "$STAGE_DIR/src/"
for f in "$ROOT_DIR"/src/Gtk4Tcl_*.tcl; do
    base="$(basename "$f")"
    if [[ "$base" == *stripped* || "$base" == *bak* ]]; then
        continue
    fi
    cp "$f" "$STAGE_DIR/src/"
done
cp "$ROOT_DIR/src/packages/"*.tcl "$STAGE_DIR/src/packages/"

# 4. Tcl standard library
for tcl_dir in "$MINGW_PREFIX/lib/tcl8.6" "$MINGW_PREFIX/lib/tcl8" "$MINGW_PREFIX/lib/tcl9.0"; do
    if [[ -d "$tcl_dir" ]]; then
        cp -r "$tcl_dir" "$STAGE_DIR/lib/"
    fi
done

# 5. GDK-Pixbuf loaders & relocatable loaders.cache
if [[ -d "$MINGW_PREFIX/lib/gdk-pixbuf-2.0/2.10.0/loaders" ]]; then
    cp "$MINGW_PREFIX/lib/gdk-pixbuf-2.0/2.10.0/loaders/"*.dll "$STAGE_DIR/lib/gdk-pixbuf-2.0/2.10.0/loaders/" || true
fi
if command -v gdk-pixbuf-query-loaders >/dev/null 2>&1; then
    gdk-pixbuf-query-loaders \
        | sed -E 's|"[^"]*/([^/]+\.dll)"|"\1"|g' \
        > "$STAGE_DIR/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache"
elif [[ -f "$MINGW_PREFIX/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache" ]]; then
    sed -E 's|"[^"]*/([^/]+\.dll)"|"\1"|g' \
        "$MINGW_PREFIX/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache" \
        > "$STAGE_DIR/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache"
fi

# 6. Enchant & GIO modules (if present)
if [[ -d "$MINGW_PREFIX/lib/enchant-2" ]]; then
    mkdir -p "$STAGE_DIR/lib/enchant-2"
    cp "$MINGW_PREFIX/lib/enchant-2/"*.dll "$STAGE_DIR/lib/enchant-2/" 2>/dev/null || true
fi
if [[ -d "$MINGW_PREFIX/lib/gio/modules" ]]; then
    mkdir -p "$STAGE_DIR/lib/gio/modules"
    cp "$MINGW_PREFIX/lib/gio/modules/"*.dll "$STAGE_DIR/lib/gio/modules/" 2>/dev/null || true
fi

# 7. Collect all transitive UCRT64 DLLs using ntldd -R
echo "Resolving transitive DLL dependencies with ntldd..."
DLL_ROOTS=(
    "$STAGE_DIR/src/gtk4tcl.dll"
    "$STAGE_DIR/src/libgclgutter.dll"
    "$STAGE_DIR/bin/gtk4tcl-gui.exe"
    "$STAGE_DIR/bin/$TCLSH_NAME"
)
for extra in \
    "$MINGW_PREFIX/bin/librsvg-2-2.dll" \
    "$MINGW_PREFIX/bin/libepoxy-0.dll" \
    "$MINGW_PREFIX/bin/libgtksourceview-5-0.dll" \
    "$MINGW_PREFIX/bin/libspelling-1-2.dll" \
    "$MINGW_PREFIX/bin/libspelling-1-1.dll" \
    "$MINGW_PREFIX/bin/libenchant-2.dll"; do
    if [[ -f "$extra" ]]; then
        cp -n "$extra" "$STAGE_DIR/bin/" || true
        DLL_ROOTS+=("$extra")
    fi
done
# Ensure MSYS2 Vulkan loader is bundled so libgtk-4-1.dll does not depend on an
# older System32\vulkan-1.dll (which can lack vkBindImageMemory2 on older drivers).
echo "Locating Vulkan loader DLL in $MINGW_PREFIX..."
VULKAN_DLL="$(find "$MINGW_PREFIX/bin" -maxdepth 1 \( -iname 'vulkan-1.dll' -o -iname 'libvulkan-1.dll' \) | sort | head -n 1 || true)"
if [[ -z "$VULKAN_DLL" ]]; then
    echo "ERROR: Neither vulkan-1.dll nor libvulkan-1.dll found in $MINGW_PREFIX/bin" >&2
    find "$MINGW_PREFIX" -iname '*vulkan*.dll' >&2 || true
    exit 1
fi
echo "Bundling Vulkan loader: $VULKAN_DLL -> $STAGE_DIR/bin/vulkan-1.dll"
cp -f "$VULKAN_DLL" "$STAGE_DIR/bin/vulkan-1.dll"
cp -f "$VULKAN_DLL" "$STAGE_DIR/bin/$(basename "$VULKAN_DLL")"
DLL_ROOTS+=("$VULKAN_DLL")
for loader in "$STAGE_DIR/lib/gdk-pixbuf-2.0/2.10.0/loaders/"*.dll; do
    [[ -f "$loader" ]] && DLL_ROOTS+=("$loader")
done
for ench in "$STAGE_DIR/lib/enchant-2/"*.dll; do
    [[ -f "$ench" ]] && DLL_ROOTS+=("$ench")
done
for giomod in "$STAGE_DIR/lib/gio/modules/"*.dll; do
    [[ -f "$giomod" ]] && DLL_ROOTS+=("$giomod")
done

MINGW_WIN_PREFIX="$(cygpath -m "$MINGW_PREFIX" | tr '[:upper:]' '[:lower:]')"
for target in "${DLL_ROOTS[@]}"; do
    ntldd -R "$target" 2>/dev/null \
        | awk '/=>/ {print $3}' \
        | tr '\\' '/' \
        | while IFS= read -r dep_path; do
            [[ -z "$dep_path" || "$dep_path" == "not" ]] && continue
            dep_lower="$(echo "$dep_path" | tr '[:upper:]' '[:lower:]')"
            if [[ "$dep_lower" == "$MINGW_WIN_PREFIX"* || "$dep_lower" == /ucrt64/* ]]; then
                unix_dep="$(cygpath -u "$dep_path" 2>/dev/null || echo "$dep_path")"
                if [[ -f "$unix_dep" ]]; then
                    cp -n "$unix_dep" "$STAGE_DIR/bin/" || true
                fi
            fi
        done
done

# 8. GLib schemas, icons, GtkSourceView specs, Hunspell dicts, Fontconfig
if [[ -d "$MINGW_PREFIX/share/glib-2.0/schemas" ]]; then
    cp "$MINGW_PREFIX/share/glib-2.0/schemas/"*.xml "$STAGE_DIR/share/glib-2.0/schemas/" 2>/dev/null || true
    if command -v glib-compile-schemas >/dev/null 2>&1; then
        glib-compile-schemas "$STAGE_DIR/share/glib-2.0/schemas"
    elif [[ -f "$MINGW_PREFIX/share/glib-2.0/schemas/gschemas.compiled" ]]; then
        cp "$MINGW_PREFIX/share/glib-2.0/schemas/gschemas.compiled" "$STAGE_DIR/share/glib-2.0/schemas/"
    fi
fi

for theme in Adwaita hicolor; do
    if [[ -d "$MINGW_PREFIX/share/icons/$theme" ]]; then
        cp -r "$MINGW_PREFIX/share/icons/$theme" "$STAGE_DIR/share/icons/"
        if command -v gtk4-update-icon-cache >/dev/null 2>&1; then
            gtk4-update-icon-cache -q -t -f "$STAGE_DIR/share/icons/$theme" || true
        fi
    fi
done

if [[ -d "$MINGW_PREFIX/share/gtksourceview-5" ]]; then
    cp -r "$MINGW_PREFIX/share/gtksourceview-5/"* "$STAGE_DIR/share/gtksourceview-5/"
fi
if [[ -d "$MINGW_PREFIX/share/hunspell" ]]; then
    mkdir -p "$STAGE_DIR/share/hunspell"
    cp -r "$MINGW_PREFIX/share/hunspell/"* "$STAGE_DIR/share/hunspell/" 2>/dev/null || true
fi
if [[ -d "$MINGW_PREFIX/etc/fonts" ]]; then
    mkdir -p "$STAGE_DIR/etc"
    cp -r "$MINGW_PREFIX/etc/fonts" "$STAGE_DIR/etc/"
fi

# 9. Resources, demos, docs, licenses
cp -r "$ROOT_DIR/resources/"* "$STAGE_DIR/resources/"
cp -r "$ROOT_DIR/demos/"* "$STAGE_DIR/demos/"
if [[ -d "$ROOT_DIR/docs" ]]; then
    mkdir -p "$STAGE_DIR/docs"
    cp -r "$ROOT_DIR/docs/"* "$STAGE_DIR/docs/" 2>/dev/null || true
fi

cp "$ROOT_DIR/LICENSE" "$STAGE_DIR/licenses/Gtk4Tcl-LICENSE.txt"
cp "$ROOT_DIR/license.terms" "$STAGE_DIR/licenses/Gtk4Tcl-license.terms.txt"
for pkg in gtk4 glib2 gtksourceview5 libspelling librsvg libepoxy libffi tcl pango cairo gdk-pixbuf2; do
    if [[ -d "$MINGW_PREFIX/share/licenses/$pkg" ]]; then
        mkdir -p "$STAGE_DIR/licenses/$pkg"
        cp -r "$MINGW_PREFIX/share/licenses/$pkg/"* "$STAGE_DIR/licenses/$pkg/" 2>/dev/null || true
    fi
done

# 10. Create portable ZIP
echo "Creating portable ZIP: $ZIP_PATH"
if command -v zip >/dev/null 2>&1; then
    (cd "$DIST_DIR" && zip -qr "$(basename "$ZIP_PATH")" "$STAGE_NAME")
else
    powershell.exe -NoProfile -Command "Compress-Archive -Path '$(cygpath -w "$STAGE_DIR")' -DestinationPath '$(cygpath -w "$ZIP_PATH")' -Force"
fi

echo "=== Portable bundle ready: $ZIP_PATH ==="
