#include "gtk-table.h"
#include <string.h>

/**
 * GtkTable:
 * 
 * The main widget structure for the HTML-style table.
 * It manages layout, scrolling, and rendering of rows and cells.
 */
struct _GtkTable {
    GtkWidget parent_instance;
    int padding;
    int border;
    GList *rows; /* List of GList* (cells in a row) */
    
    GtkWidget *editor;
    void *focused_cell; /* GtkCell* */
    
    GtkAdjustment *hadjustment;
    GtkAdjustment *vadjustment;
    GtkScrollablePolicy hscroll_policy;
    GtkScrollablePolicy vscroll_policy;
    
    GHashTable *user_col_widths;
    GHashTable *user_row_heights;
    
    GHashTable *cell_accessibles; /* Map GtkCell* -> GtkTableCellAccessible* */
    int n_rows;
    int n_cols;
    
    int hover_col;
    int hover_row;
    int dragging_col;
    int dragging_row;
    int drag_start_val;
    int selected_row;
    int selected_col;
    int fixed_header_rows;
};

/**
 * GtkCell:
 * 
 * Internal structure representing a single cell in the HTML table.
 * It stores text (Pango markup), images, background colors, and spans,
 * along with computed layout geometry.
 */
typedef struct {
    char *text;
    char *raw_text;
    GdkTexture *image;
    int colspan;
    char *bg_color;
    PangoLayout *layout_cache;
    /* Calculated geometry */
    int x, y, width, height;
} GtkCell;

enum {
    PROP_0,
    PROP_HADJUSTMENT,
    PROP_VADJUSTMENT,
    PROP_HSCROLL_POLICY,
    PROP_VSCROLL_POLICY,
    NUM_PROPERTIES
};

enum {
    SIGNAL_CELL_EDITED,
    SIGNAL_CELL_SELECTED,
    LAST_SIGNAL
};
static guint signals[LAST_SIGNAL] = { 0 };

static void gtk_table_scrollable_init(GtkScrollableInterface *iface) {
    (void)iface;
}

G_DEFINE_TYPE_WITH_CODE(GtkTable, gtk_table, GTK_TYPE_WIDGET,
                        G_IMPLEMENT_INTERFACE(GTK_TYPE_SCROLLABLE, gtk_table_scrollable_init))

static void sync_editor_text(GtkTable *self);

static void toggle_tag(GtkTextBuffer *buffer, const char *tag_name) {
    GtkTextIter start, end;
    if (gtk_text_buffer_get_selection_bounds(buffer, &start, &end)) {
        GtkTextTagTable *table = gtk_text_buffer_get_tag_table(buffer);
        GtkTextTag *tag = gtk_text_tag_table_lookup(table, tag_name);
        if (!tag) return;
        
        if (gtk_text_iter_has_tag(&start, tag)) {
            gtk_text_buffer_remove_tag(buffer, tag, &start, &end);
        } else {
            gtk_text_buffer_apply_tag(buffer, tag, &start, &end);
        }
    }
}

static gboolean on_editor_key_pressed(GtkEventControllerKey *controller,
                                      guint keyval,
                                      guint keycode,
                                      GdkModifierType state,
                                      GtkTable *self) {
    (void)controller; (void)keycode;
    
    if ((state & GDK_CONTROL_MASK) != 0) {
        GtkTextBuffer *buffer = gtk_text_view_get_buffer(GTK_TEXT_VIEW(self->editor));
        if (keyval == GDK_KEY_b || keyval == GDK_KEY_B) {
            toggle_tag(buffer, "bold");
            return TRUE;
        } else if (keyval == GDK_KEY_i || keyval == GDK_KEY_I) {
            toggle_tag(buffer, "italic");
            return TRUE;
        } else if (keyval == GDK_KEY_u || keyval == GDK_KEY_U) {
            toggle_tag(buffer, "underline");
            return TRUE;
        } else if (keyval == GDK_KEY_t || keyval == GDK_KEY_T) {
            toggle_tag(buffer, "tt");
            return TRUE;
        } else if (keyval == GDK_KEY_plus || keyval == GDK_KEY_equal || keyval == GDK_KEY_KP_Add) {
            toggle_tag(buffer, "big");
            return TRUE;
        } else if (keyval == GDK_KEY_minus || keyval == GDK_KEY_KP_Subtract) {
            toggle_tag(buffer, "small");
            return TRUE;
        }
    }
    
    if (keyval == GDK_KEY_Tab || keyval == GDK_KEY_ISO_Left_Tab || keyval == GDK_KEY_Return || keyval == GDK_KEY_KP_Enter) {
        /* If Return (or KP_Enter) is pressed with Shift, allow the default behavior (newline) */
        if ((keyval == GDK_KEY_Return || keyval == GDK_KEY_KP_Enter) && (state & GDK_SHIFT_MASK)) {
            return FALSE; /* Let GtkTextView handle the newline */
        }
        GtkCell *current = (GtkCell*)self->focused_cell;
        if (!current) return FALSE;
        
        GList *current_row = NULL;
        GList *current_cell_node = NULL;
        for (GList *r = self->rows; r != NULL; r = r->next) {
            GList *cells = (GList *)r->data;
            for (GList *c = cells; c != NULL; c = c->next) {
                if (c->data == current) {
                    current_row = r;
                    current_cell_node = c;
                    break;
                }
            }
            if (current_row) break;
        }
        
        sync_editor_text(self);
        
        enum { DIR_RIGHT, DIR_LEFT, DIR_DOWN, DIR_UP } dir;
        if (keyval == GDK_KEY_Return || keyval == GDK_KEY_KP_Enter) {
            dir = (state & GDK_SHIFT_MASK) ? DIR_UP : DIR_DOWN;
        } else {
            dir = (state & GDK_SHIFT_MASK) ? DIR_LEFT : DIR_RIGHT;
        }
        
        GtkCell *next_cell = NULL;
        if (current_row && current_cell_node) {
            if (dir == DIR_RIGHT || dir == DIR_LEFT) {
                if (dir == DIR_RIGHT) {
                    if (current_cell_node->next) {
                        next_cell = (GtkCell*)current_cell_node->next->data;
                    } else if (current_row->next) {
                        GList *cells = (GList*)current_row->next->data;
                        if (cells && cells->next) next_cell = (GtkCell*)cells->next->data; // Skip header
                    }
                } else {
                    if (current_cell_node->prev && current_cell_node->prev->prev) { // Stop at header
                        next_cell = (GtkCell*)current_cell_node->prev->data;
                    } else if (current_row->prev) {
                        GList *cells = (GList*)current_row->prev->data;
                        if (cells) next_cell = (GtkCell*)g_list_last(cells)->data;
                    }
                }
            } else {
                int target_col = 0;
                for (GList *c = (GList*)current_row->data; c != current_cell_node; c = c->next) {
                    target_col += ((GtkCell*)c->data)->colspan;
                }
                
                GList *target_row = (dir == DIR_DOWN) ? current_row->next : current_row->prev;
                if (target_row) {
                    int c_idx = 0;
                    for (GList *c = (GList*)target_row->data; c != NULL; c = c->next) {
                        if (c_idx == target_col) {
                            next_cell = (GtkCell*)c->data;
                            break;
                        }
                        c_idx += ((GtkCell*)c->data)->colspan;
                    }
                }
            }
        }
        
        if (next_cell) {
            self->focused_cell = next_cell;
            GtkTextBuffer *buffer = gtk_text_view_get_buffer(GTK_TEXT_VIEW(self->editor));
            gtk_text_buffer_set_text(buffer, next_cell->raw_text ? next_cell->raw_text : (next_cell->text ? next_cell->text : ""), -1);
            gtk_widget_set_visible(self->editor, TRUE);
            gtk_widget_queue_allocate(GTK_WIDGET(self));
            
            if (self->vadjustment) {
                double clip_y = gtk_adjustment_get_value(self->vadjustment);
                double clip_h = gtk_adjustment_get_page_size(self->vadjustment);
                if (next_cell->y < clip_y) {
                    gtk_adjustment_set_value(self->vadjustment, next_cell->y);
                } else if (next_cell->y + next_cell->height > clip_y + clip_h) {
                    gtk_adjustment_set_value(self->vadjustment, next_cell->y + next_cell->height - clip_h);
                }
            }
            gtk_widget_grab_focus(self->editor);
        }
        return TRUE;
    }
    return FALSE;
}

