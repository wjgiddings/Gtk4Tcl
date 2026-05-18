#include <gtk/gtk.h>
#include <gtksourceview/gtksource.h>
#include <libspelling.h>

static void
activate (GtkApplication *app,
          gpointer        user_data)
{
  GtkWidget *window;
  GtkWidget *scrolled;
  GtkWidget *view;
  GtkTextBuffer *buffer;
  SpellingChecker *checker;

  window = gtk_application_window_new (app);
  gtk_window_set_title (GTK_WINDOW (window), "Spellcheck Demo");
  gtk_window_set_default_size (GTK_WINDOW (window), 600, 400);

  scrolled = gtk_scrolled_window_new ();
  gtk_window_set_child (GTK_WINDOW (window), scrolled);

  // Use GtkSourceView instead of standard GtkTextView for better integration
  view = gtk_source_view_new ();
  gtk_scrolled_window_set_child (GTK_SCROLLED_WINDOW (scrolled), view);
  buffer = gtk_text_view_get_buffer (GTK_TEXT_VIEW (view));

  // Initialize Spellchecker
  checker = spelling_checker_new ();
  
  // Attach to the view
  spelling_checker_set_view (checker, GTK_TEXT_VIEW (view));
  
  // Set language
  spelling_checker_set_language (checker, "en_US");

  gtk_window_present (GTK_WINDOW (window));
}

int
main (int argc,
      char *argv[])
{
  g_autoptr(GtkApplication) app = gtk_application_new ("org.example.spell", G_APPLICATION_DEFAULT_FLAGS);
  g_signal_connect (app, "activate", G_CALLBACK (activate), NULL);
  return g_application_run (G_APPLICATION (app), argc, argv);
}
