#define _GNU_SOURCE
#include <tcl.h>
#define GL_GLEXT_PROTOTYPES
#include <GL/gl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif

// --- Math Structures ---
typedef struct {
    float x, y, z;
} Vec3;

typedef struct {
    float x, y, z, w;
} Quat;

// --- Frame3d structures ---
typedef struct Frame3d_Node {
    char name[64];
    unsigned int vao;
    unsigned int vbo;
    unsigned int vertex_count;
    float local_matrix[16];
    float world_matrix[16];
    
    // C hierarchy pointers
    struct Frame3d_Node* parent;
    
    // Temporary client-side vertex data before realization
    float* temp_vertices; // interleaves pos(3), normal(3)
} Frame3d_Node;

#define MAX_NODES 64
typedef struct {
    Frame3d_Node nodes[MAX_NODES];
    int node_count;
} Scene;

// --- Animator structures ---
typedef struct {
    int frame;
    float x, y, z, w;
} KeyframeQuat;

typedef struct {
    int frame;
    float x, y, z;
} KeyframeVec3;

#define MAX_KEYS 256
typedef struct {
    char target_node[64];
    KeyframeVec3 pos_keys[MAX_KEYS];
    int pos_count;
    KeyframeQuat rot_keys[MAX_KEYS];
    int rot_count;
} AnimTrack;

#define MAX_TRACKS 32
typedef struct {
    AnimTrack tracks[MAX_TRACKS];
    int track_count;
    int max_frames;
    float fps;
} AnimClip;

// --- Linear Algebra Helper Functions (Column-major 4x4) ---
static void mat4_identity(float* m) {
    memset(m, 0, 16 * sizeof(float));
    m[0] = 1.0f;
    m[5] = 1.0f;
    m[10] = 1.0f;
    m[15] = 1.0f;
}

static void mat4_multiply(const float* a, const float* b, float* out) {
    float temp[16];
    for (int i = 0; i < 4; i++) {
        for (int j = 0; j < 4; j++) {
            float sum = 0.0f;
            for (int k = 0; k < 4; k++) {
                sum += a[k * 4 + j] * b[i * 4 + k];
            }
            temp[i * 4 + j] = sum;
        }
    }
    memcpy(out, temp, 16 * sizeof(float));
}

static void mat4_perspective(float fovy, float aspect, float near_val, float far_val, float* m) {
    float f = 1.0f / tanf(fovy * (float)M_PI / 360.0f);
    float nf = 1.0f / (near_val - far_val);
    memset(m, 0, 16 * sizeof(float));
    m[0] = f / aspect;
    m[5] = f;
    m[10] = (far_val + near_val) * nf;
    m[11] = -1.0f;
    m[14] = (2.0f * far_val * near_val) * nf;
}

// Convert Quaternion + Position to Column-major 4x4 matrix
static void quat_pos_to_matrix(Quat q, Vec3 p, float* m) {
    float xx = q.x * q.x;
    float xy = q.x * q.y;
    float xz = q.x * q.z;
    float xw = q.x * q.w;
    float yy = q.y * q.y;
    float yz = q.y * q.z;
    float yw = q.y * q.w;
    float zz = q.z * q.z;
    float zw = q.z * q.w;

    m[0]  = 1.0f - 2.0f * (yy + zz);
    m[1]  = 2.0f * (xy + zw);
    m[2]  = 2.0f * (xz - yw);
    m[3]  = 0.0f;

    m[4]  = 2.0f * (xy - zw);
    m[5]  = 1.0f - 2.0f * (xx + zz);
    m[6]  = 2.0f * (yz + xw);
    m[7]  = 0.0f;

    m[8]  = 2.0f * (xz + yw);
    m[9]  = 2.0f * (yz - xw);
    m[10] = 1.0f - 2.0f * (xx + yy);
    m[11] = 0.0f;

    m[12] = p.x;
    m[13] = p.y;
    m[14] = p.z;
    m[15] = 1.0f;
}

// --- Animator Interpolation Engine ---
Quat Animator_Slerp(KeyframeQuat q1, KeyframeQuat q2, float alpha) {
    Quat q;
    float dot = q1.x * q2.x + q1.y * q2.y + q1.z * q2.z + q1.w * q2.w;
    
    float q2_x = q2.x, q2_y = q2.y, q2_z = q2.z, q2_w = q2.w;
    if (dot < 0.0f) {
        dot = -dot;
        q2_x = -q2_x;
        q2_y = -q2_y;
        q2_z = -q2_z;
        q2_w = -q2_w;
    }
    
    if (dot > 0.9995f) {
        q.x = q1.x + alpha * (q2_x - q1.x);
        q.y = q1.y + alpha * (q2_y - q1.y);
        q.z = q1.z + alpha * (q2_z - q1.z);
        q.w = q1.w + alpha * (q2_w - q1.w);
        
        float len = sqrtf(q.x*q.x + q.y*q.y + q.z*q.z + q.w*q.w);
        if (len > 0.0f) {
            q.x /= len; q.y /= len; q.z /= len; q.w /= len;
        }
        return q;
    }
    
    float theta_0 = acosf(dot);
    float theta = theta_0 * alpha;
    float sin_theta = sinf(theta);
    float sin_theta_0 = sinf(theta_0);
    
    float s0 = cosf(theta) - dot * sin_theta / sin_theta_0;
    float s1 = sin_theta / sin_theta_0;
    
    q.x = s0 * q1.x + s1 * q2_x;
    q.y = s0 * q1.y + s1 * q2_y;
    q.z = s0 * q1.z + s1 * q2_z;
    q.w = s0 * q1.w + s1 * q2_w;
    
    return q;
}