/**
 * serialize_to_pango_markup:
 * @buffer: The #GtkTextBuffer to serialize
 * 
 * Iterates through the text buffer and reconstructs a Pango markup string
 * by inspecting the active #GtkTextTag properties at each segment.
 * 
 * Returns: A newly allocated Pango markup string.
 */
static char* serialize_to_pango_markup(GtkTextBuffer *buffer) {
    GString *str = g_string_new(NULL);
    GtkTextIter iter;
    gtk_text_buffer_get_start_iter(buffer, &iter);
    
    while (!gtk_text_iter_is_end(&iter)) {
        GtkTextIter next = iter;
        gtk_text_iter_forward_to_tag_toggle(&next, NULL);
        
        char *text = gtk_text_iter_get_text(&iter, &next);
        if (text && *text) {
            char *escaped = g_markup_escape_text(text, -1);
            GSList *tags = gtk_text_iter_get_tags(&iter);
            
            gboolean is_bold = FALSE, is_italic = FALSE, is_underline = FALSE, is_strike = FALSE;
            gboolean is_big = FALSE, is_small = FALSE, is_tt = FALSE;
            for (GSList *l = tags; l != NULL; l = l->next) {
                GtkTextTag *tag = l->data;
                gboolean set = FALSE;
                
                int weight = 400;
                g_object_get(tag, "weight-set", &set, NULL);
                if (set) {
                    g_object_get(tag, "weight", &weight, NULL);
                    if (weight >= 700) is_bold = TRUE;
                }
                
                int style = 0;
                g_object_get(tag, "style-set", &set, NULL);
                if (set) {
                    g_object_get(tag, "style", &style, NULL);
                    if (style == PANGO_STYLE_ITALIC) is_italic = TRUE;
                }
                
                int underline = 0;
                g_object_get(tag, "underline-set", &set, NULL);
                if (set) {
                    g_object_get(tag, "underline", &underline, NULL);
                    if (underline != PANGO_UNDERLINE_NONE) is_underline = TRUE;
                }
                
                gboolean strike = FALSE;
                g_object_get(tag, "strikethrough-set", &set, NULL);
                if (set) {
                    g_object_get(tag, "strikethrough", &strike, NULL);
                    if (strike) is_strike = TRUE;
                }
                
                double scale = 1.0;
                g_object_get(tag, "scale-set", &set, NULL);
                if (set) {
                    g_object_get(tag, "scale", &scale, NULL);
                    if (scale > 1.0) is_big = TRUE;
                    else if (scale < 1.0) is_small = TRUE;
                }
                
                g_object_get(tag, "family-set", &set, NULL);
                if (set) {
                    char *family = NULL;
                    g_object_get(tag, "family", &family, NULL);
                    if (family && g_ascii_strcasecmp(family, "Monospace") == 0) is_tt = TRUE;
                    g_free(family);
                }
            }
            
            if (is_big) g_string_append(str, "<big>");
            if (is_small) g_string_append(str, "<small>");
            if (is_tt) g_string_append(str, "<tt>");
            if (is_bold) g_string_append(str, "<b>");
            if (is_italic) g_string_append(str, "<i>");
            if (is_underline) g_string_append(str, "<u>");
            if (is_strike) g_string_append(str, "<s>");
            
            g_string_append(str, escaped);
            
            if (is_strike) g_string_append(str, "</s>");
            if (is_underline) g_string_append(str, "</u>");
            if (is_italic) g_string_append(str, "</i>");
            if (is_bold) g_string_append(str, "</b>");
            if (is_tt) g_string_append(str, "</tt>");
            if (is_small) g_string_append(str, "</small>");
            if (is_big) g_string_append(str, "</big>");
            
            g_slist_free(tags);
            g_free(escaped);
        }
        g_free(text);
        iter = next;
    }
    return g_string_free(str, FALSE);
}

static void sync_editor_text(GtkTable *self) {
    if (self->focused_cell && self->editor) {
        GtkTextBuffer *buffer = gtk_text_view_get_buffer(GTK_TEXT_VIEW(self->editor));
        char *new_markup = serialize_to_pango_markup(buffer);
        GtkCell *cell = (GtkCell*)self->focused_cell;
        
        GtkTextIter start, end;
        gtk_text_buffer_get_bounds(buffer, &start, &end);
        char *plain_text = gtk_text_buffer_get_text(buffer, &start, &end, FALSE);
        
        if (cell->raw_text) g_free(cell->raw_text);
        cell->raw_text = g_strdup(plain_text);

        int row_idx = -1, col_idx = -1;
        int r = 0;
        for (GList *rl = self->rows; rl != NULL; rl = rl->next, r++) {
            GList *cells = (GList *)rl->data;
            int c = 0;
            for (GList *cl = cells; cl != NULL; cl = cl->next) {
                if (cl->data == cell) { row_idx = r; col_idx = c; break; }
                c += ((GtkCell*)cl->data)->colspan;
            }
            if (row_idx != -1) break;
        }
        
        g_free(cell->text);
        cell->text = new_markup;
        
        if (row_idx != -1 && col_idx != -1) {
            g_signal_emit(self, signals[SIGNAL_CELL_EDITED], 0, row_idx, col_idx, plain_text);
        }
        
        g_free(plain_text);
        
        gtk_widget_set_visible(self->editor, FALSE);
        gtk_widget_queue_resize(GTK_WIDGET(self));
    }
}

