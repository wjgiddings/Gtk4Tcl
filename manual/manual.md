# Gtk4Tcl: Project Maintenance & Developer Manual

---

## Introduction: The Philosophy of Weightless Engineering

**Date:** May 10, 2026

Welcome to the internal engineering manual for Gtk4Tcl. This project represents a shift toward **"Weightless Engineering"**—an architectural approach that prioritizes dynamic adaptability over static bloat.

### The Problem: Binding Bloat
Traditional C-to-Tcl wrappers require a static C function for every single toolkit feature. This creates a massive maintenance burden and leads to "API Lag" when the underlying toolkit (GTK) updates.

### The Solution: Dynamic Discovery
Gtk4Tcl utilizes a Foreign Function Interface (FFI) built on `libffi`. We do not link to GTK functions at compile-time; instead, we resolve them at runtime. This allows the Tcl layer to stay lightweight while providing near-instant access to the full breadth of the GTK4 API.

---

## Core Principles

*   **Late Binding:** Symbols are loaded via `dlopen` and resolved via `dlsym` only when needed.
*   **Metadata Sovereignty:** The behavior of widgets is defined in declarative maps ([src/Gtk4Tcl_Config.tcl](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Config.tcl)), not hard-coded logic.
*   **Strict Property-Checking Requirement:** To ensure that styles are never lost in future code generations, every configuration must be rigidly validated against the metadata registry before reaching the FFI layer.
*   **Google Antigravity:** We use AI-assisted development cycles that are strictly decoupled from the core logic to prevent context degradation and "hallucination loops."

> [!IMPORTANT]
> **Lead Developer Note:** This manual is your primary tool for onboarding. Section 1 (Topology) and Section 4 (Virtualization) are mandatory reading for any developer touching the core engine.

---

## Section 1: Project Topology & Module Relationships

**Date:** May 10, 2026

The Gtk4Tcl project is architecturally bifurcated into two distinct layers: The C-FFI Bridge and the Tcl Abstraction Layer.

### 1.1 The FFI Bridge Tier (`tcl_gtk_ffi.c`)
This is the "Hardware Interface" of the project. It handles the unsafe operations of pointer manipulation and dynamic symbol resolution.
*   **Symbol Persistence (`GtkFfi_InitHandles`):** Uses `dlopen` to load `libgtk-4.so.1`, `libgobject-2.0.so.0`, and `libgio-2.0.so.0`. Handles are cached globally to ensure performance.
*   **The Dispatcher (`GtkFfi_CallObjCmd`):** The primary engine. It maps Tcl data types to `ffi_type` equivalents (`FFI_TYPE_SINT32`, `FFI_TYPE_POINTER`, etc.) and invokes the C function via `ffi_call`.
*   **The Signal Marshaller (`TclSignalMarshal`):** A generic callback closure. It intercepts GTK signals, converts C-style `GValue` arrays into Tcl lists, and performs `%`-substitution for script evaluation.

### 1.2 The Metadata Registry (`src/Gtk4Tcl_Config.tcl`)
The project's "Source of Truth." It contains no logic, only declarative data:
*   `variable options`: Dictionaries mapping Tcl flags (e.g. `-text`) to GObject properties (`label`) and types.
*   `variable commands`: Lists of valid subcommands for each widget type.
*   `variable policy_map`: Translates Tcl keywords like `always` or `automatic` into the integer enums required by GTK.

### 1.3 The Logic Engine (`src/Gtk4Tcl_Core.tcl`)
The "Brains" of the system.
*   **Property Verification:** This module strictly enforces the **Property-Checking Requirement**. Every `configure` call triggers a loop that checks the options metadata. If a property is missing, the call is blocked. This guarantees that styles (like CSS classes or custom fonts) are never silently dropped or "smeared" into the C-stack.
*   **State Management:** Manages `ptr_to_cmd` (mapping C addresses to Tcl procs) and the 20ms heartbeat loop.

### 1.4 Initialization Order (`Gtk4Tcl.tcl`)
Modules must be sourced in this specific order to resolve dependencies:
1.  [src/Gtk4Tcl_Data.tcl](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Data.tcl) (Assets/Markup)
2.  [src/Gtk4Tcl_Config.tcl](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Config.tcl) (Metadata Maps)
3.  [src/Gtk4Tcl_Core.tcl](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Core.tcl) (Verification Engine)
4.  [src/Gtk4Tcl_Widgets.tcl](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_Widgets.tcl) (Constructors)
5.  [src/Gtk4Tcl_List.tcl](file:///home/wjgiddings/Gtk4Tcl/src/Gtk4Tcl_List.tcl) (Virtualization)