static Vec3 Animator_LerpVec3(KeyframeVec3 v1, KeyframeVec3 v2, float alpha) {
    Vec3 v;
    v.x = v1.x + alpha * (v2.x - v1.x);
    v.y = v1.y + alpha * (v2.y - v1.y);
    v.z = v1.z + alpha * (v2.z - v1.z);
    return v;
}

static int find_keyframe_index_pos(const KeyframeVec3* keys, int count, int frame) {
    if (count <= 0) return -1;
    if (frame <= keys[0].frame) return 0;
    if (frame >= keys[count - 1].frame) return count - 1;
    
    int low = 0;
    int high = count - 1;
    while (low <= high) {
        int mid = low + (high - low) / 2;
        if (keys[mid].frame == frame) {
            return mid;
        } else if (keys[mid].frame < frame) {
            low = mid + 1;
        } else {
            high = mid - 1;
        }
    }
    return high;
}

static int find_keyframe_index_rot(const KeyframeQuat* keys, int count, int frame) {
    if (count <= 0) return -1;
    if (frame <= keys[0].frame) return 0;
    if (frame >= keys[count - 1].frame) return count - 1;
    
    int low = 0;
    int high = count - 1;
    while (low <= high) {
        int mid = low + (high - low) / 2;
        if (keys[mid].frame == frame) {
            return mid;
        } else if (keys[mid].frame < frame) {
            low = mid + 1;
        } else {
            high = mid - 1;
        }
    }
    return high;
}