static void on_editor_focus_leave(GtkEventControllerFocus *controller, GtkTable *self) {
    (void)controller;
    sync_editor_text(self);
}

static void on_motion(GtkEventControllerMotion *motion, double x, double y, GtkTable *self) {
    (void)motion;
    double off_x = self->hadjustment ? gtk_adjustment_get_value(self->hadjustment) : 0;
    double off_y = self->vadjustment ? gtk_adjustment_get_value(self->vadjustment) : 0;
    double real_x = x + off_x;
    double real_y = y + off_y;
    
    self->hover_col = -1;
    self->hover_row = -1;
    
    /* Find edges */
    int current_y = 0;
    int row_idx = 0;
    for (GList *r = self->rows; r != NULL; r = r->next, row_idx++) {
        int current_col = 0;
        int row_height = 0;
        
        for (GList *c = (GList *)r->data; c != NULL; c = c->next) {
            GtkCell *cell = (GtkCell *)c->data;
            if (cell->height > row_height) row_height = cell->height;
            
            /* Check col edge (only if not spanning multiple? simplistic approach: just check cell right edge) */
            if (real_y >= cell->y && real_y <= cell->y + cell->height) {
                if (real_x >= cell->x + cell->width - 4 && real_x <= cell->x + cell->width + 4) {
                    self->hover_col = current_col + cell->colspan - 1;
                }
            }
            current_col += cell->colspan;
        }
        
        if (real_x >= 0 && real_x <= gtk_widget_get_width(GTK_WIDGET(self)) + off_x) {
            if (real_y >= current_y + row_height - 4 && real_y <= current_y + row_height + 4) {
                self->hover_row = row_idx;
            }
        }
        current_y += row_height;
    }
    
    if (self->hover_col >= 0) {
        gtk_widget_set_cursor_from_name(GTK_WIDGET(self), "col-resize");
    } else if (self->hover_row >= 0) {
        gtk_widget_set_cursor_from_name(GTK_WIDGET(self), "row-resize");
    } else {
        gtk_widget_set_cursor(GTK_WIDGET(self), NULL);
    }
}

static void on_drag_begin(GtkGestureDrag *drag, double start_x, double start_y, GtkTable *self) {
    (void)drag; (void)start_x; (void)start_y;
    self->dragging_col = self->hover_col;
    self->dragging_row = self->hover_row;
    
    if (self->dragging_col >= 0) {
        gpointer val = g_hash_table_lookup(self->user_col_widths, GINT_TO_POINTER(self->dragging_col));
        if (val) {
            self->drag_start_val = GPOINTER_TO_INT(val);
        } else {
            /* Find current width */
            for (GList *r = self->rows; r != NULL; r = r->next) {
                int col = 0;
                for (GList *c = (GList *)r->data; c != NULL; c = c->next) {
                    GtkCell *cell = (GtkCell *)c->data;
                    if (col == self->dragging_col && cell->colspan == 1) {
                        self->drag_start_val = cell->width;
                        break;
                    }
                    col += cell->colspan;
                }
            }
        }
    } else if (self->dragging_row >= 0) {
        gpointer val = g_hash_table_lookup(self->user_row_heights, GINT_TO_POINTER(self->dragging_row));
        if (val) {
            self->drag_start_val = GPOINTER_TO_INT(val);
        } else {
            GList *r = g_list_nth(self->rows, self->dragging_row);
            if (r && r->data) {
                GtkCell *c = (GtkCell*)((GList*)r->data)->data;
                self->drag_start_val = c->height;
            }
        }
    }
}

static void on_drag_update(GtkGestureDrag *drag, double offset_x, double offset_y, GtkTable *self) {
    (void)drag;
    if (self->dragging_col >= 0) {
        int new_w = self->drag_start_val + offset_x;
        if (new_w < 20) new_w = 20;
        g_hash_table_insert(self->user_col_widths, GINT_TO_POINTER(self->dragging_col), GINT_TO_POINTER(new_w));
        gtk_widget_queue_resize(GTK_WIDGET(self));
    } else if (self->dragging_row >= 0) {
        int new_h = self->drag_start_val + offset_y;
        if (new_h < 20) new_h = 20;
        g_hash_table_insert(self->user_row_heights, GINT_TO_POINTER(self->dragging_row), GINT_TO_POINTER(new_h));
        gtk_widget_queue_resize(GTK_WIDGET(self));
    }
}

static void on_drag_end(GtkGestureDrag *drag, double offset_x, double offset_y, GtkTable *self) {
    (void)drag; (void)offset_x; (void)offset_y;
    self->dragging_col = -1;
    self->dragging_row = -1;
}

static void on_click(GtkGestureClick *gesture, int n_press, double x, double y, GtkTable *self) {
    (void)gesture; (void)n_press;
    
    if (self->hover_col >= 0 || self->hover_row >= 0) return; /* Resize instead */
    
    double off_x = self->hadjustment ? gtk_adjustment_get_value(self->hadjustment) : 0;
    double off_y = self->vadjustment ? gtk_adjustment_get_value(self->vadjustment) : 0;

    // Find clicked cell first
    GtkCell *clicked_cell = NULL;
    int clicked_row = -1, clicked_col = -1;
    
    int r_idx = 0;
    for (GList *r = self->rows; r != NULL; r = r->next, r_idx++) {
        GList *cells = (GList *)r->data;
        int c_idx = 0;
        for (GList *c = cells; c != NULL; c = c->next) {
            GtkCell *cell = (GtkCell *)c->data;
            if (x >= cell->x - off_x && x <= cell->x + cell->width - off_x &&
                y >= cell->y - off_y && y <= cell->y + cell->height - off_y) {
                clicked_cell = cell;
                clicked_row = r_idx;
                clicked_col = c_idx;
                break;
            }
            c_idx += cell->colspan;
        }
        if (clicked_cell) break;
    }
    
    // If they clicked the already-focused cell while editing, let the editor handle it
    if (clicked_cell && clicked_cell == self->focused_cell && self->editor && gtk_widget_get_visible(self->editor)) {
        return;
    }
    
    // Otherwise, sync and close the previous editor (if open)
    if (self->editor && gtk_widget_get_visible(self->editor)) {
        sync_editor_text(self);
    }
    
    if (clicked_cell) {
        self->focused_cell = clicked_cell;
        self->selected_row = clicked_row;
        self->selected_col = clicked_col;
        
        GtkTextBuffer *buffer = gtk_text_view_get_buffer(GTK_TEXT_VIEW(self->editor));
        gtk_text_buffer_set_text(buffer, clicked_cell->raw_text ? clicked_cell->raw_text : "", -1);
        /* Position will be updated in size_allocate */
        gtk_widget_set_visible(self->editor, TRUE);
        gtk_widget_queue_allocate(GTK_WIDGET(self));
        gtk_widget_queue_draw(GTK_WIDGET(self));
        gtk_widget_grab_focus(self->editor);
        
        g_signal_emit(self, signals[SIGNAL_CELL_SELECTED], 0, clicked_row, clicked_col);
    }
}

