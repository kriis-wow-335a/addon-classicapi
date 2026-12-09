## Reporting Issues and Requesting Features
1. **Check the issue tracker:** Please search our [existing issues](https://gitlab.com/tsoukie-3.3.5/classicapi/-/work_items?state=all) first - there is a good chance someone has already reported the same problem.
2. **Contribute to existing issues:** If you find a match, please add a comment with any extra information you have. The more context you provide, the faster we can understand and fix the problem.
3. **Open a new ticket:** If you cannot find a similar issue, feel free to [open a new one](https://gitlab.com/tsoukie-3.3.5/classicapi/-/work_items/new?type=Issue). Please be as descriptive as possible to help us reproduce and resolve the issue quickly.

---

## Code Standards

To maintain the project's architectural integrity and long-term maintainability, please ensure all code contributions adhere to the following guidelines. These standards are essential for keeping our codebase consistent and performant. It will also help us review and merge your work as quickly as possible. While we appreciate all efforts, merge requests that don't align with these architectural standards may be declined to maintain project stability.

If you're unsure about code implementation, consider opening an issue instead. Thoroughly documenting how a system or function should behave is often *way* more valuable than code submission, as it provides the essential logic needed for implementation.

---

## 1. Naming Conventions

### **Identifier Casing**
* **PascalCase** for common variables, modules, functions and tables (e.g., `EventHandler`, `ObjectMap`, `WidgetAPI`).
* **PascalCase** for localized aliases of global functions or library members (e.g., `local Pairs = pairs`, `local CreateFrame = CreateFrame`).
* **PascalCase** for most local functions and internal logic (e.g., `function Dispatcher(...)`).
* **SCREAMING_SNAKE_CASE** can be used for identifiers exposed globally, cross-file exports (private namespace), and file-level constants (e.g., `DEBUG_ENABLED = true`, `local MAX_RETRIES = 5`)

### **Naming Clarity & Context**
* **Prioritize Descriptive Naming:** Avoid abbreviations to ensure the codebase remains readable and maintainable. Use full, descriptive names for variables, functions, and files (e.g., use UnitToken instead of UT). This reduces cognitive load and prevents naming collisions.

### **Namespace & Scoping**
* **Private Namespace:** Use `local _, Private = ...` at the top of a file only when sharing state or helpers across add-on files via `Private`. Do not include it in self-contained files that do not reference `Private`.
* **Internal Storage:** When storing data on WoW UI objects (Frames, Textures), prefix the key with an underscore (e.g., `Self._Atlas` or `Self._Forbidden`) to prevent collisions with other addons or the game engine.

---

## 2. Code Style & Formatting

### **Whitespace and Indentation**
* **Indentation:** Use **Tabs** for indentation, not spaces.
* **Parentheses Spacing:** Use "Loose" spacing inside parentheses for `if` statements only:
    * **Correct:** `if ( Objects ) then`
    * **Incorrect:** `if(Objects)then`

### **Semicolons**
* **New Files:** When writing a new file, avoid using semicolons.
* **Existing Files:** When modifying code in an existing file, try to be consistent with the surrounding code, but err on the side of no semicolons.

### **Optimization & Performance**
* **Localize Globals:** Always attempt to localize Lua globals and C-API functions at the top of the file (e.g., `local Type = type`).
* **Static Upvalues:** Ensure frequently used constants, library references, variables or table lookups are defined as local upvalues outside a function/loop scope if possible to bypass repeated table indexing.
* **Implement Lazy Loading**: Defer the initialization of heavy or complex sub-objects until they are explicitly needed.
* **Minimize Memory Churn**: Reduce memory overhead by avoiding excessive table/string creation and concatenations in high-frequency paths.

---

## 3. Engineering Patterns

### **Widget Inheritance**
* When adding new widget methods, identify the correct parent in the [WoW Widget Hierarchy](https://warcraft.wiki.gg/wiki/Widget_API) (e.g., `ScriptRegion` vs `Frame`) to ensure all child objects inherit the functionality automatically.
* Use `PostHook` or `PreHook` patterns if needed, rather than directly overwriting native methods to maintain compatibility with other addons.

### **Event Handling**
* Event emulation should flow through the centralized `EventHandler` system. Instead of creating custom frames and calling `SetScript("OnEvent")` for modules or files, use `Private.Frame` in combination with `WidgetAPI` frame methods (`RegisterEventCallback`, `UnregisterEventCallback`, `RegisterUnitEventCallback`, `UnregisterUnitEventCallback`) rather than duplicating frame creation.
* **Shared Private Utilities:** Leverage shared core objects and utilities initialized in `Util/ClassicAPI.lua` (such as `Private.Frame`, `Private.TEXTURE_PATH`, `Private.Tooltip`, and dummy helpers like `Private.Void`, `Private.True`, `Private.False`, `Private.Zero`) rather than re-creating them per file.

---

## 4. Documentation
* **Header Blocks:** If needed, start complex files with a comment block explaining the utility, and usage examples.
* **Inline Comments:** Use comments to explain *why* a workaround exists, especially for version-specific limitations.

---

## 5. Compatibility & Requirements
* **Client Compatibility:** All code must be compatible with the standard **3.3.5 (Wrath of the Lich King)** client/API.
* **Graceful Fallbacks:** If a modern API is being emulated, ensure it fails gracefully or provides a meaningful placeholder for the older engine.
* **API Safety:** Avoid directly overriding existing functions when possible. If an override is necessary, refactor the implementation to use a Hook pattern to avoid and prevent engine taint and errors.

---

## Contribution Licensing and Terms

1. **GPL-3.0 Compatibility:** By submitting code, you agree that your contributions will be distributed under the same **GNU General Public License v3.0 (GPL-3.0)** that governs the rest of the project.
2. **Your Work:** You confirm that you have the right to share your code with the project. 
3. **Blizzard & Third-Party Code:** If you include adapted Blizzard `FrameXML` or third-party snippets, just make sure they follow Blizzard's standard UI Add-On Development Policy (free, open, and non-commercial).
4. **Staying Open Source:** Once your contribution is merged, it becomes a permanent part of ClassicAPI and will remain free and open source under GPL-3.0. 

In short: you keep credit for your work, and you agree to let everyone use and improve it freely alongside the rest of the project.

---

## Getting Started & Contributing
1. **GitLab Account:** Make sure you have a registered [GitLab account](https://gitlab.com).
2. **Fork the Repository:** Fork the main repository to your own GitLab namespace so you have your own editable copy. For a detailed guide on how this works, see GitLab's [Forking Workflow documentation](https://docs.gitlab.com/user/project/repository/forking_workflow/).
3. **Create a Dedicated Branch:** Always create a new branch for your feature or bug fix (avoid making changes directly on `main`).
   * **Web IDE (Browser):** Open your fork in GitLab, press the `.` key (or click the **Web IDE** button), and create a new branch from the branch selection menu before making any changes.
   * **Local Clone (Command Line):** Clone your fork locally and check out a new branch:
     ```bash
     git clone https://gitlab.com/your-username/classicapi.git
     cd classicapi
     git checkout -b your-feature-name
     ```

---

## Submitting Changes & Merge Requests
1. **Commit Changes:** Ensure your commits are clean, descriptive, and follow our code standards above.
2. **Push to Your Fork:** If working locally, push your branch back to your remote repository:
   ```bash
   git push origin your-feature-name
   ```
3. **Open a Merge Request:** Navigate to the [main repository](https://gitlab.com/tsoukie-3.3.5/classicapi), and GitLab will prompt you to open a Merge Request from your recently pushed branch.
4. **Reference Issues:** Link any related issues in your Merge Request description (e.g., `Closes #123`) to help us track context.