// --- Wavefront .obj Parser ---
// This parses an OBJ file, handles o/g grouping tags, computes smooth vertex normals,
// and normalizes all coordinates so that the entire mesh bounds fit within target system size.
static Scene* parse_obj(const char* filepath) {
    FILE* f = fopen(filepath, "r");
    if (!f) return NULL;

    Scene* scene = calloc(1, sizeof(Scene));
    if (!scene) {
        fclose(f);
        return NULL;
    }

    // Global arrays to collect raw positions
    Vec3* global_v = NULL;
    int v_count = 0;
    int v_cap = 0;

    // Temporary structure to hold faces before triangulation
    typedef struct {
        int v_idx[3];
        int node_idx;
    } Face;
    
    Face* faces = NULL;
    int face_count = 0;
    int face_cap = 0;

    char line[256];
    int current_node_idx = -1;

    // First, pass through file and parse positions and faces
    while (fgets(line, sizeof(line), f)) {
        // Strip leading spaces
        char* lptr = line;
        while (*lptr == ' ' || *lptr == '\t') lptr++;
        if (*lptr == '\0' || *lptr == '#' || *lptr == '\n' || *lptr == '\r') continue;

        char type[16];
        if (sscanf(lptr, "%15s", type) != 1) continue;

        if (strcmp(type, "o") == 0 || strcmp(type, "g") == 0) {
            char name[64] = "";
            sscanf(lptr + strlen(type), "%63s", name);
            if (strlen(name) == 0) {
                sprintf(name, "node_%d", scene->node_count);
            }
            
            // Add a new node
            if (scene->node_count < MAX_NODES) {
                current_node_idx = scene->node_count;
                Frame3d_Node* node = &scene->nodes[current_node_idx];
                strcpy(node->name, name);
                mat4_identity(node->local_matrix);
                mat4_identity(node->world_matrix);
                node->parent = NULL;
                scene->node_count++;
            }
        } 
        else if (strcmp(type, "v") == 0) {
            float x, y, z;
            if (sscanf(lptr + 2, "%f %f %f", &x, &y, &z) == 3) {
                if (v_count >= v_cap) {
                    v_cap = v_cap == 0 ? 1024 : v_cap * 2;
                    global_v = realloc(global_v, v_cap * sizeof(Vec3));
                }
                global_v[v_count].x = x;
                global_v[v_count].y = y;
                global_v[v_count].z = z;
                v_count++;
            }
        } 
        else if (strcmp(type, "f") == 0) {
            // Ensure there is at least one node
            if (current_node_idx == -1) {
                current_node_idx = 0;
                Frame3d_Node* node = &scene->nodes[0];
                strcpy(node->name, "default");
                mat4_identity(node->local_matrix);
                mat4_identity(node->world_matrix);
                node->parent = NULL;
                scene->node_count = 1;
            }

            // Parse face indices (handle simple space-separated index lists)
            int indices[16];
            int idx_cnt = 0;
            char* token = strtok(lptr + 2, " \t\r\n");
            while (token && idx_cnt < 16) {
                int v_idx = 0;
                // OBJ index format can be v/vt/vn, v//vn, or just v.
                // We only care about position index (the first integer)
                if (sscanf(token, "%d", &v_idx) == 1) {
                    // Convert 1-based index (possibly negative) to 0-based index
                    if (v_idx > 0) {
                        indices[idx_cnt++] = v_idx - 1;
                    } else if (v_idx < 0) {
                        indices[idx_cnt++] = v_count + v_idx;
                    }
                }
                token = strtok(NULL, " \t\r\n");
            }

            // Triangulate polygons using triangle fan
            for (int k = 1; k < idx_cnt - 1; k++) {
                if (face_count >= face_cap) {
                    face_cap = face_cap == 0 ? 1024 : face_cap * 2;
                    faces = realloc(faces, face_cap * sizeof(Face));
                }
                faces[face_count].v_idx[0] = indices[0];
                faces[face_count].v_idx[1] = indices[k];
                faces[face_count].v_idx[2] = indices[k + 1];
                faces[face_count].node_idx = current_node_idx;
                face_count++;
            }
        }
    }
    fclose(f);

    if (v_count == 0 || face_count == 0) {
        free(global_v);
        free(faces);
        free(scene);
        return NULL;
    }

    // --- Normalize Scene Scale & Bounding Box ---
    // Compute the global bounding box over all raw vertices
    float min_x = 1e9f, max_x = -1e9f;
    float min_y = 1e9f, max_y = -1e9f;
    float min_z = 1e9f, max_z = -1e9f;
    for (int i = 0; i < v_count; i++) {
        if (global_v[i].x < min_x) min_x = global_v[i].x;
        if (global_v[i].x > max_x) max_x = global_v[i].x;
        if (global_v[i].y < min_y) min_y = global_v[i].y;
        if (global_v[i].y > max_y) max_y = global_v[i].y;
        if (global_v[i].z < min_z) min_z = global_v[i].z;
        if (global_v[i].z > max_z) max_z = global_v[i].z;
    }

    float cx = (min_x + max_x) * 0.5f;
    float cy = (min_y + max_y) * 0.5f;
    float cz = (min_z + max_z) * 0.5f;
    float dx = max_x - min_x;
    float dy = max_y - min_y;
    float dz = max_z - min_z;
    float max_dim = dx;
    if (dy > max_dim) max_dim = dy;
    if (dz > max_dim) max_dim = dz;
    if (max_dim <= 0.0f) max_dim = 1.0f;

    // Scale down to standard dimension (-1.5 to 1.5 height)
    float target_scale = 3.0f / max_dim;
    for (int i = 0; i < v_count; i++) {
        global_v[i].x = (global_v[i].x - cx) * target_scale;
        global_v[i].y = (global_v[i].y - cy) * target_scale;
        global_v[i].z = (global_v[i].z - cz) * target_scale;
    }

    // --- Compute Smooth Normals ---
    // Allocate normal accumulators
    Vec3* normals = calloc(v_count, sizeof(Vec3));
    for (int i = 0; i < face_count; i++) {
        int i0 = faces[i].v_idx[0];
        int i1 = faces[i].v_idx[1];
        int i2 = faces[i].v_idx[2];

        // Ensure indices are within bounds
        if (i0 < 0 || i0 >= v_count || i1 < 0 || i1 >= v_count || i2 < 0 || i2 >= v_count) {
            continue;
        }

        Vec3 v0 = global_v[i0];
        Vec3 v1 = global_v[i1];
        Vec3 v2 = global_v[i2];

        // Edge vectors
        Vec3 e1 = { v1.x - v0.x, v1.y - v0.y, v1.z - v0.z };
        Vec3 e2 = { v2.x - v0.x, v2.y - v0.y, v2.z - v0.z };

        // Cross product = normal
        Vec3 fn = {
            e1.y * e2.z - e1.z * e2.y,
            e1.z * e2.x - e1.x * e2.z,
            e1.x * e2.y - e1.y * e2.x
        };

        // Add to normal accumulator
        normals[i0].x += fn.x; normals[i0].y += fn.y; normals[i0].z += fn.z;
        normals[i1].x += fn.x; normals[i1].y += fn.y; normals[i1].z += fn.z;
        normals[i2].x += fn.x; normals[i2].y += fn.y; normals[i2].z += fn.z;
    }

    // Normalize normals
    for (int i = 0; i < v_count; i++) {
        float len = sqrtf(normals[i].x*normals[i].x + normals[i].y*normals[i].y + normals[i].z*normals[i].z);
        if (len > 0.0f) {
            normals[i].x /= len;
            normals[i].y /= len;
            normals[i].z /= len;
        } else {
            normals[i].z = 1.0f; // default fallback
        }
    }

    // --- Allocate and populate vertex buffers for each node ---
    // Count faces belonging to each node
    int* node_face_counts = calloc(scene->node_count, sizeof(int));
    for (int i = 0; i < face_count; i++) {
        node_face_counts[faces[i].node_idx]++;
    }

    for (int n = 0; n < scene->node_count; n++) {
        Frame3d_Node* node = &scene->nodes[n];
        int n_faces = node_face_counts[n];
        node->vertex_count = n_faces * 3;
        
        if (node->vertex_count > 0) {
            // Interleaved data: pos(3), normal(3) -> 6 floats per vertex
            node->temp_vertices = malloc(node->vertex_count * 6 * sizeof(float));
            int vert_idx = 0;
            for (int i = 0; i < face_count; i++) {
                if (faces[i].node_idx == n) {
                    for (int j = 0; j < 3; j++) {
                        int vi = faces[i].v_idx[j];
                        node->temp_vertices[vert_idx++] = global_v[vi].x;
                        node->temp_vertices[vert_idx++] = global_v[vi].y;
                        node->temp_vertices[vert_idx++] = global_v[vi].z;
                        node->temp_vertices[vert_idx++] = normals[vi].x;
                        node->temp_vertices[vert_idx++] = normals[vi].y;
                        node->temp_vertices[vert_idx++] = normals[vi].z;
                    }
                }
            }
        } else {
            node->temp_vertices = NULL;
        }
    }

    free(node_face_counts);
    free(global_v);
    free(normals);
    free(faces);

    return scene;
}