static void on_adjustment_changed(GtkAdjustment *adj, GtkTable *self) {
    (void)adj;
    gtk_widget_queue_draw(GTK_WIDGET(self));
    gtk_widget_queue_allocate(GTK_WIDGET(self));
}

static void gtk_table_set_property(GObject *object, guint prop_id, const GValue *value, GParamSpec *pspec) {
    GtkTable *self = GTK_TABLE(object);
    switch (prop_id) {
        case PROP_HADJUSTMENT:
            if (self->hadjustment) {
                g_signal_handlers_disconnect_by_func(self->hadjustment, on_adjustment_changed, self);
                g_object_unref(self->hadjustment);
            }
            self->hadjustment = g_value_dup_object(value);
            if (self->hadjustment) g_signal_connect(self->hadjustment, "value-changed", G_CALLBACK(on_adjustment_changed), self);
            break;
        case PROP_VADJUSTMENT:
            if (self->vadjustment) {
                g_signal_handlers_disconnect_by_func(self->vadjustment, on_adjustment_changed, self);
                g_object_unref(self->vadjustment);
            }
            self->vadjustment = g_value_dup_object(value);
            if (self->vadjustment) g_signal_connect(self->vadjustment, "value-changed", G_CALLBACK(on_adjustment_changed), self);
            break;
        case PROP_HSCROLL_POLICY:
            self->hscroll_policy = g_value_get_enum(value);
            break;
        case PROP_VSCROLL_POLICY:
            self->vscroll_policy = g_value_get_enum(value);
            break;
        default:
            G_OBJECT_WARN_INVALID_PROPERTY_ID(object, prop_id, pspec);
            break;
    }
}

static void gtk_table_get_property(GObject *object, guint prop_id, GValue *value, GParamSpec *pspec) {
    GtkTable *self = GTK_TABLE(object);
    switch (prop_id) {
        case PROP_HADJUSTMENT: g_value_set_object(value, self->hadjustment); break;
        case PROP_VADJUSTMENT: g_value_set_object(value, self->vadjustment); break;
        case PROP_HSCROLL_POLICY: g_value_set_enum(value, self->hscroll_policy); break;
        case PROP_VSCROLL_POLICY: g_value_set_enum(value, self->vscroll_policy); break;
        default: G_OBJECT_WARN_INVALID_PROPERTY_ID(object, prop_id, pspec); break;
    }
}

static void gtk_table_dispose(GObject *object) {
    GtkTable *self = GTK_TABLE(object);
    if (self->editor) {
        gtk_widget_unparent(self->editor);
        self->editor = NULL;
    }
    /* Clean up accessibility objects */
    if (self->cell_accessibles) {
        GHashTableIter iter; gpointer key, value;
        g_hash_table_iter_init(&iter, self->cell_accessibles);
        while (g_hash_table_iter_next(&iter, &key, &value)) {
            if (value) g_object_unref(G_OBJECT(value));
        }
        g_hash_table_destroy(self->cell_accessibles);
    }
    g_clear_object(&self->hadjustment);
    g_clear_object(&self->vadjustment);
    G_OBJECT_CLASS(gtk_table_parent_class)->dispose(object);
}

static void gtk_table_finalize(GObject *object) {
    GtkTable *self = GTK_TABLE(object);
    for (GList *r = self->rows; r != NULL; r = r->next) {
        GList *cells = (GList *)r->data;
        for (GList *c = cells; c != NULL; c = c->next) {
            GtkCell *cell = (GtkCell *)c->data;
            g_free(cell->text);
            g_free(cell->bg_color);
            if (cell->image) g_object_unref(cell->image);
            g_free(cell);
        }
        g_list_free(cells);
    }
    g_list_free(self->rows);
    g_hash_table_destroy(self->user_col_widths);
    g_hash_table_destroy(self->user_row_heights);
    G_OBJECT_CLASS(gtk_table_parent_class)->finalize(object);
}

static void gtk_table_measure(GtkWidget *widget, GtkOrientation orientation,
                                   int for_size, int *minimum, int *natural,
                                   int *minimum_baseline, int *natural_baseline) {
    (void)widget; (void)orientation; (void)for_size;
    if (minimum) *minimum = 50;
    if (natural) *natural = 200;
    if (minimum_baseline) *minimum_baseline = -1;
    if (natural_baseline) *natural_baseline = -1;
}

/**
 * gtk_table_size_allocate:
 * @widget: The widget being allocated
 * @width: Total allocated width
 * @height: Total allocated height
 * @baseline: The baseline
 * 
 * Custom layout function for the table. Implements W3C-style table sizing:
 * 1. Computes the natural widths of single-span columns.
 * 2. Distributes excess width from multi-span columns to prevent distortion.
 * 3. Expands columns proportionally to fit the total allocated width.
 * 4. Places the inline editor widget over the focused cell if active.
 */
