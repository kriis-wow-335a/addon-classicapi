# AGENTS.md - ClassicAPI Development Guidelines

## Project Context
* **Target Environment:** World of Warcraft 3.3.5a (Wrath of the Lich King) client.
* **Core Mission:** Backporting modern Retail and Classic WoW UI APIs, widgets, and systems into a 3.3.5a-compatible Lua execution environment.
* **Language:** Lua 5.1 (standard WoW execution environment).
* **Repository:** [GitLab (`tsoukie-3.3.5/classicapi`)](https://gitlab.com/tsoukie-3.3.5/classicapi)

---

## Repository Structure & File Paths
Understanding where files live is critical for maintaining architectural consistency across the backport layers:

```text
!!!ClassicAPI/
├── !!!ClassicAPI.toc               # Main addon TOC file defining file load order.
├── Util/                           # Central core files location.
│   ├── ClassicAPI.lua              # Primarily used to initialize default functions or systems used within the Private scope.
│   ├── C_Timer.lua                 # Optimized timer system to emulate modern C_Timer, implemented on the older client using the animation system.
│   ├── EventHandler.lua            # System to callback registered emulated modern events, can also handle different types of callbacks.
│   ├── Compatibility.lua           # Handles compatibility workarounds for various addons.
│   ├── WidgetAPI.lua               # A system to automatically add or modify methods/functions on an object with inheritance, all children receive the methods of the parent. This is used to modify or add the modern WidgetAPI.
│   ├── HealPrediction.lua          # Emulation for modern UNIT_HEAL_PREDICTION event, relying on our EventHandler.lua system. It lazy loads a reference to LibHealComm-3.0 library, an addon that needs this event must emebed/load the library for it to return valid healing information.
│   ├── API.lua                     # Misc API functions that don't fit within a certain file/category.
│   └── ...
├── Templates/                      # XML Templates and related helpers.
│   ├── Load.xml                    # Main file defining template load order.
│   ├── InterfaceOptions.lua        # Helps adjust the older interface options window size to provide support for modern addons.
│   ├── UIPanelTemplates.lua        # General template functions backported from modern/classic client versions.
│   ├── UIPanelTemplates.xml        # General template XML backported from modern/classic client versions.
│   ├── C_UIDropDownMenu.lua        # Custom C_UIDropDownMenu implementation to avoid taint issues with Blizzard's UIDropDownMenu.
│   ├── C_UIDropDownMenu.xml        # Custom C_UIDropDownMenu XML definitions.
│   ├── C_EasyMenu.lua              # Custom C_EasyMenu implementation to avoid taint issues with Blizzard's EasyMenu.
│   ├── Backdrop.lua                # Stores default backdrop definitions and BackdropTemplateMixin (relies on Util/NineSliceUtil.lua).
│   ├── Backdrop.xml                # Backport of BackdropTemplate from modern client versions.
│   ├── ActionBarFrame.xml          # Backported templates specifically for ActionBarFrame.xml in modern clients.
│   └── XML_Helper.lua              # XML helper functions.
└── Texture/                        # Textures backported directly from modern versions of the game. Keep it minimal, only for mandatory/globally used, since it will cause our project to grow too large in size.
```

---

## Code Standards & Formatting Rules

### **1. Naming Conventions & Clarity**
* **Identifier Casing:**
    * **PascalCase** for common variables, modules, functions, tables, and localized aliases (e.g., `EventHandler`, `ObjectMap`, `WidgetAPI`, `local Pairs = pairs`, `local CreateFrame = CreateFrame`).
    * **SCREAMING_SNAKE_CASE** for identifiers exposed globally, cross-file exports, and file-level constants (e.g., `DEBUG_ENABLED = true`, `local MAX_RETRIES = 5`).
* **Naming Clarity & Context:** Prioritize descriptive naming and avoid cryptic abbreviations to ensure readability and maintainability. Use full, descriptive names for variables, functions, and files (e.g., use `UnitToken` instead of `UT`) to reduce cognitive load and prevent naming collisions.

### **2. Whitespace, Indentation & Semicolons**
* **Indentation:** Use **Tabs**, never spaces.
* **Conditional Spacing ("Loose" Parentheses):** Use spaces inside parentheses for conditionals and table lookups:
    * *Correct:* `if ( Objects ) then`
    * *Incorrect:* `if(Objects)then`
* **Semicolons:** Avoid using semicolons in new files. When modifying existing files, be consistent with surrounding code, but err on the side of no semicolons.

### **3. Scoping & Namespaces**
* **Private Namespace:** Use the `local _, Private = ...` pattern at the top of files to share data safely across the add-on namespace without polluting the global environment.
* **Internal Storage:** Prefix internal data stored on WoW UI objects with an underscore (e.g., `Self._Atlas`, `Self._Forbidden`) to prevent collisions with other add-ons or the game engine.

---

## Optimization & Performance Guardrails
* **Lean Execution:** Always prioritize lean, memory-efficient, and performant options available. Write code with execution speed and low memory allocation in mind.
* **Localize Globals:** Always localize Lua globals and C-API functions at the top of files (e.g., `local Type = type`).
* **Static Upvalues:** Define frequently used constants, library references, and table lookups as local upvalues outside function/loop scopes to avoid repeated table indexing overhead.
* **Implement Lazy Loading:** Defer the initialization of heavy or complex sub-objects until they are explicitly needed.
* **Minimize Memory Churn:** Minimize allocations in high-frequency paths (avoid excessive table/string creation or concatenations inside `OnUpdate` loops or high-frequency event handlers).

---

## Architecture & Engineering Patterns
* **Widget Inheritance:** When adding new widget methods, hook into the correct parent in the [WoW Widget Hierarchy](https://warcraft.wiki.gg/wiki/Widget_API) (e.g., `ScriptRegion` vs `Frame`) so children inherit methods automatically.
* **API Safety & Hooks:** Avoid directly overriding native functions where possible. When modifying widgets, use `PreHook` or `PostHook` patterns to prevent engine taint and runtime errors.
* **Event Handling:** All emulated events must flow through the centralized `EventHandler` system.

---

## Documentation & Compatibility
* **Header & Inline Comments:** Start complex files with a comment block explaining utility and usage examples. Use inline comments to explain *why* a workaround exists, especially for version-specific limitations.
* **Client Compatibility:** All code must remain compatible with the standard **3.3.5 (Wrath of the Lich King)** client/API environment.
* **Graceful Fallbacks:** If a modern API is being emulated, ensure it fails gracefully or provides a meaningful placeholder/fallback for the older engine.

---

## Reference Resources & Source Material
When backporting systems or verifying widget templates, cross-reference the native 3.3.5 architecture against modern implementations using these repositories:
* **3.3.5a Native Interface Files:** [github.com/wowgaming/3.3.5-interface-files](https://github.com/wowgaming/3.3.5-interface-files)
* **3.3.5a Native API Documentation & Widget Wiki:** [warcraft.wiki.gg/wiki/Widget_API?oldid=348056](https://warcraft.wiki.gg/wiki/Widget_API?oldid=348056)
* **Modern Retail FrameXML Files:** [github.com/Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source)
* **Modern Retail API Documentation & Widget Wiki:** [warcraft.wiki.gg/wiki/Widget_API](https://warcraft.wiki.gg/wiki/Widget_API)