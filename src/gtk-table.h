#ifndef GTK_TABLE_H
#define GTK_TABLE_H

#include <gtk/gtk.h>

#ifdef _WIN32
#  define GCL_EXPORT __declspec(dllexport)
#else
#  define GCL_EXPORT __attribute__((visibility("default")))
#endif

G_BEGIN_DECLS

#define GTK_TYPE_TABLE (gtk_table_get_type())
G_DECLARE_FINAL_TYPE(GtkTable, gtk_table, GTK, TABLE, GtkWidget)

/**
 * gtk_table_new:
 * 
 * Creates a new GtkTable widget.
 * 
 * Returns: (transfer full): A new #GtkTable
 */
GCL_EXPORT GtkWidget* gtk_table_new(void);

/**
 * gtk_table_set_cell_padding:
 * @table: A #GtkTable
 * @padding: The padding size in pixels
 * 
 * Sets the internal padding applied to every cell in the table.
 */
GCL_EXPORT void gtk_table_set_cell_padding(GtkTable *table, int padding);

/**
 * gtk_table_set_border:
 * @table: A #GtkTable
 * @border: The border width in pixels
 * 
 * Sets the width of the table's borders. The border is drawn using a
 * CSS border-collapse like mechanism where inner cell lines do not double up.
 */
GCL_EXPORT void gtk_table_set_border(GtkTable *table, int border);

/**
 * gtk_table_get_cell_text:
 * @table: A #GtkTable
 * @row_idx: The 0-based index of the row
 * @col_idx: The 0-based index of the column
 * 
 * Retrieves the plain text (Pango markup) content of a specific cell.
 * 
 * Returns: (transfer full) (nullable): A newly allocated string containing 
 * the cell's text, or %NULL if the cell does not exist or has no text.
 */
GCL_EXPORT char* gtk_table_get_cell_text(GtkTable *table, int row_idx, int col_idx);

/**
 * gtk_table_add_row:
 * @table: A #GtkTable
 * 
 * Appends a new empty row to the table.
 * 
 * Returns: The 0-based index of the newly added row.
 */
GCL_EXPORT int gtk_table_add_row(GtkTable *table);

/**
 * gtk_table_remove_row:
 * @table: A #GtkTable
 * @row_idx: The 0-based index of the row to remove
 * 
 * Removes a specific row and frees all its cell contents.
 */
GCL_EXPORT void gtk_table_remove_row(GtkTable *table, int row_idx);

/**
 * gtk_table_clear:
 * @table: A #GtkTable
 * @clear_headers: If TRUE, removes all rows. If FALSE, removes rows starting from fixed_header_rows.
 * 
 * Clears rows from the table.
 */
GCL_EXPORT void gtk_table_clear(GtkTable *table, gboolean clear_headers);

/**
 * gtk_table_set_fixed_header_rows:
 * @table: A #GtkTable
 * @rows: Number of header rows
 * 
 * Sets the number of rows at the top considered headers.
 */
GCL_EXPORT void gtk_table_set_fixed_header_rows(GtkTable *table, int rows);

/**
 * gtk_table_add_cell:
 * @table: A #GtkTable
 * @row_idx: The index of the row to add the cell to
 * @text: (nullable): The Pango markup text for the cell
 * @colspan: How many columns this cell should span (default 1)
 * @bg_color: (nullable): A hex color string (e.g., "#FFFFFF") for the background
 * 
 * Appends a new text cell to the specified row.
 */
GCL_EXPORT void gtk_table_add_cell(GtkTable *table, int row_idx, const char *text, int colspan, const char *bg_color);

/**
 * gtk_table_add_image_cell:
 * @table: A #GtkTable
 * @row_idx: The index of the row to add the cell to
 * @filepath: The absolute path to the image file to load
 * @colspan: How many columns this cell should span (default 1)
 * @bg_color: (nullable): A hex color string (e.g., "#FFFFFF") for the background
 * 
 * Appends a new image cell to the specified row.
 */
GCL_EXPORT void gtk_table_add_image_cell(GtkTable *table, int row_idx, const char *filepath, int colspan, const char *bg_color);



/**
 * gtk_table_cell_set_raw_text:
 * @table: A #GtkTable
 * @row_idx: The 0-based index of the row
 * @col_idx: The 0-based index of the column
 * @raw_text: (nullable): The raw formula/text
 * 
 * Sets the raw text (formula) of a specific cell.
 */
GCL_EXPORT void gtk_table_cell_set_raw_text(GtkTable *table, int row_idx, int col_idx, const char *raw_text);

/**
 * gtk_table_cell_set_text:
 * @table: A #GtkTable
 * @row_idx: The 0-based index of the row
 * @col_idx: The 0-based index of the column
 * @text: (nullable): The Pango markup text
 * 
 * Sets the display text (Pango markup) of a specific cell.
 */
GCL_EXPORT void gtk_table_cell_set_text(GtkTable *table, int row_idx, int col_idx, const char *text);

/**
 * gtk_table_cell_set_image:
 * @table: A #GtkTable
 * @row_idx: The 0-based index of the row
 * @col_idx: The 0-based index of the column
 * @filepath: The absolute path to the image file to load
 * 
 * Sets the image of a specific cell.
 */
GCL_EXPORT void gtk_table_cell_set_image(GtkTable *table, int row_idx, int col_idx, const char *filepath);

G_END_DECLS

#endif /* GTK_TABLE_H */