static void gtk_table_size_allocate(GtkWidget *widget, int width, int height, int baseline) {
    GtkTable *self = GTK_TABLE(widget);
    g_print("Snapshot called!\n");
    if (g_list_length(self->rows) == 0) return;
    
    int num_cols = 0;
    for (GList *r = self->rows; r != NULL; r = r->next) {
        int cols_in_row = 0;
        for (GList *c = (GList *)r->data; c != NULL; c = c->next) {
            GtkCell *cell = (GtkCell *)c->data;
            cols_in_row += cell->colspan;
        }
        if (cols_in_row > num_cols) num_cols = cols_in_row;
    }
    if (num_cols == 0) return;
    
    int *col_widths = g_new0(int, num_cols);
    PangoContext *context = gtk_widget_get_pango_context(widget);
    
    /* Pass 1.1: Natural Widths for colspan == 1 */
    for (GList *r = self->rows; r != NULL; r = r->next) {
        int current_col = 0;
        for (GList *c = (GList *)r->data; c != NULL; c = c->next) {
            GtkCell *cell = (GtkCell *)c->data;
            if (cell->colspan == 1) {
                gpointer user_w = g_hash_table_lookup(self->user_col_widths, GINT_TO_POINTER(current_col));
                if (user_w) {
                    col_widths[current_col] = GPOINTER_TO_INT(user_w);
                } else {
                    int required_w = (self->padding * 2) + (self->border * 2);
                    if (cell->text) {
                        if (!cell->layout_cache) {
                            cell->layout_cache = pango_layout_new(context);
                            pango_layout_set_wrap(cell->layout_cache, PANGO_WRAP_WORD_CHAR);
                            pango_layout_set_markup(cell->layout_cache, cell->text, -1);
                        }
                        int text_width, text_height;
                        pango_layout_get_pixel_size(cell->layout_cache, &text_width, &text_height);
                        required_w += text_width;
                    } else if (cell->image) {
                        required_w += gdk_texture_get_width(cell->image);
                    }
                    if (required_w > col_widths[current_col]) {
                        col_widths[current_col] = required_w;
                    }
                }
            }
            current_col += cell->colspan;
        }
    }

    /* Pass 1.2: Natural Widths for colspan > 1 */
    for (GList *r = self->rows; r != NULL; r = r->next) {
        int current_col = 0;
        for (GList *c = (GList *)r->data; c != NULL; c = c->next) {
            GtkCell *cell = (GtkCell *)c->data;
            if (cell->colspan > 1) {
                int required_w = (self->padding * 2) + (self->border * 2);
                if (cell->text) {
                    if (!cell->layout_cache) {
                        cell->layout_cache = pango_layout_new(context);
                        pango_layout_set_wrap(cell->layout_cache, PANGO_WRAP_WORD_CHAR);
                        pango_layout_set_markup(cell->layout_cache, cell->text, -1);
                    }
                    int text_width, text_height;
                    pango_layout_get_pixel_size(cell->layout_cache, &text_width, &text_height);
                    required_w += text_width;
                } else if (cell->image) {
                    required_w += gdk_texture_get_width(cell->image);
                }
                
                int current_span_w = 0;
                for (int i = 0; i < cell->colspan; i++) {
                    if (current_col + i < num_cols) {
                        current_span_w += col_widths[current_col + i];
                    }
                }
                
                if (required_w > current_span_w) {
                    int excess = required_w - current_span_w;
                    int add_per_col = excess / cell->colspan;
                    for (int i = 0; i < cell->colspan; i++) {
                        if (current_col + i < num_cols) {
                            if (!g_hash_table_contains(self->user_col_widths, GINT_TO_POINTER(current_col + i))) {
                                col_widths[current_col + i] += add_per_col;
                            }
                        }
                    }
                }
            }
            current_col += cell->colspan;
        }
    }
    
    /* Exclude locked columns from proportional expansion */
    int unlocked_natural = 0;
    int locked_total = 0;
    for (int i = 0; i < num_cols; i++) {
        if (g_hash_table_contains(self->user_col_widths, GINT_TO_POINTER(i))) {
            locked_total += col_widths[i];
        } else {
            unlocked_natural += col_widths[i];
        }
    }
    
    int remaining_width = width - locked_total;
    if (remaining_width > unlocked_natural && unlocked_natural > 0) {
        float factor = (float)remaining_width / (float)unlocked_natural;
        for (int i = 0; i < num_cols; i++) {
            if (!g_hash_table_contains(self->user_col_widths, GINT_TO_POINTER(i))) {
                col_widths[i] = (int)(col_widths[i] * factor);
            }
        }
    }
    
    /* Pass 2: Position cells and row heights */
    int current_y = 0;
    int row_idx = 0;
    for (GList *r = self->rows; r != NULL; r = r->next, row_idx++) {
        int current_col = 0;
        int max_row_height = 0;
        
        gpointer user_h = g_hash_table_lookup(self->user_row_heights, GINT_TO_POINTER(row_idx));
        if (user_h) {
            max_row_height = GPOINTER_TO_INT(user_h);
        } else {
            for (GList *c = (GList *)r->data; c != NULL; c = c->next) {
                GtkCell *cell = (GtkCell *)c->data;
                int cell_w = 0;
                for (int i = 0; i < cell->colspan; i++) {
                    if (current_col + i < num_cols) cell_w += col_widths[current_col + i];
                }
                if (cell->text) {
                    if (!cell->layout_cache) {
                        cell->layout_cache = pango_layout_new(context);
                        pango_layout_set_wrap(cell->layout_cache, PANGO_WRAP_WORD_CHAR);
                        pango_layout_set_markup(cell->layout_cache, cell->text, -1);
                    }
                    int p_width = cell_w - self->padding * 2 - self->border * 2;
                    if (p_width < 0) p_width = -1; else p_width *= PANGO_SCALE;
                    pango_layout_set_width(cell->layout_cache, p_width);
                    int text_width, text_height;
                    pango_layout_get_pixel_size(cell->layout_cache, &text_width, &text_height);
                    int required_h = text_height + (self->padding * 2) + (self->border * 2);
                    if (required_h > max_row_height) max_row_height = required_h;
                } else if (cell->image) {
                    int img_h = gdk_texture_get_height(cell->image);
                    int required_h = img_h + (self->padding * 2) + (self->border * 2);
                    if (required_h > max_row_height) max_row_height = required_h;
                } else {
                    int req_h = (self->padding * 2) + (self->border * 2);
                    if (req_h > max_row_height) max_row_height = req_h;
                }
                current_col += cell->colspan;
            }
        }
        
        current_col = 0;
        int current_x = 0;
        for (GList *c = (GList *)r->data; c != NULL; c = c->next) {
            GtkCell *cell = (GtkCell *)c->data;
            int cell_w = 0;
            for (int i = 0; i < cell->colspan; i++) {
                if (current_col + i < num_cols) cell_w += col_widths[current_col + i];
            }
            cell->width = cell_w;
            cell->x = current_x;
            cell->y = current_y;
            cell->height = max_row_height;
            current_x += cell->width;
            current_col += cell->colspan;
        }
        current_y += max_row_height;
    }
    
    int max_w = 0;
    for (int i = 0; i < num_cols; i++) max_w += col_widths[i];
    int max_h = current_y;
    
    if (self->hadjustment) gtk_adjustment_configure(self->hadjustment, gtk_adjustment_get_value(self->hadjustment), 0, max_w, width * 0.1, width * 0.9, width);
    if (self->vadjustment) gtk_adjustment_configure(self->vadjustment, gtk_adjustment_get_value(self->vadjustment), 0, max_h, height * 0.1, height * 0.9, height);

    /* Update accessible row/column counts */
    self->n_rows = g_list_length(self->rows);
    self->n_cols = 0;
    for (GList *r = self->rows; r != NULL; r = r->next) {
        int cols_in_row = 0;
        for (GList *c = (GList *)r->data; c != NULL; c = c->next) {
            GtkCell *cell = (GtkCell *)c->data;
            cols_in_row += cell->colspan;
        }
        if (cols_in_row > self->n_cols) self->n_cols = cols_in_row;
    }
    
    g_free(col_widths);
    
    if (self->editor && gtk_widget_get_visible(self->editor) && self->focused_cell) {
        double off_x = self->hadjustment ? gtk_adjustment_get_value(self->hadjustment) : 0;
        double off_y = self->vadjustment ? gtk_adjustment_get_value(self->vadjustment) : 0;
        GtkCell *cell = (GtkCell*)self->focused_cell;
        GtkAllocation alloc;
        alloc.x = cell->x - off_x;
        alloc.y = cell->y - off_y;
        alloc.width = cell->width;
        alloc.height = cell->height;
        gtk_widget_size_allocate(self->editor, &alloc, baseline);
    }
}

