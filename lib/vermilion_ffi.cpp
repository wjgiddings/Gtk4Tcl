#include <stdlib.h>
#include <stdio.h>

#include "vgl.h"
#include "vbm.h"
#include "vermilion.h"

extern "C" {

// Initialize gl3w and return the GL version (or 0 if failed)
int vbm_init_gl3w() {
    return gl3wInit();
}

// Instantiate a VBObject
void* vbm_create() {
    return new VBObject();
}

// Destroy a VBObject
void vbm_destroy(void* obj) {
    if (obj) {
        delete static_cast<VBObject*>(obj);
    }
}

// Load a VBM file
// Returns 1 on success, 0 on failure.
int vbm_load(void* obj, const char* filename, int vertexIndex, int normalIndex, int texCoord0Index) {
    if (!obj || !filename) return 0;
    bool success = static_cast<VBObject*>(obj)->LoadFromVBM(filename, vertexIndex, normalIndex, texCoord0Index);
    return success ? 1 : 0;
}

// Free the object's OpenGL resources
void vbm_free(void* obj) {
    if (obj) {
        static_cast<VBObject*>(obj)->Free();
    }
}

// Render the VBM object
void vbm_render(void* obj, unsigned int frame_index, unsigned int instances) {
    if (obj) {
        static_cast<VBObject*>(obj)->Render(frame_index, instances);
    }
}

// Bind the Vertex Array Object associated with the VBObject
void vbm_bind_vao(void* obj) {
    if (obj) {
        static_cast<VBObject*>(obj)->BindVertexArray();
    }
}

// Get Vertex Count
unsigned int vbm_get_vertex_count(void* obj, unsigned int frame) {
    if (obj) {
        return static_cast<VBObject*>(obj)->GetVertexCount(frame);
    }
    return 0;
}

} // extern "C"