static void scene_destroy(Scene* scene) {
    if (!scene) return;
    for (int i = 0; i < scene->node_count; i++) {
        Frame3d_Node* node = &scene->nodes[i];
        if (node->temp_vertices) {
            free(node->temp_vertices);
            node->temp_vertices = NULL;
        }
        if (node->vao) {
            glDeleteVertexArrays(1, &node->vao);
            node->vao = 0;
        }
        if (node->vbo) {
            glDeleteBuffers(1, &node->vbo);
            node->vbo = 0;
        }
    }
    free(scene);
}

// --- Tcl Commands Wrapper Functions ---

// render3d::scene_load filepath
static int SceneLoadObjCmd(ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    if (objc != 2) {
        Tcl_WrongNumArgs(interp, 1, objv, "filepath");
        return TCL_ERROR;
    }
    const char* filepath = Tcl_GetString(objv[1]);
    Scene* scene = parse_obj(filepath);
    if (!scene) {
        Tcl_SetObjResult(interp, Tcl_NewStringObj("Failed to load or parse OBJ file", -1));
        return TCL_ERROR;
    }
    Tcl_SetObjResult(interp, Tcl_NewWideIntObj((Tcl_WideInt)scene));
    return TCL_OK;
}

// render3d::scene_destroy scene_ptr
static int SceneDestroyObjCmd(ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    if (objc != 2) {
        Tcl_WrongNumArgs(interp, 1, objv, "scene_ptr");
        return TCL_ERROR;
    }
    Tcl_WideInt scene_val;
    if (Tcl_GetWideIntFromObj(interp, objv[1], &scene_val) != TCL_OK) {
        return TCL_ERROR;
    }
    Scene* scene = (Scene*)scene_val;
    scene_destroy(scene);
    return TCL_OK;
}

// render3d::scene_realize scene_ptr
static int SceneRealizeObjCmd(ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    if (objc != 2) {
        Tcl_WrongNumArgs(interp, 1, objv, "scene_ptr");
        return TCL_ERROR;
    }
    Tcl_WideInt scene_val;
    if (Tcl_GetWideIntFromObj(interp, objv[1], &scene_val) != TCL_OK) {
        return TCL_ERROR;
    }
    Scene* scene = (Scene*)scene_val;
    
    // Perform GPU VBO allocation inside valid realized GLArea callback context
    for (int i = 0; i < scene->node_count; i++) {
        Frame3d_Node* node = &scene->nodes[i];
        if (node->vertex_count > 0 && node->temp_vertices) {
            glGenVertexArrays(1, &node->vao);
            glBindVertexArray(node->vao);
            
            glGenBuffers(1, &node->vbo);
            glBindBuffer(GL_ARRAY_BUFFER, node->vbo);
            glBufferData(GL_ARRAY_BUFFER, node->vertex_count * 6 * sizeof(float), node->temp_vertices, GL_STATIC_DRAW);
            
            // Layout: pos(3) at location 0, normal(3) at location 1
            glEnableVertexAttribArray(0);
            glVertexAttribPointer(0, 3, GL_FLOAT, GL_FALSE, 6 * sizeof(float), (void*)0);
            
            glEnableVertexAttribArray(1);
            glVertexAttribPointer(1, 3, GL_FLOAT, GL_FALSE, 6 * sizeof(float), (void*)(3 * sizeof(float)));
            
            glBindVertexArray(0);
            
            // Free the client-side memory now that it's cached on the GPU
            free(node->temp_vertices);
            node->temp_vertices = NULL;
        }
    }
    
    return TCL_OK;
}