/**
 * gtk_table_snapshot:
 * @widget: The widget to snapshot
 * @snapshot: The #GtkSnapshot to render into
 * 
 * Main drawing function. Renders the background, grid lines (using a
 * border-collapse technique), text layout, and images. It also renders the
 * highlight box for the focused cell.
 */
static void gtk_table_snapshot(GtkWidget *widget, GtkSnapshot *snapshot) {
    GtkTable *self = GTK_TABLE(widget);
    g_print("Snapshot called!\n");
    int width = gtk_widget_get_width(widget);
    int height = gtk_widget_get_height(widget);
    
    if (self->border > 0) {
        graphene_rect_t bounds = GRAPHENE_RECT_INIT(0, 0, width, height);
        GdkRGBA color;
        gdk_rgba_parse(&color, "black");
        GskRoundedRect rect;
        gsk_rounded_rect_init_from_rect(&rect, &bounds, 0);
        float border_width[4] = {self->border, self->border, self->border, self->border};
        GdkRGBA border_colors[4] = {color, color, color, color};
        gtk_snapshot_append_border(snapshot, &rect, border_width, border_colors);
    }
    
    double clip_y = self->vadjustment ? gtk_adjustment_get_value(self->vadjustment) : 0;
    double clip_h = self->vadjustment ? gtk_adjustment_get_page_size(self->vadjustment) : height;
    
    double off_x = self->hadjustment ? gtk_adjustment_get_value(self->hadjustment) : 0;
    double off_y = self->vadjustment ? gtk_adjustment_get_value(self->vadjustment) : 0;
    
    int r_idx = 0;
    for (GList *r = self->rows; r != NULL; r = r->next, r_idx++) {
        GList *cells = (GList *)r->data;
        int c_idx = 0;
        for (GList *c = cells; c != NULL; c = c->next) {
            GtkCell *cell = (GtkCell *)c->data;
            if (cell->y + cell->height < clip_y || cell->y > clip_y + clip_h) {
                c_idx += cell->colspan;
                continue;
            }
            
            if (self->selected_row == r_idx && self->selected_col == c_idx) {
                GdkRGBA sel_bg;
                gdk_rgba_parse(&sel_bg, "rgba(0, 120, 215, 0.3)");
                graphene_rect_t bounds = GRAPHENE_RECT_INIT(cell->x - off_x, cell->y - off_y, cell->width, cell->height);
                gtk_snapshot_append_color(snapshot, &sel_bg, &bounds);
            } else if (cell->bg_color && strlen(cell->bg_color) > 0) {
                GdkRGBA bg;
                if (gdk_rgba_parse(&bg, cell->bg_color)) {
                    graphene_rect_t bounds = GRAPHENE_RECT_INIT(cell->x - off_x, cell->y - off_y, cell->width, cell->height);
                    gtk_snapshot_append_color(snapshot, &bg, &bounds);
                }
            }
            if (cell->text && cell != self->focused_cell) {
                if (!cell->layout_cache) {
                    cell->layout_cache = pango_layout_new(gtk_widget_get_pango_context(widget));
                    pango_layout_set_wrap(cell->layout_cache, PANGO_WRAP_WORD_CHAR);
                    pango_layout_set_markup(cell->layout_cache, cell->text, -1);
                }
                int p_width = cell->width - (self->padding * 2) - (self->border * 2);
                if (p_width < 0) p_width = -1; else p_width *= PANGO_SCALE;
                pango_layout_set_width(cell->layout_cache, p_width);
                gtk_snapshot_save(snapshot);
                gtk_snapshot_translate(snapshot, &GRAPHENE_POINT_INIT(cell->x + self->padding - off_x, cell->y + self->padding - off_y));
                GdkRGBA text_color;
                gdk_rgba_parse(&text_color, "black");
                gtk_snapshot_append_layout(snapshot, cell->layout_cache, &text_color);
                gtk_snapshot_restore(snapshot);
            } else if (cell->image) {
                int img_w = gdk_texture_get_width(cell->image);
                int img_h = gdk_texture_get_height(cell->image);
                graphene_rect_t img_bounds = GRAPHENE_RECT_INIT(cell->x + self->padding - off_x, cell->y + self->padding - off_y, img_w, img_h);
                gtk_snapshot_append_texture(snapshot, cell->image, &img_bounds);
            }
            c_idx += cell->colspan;
            if (self->border > 0) {
                graphene_rect_t bounds = GRAPHENE_RECT_INIT(cell->x - off_x, cell->y - off_y, cell->width, cell->height);
                GdkRGBA color;
                if (cell == self->focused_cell) gdk_rgba_parse(&color, "blue");
                else gdk_rgba_parse(&color, "gray");
                GskRoundedRect rect;
                gsk_rounded_rect_init_from_rect(&rect, &bounds, 0);
                
                float bw = (cell == self->focused_cell) ? 2.0 : 1.0;
                /* Top, Right, Bottom, Left */
                /* Emulate border-collapse by only drawing right and bottom, except for focused cell */
                float border_width[4] = {0, bw, bw, 0};
                if (cell == self->focused_cell) {
                    border_width[0] = bw; /* top */
                    border_width[3] = bw; /* left */
                }
                
                GdkRGBA border_colors[4] = {color, color, color, color};
                gtk_snapshot_append_border(snapshot, &rect, border_width, border_colors);
            }
        }
    }
    if (self->editor && gtk_widget_get_visible(self->editor)) {
        gtk_widget_snapshot_child(widget, self->editor, snapshot);
    }
}

