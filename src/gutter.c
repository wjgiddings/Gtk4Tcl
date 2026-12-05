/**
 * gutter.c - Custom GtkSourceGutterRenderers for Gtk4Tcl
 * 
 * This C plugin implements three distinct GtkSourceGutterRenderer subclasses
 * to provide a clean, 3-column editor margin architecture:
 * 
 * 1. GclGutterRenderer (GtkSourceGutterRendererText subclass):
 *    - Renders 1-based line numbers.
 *    - Suppresses numbers for lines hidden by the 'gcl_fold_hidden' tag to prevent GTK4 layout collapsing.
 * 
 * 2. GclMarksGutterRenderer (GtkSourceGutterRendererPixbuf subclass):
 *    - Renders visual bookmarks ('emblem-favorite-symbolic') and breakpoints ('media-record-symbolic').
 * 
 * 3. GclFoldGutterRenderer (GtkSourceGutterRendererPixbuf subclass):
 *    - Renders code block fold indicators: '-' ('list-remove-symbolic') and '+' ('list-add-symbolic').
 */
#include <gtk/gtk.h>
#include <gtksourceview/gtksource.h>

#ifdef _WIN32
#  define GCL_EXPORT __declspec(dllexport)
#else
#  define GCL_EXPORT __attribute__((visibility("default")))
#endif

#define GCL_TYPE_GUTTER_RENDERER (gcl_gutter_renderer_get_type())
G_DECLARE_FINAL_TYPE(GclGutterRenderer, gcl_gutter_renderer, GCL, GUTTER_RENDERER, GtkSourceGutterRendererText)

struct _GclGutterRenderer {
    GtkSourceGutterRendererText parent_instance;
};

G_DEFINE_TYPE(GclGutterRenderer, gcl_gutter_renderer, GTK_SOURCE_TYPE_GUTTER_RENDERER_TEXT)

static void gcl_gutter_renderer_query_data(GtkSourceGutterRenderer *renderer,
                                           GtkSourceGutterLines *lines,
                                           guint line)
{
    if (GTK_SOURCE_GUTTER_RENDERER_CLASS(gcl_gutter_renderer_parent_class)->query_data) {
        GTK_SOURCE_GUTTER_RENDERER_CLASS(gcl_gutter_renderer_parent_class)->query_data(renderer, lines, line);
    }

    GtkTextBuffer *buffer = gtk_source_gutter_lines_get_buffer(lines);
    GtkTextTagTable *table = gtk_text_buffer_get_tag_table(buffer);
    GtkTextTag *tag = gtk_text_tag_table_lookup(table, "gcl_fold_hidden");

    GtkTextIter iter;
    gtk_text_buffer_get_iter_at_line(buffer, &iter, line);

    if (tag && gtk_text_iter_has_tag(&iter, tag)) {
        gtk_source_gutter_renderer_text_set_text(GTK_SOURCE_GUTTER_RENDERER_TEXT(renderer), "", -1);
    } else {
        char buf[32];
        snprintf(buf, sizeof(buf), "%u", line + 1);
        gtk_source_gutter_renderer_text_set_text(GTK_SOURCE_GUTTER_RENDERER_TEXT(renderer), buf, -1);
    }
}

static void gcl_gutter_renderer_class_init(GclGutterRendererClass *klass) {
    GtkSourceGutterRendererClass *renderer_class = GTK_SOURCE_GUTTER_RENDERER_CLASS(klass);
    renderer_class->query_data = gcl_gutter_renderer_query_data;
}

static void gcl_gutter_renderer_init(GclGutterRenderer *self) {
    gtk_source_gutter_renderer_set_alignment_mode(GTK_SOURCE_GUTTER_RENDERER(self), GTK_SOURCE_GUTTER_RENDERER_ALIGNMENT_MODE_CELL);
    gtk_source_gutter_renderer_set_xpad(GTK_SOURCE_GUTTER_RENDERER(self), 6);
    gtk_source_gutter_renderer_set_ypad(GTK_SOURCE_GUTTER_RENDERER(self), 0);
    gtk_source_gutter_renderer_set_xalign(GTK_SOURCE_GUTTER_RENDERER(self), 1.0f);
    gtk_source_gutter_renderer_set_yalign(GTK_SOURCE_GUTTER_RENDERER(self), 0.5f);
    gtk_widget_add_css_class(GTK_WIDGET(self), "line-numbers");
    gtk_widget_add_css_class(GTK_WIDGET(self), "gcl-line-numbers");
    gtk_widget_set_size_request(GTK_WIDGET(self), 36, -1);
}

GCL_EXPORT GtkSourceGutterRenderer* gcl_gutter_renderer_new(void) {
    return g_object_new(GCL_TYPE_GUTTER_RENDERER, NULL);
}

/* Custom GtkSourceGutterRendererPixbuf for bookmarks and breakpoints ONLY */
#define GCL_TYPE_MARKS_GUTTER_RENDERER (gcl_marks_gutter_renderer_get_type())
G_DECLARE_FINAL_TYPE(GclMarksGutterRenderer, gcl_marks_gutter_renderer, GCL, MARKS_GUTTER_RENDERER, GtkSourceGutterRendererPixbuf)