// render3d::node_set_parent scene_ptr node_name parent_name
static int NodeSetParentObjCmd(ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    if (objc != 4) {
        Tcl_WrongNumArgs(interp, 1, objv, "scene_ptr node_name parent_name");
        return TCL_ERROR;
    }
    Tcl_WideInt scene_val;
    if (Tcl_GetWideIntFromObj(interp, objv[1], &scene_val) != TCL_OK) return TCL_ERROR;
    Scene* scene = (Scene*)scene_val;
    const char* node_name = Tcl_GetString(objv[2]);
    const char* parent_name = Tcl_GetString(objv[3]);
    
    Frame3d_Node* child_node = NULL;
    Frame3d_Node* parent_node = NULL;
    
    for (int i = 0; i < scene->node_count; i++) {
        if (strcmp(scene->nodes[i].name, node_name) == 0) {
            child_node = &scene->nodes[i];
        }
        if (strcmp(scene->nodes[i].name, parent_name) == 0) {
            parent_node = &scene->nodes[i];
        }
    }
    
    if (child_node) {
        child_node->parent = parent_node;
    }
    
    return TCL_OK;
}

// render3d::node_set_local scene_ptr node_name matrix_list
static int NodeSetLocalObjCmd(ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    if (objc != 4) {
        Tcl_WrongNumArgs(interp, 1, objv, "scene_ptr node_name matrix_list");
        return TCL_ERROR;
    }
    Tcl_WideInt scene_val;
    if (Tcl_GetWideIntFromObj(interp, objv[1], &scene_val) != TCL_OK) return TCL_ERROR;
    Scene* scene = (Scene*)scene_val;
    const char* node_name = Tcl_GetString(objv[2]);
    
    Tcl_Size list_objc;
    Tcl_Obj** list_objv;
    if (Tcl_ListObjGetElements(interp, objv[3], &list_objc, &list_objv) != TCL_OK) return TCL_ERROR;
    if (list_objc != 16) {
        Tcl_SetObjResult(interp, Tcl_NewStringObj("Matrix must have 16 float elements", -1));
        return TCL_ERROR;
    }
    
    Frame3d_Node* target = NULL;
    for (int i = 0; i < scene->node_count; i++) {
        if (strcmp(scene->nodes[i].name, node_name) == 0) {
            target = &scene->nodes[i];
            break;
        }
    }
    
    if (target) {
        for (int i = 0; i < 16; i++) {
            double val;
            Tcl_GetDoubleFromObj(interp, list_objv[i], &val);
            target->local_matrix[i] = (float)val;
        }
    }
    
    return TCL_OK;
}

// render3d::scene_node_list scene_ptr
static int SceneNodeListObjCmd(ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    if (objc != 2) {
        Tcl_WrongNumArgs(interp, 1, objv, "scene_ptr");
        return TCL_ERROR;
    }
    Tcl_WideInt scene_val;
    if (Tcl_GetWideIntFromObj(interp, objv[1], &scene_val) != TCL_OK) return TCL_ERROR;
    Scene* scene = (Scene*)scene_val;
    
    Tcl_Obj* list = Tcl_NewListObj(0, NULL);
    for (int i = 0; i < scene->node_count; i++) {
        Tcl_ListObjAppendElement(interp, list, Tcl_NewStringObj(scene->nodes[i].name, -1));
    }
    Tcl_SetObjResult(interp, list);
    return TCL_OK;
}

