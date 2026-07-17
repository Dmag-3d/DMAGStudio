# Project Analysis

Repository analyzed: `D:\Project\DMAGStudio`

Scope note: build outputs, dependency source trees, profile data, generated web bundles, and localization bulk were treated as secondary data. They contain many inherited branding references, but the application identity and startup behavior are controlled by the source/build files listed below.

## 1. Application Entry Point

Primary entry points:

- Windows GUI wrapper: `src/OrcaSlicer_app_msvc.cpp`
  - `wWinMain(...)` for the no-console Windows app.
  - `wmain(...)` for console-style Windows builds.
  - Loads `OrcaSlicer.dll`, resolves `orcaslicer_main`, and calls it.
- Cross-platform core entry: `src/OrcaSlicer.cpp`
  - On Windows/MSVC/MinGW exports `extern "C" __declspec(dllexport) int __stdcall orcaslicer_main(int argc, wchar_t **argv)`.
  - On non-Windows/non-MSVC builds defines `int main(int argc, char **argv)`.
  - Both paths call `CLI().run(...)`.
- wxWidgets GUI app registration: `src/slic3r/GUI/GUI_App.cpp`
  - `IMPLEMENT_APP(GUI_App)`
  - `GUI_App::OnInit()` calls `GUI_App::on_init_inner()`.

Important target definitions:

- `src/CMakeLists.txt`
  - Windows builds `OrcaSlicer` as a shared library from `OrcaSlicer.cpp`.
  - Non-Windows builds `OrcaSlicer` as an executable from `OrcaSlicer.cpp`.
  - Windows GUI shim target is `OrcaSlicer_app_gui`, output name `orca-slicer`.

## 2. Startup Flow

High-level flow:

1. Windows starts in `src/OrcaSlicer_app_msvc.cpp`.
   - Parses command line with `CommandLineToArgvW`.
   - Optionally checks OpenGL/Mesa fallback.
   - Loads `OrcaSlicer.dll`.
   - Resolves and calls `orcaslicer_main(...)`.

2. `src/OrcaSlicer.cpp` enters `CLI().run(...)`.
   - Handles CLI mode and GUI launch mode.
   - For GUI mode, hands execution to wxWidgets.

3. wxWidgets constructs `GUI_App`.
   - `GUI_App::GUI_App()` initializes app config and download path early.
   - `IMPLEMENT_APP(GUI_App)` registers the wx app class.

4. `GUI_App::OnInit()` calls `on_init_inner()`.
   - Sets wx logging.
   - Calls `wxInitAllImageHandlers()`.
   - Checks resource directory.
   - Initializes fonts, dark mode, labels, language, config, networking, single-instance behavior, file associations, and preset infrastructure.

5. Splash screen phase, if enabled.
   - In `GUI_App::on_init_inner()`, around the splash block, it creates `new SplashScreen(...)`.
   - Updates text through startup stages such as loading configuration, loading printer/filament profiles, creating main window, loading current preset, and showing main window.

6. Main window creation.
   - `mainframe = new MainFrame();`
   - Initializes object lists/project auxiliary UI.
   - Calls `SetTopWindow(mainframe)`.
   - Loads current presets.
   - Calls `mainframe->Show(true)`.
   - Destroys the splash screen.

7. Post-init.
   - `GUI_App::post_init()` runs deferred startup work after the main UI is available.

## 3. Main Window Title

There are three relevant places:

- `src/slic3r/GUI/MainFrame.cpp`
  - `MainFrame::MainFrame()` constructs the frame with an empty title:
    - `DPIFrame(NULL, wxID_ANY, "", ...)`
  - `MainFrame::update_title()` currently returns immediately and does not set a title.

- `src/slic3r/GUI/Plater.cpp`
  - `Plater::priv::set_project_name(...)`
    - macOS: `mainframe->SetTitle(m_project_name)`
    - other platforms: `mainframe->SetTitle(m_project_name + " - OrcaSlicer")`
  - `Plater::priv::update_title_dirty_status()`
    - macOS: `mainframe->SetTitle(title)`
    - other platforms: `mainframe->SetTitle(title + " - OrcaSlicer")`