static void gtk_table_class_init(GtkTableClass *klass) {
    GObjectClass *object_class = G_OBJECT_CLASS(klass);
    GtkWidgetClass *widget_class = GTK_WIDGET_CLASS(klass);
    object_class->set_property = gtk_table_set_property;
    object_class->get_property = gtk_table_get_property;
    g_object_class_override_property(object_class, PROP_HADJUSTMENT, "hadjustment");
    g_object_class_override_property(object_class, PROP_VADJUSTMENT, "vadjustment");
    g_object_class_override_property(object_class, PROP_HSCROLL_POLICY, "hscroll-policy");
    g_object_class_override_property(object_class, PROP_VSCROLL_POLICY, "vscroll-policy");
    object_class->dispose = gtk_table_dispose;
    object_class->finalize = gtk_table_finalize;
    widget_class->measure = gtk_table_measure;
    widget_class->size_allocate = gtk_table_size_allocate;
    widget_class->snapshot = gtk_table_snapshot;
    gtk_widget_class_set_accessible_role(widget_class, GTK_ACCESSIBLE_ROLE_TABLE);
    
    signals[SIGNAL_CELL_EDITED] = g_signal_new("cell-edited",
                                               G_TYPE_FROM_CLASS(klass),
                                               G_SIGNAL_RUN_LAST,
                                               0, NULL, NULL, NULL,
                                               G_TYPE_NONE,
                                               3, G_TYPE_INT, G_TYPE_INT, G_TYPE_STRING);
                                               
    signals[SIGNAL_CELL_SELECTED] = g_signal_new("cell-selected",
                                                 G_TYPE_FROM_CLASS(klass),
                                                 G_SIGNAL_RUN_LAST,
                                                 0, NULL, NULL, NULL,
                                                 G_TYPE_NONE,
                                                 2, G_TYPE_INT, G_TYPE_INT);
}