// render3d::scene_draw scene_ptr mvp_uniform_loc model_uniform_loc normal_uniform_loc proj_view_matrix_list
static int SceneDrawObjCmd(ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    if (objc != 6) {
        Tcl_WrongNumArgs(interp, 1, objv, "scene_ptr mvp_loc model_loc normal_loc pv_matrix_list");
        return TCL_ERROR;
    }
    Tcl_WideInt scene_val;
    if (Tcl_GetWideIntFromObj(interp, objv[1], &scene_val) != TCL_OK) return TCL_ERROR;
    Scene* scene = (Scene*)scene_val;
    
    int mvp_loc, model_loc, normal_loc;
    if (Tcl_GetIntFromObj(interp, objv[2], &mvp_loc) != TCL_OK) return TCL_ERROR;
    if (Tcl_GetIntFromObj(interp, objv[3], &model_loc) != TCL_OK) return TCL_ERROR;
    if (Tcl_GetIntFromObj(interp, objv[4], &normal_loc) != TCL_OK) return TCL_ERROR;
    
    Tcl_Size list_objc;
    Tcl_Obj** list_objv;
    if (Tcl_ListObjGetElements(interp, objv[5], &list_objc, &list_objv) != TCL_OK) return TCL_ERROR;
    if (list_objc != 16) {
        Tcl_SetObjResult(interp, Tcl_NewStringObj("ProjectionView matrix must contain 16 elements", -1));
        return TCL_ERROR;
    }
    
    float pv_matrix[16];
    for (int i = 0; i < 16; i++) {
        double val;
        Tcl_GetDoubleFromObj(interp, list_objv[i], &val);
        pv_matrix[i] = (float)val;
    }
    
    // 1. Walk the scene graph nodes and compute world matrices.
    // Order matches topological/parent dependency because in OBJ file nodes are linear,
    // and parents are typically set manually in order.
    // To be perfectly safe, we compute recursively or resolve dependencies.
    // Since node list is small (MAX_NODES=64), we can just compute world_matrix for each node.
    // If a node has a parent, world = parent->world * local. Else, world = local.
    // We compute this iteratively by checking parent pointer.
    for (int i = 0; i < scene->node_count; i++) {
        Frame3d_Node* node = &scene->nodes[i];
        
        // Find ancestor chain and resolve matrices
        // Since scene graph is shallow, we can do it recursively or dynamically
        // Let's resolve recursively (memoized or simple lookup)
        // For simplicity:
        Frame3d_Node* curr = node;
        float accumulated[16];
        memcpy(accumulated, curr->local_matrix, 16 * sizeof(float));
        
        while (curr->parent != NULL) {
            curr = curr->parent;
            float temp[16];
            mat4_multiply(curr->local_matrix, accumulated, temp);
            memcpy(accumulated, temp, 16 * sizeof(float));
        }
        memcpy(node->world_matrix, accumulated, 16 * sizeof(float));
    }
    
    // 2. Draw each node
    for (int i = 0; i < scene->node_count; i++) {
        Frame3d_Node* node = &scene->nodes[i];
        if (node->vertex_count == 0 || node->vao == 0) continue;
        
        // Compute MVP matrix = ProjView * World
        float mvp[16];
        mat4_multiply(pv_matrix, node->world_matrix, mvp);
        
        // Upload uniforms
        glUniformMatrix4fv(mvp_loc, 1, GL_FALSE, mvp);
        
        if (model_loc >= 0) {
            glUniformMatrix4fv(model_loc, 1, GL_FALSE, node->world_matrix);
        }
        
        if (normal_loc >= 0) {
            // Compute normal matrix = inverse transpose of upper-left 3x3 of world_matrix
            // For rigid body transforms (scale + rotate + translate), normal matrix is just 
            // the upper-left 3x3 of the world matrix if scale is uniform (1.0).
            // Let's just upload the world matrix to normal_uniform (and do the mat3 normal transformation in shader)
            // since mat3(uNormalMatrix) is typical.
            glUniformMatrix4fv(normal_loc, 1, GL_FALSE, node->world_matrix);
        }
        
        // Draw VBO
        glBindVertexArray(node->vao);
        glDrawArrays(GL_TRIANGLES, 0, node->vertex_count);
        glBindVertexArray(0);
    }
    
    return TCL_OK;
}

