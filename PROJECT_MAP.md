# PROJECT_MAP.md

Architectural map of **DMAG Studio**, an active rebrand of [OrcaSlicer](https://github.com/SoftFever/OrcaSlicer) (itself a BambuStudio/PrusaSlicer/Slic3r descendant). C++17, wxWidgets GUI, CMake build system.

This document is a read-only analysis snapshot (no source files were modified, nothing was built while producing it). Treat file:line references as accurate as of the time of writing; re-check before relying on them for a change.

---

## 1. Folder Structure

```
DMAGStudio/
├── src/                     # All source code
│   ├── OrcaSlicer.cpp/.hpp  # Cross-platform core entry (CLI + GUI bootstrap)
│   ├── OrcaSlicer_app_msvc.cpp   # Windows no-console GUI shim (wWinMain/wmain)
│   ├── dev-utils/           # Platform packaging helpers (.rc, .desktop, install scripts), crash/exception handling
│   ├── glad/                # OpenGL loader (vendored)
│   ├── libvgcode/            # G-code viewer/toolpath rendering library
│   ├── libslic3r/           # Core slicing engine (platform-independent, no GUI deps)
│   │   ├── GCode/           # G-code generation & post-processing
│   │   ├── Fill/            # Infill pattern generators
│   │   ├── Support/         # Support material generation
│   │   ├── Arachne/         # Variable-width perimeter/wall generator
│   │   ├── Format/          # File import/export (3mf, STL, OBJ, AMF, STEP, SVG, SLA...)
│   │   ├── Geometry/        # Geometric primitives/algorithms
│   │   └── CMakeLists.txt
│   └── slic3r/               # GUI + application layer
│       ├── GUI/             # wxWidgets UI: MainFrame, Plater, Tabs, GLCanvas3D, etc.
│       ├── Utils/            # Printer/network integration (Bambu, Klipper, PrusaLink, OctoPrint, Creality, etc.)
│       └── Config/
├── resources/                # Runtime assets shipped with the app (see §5)
├── deps/                     # Separate CMake project for third-party dependencies (Boost, wxWidgets, OCCT, CGAL, etc.)
├── deps_src/                 # Vendored/patched dependency sources consumed by deps/
├── tests/                    # Catch2 v3 test suite (see tests/CLAUDE.md for authoring rules)
├── cmake/                    # Custom Find modules + PrecompiledHeader/MacOS bundle helpers
├── scripts/                  # Build/CI helper scripts (flatpak, msix, gettext, profile validation, docker)
├── build_scripts/            # Windows convenience build scripts (build_vs2026.bat, clean.bat)
├── branding/                 # DMAG Studio branding source assets (icons/, installer/, logo/, splash/)
├── localization/i18n/        # Translation catalogs (source-of-truth side, mirrors resources/i18n)
├── sandboxes/                # Standalone experimental/algorithm test programs (not part of the main app)
├── SoftFever_doc/            # Legacy doc images referenced by README.md
├── tools/                    # Vendored CLI tools used by the build (7z, gettext utilities)
├── version.inc               # App name/key + version numbers, included by root CMakeLists.txt
└── CMakeLists.txt             # Root build configuration
```

Other untracked root-level files worth knowing about: `PROJECT_ANALYSIS.md`, `GEMINI.md`, `ROO.md` — prior AI-assistant analysis/rule notes from earlier rebranding work. This document supersedes/extends them with a fuller architecture pass; they are left in place as historical notes, not deleted.

---

## 2. Entry Point

- **Windows GUI wrapper**: `src/OrcaSlicer_app_msvc.cpp`
  - `wWinMain(...)` (no-console) or `wmain(...)` (console build), selected by `SLIC3R_WRAPPER_NOCONSOLE`.
  - Parses the command line with `CommandLineToArgvW`, optionally probes for a working OpenGL 2.0+ driver and falls back to bundled Mesa (`OpenGLVersionCheck`, lines 38–203).
  - Loads `OrcaSlicer.dll` (line 288) and resolves the exported `orcaslicer_main` symbol (line 295), then calls it (line 308).
- **Cross-platform core entry**: `src/OrcaSlicer.cpp`
  - Windows/MSVC/MinGW: `extern "C" __declspec(dllexport) int __stdcall orcaslicer_main(int argc, wchar_t **argv)` (line 7515) — converts argv to UTF-8 and calls `CLI().run(...)` (line 7537).
  - Non-Windows: plain `int main(int argc, char **argv)` (line 7541), also calls `CLI().run(...)` (line 7550).
  - `CLI::run()` (defined starting line 1187) parses CLI actions/config; if no CLI action was requested (`m_actions.empty() && !downward_check`, line 1365) it builds `GUI_InitParams` and calls `Slic3r::GUI::GUI_Run(params)` (line 1408) — this is the CLI→GUI handoff point. Otherwise it runs headless slicing/export.
- **GUI bootstrap**: `src/slic3r/GUI/GUI_Init.cpp`, `GUI_Run()` (line 28)
  - Constructs `GUI::GUI_App` (line 44), performs the single-instance check (`Slic3r::instance_check`, line 48) before any window is created, registers the instance (`GUI_App::SetInstance`), then hands control to wxWidgets via `wxEntry(argc, argv)` (line 66) — this is what actually invokes `GUI_App::OnInit()`.
- **wxWidgets app registration**: `src/slic3r/GUI/GUI_App.cpp`
  - `IMPLEMENT_APP(GUI_App)` (line 1052) registers the app class with wx's `main()`.
  - `GUI_App::OnInit()` (line 2527) → `on_init_inner()` (line 2630) does all real startup work (see §8).

---

## 3. Main Executable(s)

| Target | Type | Output name | Defined in |
|---|---|---|---|
| `libslic3r` | static lib | `libslic3r` | `src/libslic3r/CMakeLists.txt:487` — core slicing engine, no GUI deps |
| `libslic3r_cgal` | static lib | — | `src/libslic3r/CMakeLists.txt:503` — CGAL-dependent geometry code isolated into its own TU/library |
| `libslic3r_gui` | static lib | — | `src/slic3r/CMakeLists.txt:739/747`, built only when `SLIC3R_GUI=1` (default on) — wxWidgets/OpenGL GUI code |
| `OrcaSlicer` | **shared lib** on Windows / **executable** on Linux/macOS | `OrcaSlicer.dll` (Win) / `orca-slicer` (Unix, `OUTPUT_NAME`, `src/CMakeLists.txt:134`) / `OrcaSlicer` (macOS bundle, symlinked to `orca-slicer`) | `src/CMakeLists.txt:122-125`; links `libslic3r` + (if GUI enabled) `libslic3r_gui` |
| `OrcaSlicer_app_gui` | executable, **Windows only** (`WIN32` subsystem) | `orca-slicer.exe` (`OUTPUT_NAME`, line 189) | `src/CMakeLists.txt:182-191` — thin shim (`OrcaSlicer_app_msvc.cpp`) that loads `OrcaSlicer.dll` and calls `orcaslicer_main`; set as `VS_STARTUP_PROJECT` in root `CMakeLists.txt:885` |
| `OrcaSlicer_profile_validator` | executable, optional | — | `src/CMakeLists.txt:96-114`, built only when `ORCA_TOOLS=ON` — standalone CLI profile validator, links `libslic3r` + curl/OpenSSL |

On Windows, the thing a user actually double-clicks is `orca-slicer.exe` (`OrcaSlicer_app_gui`), which is a small loader shim — the real application logic lives in `OrcaSlicer.dll`. On macOS/Linux, `OrcaSlicer`/`orca-slicer` is a single self-contained executable.

**Note**: `project(DMAGStudio)` is the top-level project name (root `CMakeLists.txt:62`), but `src/CMakeLists.txt` declares its own sub-project as `OrcaSlicer-native` and every target name above remains `OrcaSlicer*` — consistent with the partial-rebrand state described in §6.

---

## 4. Main GUI Classes

| Class | File | Responsibility | Key collaborators |
|---|---|---|---|
| `GUI_App` | `src/slic3r/GUI/GUI_App.hpp:226` | wx app singleton (`OnInit`/`OnExit`); owns app-wide state: `AppConfig`, preset infrastructure (`PresetBundle`), OpenGL manager (`m_opengl_mgr`), `ImGuiWrapper`, `PrintHostJobQueue`, networking (`NetworkAgent`, `DeviceManager`, `UserManager`), single-instance handling, downloader, HTTP server. Creates `MainFrame` at startup. | `MainFrame`, `PresetBundle`, `AppConfig` |
| `MainFrame` | `src/slic3r/GUI/MainFrame.hpp:95` (extends `DPIFrame`) | Top-level window: menu bar, recent-file history, settings-tab layout state (`ESettingsLayout`), slice/export/send capability checks (`can_slice`, `can_export_gcode`, ...); owns `Plater` and the settings `Tab`s as children. | `Plater`, `Tab` subclasses, `GUI_App` |
| `Plater` | `src/slic3r/GUI/Plater.hpp:276` (`wxPanel`) | Central per-project controller — the "3D scene + object list + sidebar" workspace; owns/coordinates the model, background slicing process, and its sub-widgets. | `Sidebar`, `GLCanvas3D`, `ObjectList`, `BackgroundSlicingProcess` |
| `Sidebar` | `src/slic3r/GUI/Plater.hpp:129` (`wxPanel`) | Right-hand panel: preset combo boxes (print/filament/printer), object manipulation panel, slice/export buttons. | `Plater`, preset combo boxes |
| `GLCanvas3D` | `src/slic3r/GUI/GLCanvas3D.hpp:200` | OpenGL viewport rendering the build plate, models, gizmos, and G-code preview toolpaths; handles mouse/selection interaction. | `PartPlate`, `GLGizmosManager`, `Plater` |
| `ObjectList` (`GUI_ObjectList`) | `src/slic3r/GUI/GUI_ObjectList.hpp:85` (`wxDataViewCtrl`) | The object/part tree panel — model hierarchy (objects, volumes, modifiers, layer ranges) and per-item settings overrides, backed by `ObjectDataViewModel`. | `Plater`, `GLCanvas3D` (selection sync) |
| `Tab` + subclasses (`TabPrint`, `TabPrintModel/Plate/Object/Part/Layer`, `TabFilament`, `TabPrinter`, `TabSLAPrint`, `TabSLAMaterial`) | `src/slic3r/GUI/Tab.hpp:132` (`wxPanel`) | Settings-editor pages, one family per preset type (print/filament/printer, plus SLA variants and per-object override pages); each binds UI controls to a `PresetCollection`'s active `Preset` and writes back on change. | `PresetCollection`, `PresetBundle` |

Supporting subsystem (not detailed further): `src/slic3r/Utils/` hosts the printer/network integration layer (`BBLCloudServiceAgent`, `Bonjour`, and host-specific classes such as `CrealityPrintAgent`, `Duet`, `ESP3D`, `AstroBox`, `3DPrinterOS`) used by `GUI_App`/`Plater` for sending and monitoring prints.

---

## 5. Resource Folders

`resources/`:

| Folder/file | Purpose |
|---|---|
| `profiles/` | Per-manufacturer printer/filament/process JSON profiles (e.g. `BBL/`, `Creality/`, `Anycubic/`, plus a matching `<Vendor>.json` vendor index); profiles layer via an `inherits` chain. |
| `profiles_template/` | Template/skeleton profiles used as a starting point when adding a new vendor. |
| `images/` | App icons, logos, splash source images (`OrcaSlicer.ico/.png/.svg`, `splash_logo*.svg`, etc. — see §6, still unrebranded). |
| `web/` | Bundled web UI (homepage, embedded-browser content — HTML/CSS/JS). |
| `shaders/` | GLSL shaders for the 3D preview / G-code viewer. |
| `fonts/` | Bundled font files for the GUI. |
| `i18n/` | Localization/translation catalogs (build output side; source side is `localization/i18n/`). |
| `data/` | Miscellaneous bundled data files. |
| `calib/` | Calibration test model/pattern assets. |
| `handy_models/` | Bundled sample/utility 3D models. |
| `printers/` | Printer-specific bundled assets (thumbnails etc.), separate from `profiles/`. |
| `hms/` | HMS (health-management-system) error-code data, inherited from Bambu. |
| `tooltip/`, `dailytip/`, `info/` | In-app tip/help content. |
| `flush/` | Filament flush-volume data tables. |
| `cert/` | Bundled certificates (e.g. network/update signing). |
| `Icon.icns` | macOS app icon. |
| `check_access_code.txt` | Single data file; purpose not investigated further (out of scope for this pass). |

`branding/` (repo root, DMAG-specific source assets, not yet wired everywhere into `resources/`): `icons/`, `installer/`, `logo/`, `splash/`.

---

## 6. Branding Locations

| Concept | File:Line | Status |
|---|---|---|
| App name / key | `version.inc:4-5` | **Rebranded** — `SLIC3R_APP_NAME "DMAG Studio"`, `SLIC3R_APP_KEY "DMAGStudio"` |
| App full name | `src/libslic3r/libslic3r.h:5` | **Rebranded** — `SLIC3R_APP_FULL_NAME "DMAG Studio"` |
| G-code viewer name/key | `src/libslic3r/libslic3r.h:6-7` | **Not rebranded** — `"OrcaSlicer G-code Viewer"` / `"OrcaSlicerGcodeViewer"` |
| Window title suffix | `src/slic3r/GUI/Plater.cpp:10898,10918` | **Not rebranded** — hardcoded `" - OrcaSlicer"` appended to the project name on non-macOS, bypassing `SLIC3R_APP_FULL_NAME` |
| About dialog title | `src/slic3r/GUI/AboutDialog.cpp:211` | **Rebranded** — built dynamically from `SLIC3R_APP_FULL_NAME` |
| About dialog body text | `src/slic3r/GUI/AboutDialog.cpp:152` vs `269-271` | **Mixed** — line 152 correctly reads "DMAG Studio is based on PrusaSlicer and BambuStudio", but the narrative history at 269-271 still says "OrcaSlicer began...", "Today, OrcaSlicer is..." |
| About dialog credits/attribution list | `src/slic3r/GUI/AboutDialog.cpp:113` | Unchanged (expected) — lists upstream `PrusaSlicer` attribution |
| Installer package name | `CMakeLists.txt:931` | **Not rebranded** — `CPACK_PACKAGE_NAME "OrcaSlicer"` |
| Installer file name | `CMakeLists.txt:936` | **Not rebranded** — `OrcaSlicer_Windows_Installer_V${SoftFever_VERSION}[_x64\|_arm64]` |
| Package homepage URL | root `CMakeLists.txt` (CPack section) | **Not rebranded** — still points at `github.com/OrcaSlicer/OrcaSlicer` |
| Main icon assets | `resources/images/` | **Not rebranded** — files still named `OrcaSlicer.ico/.png/.svg`, `OrcaSlicer-mac_256px.ico`, `OrcaSlicerTitle.ico` |
| 3MF unsupported-file / compat messages | `src/slic3r/GUI/Plater.cpp:6129-6130` | Unchanged — user-facing strings say "not supported by OrcaSlicer" / "generated by an old OrcaSlicer version" |
| GUI init failure dialog | `src/slic3r/GUI/GUI_Init.cpp:70,73` | **Rebranded** — `_L("DMAG Studio GUI initialization failed")` |
| CMake sub-project / target names | `src/CMakeLists.txt` | **Not rebranded** — sub-project `OrcaSlicer-native`, targets `OrcaSlicer`, `OrcaSlicer_app_gui`, etc. |
| 3MF/G-code compatibility identifiers | `src/libslic3r/Format/3mf.cpp`, `bbs_3mf.cpp`, `src/libslic3r/GCode/GCodeProcessor.cpp` | **Intentionally unchanged** — namespace/metadata keys and producer-detection strings (`PrusaSlicer-`, `BambuStudio`, `OrcaSlicer`) must not be renamed; they're load-bearing for reading/writing existing project files and G-code, not cosmetic |

**Net picture**: the app *identity* (name shown via `SLIC3R_APP_FULL_NAME`/`SLIC3R_APP_NAME`) is rebranded; packaging metadata, the compiled binary/target names, icon assets, and a chunk of hardcoded UI/dialog strings are not. This is a deliberate, partial state — see the "Rebranding" rules in `AGENTS.md`/`CLAUDE.md`: only user-visible branding should be renamed, and compatibility identifiers (3MF namespaces, G-code producer strings) must never be touched. `PROJECT_ANALYSIS.md` (untracked, repo root) is a prior audit of this same territory and remains accurate as of this pass — treat both documents as snapshots to re-verify against current source before acting, not as ground truth.

---

## 7. CMake Targets

See §3 for the primary application targets. Additional targets:

| Target | Type | Notes |
|---|---|---|
| `COPY_DLLS` | custom target, Windows only | `src/CMakeLists.txt:199` — post-build step copying GMP/MPFR/WebView2/OCCT/freetype DLLs next to the exe |
| `gettext_make_pot` / `gettext_merge_po_with_pot` / `gettext_po_to_mo` | custom targets | root `CMakeLists.txt:712-749` — localization `.pot`/`.po`/`.mo` pipeline |
| `deps` (external project) | separate top-level CMake project | `deps/CMakeLists.txt` — **not** a subdirectory of the main project; built independently, installs into `deps/build[-arm64]/OrcaSlicer_dep/usr/local`, consumed by the main project via `CMAKE_PREFIX_PATH` (root `CMakeLists.txt:256-286`) |
| `libslic3r_tests`, `fff_print_tests`, `sla_print_tests`, `libnest2d_tests`, `slic3rutils_tests` | executables | `tests/CMakeLists.txt`, gated by root option `BUILD_TESTS` (default OFF); registered via `catch_discover_tests` |

Key root-level CMake options (root `CMakeLists.txt:120-168`): `SLIC3R_STATIC` (default on), `SLIC3R_GUI` (default on), `SLIC3R_FHS`, `SLIC3R_DESKTOP_INTEGRATION`, `BUILD_TESTS` (off), `ORCA_TOOLS` (off), `SLIC3R_BUILD_SANDBOXES` (off), `SLIC3R_ASAN` (off).

`cmake/modules/` holds custom Find modules (TBB, DBus, OpenVDB, GTK3, Draco, NLopt, cereal, libnoise, PerlEmbed) plus `PrecompiledHeader.cmake` and `MacOSXBundleInfo.plist.in`.

---

## 8. Build Flow

### Windows (`build_release_vs.bat` / `build_scripts/build_vs2026.bat`)

1. Script picks a generator (`Visual Studio 18 2026` by default, or `Ninja Multi-Config` with `-x`) and target arch (host arch, or explicit `x64`/`arm64` argument).
2. **Deps stage** (skip with `slicer` arg): `cd deps/<build_dir>` → `cmake ../ -G <gen> [-A <arch>] -DCMAKE_BUILD_TYPE=<type>` → `cmake --build . --config <type> --target deps`. This is the separate `deps/CMakeLists.txt` project — it builds every third-party dependency (Boost, wxWidgets, OCCT, OpenVDB, CGAL, etc.) and installs into `deps/<build_dir>/OrcaSlicer_dep/usr/local`, later consumed via `CMAKE_PREFIX_PATH`.
3. **App stage**: `cd <repo_root>/<build_dir>` → `cmake .. -G <gen> [-A <arch>] -DORCA_TOOLS=ON [-DORCA_UPDATER_SIG_KEY=...] -DCMAKE_BUILD_TYPE=<type>` → `cmake --build . --config <type> --target ALL_BUILD [-- -m]`.
4. `scripts/run_gettext.bat` regenerates localization files.
5. `cmake --build . --target install --config <type>` — installs binaries + `resources/` + license, and (via the CPack/NSIS config in root `CMakeLists.txt`) can produce the Windows installer `OrcaSlicer_Windows_Installer_V<ver>[_x64|_arm64].exe`.

### macOS / Linux

`build_release_macos.sh` and `build_linux.sh` (+ `build_flatpak.sh` for the Flatpak variant) follow the same two-stage shape: build deps once into `deps/build*`, configure/build the main project against that prefix path, then package (DMG for macOS; AppImage via `build_appimage.sh.in`/`build_linux_image.sh.in`, or Flatpak, for Linux). They differ mainly in the packaging step and platform-specific CMake flags (`CMAKE_OSX_DEPLOYMENT_TARGET`, `SLIC3R_FHS` for Linux FHS installs).

---

## 9. Startup Sequence

1. **Windows launch** (`src/OrcaSlicer_app_msvc.cpp`): parse argv, check/load OpenGL or fall back to bundled Mesa, load `OrcaSlicer.dll`, resolve and call `orcaslicer_main(...)`.
2. **`orcaslicer_main`/`main`** (`src/OrcaSlicer.cpp:7515`/`7541`): construct `CLI`, call `CLI().run(argc, argv)`.
3. **`CLI::run()`** (`OrcaSlicer.cpp:1187`): parse CLI config/actions. If no headless action was requested (line 1365), build `GUI_InitParams` and call `Slic3r::GUI::GUI_Run(params)` (line 1408); otherwise slice/export headlessly and return.
4. **`GUI_Run()`** (`src/slic3r/GUI/GUI_Init.cpp:28`): construct `GUI_App`, perform the single-instance check (`instance_check`, before any window exists), register the instance, then call `wxEntry(argc, argv)` — this is what invokes wx's own startup machinery.
5. **`GUI_App::OnInit()`** (`GUI_App.cpp:2527`) → **`on_init_inner()`** (`GUI_App.cpp:2630`):
   - Sets up logging (`wxBoostLog`), image handlers (`wxInitAllImageHandlers`), fonts/dark-mode/label colors.
   - Verifies the resources directory exists (`resources_dir()` check, ~line 2701).
   - `#ifdef __linux__`: migrates old Linux data dirs if needed.
   - Shows the splash screen if enabled (`new SplashScreen(...)`, line 2857), updating status text through stages: "Loading configuration" (2859) → "Loading printer & filament profiles" (3038) → building `MainFrame` (3073) → "Loading current preset" (3097) → "Showing main window" (3111) → "Loading Opengl resourses..." (3121).
   - `mainframe = new MainFrame()` (line 3073); `SetTopWindow(mainframe)` (3084).
   - Loads current presets, then `mainframe->Show(true)` (3112); splash is destroyed once the main window is visible.
6. **Post-init**: `GUI_App::post_init()` (`GUI_App.cpp:740`, invoked from line 3189) runs deferred startup work after the main UI is already interactive (e.g. setup-wizard WebView creation).

---

## 10. Slicing Pipeline (Model → G-code)

Ordered stages, each gated by a `PrintStep`/`PrintObjectStep` in the `PrintBaseWithState` state machine (`src/libslic3r/PrintBase.hpp`), so re-slicing after a config edit only re-runs invalidated steps:

1. **Config apply / invalidation** — `Print::apply()` (`Print.cpp`, logic in `PrintApply.cpp`) diffs the new `DynamicPrintConfig`/`Model` against current state and invalidates only affected steps.
2. **Slice layers** — `PrintObject::slice()` (`posSlice`) cuts each object's mesh into per-layer `ExPolygon` slices.
3. **Perimeters** — `PrintObject::make_perimeters()` (`PrintObject.cpp:453`, `posPerimeters`); variable-width walls delegate to `src/libslic3r/Arachne/`.
4. **Infill** — `PrintObject::infill()` (`PrintObject.cpp:699`, `posPrepareInfill`/`posInfill`); patterns in `src/libslic3r/Fill/`.
5. **Ironing** — `PrintObject::ironing()` (`PrintObject.cpp:728`, `posIroning`) smooths top surfaces.
6. **Supports** — `PrintObject::generate_support_material()` (`PrintObject.cpp:850`, `posSupportMaterial`); algorithms in `src/libslic3r/Support/`.
7. **Path simplification** — `posSimplifyPath`/`posSimplifyWall`/`posSimplifyInfill`/`posSimplifySupportPath` reduce point counts before G-code emission.
8. **Tool ordering / wipe tower** — `Print::process()` (`Print.cpp:2194`) computes `psToolOrdering`/`psWipeTower` via `GCode/ToolOrdering.cpp` and `GCode/WipeTower.cpp`/`WipeTower2.cpp`.
9. **Skirt/brim** — `psSkirtBrim`, then `psSlicingFinished`.
10. **G-code export** — `psGCodeExport`: `Print::export_gcode()` (`Print.hpp:914`) drives `GCode::do_export()` (`GCode.cpp:2031`), which walks layers and emits moves via `GCodeWriter`.
11. **Conflict check** — `psConflictCheck` (terminal validation step, `psCount`).
12. **Post-processing** — `src/libslic3r/GCode/GCodeProcessor.cpp` re-parses the emitted G-code for time estimates and producer/compat-string detection.

SLA path: `SLAPrint`/`SLAPrintSteps` (`SLAPrint.hpp`/`SLAPrintSteps.hpp`) mirror this as a parallel `PrintBase`-derived pipeline (raycasting/layer curing instead of the FFF stages above).

### Major Slicing Classes

| Class | File | Responsibility |
|---|---|---|
| `PrintBase` / `PrintBaseWithState<Step,N>` | `PrintBase.hpp` | Abstract base unifying FFF/SLA print flow; tracks per-step invalidation state. |
| `Print` | `Print.hpp:886` | Owns all `PrintObject`s + global config; drives `process()` and `export_gcode()`. |
| `PrintObject` | `Print.hpp:313` | Per-model-object slicing state machine (slice → perimeters → infill → support). |
| `PrintRegion` / `PrintObjectRegions` | `Print.hpp:104`/`216` | Groups volumes sharing the same per-region config/extruder. |
| `PrintConfig` / `PrintConfigDef` | `PrintConfig.hpp/cpp` | Single source of truth for every print/printer/filament option key, default, and validation rule — GUI `Tab`s, JSON profiles, and the CLI all funnel through it. |
| `GCode` | `GCode.hpp:182` | Per-layer G-code emission driver; `do_export()` is the top-level export entry point. |
| `GCodeWriter` | `GCodeWriter.hpp/cpp` | Low-level G-code instruction formatting (moves, extrusion, temperatures). |
| `ToolOrdering` | `GCode/ToolOrdering.hpp/cpp` | Per-layer extruder/tool sequencing for multi-material prints. |
| `WipeTower` / `WipeTower2` | `GCode/WipeTower.*` | Purge/prime tower geometry and G-code between tool changes. |
| `GCodeProcessor` | `GCode/GCodeProcessor.hpp/cpp` | Post-export analysis: time estimation, producer/compat-string detection. |

---

## 11. Import / Export Formats

`src/libslic3r/Format/`:

| Format | File(s) | Purpose |
|---|---|---|
| 3MF (generic/PrusaSlicer) | `3mf.cpp/.hpp` | Read/write standard + PrusaSlicer-flavored 3MF project files; recognizes `PrusaSlicer-` compat markers. |
| 3MF (Bambu/Orca project) | `bbs_3mf.cpp/.hpp` | Bambu-style project 3MF: plates, per-plate metadata, thumbnails, sliced-info — the primary "save project" format. |
| STL | `STL.cpp/.hpp` | ASCII/binary STL mesh import/export. |
| OBJ | `OBJ.cpp/.hpp`, `objparser.cpp/.hpp` | Wavefront OBJ mesh import (`objparser` does the low-level parse). |
| AMF | `AMF.cpp/.hpp` | Additive Manufacturing Format import (legacy `.amf`/`.amf.xml`; the latter path is disabled in `Model.cpp:315`). |
| STEP | `STEP.cpp/.hpp` | CAD STEP file import (OpenCASCADE-based solid import). |
| SVG | `svg.cpp/.hpp` | 2D SVG import. |
| SL1 | `SL1.cpp/.hpp` | Resin/SLA archive format (Prusa SL1). |
| DRC | `DRC.cpp/.hpp` | Draco-compressed mesh import. |
| Generic archive | `ZipperArchiveImport.cpp/.hpp` | Shared zip-archive extraction helper used by the 3MF/AMF readers. |
| macOS platform IO | `ModelIO.hpp/.mm` | Objective-C++ shim for macOS-native model import hooks. |

**Format dispatch**: `src/libslic3r/Model.cpp`, `Model::read_from_file` (~lines 278-340, plus a second open path ~387-402) switches purely on lowercased file extension (`.stl`, `.obj`, `.svg`, `.drc`, `.amf`, `.3mf`, plus a `.usd*/.abc/.ply` branch and a `.zip.amf` branch). No content-based sniffing — extension is authoritative.

---

## 12. Presets System

Core classes live in `src/libslic3r/` (not the GUI layer) — presets are core data that the GUI merely edits:

- **`Preset`** (`Preset.hpp`) — a single named config (print/filament/printer, plus SLA variants); has `inherits()` (parent preset name), `compatible_printers`/`compatible_printers_condition`, system-vs-user/external flags, and a deterministic `setting_id` (`uuid5(vendor/type/name)`, must stay byte-identical to `scripts/assign_vendor_setting_ids.py`).
- **`PresetCollection`** (`Preset.hpp:489`) — ordered collection of `Preset` for one type (print/filament/printer), including built-in defaults; handles validation and reset/erase.
- **`PresetBundle`** (`PresetBundle.hpp:151`) — aggregates the three `PresetCollection`s (+ SLA variants); `load_presets()` reads all system/user profiles and applies saved selections from `config.ini`; `construct_full_config()` merges printer+print+filament(s) into one resolved `DynamicPrintConfig` for slicing. Directory constants: `PRESET_SYSTEM_DIR "system"`, `PRESET_USER_DIR "user"`, `PRESET_PROFILES_DIR "profiles"`.
- **Inheritance/compatibility**: `inherits` (JSON key `BBL_JSON_KEY_INHERITS`) chains a preset to a parent for diffing/override storage only; `is_compatible_with_printer()` checks a preset's `compatible_printers` list/condition against the active printer preset.
- **Vendor bundles**: `resources/profiles/[Vendor].json` are `VendorProfile` (`Preset.hpp:120`) definitions — system presets shipped read-only with the app; user edits are saved as separate presets under `PRESET_USER_DIR`, keeping system profiles pristine and upgradeable.
- **Bundle import** (Orca/DMAG extension): `BundleMetadata`/`BundleType` (`PresetBundle.hpp:77-100`) support importing whole preset bundles (local or cloud-subscribed) as a unit, tracked via `bundle_metadata.json`.

---

## Open items (not chased down in this pass, flagged for future analysis)

- `AppConfig`'s exact on-disk location/format for user data (only referenced here as the carrier of `config.ini` preset selections).
- `resources/check_access_code.txt` purpose.
- Full SLA pipeline detail (`SLAPrint`/`SLAPrintSteps`) — only sketched at a high level above, this repo is primarily FFF-focused.
