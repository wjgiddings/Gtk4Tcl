# Documentation Audit & Gap Analysis

An exhaustive audit of the Gtk4Tcl framework documentation, comparing source code declarations, active command registries, and external reference guides to identify discrepancies, omissions, and alignment anomalies.

---

## 1. Global Commands Registry Audit

A comparison of registered commands in `src/Gtk4Tcl_Core.tcl` (`gcl::commands` list) against descriptions in the metadata configuration module `src/Gtk4Tcl_Config.tcl` (`gcl::descriptions` array):

| Command | Registered in Code | Documented in Metadata | Status / Corrective Action |
| :--- | :---: | :---: | :--- |
| `gcl::init` | Yes | Yes | **100% Aligned** |
| `gcl::mainLoop` | Yes | Yes | **100% Aligned** |
| `gcl::widgets` | Yes | Yes | **100% Aligned** |
| `gcl::commands` | Yes | Yes | **100% Aligned** |
| `gcl::update` | Yes | Yes | **100% Aligned** |
| `gcl::signalEmit` | Yes | Yes | **100% Aligned** |
| `gcl::monitors` | Yes | Yes | **100% Aligned** |
| `gcl::version` | Yes | Yes | **100% Aligned** |
| `gcl::clipboard` | Yes | Yes | **100% Aligned** (Added in Phase 19) |
| `gcl::selection` | Yes | Yes | **100% Aligned** (Added in Phase 19) |
| `gcl::dialog` | Yes | Yes | **100% Aligned** (Rectified in Phase 19) |
| `gcl::assets` | Yes | Yes | **100% Aligned** (Rectified in Phase 19) |
| `gcl::css` | Yes | Yes | **100% Aligned** (Rectified in Phase 19) |

> [!NOTE]
> All user-facing global command entries are now 100% matched, fully documented, and dynamically introspectable.

---

## 2. Low-Level Helper & Memory Utilities

Gtk4Tcl exports several low-level C memory utilities under the `gcl::` namespace. These are used primarily for FFI buffer operations (e.g., inside OpenGL matrix calculations or custom signal connection structures). 

The audit of these helper utilities is summarized below:

| Utility | Purpose | Included in User Docs | Rationale |
| :--- | :--- | :---: | :--- |
| `gcl::malloc` | Native byte buffer allocation | No | Excluded from primary user docs; marked as an advanced internal FFI memory utility. |
| `gcl::free` | Native memory deallocation | No | Excluded from primary user docs; marked as an advanced internal FFI memory utility. |
| `gcl::peek` | Reads values at native addresses | No | Excluded from primary user docs; marked as an advanced internal FFI memory utility. |
| `gcl::poke` | Writes values to native addresses | No | Excluded from primary user docs; marked as an advanced internal FFI memory utility. |
| `gcl::cast` | Safe FFI pointer type conversions | No | Excluded from primary user docs; marked as an advanced internal FFI memory utility. |
| `gcl::floatArray` | Compiles a float buffer for C FFI | No | Excluded from primary user docs; marked as an advanced internal FFI memory utility. |

> [!TIP]
> Keeping these low-level FFI memory managers separate from standard high-level GUI commands prevents visual clutter in primary reference manuals. They are instead documented within deep-dive integration guides (like `docs/ffi_report.md`).

---

## 3. Widget & Property Option Audit

Universal subcommands (e.g. `add`, `child`, `cget`, `configure`, `show`, `destroy`, `pointer`, `type`, `class`) are verified against GObject widget constructors. 

*   **Universal Methods**: 100% of standard commands supported by widget instances are listed and explained inside `universal,*` documentation strings.
*   **Common Configuration Options**: Basic options available across all widget primitives (`-data`, `-accessibleLabel`, `-accessibleDescription`, `-opacity`) are fully registered under `common,-<option>` and accounted for in the linter's dictionary.
*   **Specific Widget Classes**: Each unique Gtk widget subclass is listed in the `options(<widget>)` catalog inside `src/Gtk4Tcl_Config.tcl`. This powers the `gcl::lint` command-line verify tool, preventing developers from passing incorrect options to C wrappers.

---

## 4. Documentation Infrastructure & Searchability

*   **Anchor Mapping**: The recent structural update added element-level `id` properties to command entries in the HTML template engine. This ensures the search bar and command hyperlinks scroll exactly to the requested row.
*   **Demos Alignment**: The demonstrations suite maps to documented behaviors. The recent addition of `clipboard_demo.tcl` validates the synchronous standard clipboard and asynchronous primary selection monitors.
*   **SEO & Structure Compliance**: All compiled HTML pages conform to high-fidelity SEO constraints, semantic tags (`<header>`, `<main>`, `<aside>`), and carry single-instance `<h1>` headings.