// --- Animator .anim file parser ---
static AnimClip* parse_anim(const char* filepath) {
    FILE* f = fopen(filepath, "r");
    if (!f) return NULL;
    
    AnimClip* clip = calloc(1, sizeof(AnimClip));
    if (!clip) {
        fclose(f);
        return NULL;
    }
    clip->fps = 24.0f; // default
    
    char line[256];
    int current_track_idx = -1;
    
    while (fgets(line, sizeof(line), f)) {
        char* lptr = line;
        while (*lptr == ' ' || *lptr == '\t') lptr++;
        if (*lptr == '\0' || *lptr == '#' || *lptr == '\n' || *lptr == '\r') continue;
        
        char type[16];
        if (sscanf(lptr, "%15s", type) != 1) continue;
        
        if (strcmp(type, "fps") == 0) {
            sscanf(lptr + 4, "%f", &clip->fps);
        }
        else if (strcmp(type, "frames") == 0) {
            sscanf(lptr + 7, "%d", &clip->max_frames);
        }
        else if (strcmp(type, "track") == 0) {
            char name[64] = "";
            sscanf(lptr + 6, "%63s", name);
            if (clip->track_count < MAX_TRACKS) {
                current_track_idx = clip->track_count;
                AnimTrack* track = &clip->tracks[current_track_idx];
                strcpy(track->target_node, name);
                track->pos_count = 0;
                track->rot_count = 0;
                clip->track_count++;
            }
        }
        else if (strcmp(type, "pos") == 0) {
            if (current_track_idx != -1) {
                AnimTrack* track = &clip->tracks[current_track_idx];
                if (track->pos_count < MAX_KEYS) {
                    int frame;
                    float x, y, z;
                    if (sscanf(lptr + 4, "%d %f %f %f", &frame, &x, &y, &z) == 4) {
                        track->pos_keys[track->pos_count].frame = frame;
                        track->pos_keys[track->pos_count].x = x;
                        track->pos_keys[track->pos_count].y = y;
                        track->pos_keys[track->pos_count].z = z;
                        track->pos_count++;
                    }
                }
            }
        }
        else if (strcmp(type, "rot") == 0) {
            if (current_track_idx != -1) {
                AnimTrack* track = &clip->tracks[current_track_idx];
                if (track->rot_count < MAX_KEYS) {
                    int frame;
                    float x, y, z, w;
                    if (sscanf(lptr + 4, "%d %f %f %f %f", &frame, &x, &y, &z, &w) == 5) {
                        track->rot_keys[track->rot_count].frame = frame;
                        track->rot_keys[track->rot_count].x = x;
                        track->rot_keys[track->rot_count].y = y;
                        track->rot_keys[track->rot_count].z = z;
                        track->rot_keys[track->rot_count].w = w;
                        track->rot_count++;
                    }
                }
            }
        }
    }
    fclose(f);
    return clip;
}

static void anim_destroy(AnimClip* clip) {
    if (clip) free(clip);
}

// render3d::anim_load filepath
static int AnimLoadObjCmd(ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    if (objc != 2) {
        Tcl_WrongNumArgs(interp, 1, objv, "filepath");
        return TCL_ERROR;
    }
    const char* filepath = Tcl_GetString(objv[1]);
    AnimClip* clip = parse_anim(filepath);
    if (!clip) {
        Tcl_SetObjResult(interp, Tcl_NewStringObj("Failed to load or parse .anim file", -1));
        return TCL_ERROR;
    }
    Tcl_SetObjResult(interp, Tcl_NewWideIntObj((Tcl_WideInt)clip));
    return TCL_OK;
}

// render3d::anim_destroy clip_ptr
static int AnimDestroyObjCmd(ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    if (objc != 2) {
        Tcl_WrongNumArgs(interp, 1, objv, "clip_ptr");
        return TCL_ERROR;
    }
    Tcl_WideInt clip_val;
    if (Tcl_GetWideIntFromObj(interp, objv[1], &clip_val) != TCL_OK) return TCL_ERROR;
    AnimClip* clip = (AnimClip*)clip_val;
    anim_destroy(clip);
    return TCL_OK;
}