struct _GclMarksGutterRenderer {
    GtkSourceGutterRendererPixbuf parent_instance;
};

G_DEFINE_TYPE(GclMarksGutterRenderer, gcl_marks_gutter_renderer, GTK_SOURCE_TYPE_GUTTER_RENDERER_PIXBUF)

static void gcl_marks_gutter_renderer_query_data(GtkSourceGutterRenderer *renderer,
                                                 GtkSourceGutterLines *lines,
                                                 guint line)
{
    if (GTK_SOURCE_GUTTER_RENDERER_CLASS(gcl_marks_gutter_renderer_parent_class)->query_data) {
        GTK_SOURCE_GUTTER_RENDERER_CLASS(gcl_marks_gutter_renderer_parent_class)->query_data(renderer, lines, line);
    }

    GtkTextBuffer *buffer = gtk_source_gutter_lines_get_buffer(lines);
    GtkTextTagTable *table = gtk_text_buffer_get_tag_table(buffer);
    GtkTextTag *tag = gtk_text_tag_table_lookup(table, "gcl_fold_hidden");

    GtkTextIter iter;
    gtk_text_buffer_get_iter_at_line(buffer, &iter, line);

    if (tag && gtk_text_iter_has_tag(&iter, tag)) {
        gtk_source_gutter_renderer_pixbuf_set_icon_name(GTK_SOURCE_GUTTER_RENDERER_PIXBUF(renderer), NULL);
        return;
    }

    GSList *marks = gtk_source_buffer_get_source_marks_at_line(GTK_SOURCE_BUFFER(buffer), line, NULL);
    gboolean has_icon = FALSE;

    for (GSList *l = marks; l != NULL; l = l->next) {
        GtkSourceMark *mark = GTK_SOURCE_MARK(l->data);
        const char *category = gtk_source_mark_get_category(mark);
        if (category) {
            // Ignore fold engine marks in the marks gutter (they are handled by the fold renderer)
            if (g_str_equal(category, "fold-open") || g_str_equal(category, "fold-closed")) {
                continue;
            }

            GtkSourceView *view = gtk_source_gutter_renderer_get_view(GTK_SOURCE_GUTTER_RENDERER(renderer));
            GtkSourceMarkAttributes *attrs = gtk_source_view_get_mark_attributes(view, category, NULL);
            
            if (attrs) {
                GdkPixbuf *pixbuf = (GdkPixbuf *) gtk_source_mark_attributes_get_pixbuf(attrs);
                GIcon *gicon = gtk_source_mark_attributes_get_gicon(attrs);
                const char *iname = gtk_source_mark_attributes_get_icon_name(attrs);
                
                if (pixbuf) {
                    gtk_source_gutter_renderer_pixbuf_set_pixbuf(GTK_SOURCE_GUTTER_RENDERER_PIXBUF(renderer), pixbuf);
                    has_icon = TRUE;
                    break;
                } else if (gicon) {
                    gtk_source_gutter_renderer_pixbuf_set_gicon(GTK_SOURCE_GUTTER_RENDERER_PIXBUF(renderer), gicon);
                    has_icon = TRUE;
                    break;
                } else if (iname) {
                    gtk_source_gutter_renderer_pixbuf_set_icon_name(GTK_SOURCE_GUTTER_RENDERER_PIXBUF(renderer), iname);
                    has_icon = TRUE;
                    break;
                }
            }
            
            if (g_str_equal(category, "bookmark")) {
                gtk_source_gutter_renderer_pixbuf_set_icon_name(GTK_SOURCE_GUTTER_RENDERER_PIXBUF(renderer), "emblem-favorite-symbolic");
                has_icon = TRUE;
                break;
            } else if (g_str_equal(category, "breakpoint")) {
                gtk_source_gutter_renderer_pixbuf_set_icon_name(GTK_SOURCE_GUTTER_RENDERER_PIXBUF(renderer), "media-record-symbolic");
                has_icon = TRUE;
                break;
            }
        }
    }

    if (!has_icon) {
        gtk_source_gutter_renderer_pixbuf_set_icon_name(GTK_SOURCE_GUTTER_RENDERER_PIXBUF(renderer), NULL);
    }

    if (marks) {
        g_slist_free(marks);
    }
}

static void gcl_marks_gutter_renderer_class_init(GclMarksGutterRendererClass *klass) {
    GtkSourceGutterRendererClass *renderer_class = GTK_SOURCE_GUTTER_RENDERER_CLASS(klass);
    renderer_class->query_data = gcl_marks_gutter_renderer_query_data;
}

