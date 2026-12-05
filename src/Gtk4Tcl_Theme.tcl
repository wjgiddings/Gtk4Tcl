# Gtk4Tcl - A modern GTK4 bridge for Tcl.
# Copyright (C) 2026 by William Giddings <gtk4tcl@gmail.com>
#
# Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

# Gtk4Tcl_Theme.tcl - High-level CSS Theme Generation
namespace eval gcl::theme {
    
    variable tokens [dict create]
    variable custom_styles {
.action-button {
    border-radius: 4px;
}
.action-button-main {
}
.action-button-dropdown {
    border: none;
    background: transparent;
    padding: 0 4px;
    min-width: 16px;
}
}
    variable active_palette "default"

    ## @brief Sets a theme token (variable) for use in CSS generation.
    # @param name The token name (e.g., primary_color).
    # @param value The CSS value.
    proc set_token {name value} {
        variable tokens
        dict set tokens $name $value
    }

    ## @brief Defines a full color palette.
    # @param name Palette name.
    # @param colors Dictionary of tokens and values.
    proc set_palette {name colors} {
        variable tokens
        variable active_palette
        set active_palette $name
        dict for {k v} $colors {
            set_token $k $v
        }
    }

    ## @brief Adds a raw CSS rule block.
    # @param selector CSS selector.
    # @param rules CSS rule block (string).
    proc add_style {selector rules} {
        variable custom_styles
        append custom_styles "$selector { $rules }\n"
    }

    ## @brief Adds raw CSS data directly to the generated output.
    proc add_raw_style {css} {
        variable custom_styles
        append custom_styles "$css\n"
    }

    ## @brief Generates the final CSS string by substituting tokens.
    # @return CSS string.
    proc generate_css {} {
        variable tokens
        variable custom_styles
        set css $custom_styles
        dict for {token val} $tokens {
            set css [string map [list "@$token" $val] $css]
        }
        return $css
    }

    ## @brief Injects the generated CSS into the application's global provider.
    proc apply {} {
        set css [generate_css]
        gcl::apply_global_css $css
    }

    ## @brief Clears all custom styles and tokens.
    proc reset {} {
        variable tokens [dict create]
        variable custom_styles ""
    }

    # --- Pre-baked Palettes ---
    
    proc use_dark_palette {} {
        set_palette "dark-premium" {
            bg_primary    "#1e1e1e"
            bg_secondary  "#2c2c2c"
            fg_primary    "#ffffff"
            fg_secondary  "#b0b0b0"
            accent        "#0078d4"
            border        "#3d3d3d"
            success       "#4caf50"
            warning       "#ff9800"
            danger        "#f44336"
        }
    }

    proc use_light_palette {} {
        set_palette "light-clean" {
            bg_primary    "#ffffff"
            bg_secondary  "#f5f5f5"
            fg_primary    "#202020"
            fg_secondary  "#606060"
            accent        "#0078d4"
            border        "#e0e0e0"
            success       "#2e7d32"
            warning       "#ed6c02"
            danger        "#d32f2f"
        }
    }
}