// render3d::anim_eval clip_ptr scene_ptr frame
static int AnimEvalObjCmd(ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    if (objc != 4) {
        Tcl_WrongNumArgs(interp, 1, objv, "clip_ptr scene_ptr frame");
        return TCL_ERROR;
    }
    Tcl_WideInt clip_val, scene_val;
    int frame;
    if (Tcl_GetWideIntFromObj(interp, objv[1], &clip_val) != TCL_OK) return TCL_ERROR;
    if (Tcl_GetWideIntFromObj(interp, objv[2], &scene_val) != TCL_OK) return TCL_ERROR;
    if (Tcl_GetIntFromObj(interp, objv[3], &frame) != TCL_OK) return TCL_ERROR;
    
    AnimClip* clip = (AnimClip*)clip_val;
    Scene* scene = (Scene*)scene_val;
    
    // Evaluate animation for each track
    for (int t = 0; t < clip->track_count; t++) {
        AnimTrack* track = &clip->tracks[t];
        
        // Find matching node in scene
        Frame3d_Node* node = NULL;
        for (int n = 0; n < scene->node_count; n++) {
            if (strcmp(scene->nodes[n].name, track->target_node) == 0) {
                node = &scene->nodes[n];
                break;
            }
        }
        if (!node) continue; // no matching node in scene graph
        
        Vec3 pos = {0.0f, 0.0f, 0.0f};
        Quat rot = {0.0f, 0.0f, 0.0f, 1.0f};
        
        // 1. Interpolate Position
        if (track->pos_count > 0) {
            int k_idx = find_keyframe_index_pos(track->pos_keys, track->pos_count, frame);
            if (k_idx == -1) {
                // Keep default pos
            } else if (k_idx == 0 && frame <= track->pos_keys[0].frame) {
                pos.x = track->pos_keys[0].x;
                pos.y = track->pos_keys[0].y;
                pos.z = track->pos_keys[0].z;
            } else if (k_idx == track->pos_count - 1 && frame >= track->pos_keys[track->pos_count-1].frame) {
                pos.x = track->pos_keys[track->pos_count-1].x;
                pos.y = track->pos_keys[track->pos_count-1].y;
                pos.z = track->pos_keys[track->pos_count-1].z;
            } else {
                // Interpolate
                KeyframeVec3 k1 = track->pos_keys[k_idx];
                KeyframeVec3 k2 = track->pos_keys[k_idx + 1];
                float alpha = (float)(frame - k1.frame) / (float)(k2.frame - k1.frame);
                pos = Animator_LerpVec3(k1, k2, alpha);
            }
        }
        
        // 2. Interpolate Rotation
        if (track->rot_count > 0) {
            int k_idx = find_keyframe_index_rot(track->rot_keys, track->rot_count, frame);
            if (k_idx == -1) {
                // Keep default rot
            } else if (k_idx == 0 && frame <= track->rot_keys[0].frame) {
                rot.x = track->rot_keys[0].x;
                rot.y = track->rot_keys[0].y;
                rot.z = track->rot_keys[0].z;
                rot.w = track->rot_keys[0].w;
            } else if (k_idx == track->rot_count - 1 && frame >= track->rot_keys[track->rot_count-1].frame) {
                rot.x = track->rot_keys[track->rot_count-1].x;
                rot.y = track->rot_keys[track->rot_count-1].y;
                rot.z = track->rot_keys[track->rot_count-1].z;
                rot.w = track->rot_keys[track->rot_count-1].w;
            } else {
                // Interpolate
                KeyframeQuat k1 = track->rot_keys[k_idx];
                KeyframeQuat k2 = track->rot_keys[k_idx + 1];
                float alpha = (float)(frame - k1.frame) / (float)(k2.frame - k1.frame);
                rot = Animator_Slerp(k1, k2, alpha);
            }
        }
        
        // Update local matrix of the node
        quat_pos_to_matrix(rot, pos, node->local_matrix);
    }
    
    return TCL_OK;
}

// render3d::anim_info clip_ptr
static int AnimInfoObjCmd(ClientData clientData, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    if (objc != 2) {
        Tcl_WrongNumArgs(interp, 1, objv, "clip_ptr");
        return TCL_ERROR;
    }
    Tcl_WideInt clip_val;
    if (Tcl_GetWideIntFromObj(interp, objv[1], &clip_val) != TCL_OK) return TCL_ERROR;
    AnimClip* clip = (AnimClip*)clip_val;
    
    Tcl_Obj* dict = Tcl_NewDictObj();
    Tcl_DictObjPut(interp, dict, Tcl_NewStringObj("frames", -1), Tcl_NewIntObj(clip->max_frames));
    Tcl_DictObjPut(interp, dict, Tcl_NewStringObj("fps", -1), Tcl_NewDoubleObj(clip->fps));
    Tcl_DictObjPut(interp, dict, Tcl_NewStringObj("tracks", -1), Tcl_NewIntObj(clip->track_count));
    
    Tcl_SetObjResult(interp, dict);
    return TCL_OK;
}

// Package initialisation
__attribute__((visibility("default")))
int Render3d_ext_Init(Tcl_Interp *interp) {
    if (Tcl_InitStubs(interp, "9.0", 0) == NULL) {
        return TCL_ERROR;
    }
    Tcl_CreateObjCommand(interp, "render3d::scene_load", SceneLoadObjCmd, NULL, NULL);
    Tcl_CreateObjCommand(interp, "render3d::scene_destroy", SceneDestroyObjCmd, NULL, NULL);
    Tcl_CreateObjCommand(interp, "render3d::scene_realize", SceneRealizeObjCmd, NULL, NULL);
    Tcl_CreateObjCommand(interp, "render3d::scene_draw", SceneDrawObjCmd, NULL, NULL);
    Tcl_CreateObjCommand(interp, "render3d::scene_node_list", SceneNodeListObjCmd, NULL, NULL);
    
    Tcl_CreateObjCommand(interp, "render3d::node_set_parent", NodeSetParentObjCmd, NULL, NULL);
    Tcl_CreateObjCommand(interp, "render3d::node_set_local", NodeSetLocalObjCmd, NULL, NULL);
    
    Tcl_CreateObjCommand(interp, "render3d::anim_load", AnimLoadObjCmd, NULL, NULL);
    Tcl_CreateObjCommand(interp, "render3d::anim_destroy", AnimDestroyObjCmd, NULL, NULL);
    Tcl_CreateObjCommand(interp, "render3d::anim_eval", AnimEvalObjCmd, NULL, NULL);
    Tcl_CreateObjCommand(interp, "render3d::anim_info", AnimInfoObjCmd, NULL, NULL);
    
    Tcl_PkgProvide(interp, "Render3dExt", "1.0");
    return TCL_OK;
}
