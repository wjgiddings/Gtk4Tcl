#!/bin/bash

# Exit on error
set -e

echo "Building Vermilion FFI shared library..."

REDBOOK_INC="/home/wjgiddings/Downloads/OGLPG-9th-Edition/OGLPG-9th-Edition/include"
REDBOOK_LIB="/home/wjgiddings/Downloads/OGLPG-9th-Edition/OGLPG-9th-Edition/lib"
OUTPUT_SO="/home/wjgiddings/Gtk4Tcl/lib/libvermilion.so"

g++ -fPIC -shared -O2 -fpermissive -include cstring \
    -I"$REDBOOK_INC" \
    -I"/home/wjgiddings/Gtk4Tcl/lib/include" \
    lib/src/gl3w.c \
    lib/src/vbm.cpp \
    lib/src/loadtexture.cpp \
    lib/src/targa.cpp \
    lib/src/vdds.cpp \
    /home/wjgiddings/Gtk4Tcl/lib/vermilion_ffi.cpp \
    -o "$OUTPUT_SO" \
    -ldl

echo "Successfully built $OUTPUT_SO"
