//gcc scratch/file_dialog_test.c -o scratch/file_dialog_test $(pkg-config --cflags --libs gtk4)
#include <gtk/gtk.h>

static void on_open_response(GObject *source, GAsyncResult *res, gpointer user_data) {
    // This should now print
    g_print("Callback Triggered\n");

    GtkFileDialog *dialog = GTK_FILE_DIALOG(source);
    GError *error = NULL;
    GFile *file = gtk_file_dialog_open_finish(dialog, res, &error);

    if (error) {
        g_print("Error: %s\n", error->message);
        g_clear_error(&error);
    } else if (file) {
        char *path = g_file_get_path(file);
        g_print("Selected file: %s\n", path);
        g_free(path);
        g_object_unref(file);
    } else {
        g_print("Cancelled\n");
    }
}

static void show_file_dialog(GtkButton *button, gpointer user_data) {
    GtkWindow *parent = GTK_WINDOW(user_data);
    GtkFileDialog *dialog = gtk_file_dialog_new();
    
    gtk_file_dialog_set_title(dialog, "Select a File");
    
    GtkFileFilter *filter = gtk_file_filter_new();
    gtk_file_filter_set_name(filter, "Text Files");
    gtk_file_filter_add_pattern(filter, "*.txt");

    GListStore *filters = g_list_store_new(GTK_TYPE_FILE_FILTER);
    g_list_store_append(filters, filter);
    
    // The dialog takes a reference to the model
    gtk_file_dialog_set_filters(dialog, G_LIST_MODEL(filters));

    // Cleanup local refs
    g_object_unref(filter);
    g_object_unref(filters);

    // Use a NULL GCancellable is fine, but ensure the dialog stays alive
    // gtk_file_dialog_open keeps a reference to 'dialog' until the callback is called.
    gtk_file_dialog_open(dialog, parent, NULL, on_open_response, NULL);
    
    // We unref because the async 'open' call holds its own internal reference now
    g_object_unref(dialog);
}

static void activate(GtkApplication *app, gpointer user_data) {
    GtkWidget *window = gtk_application_window_new(app);
    gtk_window_set_title(GTK_WINDOW(window), "GtkFileDialog Demo");
    gtk_window_set_default_size(GTK_WINDOW(window), 400, 200);

    GtkWidget *button = gtk_button_new_with_label("Open File");
    g_signal_connect(button, "clicked", G_CALLBACK(show_file_dialog), window);
    gtk_window_set_child(GTK_WINDOW(window), button);

    gtk_window_present(GTK_WINDOW(window));
}

int main(int argc, char **argv) {
    GtkApplication *app = gtk_application_new("org.example.FileDialog", G_APPLICATION_DEFAULT_FLAGS);
    g_signal_connect(app, "activate", G_CALLBACK(activate), NULL);
    int status = g_application_run(G_APPLICATION(app), argc, argv);
    g_object_unref(app);
    return status;
}
