# 🤖 Leveraging Gtk4Tcl_Stubs.tcl for AI-Assisted Development

When developing applications with niche, proprietary, or custom framework layers like **Gtk4Tcl**, standard AI code models (such as Google Gemini, Claude, or GPT) often struggle with **hallucinations**. Because standard models lack pre-trained knowledge of Gtk4Tcl's dynamic FFI bindings, specific widget syntax, or the relation between the `::gcl` and `::gtk` namespaces, they frequently generate incorrect method signatures or non-existent commands.

The newly created [Gtk4Tcl_Stubs.tcl](file:///home/wjgiddings/Gtk4Tcl/Gtk4Tcl_Stubs.tcl) is designed specifically to solve this problem. Because it is completely logic-free, it is extremely compact and serves as the **perfect context anchor** for AI assistants.

---

## 💡 The Strategy: Feed Stubs to the Context Window

By presenting the API stubs to your AI assistant at the start of a conversation, you establish a **deterministic vocabulary** of valid namespaces, procedures, arguments, and constants.

> [!TIP]
> Since the stubs file contains zero business logic, its entire footprint is only a few kilobytes. This means it fits easily into the context window of modern LLMs (like Google Gemini's large context limit) with virtually zero token-cost overhead, leaving ample room for your prompt and generated code.

> [!IMPORTANT]
> **Embedded AI Directives**: `Gtk4Tcl_Stubs.tcl` contains explicit, embedded AI prompt rules in its header comment. When read by LLMs like Gemini or Claude, these directives automatically guide the model to:
> 1. Include `package require Gtk4Tcl` immediately after the script shebang.
> 2. Format new scripts with a standard, executable tclsh shell-restart boilerplate template.
> 3. Stick strictly to the validated command signatures to eliminate package loading and command name hallucinations.

---

## 🛠️ Usage Scenarios & Workflows

### Scenario 1: VS Code with Google Gemini Code Assist / Github Copilot
In modern IDE chat panels, you can reference files directly to scope the AI's generation.

1. Open your chat panel in VS Code.
2. Reference the stub file in your prompt using the `@` symbol:
   > "Using `@Gtk4Tcl_Stubs.tcl` as your reference library, write a Gtk4Tcl application that builds a three-tabbed notebook. The first tab should have a scrollable list view, and the second should contain a box layout with three buttons."
3. The AI will inspect the stubs file, locate `::gcl::notebook` or `::gtk::notebook`, see the correct constructors, and generate syntactically perfect code.

---

### Scenario 2: Web Interface (Gemini Advanced, ChatGPT, Claude)
If you are using a web-based AI assistant interface:

1. **Upload the file directly** using the attachment button (📎) and select [Gtk4Tcl_Stubs.tcl](file:///home/wjgiddings/Gtk4Tcl/Gtk4Tcl_Stubs.tcl).
2. **Include this seeding instruction:**
   ```text
   Attached is the complete API Stub file for the Gtk4Tcl library. It defines the exact namespaces, procedure footprints, and constants.
   
   Rules:
   - Adhere strictly to the command signatures, namespaces (::gcl, ::gtk, ::gcl::const, ::gtk_ffi), and constants defined in this file.
   - Do NOT invent procedures, subcommands, or option names that are not defined or supported by these footprints.
   ```
3. Proceed with your standard prompts (e.g. *"Generate a custom drawing canvas widget using these stubs"*).

---

### Scenario 3: Cursor or Copilot Workspace Rules
If you are using Cursor or IDEs that support persistent workspace rules, you can hardcode the stub file into the AI's system prompt so it is referenced automatically for every single query in the project.

Create a file named `.cursorrules` or `.github/copilot-instructions.md` in your project root and add the following lines:

```markdown
You are an expert developer working in a Tcl + GTK4 workspace.
Always refer to the API footprints in `Gtk4Tcl_Stubs.tcl` to validate all `::gcl::`, `::gtk::`, `::gcl::math::`, and `::gtk_ffi::` calls.
Do not hallucinate subcommands or arguments.
```

---

## 📝 Example Prompts for Flawless Generation

Here are a few templates you can copy and use directly with Gemini to generate flawless Gtk4Tcl code:

### 1. Generating a Custom Widget UI
> "Based on the API footprints in `@Gtk4Tcl_Stubs.tcl`, generate a clean Tcl procedure that sets up a theme selection dialog. It should use `::gtk::window`, `::gtk::listBox`, and a scrollable window. Apply CSS rules dynamically using the `::gtk::theme` and `::gtk::apply_css` stubs."

### 2. Setting Up an OpenGL Rendering Frame
> "Use `@Gtk4Tcl_Stubs.tcl` to build a complete Tcl script that initializes a 3D rendering canvas. Locate the `glArea` constructor and set up standard callback bindings for render events. Use constants from the `::gcl::const` namespace (e.g., `COLOR_BUFFER_BIT`, `DEPTH_TEST`) and 3D transformation helpers under `::gcl::math::` to render a scaling cube."

### 3. VTE Terminal Panel Integration
> "I want to add an embedded shell emulator tab to my application. Look at the stubs under `::gcl` for `terminal` and `terminal_cmd`. Show me how to instantiate a terminal widget, configure its fonts, and execute `terminal_spawn` via the FFI layer."

---

> [!WARNING]
> While the stub file guarantees the **syntactical presence** and **argument boundaries** of the procedures, it does not contain the documentation descriptions of what each option does. For deep behavioral questions (e.g., *"What does option `-xalign` do?"*), combine references to both [Gtk4Tcl_Stubs.tcl](file:///home/wjgiddings/Gtk4Tcl/Gtk4Tcl_Stubs.tcl) and your active source files or docs.