static void gcl_marks_gutter_renderer_init(GclMarksGutterRenderer *self) {
    gtk_source_gutter_renderer_set_alignment_mode(GTK_SOURCE_GUTTER_RENDERER(self), GTK_SOURCE_GUTTER_RENDERER_ALIGNMENT_MODE_CELL);
    gtk_source_gutter_renderer_set_xpad(GTK_SOURCE_GUTTER_RENDERER(self), 2);
    gtk_source_gutter_renderer_set_ypad(GTK_SOURCE_GUTTER_RENDERER(self), 0);
    gtk_source_gutter_renderer_set_xalign(GTK_SOURCE_GUTTER_RENDERER(self), 0.5f);
    gtk_source_gutter_renderer_set_yalign(GTK_SOURCE_GUTTER_RENDERER(self), 0.5f);
    gtk_widget_add_css_class(GTK_WIDGET(self), "marks");
    gtk_widget_add_css_class(GTK_WIDGET(self), "gcl-marks");
    gtk_widget_set_size_request(GTK_WIDGET(self), 24, -1);
}

GCL_EXPORT GtkSourceGutterRenderer* gcl_marks_gutter_renderer_new(void) {
    return g_object_new(GCL_TYPE_MARKS_GUTTER_RENDERER, NULL);
}

/* Custom GtkSourceGutterRendererPixbuf for fold -/+ indicators ONLY */
#define GCL_TYPE_FOLD_GUTTER_RENDERER (gcl_fold_gutter_renderer_get_type())
G_DECLARE_FINAL_TYPE(GclFoldGutterRenderer, gcl_fold_gutter_renderer, GCL, FOLD_GUTTER_RENDERER, GtkSourceGutterRendererPixbuf)

struct _GclFoldGutterRenderer {
    GtkSourceGutterRendererPixbuf parent_instance;
};

G_DEFINE_TYPE(GclFoldGutterRenderer, gcl_fold_gutter_renderer, GTK_SOURCE_TYPE_GUTTER_RENDERER_PIXBUF)

static void gcl_fold_gutter_renderer_query_data(GtkSourceGutterRenderer *renderer,
                                                GtkSourceGutterLines *lines,
                                                guint line)
{
    if (GTK_SOURCE_GUTTER_RENDERER_CLASS(gcl_fold_gutter_renderer_parent_class)->query_data) {
        GTK_SOURCE_GUTTER_RENDERER_CLASS(gcl_fold_gutter_renderer_parent_class)->query_data(renderer, lines, line);
    }

    GtkTextBuffer *buffer = gtk_source_gutter_lines_get_buffer(lines);
    GtkTextTagTable *table = gtk_text_buffer_get_tag_table(buffer);
    GtkTextTag *tag = gtk_text_tag_table_lookup(table, "gcl_fold_hidden");

    GtkTextIter iter;
    gtk_text_buffer_get_iter_at_line(buffer, &iter, line);

    if (tag && gtk_text_iter_has_tag(&iter, tag)) {
        gtk_source_gutter_renderer_pixbuf_set_icon_name(GTK_SOURCE_GUTTER_RENDERER_PIXBUF(renderer), NULL);
        return;
    }

    GSList *marks = gtk_source_buffer_get_source_marks_at_line(GTK_SOURCE_BUFFER(buffer), line, NULL);
    const char *icon_name = NULL;

    for (GSList *l = marks; l != NULL; l = l->next) {
        GtkSourceMark *mark = GTK_SOURCE_MARK(l->data);
        const char *category = gtk_source_mark_get_category(mark);
        if (category) {
            if (g_str_equal(category, "fold-open")) {
                icon_name = "list-remove-symbolic";
                break;
            } else if (g_str_equal(category, "fold-closed")) {
                icon_name = "list-add-symbolic";
                break;
            }
        }
    }

    if (marks) {
        g_slist_free(marks);
    }

    gtk_source_gutter_renderer_pixbuf_set_icon_name(GTK_SOURCE_GUTTER_RENDERER_PIXBUF(renderer), icon_name);
}

static void gcl_fold_gutter_renderer_class_init(GclFoldGutterRendererClass *klass) {
    GtkSourceGutterRendererClass *renderer_class = GTK_SOURCE_GUTTER_RENDERER_CLASS(klass);
    renderer_class->query_data = gcl_fold_gutter_renderer_query_data;
}

static void gcl_fold_gutter_renderer_init(GclFoldGutterRenderer *self) {
    gtk_source_gutter_renderer_set_alignment_mode(GTK_SOURCE_GUTTER_RENDERER(self), GTK_SOURCE_GUTTER_RENDERER_ALIGNMENT_MODE_CELL);
    gtk_source_gutter_renderer_set_xpad(GTK_SOURCE_GUTTER_RENDERER(self), 2);
    gtk_source_gutter_renderer_set_ypad(GTK_SOURCE_GUTTER_RENDERER(self), 0);
    gtk_source_gutter_renderer_set_xalign(GTK_SOURCE_GUTTER_RENDERER(self), 0.5f);
    gtk_source_gutter_renderer_set_yalign(GTK_SOURCE_GUTTER_RENDERER(self), 0.5f);
    gtk_widget_add_css_class(GTK_WIDGET(self), "fold");
    gtk_widget_add_css_class(GTK_WIDGET(self), "gcl-fold");
    gtk_widget_set_size_request(GTK_WIDGET(self), 24, -1);
}

GCL_EXPORT GtkSourceGutterRenderer* gcl_fold_gutter_renderer_new(void) {
    return g_object_new(GCL_TYPE_FOLD_GUTTER_RENDERER, NULL);
}

