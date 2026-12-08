# CropMarksAI 📐🚀

[![Adobe Illustrator](https://img.shields.io/badge/Adobe%20Illustrator-CC%202020%20--%202026%2B-FF9A00?style=for-the-badge&logo=adobeillustrator&logoColor=white)](https://www.adobe.com/products/illustrator.html)
[![Language](https://img.shields.io/badge/Language-C%2B%2B17-00599C?style=for-the-badge&logo=c%2B%2B&logoColor=white)](https://isocpp.org/)
[![Platform](https://img.shields.io/badge/Platform-Windows%20x64%20%7C%20macOS%20Universal-blue?style=for-the-badge)](https://github.com/SaidAuita/CropMarksAI/releases)
[![Version](https://img.shields.io/badge/Version-v1.44-success?style=for-the-badge)](https://github.com/SaidAuita/CropMarksAI/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)](LICENSE)

> **High-performance native C++ prepress plugin (`.aip`) for Adobe Illustrator (CC 2020 – 2026+, Windows x64 & macOS Universal).**  
> Generates precision vector crop marks, fold marks, bleed offsets, Anosov registration crosshairs, ISO & 100% solid color bars with spot/Pantone scanning, and Cyrillic-transliterated document info banners in sub-millisecond time (<1 ms) directly in Illustrator process memory.

<p align="center">
  <img src="images/CropMarksAI_01.png" alt="CropMarksAI Main Panel and Perimeter Marks" width="900">
</p>

---

[English](#english) • [Русский](#-русский)

---

<a name="english"></a>
## English

> [!TIP]
> ### 📥 Download Latest Release (v1.44)
> - **Windows x64:** **[CropMarksAI_Plugin_v1.44.zip](https://github.com/SaidAuita/CropMarksAI/releases/download/v1.44/CropMarksAI_Plugin_v1.44.zip)** *(with `Install_Plugin.bat`)*
> - **macOS Universal (Intel + Apple Silicon):** **[CropMarksAI_Plugin_v1.44_macOS.zip](https://github.com/SaidAuita/CropMarksAI/releases/download/v1.44/CropMarksAI_Plugin_v1.44_macOS.zip)** *(with `Install_Plugin_Mac.command`)*
> - Full release notes & assets: **[Release v1.44](https://github.com/SaidAuita/CropMarksAI/releases/tag/v1.44)**

### ✅ Tested Environments
| Operating System | Architecture | Adobe Illustrator | Status |
|---|---|---|---|
| **Windows 10 / 11** | `x64` | CC 2020 – 2026 (verified on AI 2024, AI 2026) | ✅ Verified |
| **macOS 15.8.1 Sequoia** | Intel `x86_64` | Adobe Illustrator 2026 (`v30.8.2`) | ✅ Verified |
| **macOS 10.15.8 Catalina** | Intel `x86_64` | Adobe Illustrator 2021 (`v25.4.1`) | ✅ Verified |
| **macOS 11+ (Big Sur – Sequoia)** | Apple Silicon `arm64` | Adobe Illustrator CC 2021 – 2026+ | ✅ Universal slice included |

### ✨ What's New in v1.44
- **Native macOS Universal Plugin (`.aip` — `x86_64` 10.15+ & `arm64` 11.0+)**:
  - Full native Cocoa/AppKit 3-tab dockable panel (`Marks`, `Pantones`, `Settings`) with exact sRGB color matching across all 4 Illustrator UI themes (`Dark`, `Medium Dark`, `Medium Light`, `Light`), plus modal `Settings & Hotkeys` dialog.
  - Layout-independent local keyboard monitor (works in both EN and RU keyboard layouts, supports 2-digit `Grid Clone`, `Auto Impose`, `Full Fill`, `Auto Impose NoRotate`, and never hijacks `Cmd`).
  - Official Illustrator PiPL + `.rsrc` bundle layout with two-click `Install_Plugin_Mac.command` (clears Gatekeeper quarantine & applies ad-hoc `codesign`).
- **Imposition & Legacy AI 2020–2024 Fixes (Windows & macOS)**:
  - `AutoImposeAndMarks` and `FullFillImposeAndMarks` now pass the explicit list of placed items directly to `CreateCropMarks`, ensuring marks are always generated for the entire sheet imposition even in older Illustrator versions (AI 2021) where `GetSelectedArt()` selection cache lags behind duplicated items.
  - Fixed `AIUnicodeStringSuite` vtable bridge version check (`1009` → `v9` on AI 2021–2025) so Pantone/spot names and `Document Info` render cleanly across all versions.

### ✨ What's New in v1.43
- **Dedicated No-Rotate Auto Impose Hotkey (`Auto Impose NoRotate`, default `Alt + F7`, customizable)**:
  - Runs Auto Impose + Crop Marks (with safe margin, grouping & artboard centering) strictly preserving the object's original orientation (`autoRotate = false`), without needing to toggle the auto-rotate checkbox used by `Alt + F5`.

  <p align="center">
    <img src="images/CropMarksAI_08.png" alt="CropMarksAI Auto Impose NoRotate (Alt+F7)" width="760"><br/>
    <em>Auto Impose NoRotate (Alt+F7): lays out horizontal or vertical cards strictly without rotation, adds crop marks, groups &amp; centers on artboard</em>
  </p>

### ✨ What's New in v1.42
- **Full Fill Mixed Guillotine Imposition + Crop Marks (`Alt + F6`, customizable)**:
  - Evaluates uniform grids (`0°` / `90°`) and all 2-zone guillotine splits (vertical left+right and horizontal top+bottom combining `0° + 90°` orientations) inside the safe margin to maximize pieces per sheet while preserving straight guillotine cuts (e.g. `4 rotated + 2 upright = 6 pcs` instead of `4`).
  - Automatically applies your configured crop marks across both zones, optionally groups everything into `"Full Fill Impose"` centered on the active artboard, and supports single-step `Ctrl+Z` Undo.

  <p align="center">
    <img src="images/CropMarksAI_07.png" alt="CropMarksAI Full Fill Mixed Guillotine Imposition (Alt+F6)" width="760"><br/>
    <em>Full Fill Mixed Guillotine Imposition (Alt+F6): combines 0° + 90° zones with straight guillotine cut, crop marks, grouping &amp; artboard centering</em>
  </p>

### ✨ What's New in v1.41
- **One-Hotkey Auto Impose + Crop Marks (`Alt + F5`, customizable)**:
  - Automatically reads the active artboard size and selected object bounds, subtracts the configurable total safe margin (default `20 mm` from width and height), calculates the maximum integer grid, clones the selection, and immediately applies your configured crop marks.
  - **Auto-rotate 90° for max fit** (enabled by default in `Settings & Hotkeys`): automatically rotates the object 90° if strictly more pieces fit on the sheet (e.g. `5×5 = 25` instead of `3×8 = 24` for `79×54 mm` on `320×470 mm`).
  - **Group all & center on artboard** (enabled by default): groups all clones + marks into `"Auto Impose"` and centers the entire imposition on the active artboard with single-step `Ctrl+Z` Undo.

  <p align="center">
    <img src="images/CropMarksAI_06.png" alt="CropMarksAI Auto Impose + Crop Marks (Alt+F5)" width="760"><br/>
    <em>One-Hotkey Auto Impose + Crop Marks (Alt+F5): auto-rotate 90°, max-fit grid clone, crop marks, group &amp; center on artboard</em>
  </p>

### ✨ What's New in v1.40
- **Fixed Grid Clone for Groups & Complex Artwork**:
  - Added `kTransformChildren | kTransformLinkedMasks | kTransformStrokeGradients | kTransformNotifyPluginGroups` to `TransformArt`, fixing a bug where cloned groups stacked directly on top of the original instead of shifting across the grid.
- **Large Artwork Performance Boost**:
  - Removed per-child debug file logging in `GetObjectBoundsInternal` (eliminating thousands of disk writes on complex groups) and replaced $O(N^2)$ ancestor filtering in `HasSelectedAncestor` with `std::unordered_set` ($O(N)$).

### ✨ What's New in v1.39
- **Instant Grid Cloning Hotkey Mode (`Ctrl+Alt` + 2 digits, customizable)**:
  - Rapidly clone any selected object or group into a tight imposition grid directly on the artboard in <1 ms: hold **`Ctrl + Alt`** (or your custom modifier, e.g. **`Shift`**, configured in `Settings & Hotkeys`) and press two digits (`1–9` on main keyboard or Numpad) — **1st digit = columns** (left-to-right), **2nd digit = rows** (top-to-bottom). Example: **`Ctrl + Alt + 3 + 5`** creates a **3×5** grid.
  - Uses exact `Geometric` / `Visible` bounds (including clipping masks), keeps all created clones selected so you can immediately hit `Shift+F4` to add crop marks, and supports single-step `Ctrl+Z` Undo.

  <p align="center">
    <img src="images/CropMarksAI_05.png" alt="CropMarksAI Grid Clone Mode (Ctrl+Alt + 3 + 5)" width="640"><br/>
    <em>Instant Grid Cloning: hold modifier + 2 digits (cols, rows) — supports both main keyboard & Numpad</em>
  </p>

- **Fixed `Short centered strip` vs `Full side length` Color Bars**:
  - `Short centered strip` now draws exactly one set of color patches centered along the available side length instead of repeating across the full side.
  - `Full side length` continues filling the entire side with customizable repeat gap.

### ✨ What's New in v1.38
- **Full Backward Compatibility (Illustrator CC 2020 – 2025)**:
  - Added a `v8`/`v9` → `v10` vtable bridge for `AIUnicodeStringSuite` so spot/Pantone color names, document filenames, and `Document Info` text render properly in Adobe Illustrator 2020–2025 (fixing empty Pantone lists and empty Document Info frames in AI 2024).
  - Extended `AcquireSuiteAuto` fallback range and added multi-version `ATE::CharFeaturesSuite` (`v103` / `v102` / `v101`) support for 5 pt Registration styling in older Illustrator releases.
  - Added `AIDocumentSuite` version guard for `GetDocumentFileName` on pre-2023 releases.
- **Document Info Side Placement Option**:
  - Added a separate checkbox **"Place info alongside color bars"** under `DOCUMENT INFO` (enabled by default): when color bars are placed on the left side instead of top (e.g., portrait long-side bars), Document Info automatically rotates +90° (bottom-to-top) and aligns 1 mm outside the left color bar. Uncheck to always force top placement.

### ✨ What's New in v1.37
- **Clipping Masks Support in Nested Groups**: Fixed bounding box calculation for clipping masks (`kArtIsClipMask` / `GetGroupClipped` / `IsArtClipping`) — crop marks are now strictly placed along the visible clipping contour even when masks are nested inside regular groups, ignoring clipped-out hidden artwork.
- **Document Info Fix**: Fixed empty text frame creation in the Document Info stamp by passing the exact UTF-16 string length to `ATE::TextRangeSuite::InsertAfter_AsUnicode`.
- **Automatic Spot / Pantone Refresh**: Added `kAIDocumentNewNotifier` / `kAIDocumentOpenedNotifier` tracking and proper `AppContext` binding when switching to the `[ Pantones ]` tab or clicking `Rescan`, ensuring Pantone/spot colors always refresh accurately across documents.

---

### 🖥️ Unified 3-Tab Interface & Settings

<table>
  <tr>
    <td align="center" width="33%">
      <img src="images/CropMarksAI_01.png" width="280" alt="Tab 1: Marks" /><br/>
      <b>[ Marks ]</b><br/>
      <sub>Crop marks, bleed, presets & directions</sub>
    </td>
    <td align="center" width="33%">
      <img src="images/CropMarksAI_02.png" width="280" alt="Tab 2: Pantones" /><br/>
      <b>[ Pantones ]</b><br/>
      <sub>Spot color scanning & smart filter</sub>
    </td>
    <td align="center" width="33%">
      <img src="images/CropMarksAI_03.png" width="280" alt="Tab 3: Settings" /><br/>
      <b>[ Settings ]</b><br/>
      <sub>Anosov crosshairs, color bars & doc info</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="images/CropMarksAI_04.png" alt="CropMarksAI Settings and Hotkeys Dialog" width="460"><br/>
  <em>CropMarksAI Settings & Hotkeys Modal Dialog (<code>⚙</code>)</em>
</p>

---

### ⚡ Key Features

1. **Ultra-Fast Native Performance (< 1 ms)**:
   - Direct geometry calculation and vector path construction inside `Illustrator.exe` address space using native Illustrator SDK suites (`sAIArt`, `sAIPath`, `sAIPathStyle`).
   - Up to 100× faster than traditional ExtendScript / JSX scripts on complex layouts with hundreds of objects.

2. **Unified 3-Tab Palette Architecture**:
   - **`[ Marks ]` Tab**: 12 independent crop directions, geometric settings (Length, Offset, Bleed, Stroke Width) with unit selector (mm, pt, in, px), Target selector (Each object / Entire selection / Artboard), Bounds mode, Grouping mode, Layer selector, Only perimeter mode, white knockout underlay, quick presets, and instant `CREATE CROP MARKS` action.
   - **`[ Pantones ]` Tab**: Process CMYK toggles (C, M, Y, K) and live document spot/Pantone scanning with smart technical ink filtering.
   - **`[ Settings ]` Tab**: Color bar modes & geometry (including customizable repeat gap), Anosov registration marks configuration, prepress document info with Cyrillic transliteration, export/import configuration, and default hotkeys.

3. **Spot / Pantone Scanning & Smart Technical Ink Filter**:
   - **Automatic Swatch Inspection**: Scans all custom and spot inks directly from document swatches via `sAISwatchList` and `sAICustomColor`.
   - **Intelligent Technical Color Filter (`IsTechnicalSpotName`)**: Automatically detects and excludes non-printing and finishing inks (die-cuts, knives, creases, UV varnishes, foils, embossing, white ink underlays, adhesives — e.g. *штамп, вырубка, нож, биг, лак, уф, фольга, клише, белила, клей, die, cut, crease, varnish, foil, white*).
   - **Interactive Selection**: Checklist of all detected spots with live patch swatches, one-click `Rescan`, `All`, `None`, and `Filter` buttons, and `APPLY PANTONES`.

4. **Entire Selection Mode (1 Box) & Inward Packaging Die Cuts**:
   - **Entire Selection (1 Box)**: Single unified bounding box mode for complex die-cut stamps, packaging, and carton layouts composed of hundreds of individual vector paths. Generates clean corner marks strictly around the outer boundary of the entire selection without any unwanted interior marks.
   - **Inward Corner Crop Marks (Anosov Die Model)**: Supports negative lengths (`Length V/H < 0`, e.g. `-6 mm`) with zero offset (`Offset = 0 mm`) to draw corner cuts directed inward into die stamps.

5. **Hierarchical 3-Level Grouping (`Cuts`, `Registration Marks`, `Color Bars`)**:
   - Internal structured nesting within the main `"Crop Marks"` container group: cuts are gathered into a `"Cuts"` subgroup, registration marks into `"Registration Marks"`, and color bars with document info into `"Color Bars"`.
   - Allows users to easily select and move just the color bar or just the registration crosshairs using Illustrator's Group Selection Tool (Direct Selection Tool / White Arrow with plus) without breaking the overall group.

6. **Target Layer Selector & Auto-Creation**:
   - Choose where to place the marks: `[ Current Layer ]`, automatically create a dedicated prepress layer `[ New: Crop Marks ]`, or target any existing document layer from a drop-down list.

7. **Export & Import Settings (JSON)**:
   - Save and restore presets and settings to external JSON files (`Export...` / `Import...` buttons in the Settings tab). Enables seamless backup, team sharing, and effortless migration of user preferences across plugin updates or different machines.

8. **Advanced Color Bars & 100% Primaries Mode**:
   - **100% Primaries Only (`CMYK + Spots, no overprints`)**: Clean 100% solid patches without halftones or binary/tertiary overprints (Red, Green, Blue, 3C gray).
   - **100% Solids Mode (`CMYK + Pantones`)**: Pure 100% solid patches with binary overprints (Red, Green, Blue, 3C grey) and document Pantones.
   - **ISO 12647-2 (Commercial Offset)** & **ISO 12647-7 (Digital Proofing)** standards.
   - **Customizable Repeat Gap (`Gap`, default 0.0 mm)**: Distance between repeated color bar sequences can be freely configured (0 mm for continuous strips or any custom offset).
   - **Safety Boundary**: Starts +3 mm from first crop mark, stops -3 mm before the last crop mark.

9. **Registration Marks (S. Anosov Prepress Model)**:
   - Precision prepress targets with dual concentric rings and crosshairs. Configurable circle diameter, arm length, line width (mm/pt/in/px), separate H/V offsets, and 4 placement schemes (Centers, Corners, Centers+Corners, and All 16 Directions). Includes white knockout underlay (+1.2 pt) and Z-order control.

10. **Prepress Document Info Banner with Cyrillic Transliteration**:
    - Automatically prints document filename, date, and timestamp in 5 pt Registration color positioned 1 mm above the top color bar.
    - **Transliterate Cyrillic to Latin (`[x] Transliterate Cyrillic to Latin`)**: Automatically transliterates Cyrillic document names into clean Latin characters, eliminating RIP, PostScript, and platesetter font encoding glitches.

11. **Only Perimeter Mode & Spatial Auto-Clustering**:
    - **Only Perimeter (No Inner Marks)**: Detects grouped layouts (cards, labels, stickers) and places marks strictly along the outer bounding perimeter, eliminating unwanted internal cuts.
    - **Multi-Artboard Spatial Clustering**: Automatically isolates imposition grids across multiple artboards into dedicated groups without cross-artboard interference. Line deduplication (0.002 pt) and clipping mask detection.

12. **8 Quick Presets & Synchronized Hotkeys**:
    - **8 Fast Preset Slots (`[1]` .. `[8]`)** with custom names. Quick Apply (`Shift + F4` / `F4`) automatically synchronizes active UI parameters, checkboxes, and preset parameters. Fully compatible with Adobe Illustrator CC 2020 through 2027+.

---

### 📦 Installation

#### Automatic Installation (Recommended):
1. Make sure Adobe Illustrator is closed.
2. Run **`Install_Plugin.bat`** as Administrator.
3. The interactive installer will scan your system for all installed Adobe Illustrator versions (`CC 2020` .. `2026+`) and copy `CropMarksAI.aip` into the corresponding `Plug-ins\` directories.
4. Launch Illustrator. Find the panel under **`Window` ➔ `CropMarksAI`** or press **F4**.

#### Manual Installation (Windows):
Copy `CropMarksAI.aip` directly into:
```
C:\Program Files\Adobe\Adobe Illustrator [Version]\Plug-ins\
```

To uninstall on Windows, simply run **`Uninstall_Plugin.bat`** as Administrator.

#### macOS Installation (Universal `x86_64` + `arm64`, macOS 10.15+):
1. Close Adobe Illustrator.
2. Unzip **`CropMarksAI_Plugin_v1.44_macOS.zip`** and double-click **`Install_Plugin_Mac.command`** (enter your administrator password when prompted — it copies `CropMarksAI.aip` into all detected `/Applications/Adobe Illustrator */Plug-ins.localized/` folders, clears Gatekeeper quarantine, and applies ad-hoc code signing).
3. Launch Illustrator and open **`Window` ➔ `CropMarksAI`** (or **`Object` ➔ `Utilities` ➔ `CropMarksAI`**).
4. To uninstall on macOS, run **`Uninstall_Plugin_Mac.command`**.

---

### ⌨️ Default Hotkeys & Preferences

| Shortcut | Action | Description |
|---|---|---|
| **F4** | Toggle Panel | Shows or hides the CropMarksAI dockable palette |
| **Shift + F4** | Quick Apply | Instantly creates crop marks on selection using active preset and prepress options |
| **Enter** *(in field)* | Create / Save | Creates marks from numeric fields; saves preset from name field |
| **Tab** / **Shift+Tab** | Navigate | Moves keyboard focus through input fields and buttons |
| **Ctrl + Z** | Undo | Restores artwork state in a single undo step |

---

### 🛠️ Building from Source

- **Requirements**:
  - Microsoft Visual Studio 2022 (MSVC v143, C++17 toolset)
  - Adobe Illustrator 2026 SDK (or compatible 2020–2025 SDK)
  - Windows 10 / 11 SDK (x64)
- **Compilation**:
  Run `build.bat` from Developer Command Prompt for VS 2022, or run `node build_dev.js` to compile the `.aip` binary and assemble the release package in `Build_DEV/`.

---

### 🛠️ Other Projects

**[Clipboard Paste Native Plugin](https://github.com/SaidAuita/AI-Clipboard-Paste)**
* Ultra-fast in-memory vector duplication for Adobe Illustrator without OS clipboard overhead. Hotkeys F5–F8.

**[AI Dimension](https://github.com/SaidAuita/AI-Dimension)**
* Automatic dimensioning, gap measuring, and technical callout generator for Adobe Illustrator.

**[ID Dimension](https://github.com/SaidAuita/ID-Dimension)**
* Technical dimensioning and drafting annotation tool for Adobe InDesign (includes both CEP panel and ScriptUI palette).

**[ComfyUI Photoshop Plugin (PH-CU-S)](https://github.com/SaidAuita/ComfyUI_PH-CU-S)**
* A powerful Photoshop plugin powered by ComfyUI, providing direct integration with local generative models without any clouds, subscriptions, or recurring fees.

### 💎 QR Code with Custom Shape Logo

<table>
  <tr>
    <td align="center" width="50%">
      <a href="https://ph-cu-s.com/ai-code-pro">
        <img src="images/ai_code_pro.png" width="130" alt="AI Code PRO - Custom Shape Logo QR Code" /><br/>
        <b>AI Code PRO</b>
      </a><br/>
      <sub>Vector Barcodes (18 Standards) & Designer QR Codes for <b>Adobe Illustrator</b></sub><br/><br/>
      <a href="https://ph-cu-s.com/ai-code-pro"><img src="https://img.shields.io/badge/PRO-Illustrator%20Extension-orange.svg" alt="AI Code PRO" /></a>
    </td>
    <td align="center" width="50%">
      <a href="https://ph-cu-s.com/id-code-pro">
        <img src="images/id_code_pro.png" width="130" alt="ID Code PRO - Custom Shape Logo QR Code" /><br/>
        <b>ID Code PRO</b>
      </a><br/>
      <sub>Vector Barcodes (18 Standards) & Designer QR Codes for <b>Adobe InDesign</b></sub><br/><br/>
      <a href="https://ph-cu-s.com/id-code-pro"><img src="https://img.shields.io/badge/PRO-InDesign%20Extension-purple.svg" alt="ID Code PRO" /></a>
    </td>
  </tr>
</table>

---

### 🙏 Acknowledgments

Special thanks to **Sergey Anosov** for his foundational prepress scripting work and inspiration (`MakeCropMarksAI.jsx` and `MakeRegMarksAI.jsx`):
* **Sergey Anosov DTP Scripts:** [sites.google.com/site/dtpscripting](https://sites.google.com/site/dtpscripting)

---

<a name="-русский"></a>
## 🇷🇺 Русский

> [!TIP]
> ### 📥 Скачать последнюю версию плагина (v1.44)
> - **Windows x64:** **[CropMarksAI_Plugin_v1.44.zip](https://github.com/SaidAuita/CropMarksAI/releases/download/v1.44/CropMarksAI_Plugin_v1.44.zip)** *(с автоматическим установщиком `Install_Plugin.bat`)*
> - **macOS Universal (Intel + Apple Silicon):** **[CropMarksAI_Plugin_v1.44_macOS.zip](https://github.com/SaidAuita/CropMarksAI/releases/download/v1.44/CropMarksAI_Plugin_v1.44_macOS.zip)** *(с установщиком `Install_Plugin_Mac.command`)*
> - Страница релиза и список изменений: **[Релиз v1.44](https://github.com/SaidAuita/CropMarksAI/releases/tag/v1.44)**

### ✅ Протестировано на
| Операционная система | Архитектура | Версия Adobe Illustrator | Статус |
|---|---|---|---|
| **Windows 10 / 11** | `x64` | CC 2020 – 2026 (проверено на AI 2024, AI 2026) | ✅ Проверено |
| **macOS 15.8.1 Sequoia** | Intel `x86_64` | Adobe Illustrator 2026 (`v30.8.2`) | ✅ Проверено |
| **macOS 10.15.8 Catalina** | Intel `x86_64` | Adobe Illustrator 2021 (`v25.4.1`) | ✅ Проверено |
| **macOS 11+ (Big Sur – Sequoia)** | Apple Silicon `arm64` | Adobe Illustrator CC 2021 – 2026+ | ✅ Нативный arm64-слайс в Universal Binary |

### ✨ Что нового в v1.44
- **Нативная поддержка macOS (Universal `.aip`: `x86_64` 10.15+ и `arm64` 11.0+)**:
  - Нативная Cocoa/AppKit 3-вкладочная палитра (`Marks`, `Pantones`, `Settings`) с точным sRGB-совпадением фона и текста под все 4 цветовые схемы Illustrator (`Dark`, `Medium Dark`, `Medium Light`, `Light`) и модальный диалог `Settings & Hotkeys`.
  - Локальный перехват горячих клавиш, независимый от раскладки (EN/RU), поддержка 2-цифрового `Grid Clone`, `Auto Impose`, `Full Fill`, `Auto Impose NoRotate` без конфликта с `Cmd`.
  - Установщик `Install_Plugin_Mac.command` в два клика (копирует бандл во все найденные версии Illustrator, снимает карантин Gatekeeper и подписывает ad-hoc `codesign`).
- **Исправления спуска и совместимости с AI 2020–2024 (Windows и macOS)**:
  - `AutoImposeAndMarks` и `FullFillImposeAndMarks` теперь передают список всех разложенных объектов напрямую в `CreateCropMarks` — обрезные метки гарантированно ставятся на весь спуск (исправлен баг в AI 2021, где `GetSelectedArt()` видел только первый объект).
  - Исправлена проверка версии в `AIUnicodeStringSuite` vtable-мосте (`1009` → `v9` в AI 2021–2025) для корректного чтения имён Pantone и `Document Info`.

### ✨ Что нового в v1.43
- **Отдельный хоткей раскладки без поворота (`Auto Impose NoRotate`, по умолчанию `Alt + F7`, настраивается)**:
  - Выполняет авто-спуск + обрезные метки (с безопасной зоной, группировкой и центрированием по листу) строго в исходной ориентации объекта, не затрагивая чекбокс автоповорота для `Alt + F5`.

  <p align="center">
    <img src="images/CropMarksAI_08.png" alt="CropMarksAI Авто-спуск без поворота (Alt+F7)" width="760"><br/>
    <em>Auto Impose NoRotate (Alt+F7): раскладка горизонтальных и вертикальных карточек строго без разворота, с обрезными метками, группировкой и центрированием</em>
  </p>

### ✨ Что нового в v1.42
- **Режим полного смешанного заполнения листа — Full Fill + Обрезные (`Alt + F6`, настраивается)**:
  - Гильотинный 2-зонный оптимизатор перебирает однородные сетки (`0°` / `90°`) и все смешанные разбиения сквозным резом (вертикальным «лево + право» и горизонтальным «верх + низ» с комбинацией `0° + 90°`), находя максимум изделий на листе с сохранением прямых гильотинных резов (например, `4 горизонтальных + 2 вертикальных = 6 шт.` вместо `4`).
  - Сразу расставляет обрезные метки по обеим зонам, при включённой опции группирует всё в `"Full Fill Impose"` по центру листа и отменяется одним `Ctrl+Z`.

  <p align="center">
    <img src="images/CropMarksAI_07.png" alt="CropMarksAI Полное смешанное заполнение листа (Alt+F6)" width="760"><br/>
    <em>Полное смешанное заполнение листа (Alt+F6): комбинирует зоны 0° + 90° со сквозным гильотинным резом, обрезными метками, группировкой и центрированием</em>
  </p>

### ✨ Что нового в v1.41
- **Авто-спуск + обрезные метки одним хоткеем (`Alt + F5`, настраивается)**:
  - Автоматически определяет размер активного артборда и выделенного объекта, вычитает настраиваемую безопасную зону (по умолчанию `20 мм` по ширине и по высоте), вычисляет максимальное целое количество, клонирует сетку и сразу расставляет настроенные обрезные метки.
  - **Автоповорот на 90°** (включён по умолчанию в `Settings & Hotkeys`): поворачивает изделие на 90°, если так на лист помещается больше штук (например, `5×5 = 25` вместо `3×8 = 24` для `79×54 мм` на `320×470 мм`).
  - **Группировка и центрирование на листе** (включено по умолчанию): объединяет все клоны и метки в группу `"Auto Impose"` и размещает её строго по центру активного артборда. Отмена — одним `Ctrl+Z`.

  <p align="center">
    <img src="images/CropMarksAI_06.png" alt="CropMarksAI Авто-спуск + Обрезные метки (Alt+F5)" width="760"><br/>
    <em>Авто-спуск + обрезные метки одним хоткеем (Alt+F5): автоповорот на 90°, раскладка по листу, метки, группировка и центрирование</em>
  </p>

### ✨ Что нового в v1.40
- **Исправление матричного клонирования (Grid Clone) для групп и сложных макетов**:
  - В `TransformArt` добавлены флаги `kTransformChildren | kTransformLinkedMasks | kTransformStrokeGradients | kTransformNotifyPluginGroups`, что исправило баг с наложением клонов групп поверх оригинала.
- **Ускорение работы на больших макетах**:
  - Убрано построчное логирование каждого дочернего элемента группы в `GetObjectBoundsInternal`, а фильтрация вложенных объектов (`HasSelectedAncestor`) переведена с $O(N^2)$ на `std::unordered_set` ($O(N)$).

### ✨ Что нового в v1.39
- **Режим быстрого клонирования по сетке (`Ctrl+Alt` + 2 цифры, настраиваемый хоткей)**:
  - Мгновенно раскладывает выделенный объект или группу в плотную сетку спуска менее чем за 1 мс: удерживая **`Ctrl + Alt`** (или любой выбранный модификатор, например **`Shift`**, настраивается в `Settings & Hotkeys`), введите две цифры (`1–9` на основной клавиатуре или Numpad) — **1-я цифра = колонки** (слева направо), **2-я цифра = ряды** (сверху вниз). Пример: **`Ctrl + Alt + 3 + 5`** создаст сетку **3×5**.
  - Шаг вычисляется строго по габаритам (`Geometric` / `Visible`, с учётом обтравочных масок), все созданные клоны остаются выделенными (можно сразу нажать `Shift+F4` для простановки меток), а вся сетка отменяется одним `Ctrl+Z`.

  <p align="center">
    <img src="images/CropMarksAI_05.png" alt="Режим клонирования по сетке CropMarksAI (Ctrl+Alt + 3 + 5)" width="640"><br/>
    <em>Быстрое клонирование по сетке: модификатор + 2 цифры (колонки и ряды) на основной клавиатуре и Numpad</em>
  </p>

- **Исправление режимов длины шкал (`Short centered strip` vs `Full side length`)**:
  - Режим `Short centered strip` теперь рисует ровно один комплект плашек, строго отцентрированный по середине стороны (без повторения на всю длину).
  - Режим `Full side length` продолжает заполнять всю доступную длину стороны с заданным зазором `Gap`.

### ✨ Что нового в v1.38
- **Полная обратная совместимость с Adobe Illustrator CC 2020 – 2025**:
  - Добавлен vtable-адаптер `v8`/`v9` → `v10` для `AIUnicodeStringSuite`, устраняющий возврат пустых строк в старых версиях Illustrator (включая AI 2024): теперь корректно считываются имена пантонов, имя файла и текст блока `Document Info`.
  - Расширен поиск версий сьютов (`AcquireSuiteAuto`) и добавлена поддержка `ATE::CharFeaturesSuite` версий `101` / `102` / `103` для оформления `Document Info` шрифтом 5 pt в цвете Registration.
  - Добавлена проверка версии `AIDocumentSuite` при чтении имени файла документа в ранних версиях.
- **Выбор расположения Document Info вместе со шкалами**:
  - В раздел `DOCUMENT INFO` добавлен отдельный чекбокс **«Place info alongside color bars»** (по умолчанию включён): если шкалы находятся не сверху, а слева (например, длинная шкала в портретном макете), текст Document Info автоматически поворачивается на +90° (снизу вверх) и выводится вдоль левой шкалы с отступом 1 мм. Если снять галочку — текст всегда выводится сверху.

### ✨ Что нового в v1.37
- **Корректная работа с обтравочными масками (включая вложенные группы)**: Исправлен расчёт границ объектов с масками (`AIGroupSuite::GetGroupClipped`, `IsArtClipping`, рекурсивный обход групп). Метки обреза теперь строятся строго по контуру маски и не захватывают скрытые за маской элементы.
- **Исправление блока Document Info**: Устранена ошибка создания пустого текстового объекта без текста — в `ATE::TextRangeSuite::InsertAfter_AsUnicode` теперь передаётся точная длина UTF-16 строки вместо `-1`.
- **Автообновление списка пантонов при смене документов**: Добавлено отслеживание открытия/создания документов (`kAIDocumentOpenedNotifier`, `kAIDocumentNewNotifier`) и привязка `AppContext` при переключении вкладки `[ Pantones ]` и нажатии `Rescan`, чтобы спот-цвета (включая `PANTONE 877 C`) всегда корректно отображались и обновлялись.

---

### 🖥️ Единый 3-вкладочный интерфейс и настройки

<table>
  <tr>
    <td align="center" width="33%">
      <img src="images/CropMarksAI_01.png" width="280" alt="Вкладка 1: Метки" /><br/>
      <b>[ Marks ]</b><br/>
      <sub>Метки реза, вылеты, 8 пресетов и 12 направлений</sub>
    </td>
    <td align="center" width="33%">
      <img src="images/CropMarksAI_02.png" width="280" alt="Вкладка 2: Пантоны" /><br/>
      <b>[ Pantones ]</b><br/>
      <sub>Сканирование спот-красок и фильтр техцветов</sub>
    </td>
    <td align="center" width="33%">
      <img src="images/CropMarksAI_03.png" width="280" alt="Вкладка 3: Настройки" /><br/>
      <b>[ Settings ]</b><br/>
      <sub>Кресты Аносова, шкалы, транслитерация кириллицы</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="images/CropMarksAI_04.png" alt="Диалог настроек горячих клавиш CropMarksAI" width="460"><br/>
  <em>Модальное окно параметров и глобальных хоткеев (<code>⚙</code>)</em>
</p>

---

### ⚡ Преимущества и возможности

1. **Мгновенная скорость (< 1 мс)**:
   - Прямой расчёт геометрии и создание векторных путей внутри адресного пространства процесса `Illustrator.exe` через официальный нативный C++ SDK (`sAIArt`, `sAIPath`, `sAIPathStyle`).
   - В десятки раз быстрее традиционных ExtendScript / JSX скриптов на плотных спусках полос и макетах с сотнями объектов.

2. **Единая 3-вкладочная архитектура палитры**:
   - **Вкладка `[ Marks ]`**: 12 независимых направлений меток реза, геометрия (длина, смещение, вылеты, толщина обводки) с выбором единиц (мм, pt, дюймы, px), выбор цели (каждый объект / всё выделение целиком / артборд), режим границ, группировка, выбор слоя, режим периметра, белая подложка, переключение 8 именованных пресетов и кнопка прямого построения `CREATE CROP MARKS`.
   - **Вкладка `[ Pantones ]`**: Выбор триадных красок CMYK (C, M, Y, K) и автоматическое сканирование спот-красок документа с умной фильтрацией.
   - **Вкладка `[ Settings ]`**: Тонкая настройка контрольных шкал (включая настраиваемый шаг повтора), параметров приводных крестов модели Аносова, инфоблока документа с транслитерацией кириллицы, экспорт/импорт настроек и системные хоткеи.

3. **Сканирование пантонов и умный фильтр технических цветов**:
   - **Автоматический опрос каталога свотчей**: Считывание всех плашечных / спот-красок документа через SDK (`sAISwatchList`, `sAICustomColor`).
   - **Умная классификация технических слоев (`IsTechnicalSpotName`)**: Автоматическое распознавание и исключение из контрольной шкалы непечатных и отделочных красок (штамп, вырубка, нож, биг, лак, уф, фольга, клише, белила, клей, die, cut, crease, varnish, foil, white и т.д.).
   - **Интерактивный список**: Список обнаруженных красок с чекбоксами, кнопками быстрого выбора `Rescan`, `All`, `None`, `Filter` и кнопкой `APPLY PANTONES`.

4. **Режим «Entire selection (1 box)» и внутренние метки для штампов**:
   - **Единый габарит выделения**: Режим расчета по общему внешнему габариту всего выделения для сложных вырубных штампов, коробок и упаковки (даже состоящих из сотен разрозненных контуров). Метки выставляются строго по 4 внешним углам без паразитных внутренних засечек.
   - **Внутренние угловые метки штампов (Модель Аносова)**: Полная поддержка отрицательной длины (`Length V/H < 0`, например `-6 мм`) при нулевом отступе (`Offset = 0 мм`) для отрисовки угловых засечек, направленных внутрь контура штампа.

5. **Трехуровневая иерархическая группировка (`Cuts`, `Registration Marks`, `Color Bars`)**:
   - Внутри общей группы `"Crop Marks"` создается четкая структура: метки реза объединяются в подгруппу `"Cuts"`, кресты совмещения — в `"Registration Marks"`, а шкалы и служебный текст — в `"Color Bars"`.
   - Позволяет инструментом «Групповое выделение» (Group Selection Tool / белая стрелка с плюсом) одним кликом выделить и сдвинуть, например, только цветовую шкалу или только приводные кресты, не разгруппировывая весь макет.

6. **Выбор целевого слоя и автосоздание (`Layer`)**:
   - Выпадающий список выбора слоя: размещение меток на текущем активном слое (`[ Current Layer ]`), автоматическое создание выделенного слоя допечатной подготовки (`[ New: Crop Marks ]`) или отправка меток на любой существующий слой документа.

7. **Экспорт и импорт настроек (JSON)**:
   - Сохранение и загрузка пресетов и параметров в файл JSON (кнопки `Export...` и `Import...` на вкладке Settings). Позволяет легко переносить настройки между версиями плагина, синхронизировать конфигурацию на нескольких рабочих станциях и делать резервные копии.

8. **Контрольные шкалы и режим 100% чистых плашек**:
   - **Режим 100% Primaries (`CMYK + Spots, no overprints`)**: Только чистые 100% плашки печатных красок без полутонов и без бинарных наложений (Red, Green, Blue, 3C серый).
   - **Режим 100% Solids (`CMYK + Pantones`)**: 100% плашки с бинарными наложениями и спот-цветами.
   - **Стандарты ISO 12647-2 (Офсетная печать)** и **ISO 12647-7 (Цветопроба)**.
   - **Настраиваемый зазор повтора шкалы (`Gap`, по умолчанию 0.0 мм)**: Возможность задать расстояние между повторяющимися блоками шкалы (0 мм для сплошной непрерывной ленты или любое необходимое расстояние).
   - **Защитные поля**: Старт на +3 мм от первой обрезной метки, остановка за -3 мм до последней метки.

9. **Приводные метки / кресты (Полиграфическая модель С. Аносова)**:
   - Высокоточные прицелы с двойным концентрическим кольцом и крестом. Диаметр кольца, размах перекрестия, толщина обводки (мм/pt/in/px), раздельные смещения H/V и 4 схемы (центры, углы, центры+углы, 16 направлений по периметру). Белая маскирующая контурная подложка (+1.2 pt) и выбор Z-Order.

10. **Служебный блок Document Info с транслитерацией кириллицы**:
    - Автоматический вывод имени файла, текущей даты и точного времени шрифтом 5 pt краской Registration с отступом 1 мм над верхней шкалой.
    - **Транслитерация кириллицы в латиницу (`[x] Transliterate Cyrillic to Latin`)**: Исключает сбои кодировок, кракозябры и ошибки в растровых процессорах (RIP), фотовыводных автоматах и CTP при выводе печатных форм.

11. **Режим «Только периметр» и мульти-артбордные спуски**:
    - **Режим Only perimeter**: Расставляет метки строго по внешнему периметру выделенной группы объектов, исключая внутренние паразитные засечки.
    - **Пространственная кластеризация**: Автоматически группирует спуски по артбордам. Дедупликация линий (0.002 pt) и учет обтравочных масок.

12. **8 быстрых пресетов и синхронизация хоткеев**:
    - **8 слотов быстрых пресетов (`[1]` .. `[8]`)** с именами. Синхронизация хоткеев (`Shift + F4` / `F4`). Полная совместимость с Adobe Illustrator CC 2020 – 2027+.

---

### 📦 Установка

#### Автоматическая установка (Рекомендуется):
1. Закройте Adobe Illustrator.
2. Запустите **`Install_Plugin.bat`** от имени Администратора.
3. Инсталлятор автоматически найдет установленные версии Illustrator (`CC 2020` .. `2026+`) и скопирует плагин `CropMarksAI.aip` в папки `Plug-ins\`.
4. Запустите Illustrator. Палитра доступна через меню **`Window` ➔ `CropMarksAI`** или по клавише **F4**.

#### Ручная установка (Windows):
Скопируйте `CropMarksAI.aip` в системную папку плагинов:
```
C:\Program Files\Adobe\Adobe Illustrator [Версия]\Plug-ins\
```

Для удаления на Windows запустите **`Uninstall_Plugin.bat`** от имени Администратора.

#### Установка на macOS (Universal `x86_64` + `arm64`, macOS 10.15+):
1. Закройте Adobe Illustrator.
2. Распакуйте **`CropMarksAI_Plugin_v1.44_macOS.zip`** и дважды кликните по **`Install_Plugin_Mac.command`** (введите пароль администратора — скрипт установит `CropMarksAI.aip` во все найденные папки `/Applications/Adobe Illustrator */Plug-ins.localized/`, снимет карантин Gatekeeper и выполнит ad-hoc подпись).
3. Запустите Illustrator и откройте **`Window` ➔ `CropMarksAI`** (или **`Object` ➔ `Utilities` ➔ `CropMarksAI`**).
4. Для удаления на macOS запустите **`Uninstall_Plugin_Mac.command`**.

---

### ⌨️ Горячие клавиши по умолчанию

| Хоткей | Действие | Описание |
|---|---|---|
| **F4** | Открыть / свернуть панель | Открывает или сворачивает докируемую палитру CropMarksAI |
| **Shift + F4** | Быстрое применение | Мгновенно расставляет метки, кресты и шкалы по активному пресету к выделению |
| **Enter** *(в поле)* | Создать / Сохранить | В числовых полях запускает расстановку; в поле названия сохраняет пресет |
| **Tab** / **Shift+Tab** | Навигация | Перемещение фокуса ввода между полями и кнопками |
| **Ctrl + Z** | Отмена | Полная отмена действия в один шаг истории |

---

### 🛠️ Другие проекты (My Projects)

**[Clipboard Paste Native Plugin](https://github.com/SaidAuita/AI-Clipboard-Paste)**
* Сверхбыстрое дублирование векторных объектов в памяти Illustrator ядра SweetPea без задействования системного буфера Windows. Хоткеи F5–F8.

**[AI Dimension](https://github.com/SaidAuita/AI-Dimension)**
* Автоматическая простановка технических размеров, зазоров и выносных линий для Adobe Illustrator.

**[ID Dimension](https://github.com/SaidAuita/ID-Dimension)**
* Инструмент простановки чертежных размеров и аннотаций для Adobe InDesign (включает панель CEP и скрипт ScriptUI).

**[ComfyUI Photoshop Plugin (PH-CU-S)](https://github.com/SaidAuita/ComfyUI_PH-CU-S)**
* Мощный плагин для Photoshop на базе ComfyUI, обеспечивающий прямую интеграцию с локальными генеративными моделями без подписок и облаков.

### 💎 QR код с логотипом произвольной формы

<table>
  <tr>
    <td align="center" width="50%">
      <a href="https://ph-cu-s.com/ru/ai-code-pro">
        <img src="images/ai_code_pro_ru.png" width="130" alt="AI Code PRO - QR код с логотипом произвольной формы" /><br/>
        <b>AI Code PRO</b>
      </a><br/>
      <sub>Генератор векторных штрихкодов (18 стандартов) и дизайнерских QR-кодов для <b>Adobe Illustrator</b></sub><br/><br/>
      <a href="https://ph-cu-s.com/ru/ai-code-pro"><img src="https://img.shields.io/badge/PRO-Расширение%20Illustrator-orange.svg" alt="AI Code PRO" /></a>
    </td>
    <td align="center" width="50%">
      <a href="https://ph-cu-s.com/ru/id-code-pro">
        <img src="images/id_code_pro_ru.png" width="130" alt="ID Code PRO - QR код с логотипом произвольной формы" /><br/>
        <b>ID Code PRO</b>
      </a><br/>
      <sub>Генератор векторных штрихкодов (18 стандартов) и дизайнерских QR-кодов для <b>Adobe InDesign</b></sub><br/><br/>
      <a href="https://ph-cu-s.com/ru/id-code-pro"><img src="https://img.shields.io/badge/PRO-Расширение%20InDesign-purple.svg" alt="ID Code PRO" /></a>
    </td>
  </tr>
</table>

---

### 🙏 Благодарности (Acknowledgments)

Выражаю особую благодарность **Сергею Аносову** за многолетний фундаментальный вклад в автоматизацию допечатной подготовки для Adobe Illustrator и вдохновение для создания плагина (скрипты `MakeCropMarksAI.jsx` и `MakeRegMarksAI.jsx`):
* **Скрипты Сергея Аносова для DTP:** [sites.google.com/site/dtpscripting](https://sites.google.com/site/dtpscripting)

---

## 📄 License & Author

* **Author:** Said Auita ([GitHub: @SaidAuita](https://github.com/SaidAuita))
* **Inspiration & Prepress Algorithms:** Sergey Anosov ([sites.google.com/site/dtpscripting](https://sites.google.com/site/dtpscripting))
* **Project Repository:** [github.com/SaidAuita/CropMarksAI](https://github.com/SaidAuita/CropMarksAI)
* **Prepress Automation Hub:** [ph-cu-s.com/tools](https://ph-cu-s.com/tools)
* **License:** [MIT License](LICENSE)