Important branding issue: the window-title suffix is hardcoded as `OrcaSlicer`, not derived from `SLIC3R_APP_NAME` or `SLIC3R_APP_FULL_NAME`.

## 4. About Dialog

Created here:

- `src/slic3r/GUI/GUI.cpp`
  - `void about()`
  - Creates `AboutDialog dlg;`
  - Calls `dlg.ShowModal();`

Dialog implementation:

- `src/slic3r/GUI/AboutDialog.cpp`
  - `AboutDialog::AboutDialog()`
  - Title is built as `About %s` using `SLIC3R_APP_FULL_NAME` or `GCODEVIEWER_APP_NAME`.
  - Uses `studio_logo` for the main logo.
  - Contains DMAG Studio copyright/product text and inherited attribution text.

Menu hooks:

- `src/slic3r/GUI/MainFrame.cpp`
  - Non-macOS Help menu adds `&About %s` and calls `Slic3r::GUI::about()`.
  - macOS app menu also calls `Slic3r::GUI::about()`.

## 5. Application Icons

Code loading icons:

- `src/slic3r/GUI/MainFrame.cpp`
  - `static wxIcon main_frame_icon(GUI_App::EAppMode app_mode)`
    - Windows: loads icon from the running executable path.
    - Non-Windows: loads `Slic3r::var("OrcaSlicer_128px.png")`.
  - `MainFrame::MainFrame()`
    - macOS dock/taskbar icon: `OrcaSlicer-mac_256px.ico`
    - frame icon: `SetIcon(main_frame_icon(...))`

- `src/dev-utils/platform/msw/OrcaSlicer.rc.in`
  - Embeds `@SLIC3R_RESOURCES_DIR@/images/OrcaSlicer.ico`.
  - Windows file metadata uses `@SLIC3R_APP_NAME@`, but original filename is `orca-slicer.exe`.

- `CMakeLists.txt`
  - Installer icon: `resources/images/OrcaSlicer.ico`.
  - Linux FHS install renames `OrcaSlicer_${SIZE}px.png` to `OrcaSlicer.png`.

Main icon assets:

- `resources/images/OrcaSlicer.ico`
- `resources/images/OrcaSlicer.icns`
- `resources/images/OrcaSlicer.png`
- `resources/images/OrcaSlicer.svg`
- `resources/images/OrcaSlicer_32px.png`
- `resources/images/OrcaSlicer_128px.png`
- `resources/images/OrcaSlicer_192px.png`
- `resources/images/OrcaSlicer-mac_256px.ico`
- `resources/images/OrcaSlicerTitle.ico`
- `resources/images/OrcaSlicerTitle.png`

## 6. Splash / Startup Images

Splash implementation:

- `src/slic3r/GUI/GUI_App.cpp`
  - Includes `<wx/splash.h>`.
  - Defines local `class SplashScreen : public wxSplashScreen`.
  - Constructor creates a 480x480 bitmap-backed splash.
  - Loads the image through `BitmapCache::load_svg(...)`:
    - light mode: `splash_logo`
    - dark mode: `splash_logo_dark`

Splash creation:

- `src/slic3r/GUI/GUI_App.cpp`
  - In `GUI_App::on_init_inner()`, if `app_config->get("show_splash_screen") == "true"`:
    - Creates `new SplashScreen(splashscreen_pos)`.
    - Calls `scrn->SetText(...)` during initialization steps.
    - Destroys splash after `mainframe->Show(true)`.

Splash assets:

- `resources/images/splash_logo.svg`
- `resources/images/splash_logo_dark.svg`

Bitmap loading path:

- `src/slic3r/GUI/BitmapCache.cpp`
  - `BitmapCache::load_svg(...)` resolves `bitmap_name + ".svg"` through `Slic3r::var(...)`.
  - `BitmapCache::load_png(...)` resolves `bitmap_name + ".png"` through `Slic3r::var(...)`.

## 7. Branding Strings

Primary configured current product branding:

- `version.inc`
  - `SLIC3R_APP_NAME` is `DMAG Studio`.
  - `SLIC3R_APP_KEY` is `DMAGStudio`.