static void gtk_table_init(GtkTable *self) {
    self->padding = 0;
    self->border = 0;
    self->rows = NULL;
    self->focused_cell = NULL;
    self->hadjustment = NULL;
    self->vadjustment = NULL;
    self->hover_col = -1;
    self->hover_row = -1;
    self->dragging_col = -1;
    self->dragging_row = -1;
    self->selected_row = -1;
    self->selected_col = -1;
    self->fixed_header_rows = 0;
    
    self->user_col_widths = g_hash_table_new(g_direct_hash, g_direct_equal);
    self->user_row_heights = g_hash_table_new(g_direct_hash, g_direct_equal);
    
    self->editor = gtk_text_view_new();
    gtk_text_view_set_wrap_mode(GTK_TEXT_VIEW(self->editor), GTK_WRAP_WORD_CHAR);
    GtkTextBuffer *buffer = gtk_text_view_get_buffer(GTK_TEXT_VIEW(self->editor));
    gtk_text_buffer_create_tag(buffer, "bold", "weight", 700, NULL);
    gtk_text_buffer_create_tag(buffer, "italic", "style", PANGO_STYLE_ITALIC, NULL);
    gtk_text_buffer_create_tag(buffer, "underline", "underline", PANGO_UNDERLINE_SINGLE, NULL);
    gtk_text_buffer_create_tag(buffer, "big", "scale", 1.2, NULL);
    gtk_text_buffer_create_tag(buffer, "small", "scale", 0.833333, NULL);
    gtk_text_buffer_create_tag(buffer, "tt", "family", "Monospace", NULL);
    gtk_widget_set_parent(self->editor, GTK_WIDGET(self));
    gtk_widget_set_visible(self->editor, FALSE);
    
    static gboolean css_initialized = FALSE;
    if (!css_initialized) {
        GdkDisplay *display = gdk_display_get_default();
        if (display) {
            GtkCssProvider *provider = gtk_css_provider_new();
            gtk_css_provider_load_from_string(provider, "textview.gtk-table-editor { background-color: white; color: black; caret-color: black; font-family: monospace; border: 2px solid #1a73e8; box-shadow: 2px 2px 5px rgba(0,0,0,0.3); padding: 2px; }");
            gtk_style_context_add_provider_for_display(display, GTK_STYLE_PROVIDER(provider), GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
            g_object_unref(provider);
            css_initialized = TRUE;
        }
    }
    gtk_widget_add_css_class(self->editor, "gtk-table-editor");

    gtk_widget_set_visible(self->editor, FALSE);
    
    GtkEventController *key_ctrl = gtk_event_controller_key_new();
    g_signal_connect(key_ctrl, "key-pressed", G_CALLBACK(on_editor_key_pressed), self);
    gtk_widget_add_controller(self->editor, key_ctrl);
    
    GtkEventController *focus_ctrl = gtk_event_controller_focus_new();
    g_signal_connect(focus_ctrl, "leave", G_CALLBACK(on_editor_focus_leave), self);
    gtk_widget_add_controller(self->editor, focus_ctrl);
    
    GtkEventController *motion = gtk_event_controller_motion_new();
    g_signal_connect(motion, "motion", G_CALLBACK(on_motion), self);
    gtk_widget_add_controller(GTK_WIDGET(self), motion);
    
    GtkGesture *drag = gtk_gesture_drag_new();
    g_signal_connect(drag, "drag-begin", G_CALLBACK(on_drag_begin), self);
    g_signal_connect(drag, "drag-update", G_CALLBACK(on_drag_update), self);
    g_signal_connect(drag, "drag-end", G_CALLBACK(on_drag_end), self);
    gtk_widget_add_controller(GTK_WIDGET(self), GTK_EVENT_CONTROLLER(drag));
    
    GtkGesture *click = gtk_gesture_click_new();
    g_signal_connect(click, "pressed", G_CALLBACK(on_click), self);
    gtk_widget_add_controller(GTK_WIDGET(self), GTK_EVENT_CONTROLLER(click));
}

GtkWidget* gtk_table_new(void) { return g_object_new(GTK_TYPE_TABLE, NULL); }
void gtk_table_set_cell_padding(GtkTable *table, int padding) { table->padding = padding; gtk_widget_queue_draw(GTK_WIDGET(table)); }
void gtk_table_set_border(GtkTable *table, int border) { table->border = border; gtk_widget_queue_draw(GTK_WIDGET(table)); }
int gtk_table_add_row(GtkTable *table) { table->rows = g_list_append(table->rows, NULL); gtk_widget_queue_resize(GTK_WIDGET(table)); return g_list_length(table->rows) - 1; }

static void gtk_cell_free(GtkCell *cell) {
    if (cell->text) g_free(cell->text);
    if (cell->raw_text) g_free(cell->raw_text);
    if (cell->bg_color) g_free(cell->bg_color);
    if (cell->image) g_object_unref(cell->image);
    if (cell->layout_cache) g_object_unref(cell->layout_cache);
    g_free(cell);
}

void gtk_table_remove_row(GtkTable *table, int row_idx) {
    GList *r = g_list_nth(table->rows, row_idx);
    if (!r) return;
    
    GList *cells = (GList *)r->data;
    g_list_free_full(cells, (GDestroyNotify)gtk_cell_free);
    
    table->rows = g_list_delete_link(table->rows, r);
    
    if (table->selected_row == row_idx) {
        table->selected_row = -1;
        table->selected_col = -1;
    } else if (table->selected_row > row_idx) {
        table->selected_row--;
    }
    
    gtk_widget_queue_resize(GTK_WIDGET(table));
    gtk_widget_queue_draw(GTK_WIDGET(table));
}

void gtk_table_clear(GtkTable *table, gboolean clear_headers) {
    int start_idx = clear_headers ? 0 : table->fixed_header_rows;
    
    while (g_list_length(table->rows) > start_idx) {
        GList *r = g_list_last(table->rows);
        GList *cells = (GList *)r->data;
        g_list_free_full(cells, (GDestroyNotify)gtk_cell_free);
        table->rows = g_list_delete_link(table->rows, r);
    }
    
    table->selected_row = -1;
    table->selected_col = -1;
    
    gtk_widget_queue_resize(GTK_WIDGET(table));
    gtk_widget_queue_draw(GTK_WIDGET(table));
}

void gtk_table_set_fixed_header_rows(GtkTable *table, int rows) {
    table->fixed_header_rows = rows;
}

void gtk_table_add_cell(GtkTable *table, int row_idx, const char *text, int colspan, const char *bg_color) {
    GList *r = g_list_nth(table->rows, row_idx);
    GtkCell *cell = g_new0(GtkCell, 1);
    cell->text = text ? g_strdup(text) : NULL;
    cell->colspan = colspan > 0 ? colspan : 1;
    cell->bg_color = bg_color ? g_strdup(bg_color) : NULL;
    r->data = g_list_append((GList*)r->data, cell);
    gtk_widget_queue_resize(GTK_WIDGET(table));
}
void gtk_table_add_image_cell(GtkTable *table, int row_idx, const char *filepath, int colspan, const char *bg_color) {
    GList *r = g_list_nth(table->rows, row_idx);
    GtkCell *cell = g_new0(GtkCell, 1);
    cell->colspan = colspan > 0 ? colspan : 1;
    cell->bg_color = bg_color ? g_strdup(bg_color) : NULL;
    GError *error = NULL;
    GFile *file = g_file_new_for_path(filepath);
    cell->image = gdk_texture_new_from_file(file, &error);
    g_object_unref(file);
    if (error) {
        g_warning("Failed to load image '%s': %s", filepath, error->message);
        g_error_free(error);
    }
    r->data = g_list_append((GList*)r->data, cell);
    gtk_widget_queue_resize(GTK_WIDGET(table));
}
char* gtk_table_get_cell_text(GtkTable *table, int row_idx, int col_idx) {
    GList *row = g_list_nth(table->rows, row_idx);
    if (!row) return NULL;
    GList *cells = (GList *)row->data;
    int current_col = 0;
    for (GList *c = cells; c != NULL; c = c->next) {
        GtkCell *cell = (GtkCell *)c->data;
        int span = cell->colspan;
        if (col_idx >= current_col && col_idx < current_col + span) {
            if (cell->text) return g_strdup(cell->text);
            return NULL;
        }
        current_col += span;
    }
    return NULL;
}

void gtk_table_cell_set_raw_text(GtkTable *table, int row_idx, int col_idx, const char *raw_text) {
    GList *row = g_list_nth(table->rows, row_idx);
    if (!row) return;
    GList *cells = (GList *)row->data;
    int current_col = 0;
    for (GList *c = cells; c != NULL; c = c->next) {
        GtkCell *cell = (GtkCell *)c->data;
        int span = cell->colspan;
        if (col_idx >= current_col && col_idx < current_col + span) {
            if (cell->raw_text) g_free(cell->raw_text);
            cell->raw_text = raw_text ? g_strdup(raw_text) : NULL;
            return;
        }
        current_col += span;
    }
}

void gtk_table_cell_set_text(GtkTable *table, int row_idx, int col_idx, const char *text) {
    GList *row = g_list_nth(table->rows, row_idx);
    if (!row) return;
    GList *cells = (GList *)row->data;
    int current_col = 0;
    for (GList *c = cells; c != NULL; c = c->next) {
        GtkCell *cell = (GtkCell *)c->data;
        int span = cell->colspan;
        if (col_idx >= current_col && col_idx < current_col + span) {
            if (cell->text) g_free(cell->text);
            cell->text = text ? g_strdup(text) : NULL;
            if (cell->layout_cache) {
                g_object_unref(cell->layout_cache);
                cell->layout_cache = NULL;
            }
            gtk_widget_queue_resize(GTK_WIDGET(table));
            gtk_widget_queue_draw(GTK_WIDGET(table));
            return;
        }
        current_col += span;
    }
}

void gtk_table_cell_set_image(GtkTable *table, int row_idx, int col_idx, const char *filepath) {
    GList *row = g_list_nth(table->rows, row_idx);
    if (!row) return;
    GList *cells = (GList *)row->data;
    int current_col = 0;
    for (GList *c = cells; c != NULL; c = c->next) {
        GtkCell *cell = (GtkCell *)c->data;
        int span = cell->colspan;
        if (col_idx >= current_col && col_idx < current_col + span) {
            if (cell->text) { g_free(cell->text); cell->text = NULL; }
            if (cell->raw_text) { g_free(cell->raw_text); cell->raw_text = NULL; }
            if (cell->image) { g_object_unref(cell->image); cell->image = NULL; }
            if (filepath) {
                GError *error = NULL;
                GFile *file = g_file_new_for_path(filepath);
                cell->image = gdk_texture_new_from_file(file, &error);
                g_object_unref(file);
                if (error) {
                    g_warning("Failed to load image '%s': %s", filepath, error->message);
                    g_error_free(error);
                }
            }
            gtk_widget_queue_resize(GTK_WIDGET(table));
            gtk_widget_queue_draw(GTK_WIDGET(table));
            return;
        }
        current_col += span;
    }
}