- `src/libslic3r/libslic3r.h`
  - `SLIC3R_APP_FULL_NAME` is `DMAG Studio`.
  - `GCODEVIEWER_APP_NAME` is `OrcaSlicer G-code Viewer`.
  - `GCODEVIEWER_APP_KEY` is `OrcaSlicerGcodeViewer`.

Key inherited OrcaSlicer strings:

- Build/package identity:
  - `CMakeLists.txt`: `CPACK_PACKAGE_NAME "OrcaSlicer"`.
  - `CMakeLists.txt`: `CPACK_PACKAGE_FILE_NAME "OrcaSlicer_Windows_Installer_V${SoftFever_VERSION}"`.
  - `CMakeLists.txt`: `CPACK_PACKAGE_HOMEPAGE_URL "https://github.com/OrcaSlicer/OrcaSlicer"`.
  - `src/CMakeLists.txt`: project/target names use `OrcaSlicer`.
  - `scripts/flatpak/*`, `scripts/msix/*`: app IDs and display names use `OrcaSlicer`.

- Runtime/UI identity:
  - `src/slic3r/GUI/Plater.cpp`: window title suffix hardcoded as `OrcaSlicer`.
  - `src/slic3r/GUI/MainFrame.cpp`: icon and taskbar strings use `OrcaSlicer`.
  - `src/slic3r/GUI/AboutDialog.cpp`: about text still says `OrcaSlicer began...` and `Today, OrcaSlicer...`.
  - `src/slic3r/GUI/Preferences.cpp`: file association UI says `OrcaSlicer`.
  - `src/slic3r/GUI/TroubleshootDialog.cpp`, `NetworkTestDialog.cpp`, `ReleaseNote.cpp`, `UpdateDialogs.cpp`: multiple UI/debug/update strings use `OrcaSlicer`.

- File format/protocol compatibility:
  - `src/libslic3r/Format/3mf.cpp`: checks/writes/handles `PrusaSlicer`.
  - `src/libslic3r/Format/bbs_3mf.cpp`: checks/writes/handles `BambuStudio` and `OrcaSlicer`.
  - `src/libslic3r/GCode/GCodeProcessor.cpp`: producer strings include `generated by OrcaSlicer`, `generated by BambuStudio`, and `BambuStudio`.

Key Bambu Studio / BambuStudio strings:

- `src/OrcaSlicer.cpp`: unsupported 3MF message references official `Bambu Studio`.
- `src/slic3r/GUI/AboutDialog.cpp`: attribution text references `Bambu Studio` and `BambuStudio`.
- `src/slic3r/Utils/BBLCloudServiceAgent.cpp`: header `X-BBL-Client-Name` is `BambuStudio`.
- `src/slic3r/GUI/Printer/gstbambusrc.c`: plugin metadata uses `BambuStudio`.
- `src/slic3r/GUI/Plater.cpp`: 3MF import messages use `BambuStudio Project` and `BambuStudio`.
- `src/libslic3r/Format/bbs_3mf.cpp`: Bambu 3MF namespace/metadata uses `BambuStudio`.
- `src/libslic3r/GCode/GCodeProcessor.cpp`: producer detection accepts `BambuStudio`.

Key PrusaSlicer strings:

- `src/slic3r/GUI/AboutDialog.cpp`: license/attribution lists `PrusaSlicer`.
- `README.md`: attribution section references `PrusaSlicer`.
- `src/libslic3r/Format/3mf.cpp`: compatibility parser recognizes `PrusaSlicer-`.
- `src/libslic3r/Format/bbs_3mf.cpp`: comments and migration logic reference older PrusaSlicer data.
- `src/slic3r/Utils/PresetUpdater.cpp`, `AppConfig.cpp`, `EmbossStyleManager.hpp`: comments mention `PrusaSlicer.ini`.
- Numerous comments reference upstream PrusaSlicer issues and inherited behavior.

Search summary excluding profiles, generated web bundles, HMS data, and localization bulk:

- `CMakeLists.txt`: 34 branding matches.
- `src/CMakeLists.txt`: 63 branding matches.
- `src/slic3r/GUI/GUI_App.cpp`: 36 branding matches.
- `src/slic3r/GUI/Plater.cpp`: 31 branding matches.
- `src/libslic3r/Format/bbs_3mf.cpp`: 31 branding matches.
- `src/libslic3r/Format/3mf.cpp`: 20 branding matches.
- `src/slic3r/GUI/AboutDialog.cpp`: 11 branding matches.
- `src/OrcaSlicer.cpp`: 11 branding matches.

Recommended exact searches for a full rename audit:

```powershell
rg -n "OrcaSlicer|Orca Slicer|Bambu Studio|BambuStudio|PrusaSlicer|Prusa Slicer" CMakeLists.txt version.inc README.md build_scripts cmake scripts release src resources branding localization -g "!resources/profiles/**" -g "!resources/web/**" -g "!resources/hms/**" -g "!localization/i18n/**"
rg -n "SLIC3R_APP_NAME|SLIC3R_APP_KEY|SLIC3R_APP_FULL_NAME|GCODEVIEWER_APP_NAME|orca-slicer|OrcaSlicer" src CMakeLists.txt version.inc scripts cmake
```

## 8. Executable Name

Primary executable output:

- `src/CMakeLists.txt`
  - Linux/Unix: `set_target_properties(OrcaSlicer PROPERTIES OUTPUT_NAME "orca-slicer")`.
  - Windows GUI shim: `set_target_properties(OrcaSlicer_app_gui PROPERTIES OUTPUT_NAME "orca-slicer")`.
  - macOS non-bundle post-build symlink: `ln -sf OrcaSlicer orca-slicer`.

Windows metadata:

- `src/dev-utils/platform/msw/OrcaSlicer.rc.in`
  - `OriginalFilename`, `orca-slicer.exe`.

Desktop integration:

- `src/dev-utils/platform/unix/com.orcaslicer.OrcaSlicer.desktop`
  - `Exec=orca-slicer %U`
  - `StartupWMClass=orca-slicer`

Runtime process-launch helpers:

- `src/slic3r/Utils/Process.cpp`
  - Windows launches `orca-slicer.exe`.
  - Unix launches `orca-slicer`.

## 9. Installer Name

Windows NSIS installer:

- `CMakeLists.txt`
  - `CPACK_PACKAGE_NAME "OrcaSlicer"`
  - `CPACK_PACKAGE_FILE_NAME "OrcaSlicer_Windows_Installer_V${SoftFever_VERSION}"`
  - On Windows, appends `_arm64` or `_x64`.
  - `CPACK_GENERATOR NSIS`
  - `CPACK_PACKAGE_EXECUTABLES "orca-slicer;OrcaSlicer"`
  - `CPACK_CREATE_DESKTOP_LINKS "orca-slicer"`

MSIX installer/package scripts:

- `scripts/msix/build_msix.ps1`
  - Default output path: `build/OrcaSlicer_Windows_MSIX.msix`.
  - Identity/default publisher strings still use `OrcaSlicer`.

Linux AppImage / Flatpak package names:

- `src/dev-utils/platform/unix/build_appimage.sh.in`
  - `APP_IMAGE="@SLIC3R_APP_KEY@_Linux_V@SoftFever_VERSION@.AppImage"`.
  - Since `SLIC3R_APP_KEY` is `DMAGStudio`, this path is partially rebranded.
- `src/dev-utils/platform/unix/build_linux_image.sh.in`
  - Uses `@SLIC3R_APP_KEY@_Linux_V@SoftFever_VERSION@.AppImage`.
- `scripts/build_flatpak_with_docker.sh`
  - Uses `OrcaSlicer-Linux-flatpak_${VER}_${ARCH}.flatpak`.

## 10. Key Findings

- The source app name has been partially rebranded to `DMAG Studio` through `version.inc` and `SLIC3R_APP_FULL_NAME`.
- Packaging, executable metadata, icons, app IDs, desktop files, Flatpak/MSIX scripts, and many runtime strings still use `OrcaSlicer`.
- The main window title on non-macOS is hardcoded in `Plater.cpp` as ` - OrcaSlicer`, bypassing the configured app name.
- The About dialog is structurally rebranded to `DMAG Studio`, but its narrative text still contains `OrcaSlicer`, `BambuStudio`, `Bambu Studio`, and `PrusaSlicer`.
- BambuStudio and PrusaSlicer strings are not all cosmetic. Many are required for 3MF/G-code compatibility, migration, upstream attribution, or producer detection.
