# BRANDING_MAP.md

Complete branding audit of **DMAG Studio** (an OrcaSlicer fork). Read-only analysis — no files were modified, nothing was built while producing this report.

**Method**: six parallel read-only audits — (1) the ~23 files `git status` shows as locally modified/uncommitted, audited via `git diff` against HEAD plus current-content grep; (2) Windows platform files; (3) macOS + Linux platform files; (4) icon/logo/splash/About-dialog assets and their call sites; (5) documentation, URLs, help menu, update checker, crash reporter, telemetry, and CI workflows; (6) compatibility-critical identifiers (3MF/G-code producer strings, registry/protocol pairings) and vendor profile scope. Each domain fork cross-checked its slice against a prior audit pass (dated 2026-07-10) already on file, flagging drift. Vendored dependency source (`deps/`, `deps_src/`), build output (`build/`, `out/`), and bulk localization content (`resources/i18n/`, `localization/i18n/*.po`) were excluded from line-by-line itemization — low branding risk, would need a dedicated pass.

**Important context for this pass**: the working tree currently has uncommitted changes to ~23 files (see `git status`). Several of these are mid-fix for a real bug (see Critical Finding #9). This report describes the **current working-tree state**, not just the last commit — re-run this audit after the pending changes are committed if you want a clean baseline.

---

## 0. Critical findings — bugs, not just cosmetics

These are functional defects, not simple rename choices. Several were confirmed still-present from the 2026-07-10 pass; several are new, surfaced by this pass.

| # | File:Line | Problem | Status |
|---|---|---|---|
| 1 | `src/slic3r/GUI/GUI_App.cpp:409` | Flatpak legacy-datadir migration does `boost::replace_first(legacy_data_dir_str, "com.orcaslicer.OrcaSlicer", "io.github.DMAG 3D.OrcaSlicer")`. The real legacy Flatpak app ID (confirmed against `scripts/flatpak/com.orcaslicer.OrcaSlicer.yml:34`) is `io.github.softfever.OrcaSlicer`. The string is also not syntactically valid (literal space in `"DMAG 3D"`, invalid in a reverse-DNS app ID). Users upgrading from an old Flatpak install silently lose their config/cache. | **Still present**, unchanged in working tree |
| 2 | `scripts/msix/AppxManifest.xml:20-28` | MSIX AppData-virtualization exclusion targets `$(KnownFolder:RoamingAppData)\OrcaSlicer`, but the app's real config folder is `%APPDATA%\DMAGStudio` (`GUI_App.cpp:2352`, `SetAppName("DMAGStudio")`). The exclusion protects a folder the app never writes to. | **Still present** |
| 3 | `README.md` (13 occurrences: lines 19, 39, 52-79, 174) | Links read `https://www.DMAG Studio.com/...` — a literal space in the hostname, not a valid domain. Every doc/wiki link in the README is non-functional. | **Still present** |
| 4 | `src/dev-utils/platform/osx/Info.plist.in:8` vs `src/slic3r/GUI/AboutDialog.cpp:314` | macOS `CFBundleGetInfoString` still reads `"...Copyright(C) 2026 OrcaSlicer Pte Ltd All Rights Reserved"`. In the current working tree, `AboutDialog.cpp:314` (Windows/Linux About dialog) was just changed to `"Copyright © 2026 DMAG Studio. All Rights Reserved."` — so the two platforms now show **different copyright text and a different legal entity** for the same app. | **New inconsistency** — macOS side not updated to match the in-flight Windows/Linux fix |
| 5 | `.github/ISSUE_TEMPLATE/bug_report.yml:112-114` | Tells users their logs are at `%APPDATA%\OrcaSlicer\log`, `~/Library/Application Support/OrcaSlicer/log`, `~/.config/OrcaSlicer/log`. Real folder is `DMAGStudio`. | **Still present** |
| 6 | `.github/ISSUE_TEMPLATE/*.yml`, `config.yml`, `pull_request_template.md:27` | Multiple links point at `github.com/OrcaSlicer/OrcaSlicer/issues`/`/discussions`/`/wiki`. **Compounding issue found this pass**: several CI workflows (`build_orca.yml:185`, `build_all.yml:72,90,107,118,193,261`, `doxygen-docs.yml:18`) gate release-critical steps on `if: github.repository == 'OrcaSlicer/OrcaSlicer'`. On a DMAG-owned fork this condition is always false, so **macOS codesign/notarization, flatpak nightly release upload, and internal-docs deploy silently no-op on every CI run** — not just a doc-link issue, a real release-pipeline defect. | **Still present + newly identified CI impact** |
| 7 | `src/dev-utils/platform/msw/OrcaSlicer.manifest.in:4` | `<description>Perl</description>` — stale copy-paste leftover, unrelated to Slic3r/Orca branding. | **Still present** |
| 8 | `src/slic3r/GUI/GUI_App.cpp:2352,2355` | `SetAppName("DMAGStudio")` / `SetAppDisplayName("DMAG Studio")` are hardcoded string literals, not references to the `SLIC3R_APP_KEY`/`SLIC3R_APP_NAME` macros in `version.inc`. They agree today but will silently drift if the macros change without updating this file — this is the single most load-bearing branding string (determines the real on-disk config directory on every platform). | **Still present**, confirmed unchanged in this pass's diff of `GUI_App.cpp` |
| 9 | ~15 call sites across `src/OrcaSlicer.cpp`, `GUI_App.cpp`, `AboutDialog.cpp`, `TroubleshootDialog.cpp`, `NetworkTestDialog.cpp`, `Plater.cpp`, `Http.cpp`, `PresetUpdater.cpp`, `BaseException.cpp`, `bbs_3mf.cpp`, `PlaceholderParser.cpp`, `PresetBundle.cpp`, `PrintApply.cpp`, `PrintBase.cpp`, `utils.cpp`, `GCodeViewer.cpp` | At the last commit (HEAD), all these sites referenced a macro token literally spelled `DMAG 3D_VERSION` — invalid C++ (an identifier can't contain a space), almost certainly produced by a careless automated find/replace of `ORCA_VERSION` → `DMAG 3D_VERSION` instead of leaving the real macro (`SLIC3R_VERSION`, defined in `libslic3r_version.h.in`). **This would not have compiled.** The uncommitted working tree has already replaced essentially every occurrence with the correct `SLIC3R_VERSION`. | **Being fixed in-flight, uncommitted** — verify no residual `DMAG 3D_VERSION` occurrences remain before considering this closed; also verify `version.inc:16-19` (duplicated `ORCA_VERSION_MINOR`/`ORCA_VERSION_PATCH` lines, likely leftover from the same bad edit pass) |
| 10 | `CMakeLists.txt:159` vs `src/dev-utils/platform/osx/Info.plist.in:16` | The working tree just changed `CMAKE_XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER` from `"com.orcaslicer.OrcaSlicer"` to `"com.dmagstudio.DMAGStudio"`, but `Info.plist.in:16`'s `CFBundleIdentifier` still hardcodes the old value. Depending on how Xcode processes the `.plist.in` template at build time, this is either a no-op (the plist literal wins) or it silently re-identifies the app bundle out from under the unchanged template — either way the two files disagree and one of them is wrong. Changing the bundle ID for real breaks Keychain/TCC/Launch Services continuity for existing users (see identifier #12 in §14). | **New this pass** — introduced by the in-flight CMakeLists.txt edit, not yet reconciled with Info.plist.in |
| 11 | `src/libslic3r/AppConfig.cpp:43-44` | `VERSION_CHECK_URL` and `PROFILE_UPDATE_URL` both point at `https://check-version.orcaslicer.com/*` — real OrcaSlicer infrastructure. DMAG Studio currently reports upstream OrcaSlicer's release as "latest" and pulls profile updates from OrcaSlicer's server. | **Still present** (PROFILE_UPDATE_URL not flagged in the prior pass) |
| 12 | `src/dev-utils/platform/msw/OrcaSlicer-gcodeviewer.rc.in` | This resource file is **not wired into any `configure_file()` call** in `src/CMakeLists.txt` (only `OrcaSlicer.rc.in` is, at line 118) — it's dead/orphaned. It also references an icon, `resources/images/OrcaSlicer-gcodeviewer.ico`, that **does not exist anywhere on disk**. Not a live build break today (unreachable), but renaming its contents accomplishes nothing until it's either wired up (and the missing icon fixed) or deleted. | Dead code, not urgent, but a trap for anyone renaming "by grep" |
| 13 | `src/dev-utils/platform/unix/build_appimage.sh.in:19,21,38-41` | Looks for `resources/images/@SLIC3R_APP_KEY@_192px.png` (→ `DMAGStudio_192px.png`, doesn't exist — only `OrcaSlicer_192px.png` does) and copies a fixed-named `com.orcaslicer.OrcaSlicer.metainfo.xml` via a templated `@SLIC3R_APP_KEY@`-based destination path that doesn't match any real source file. The AppImage build will fail as currently written. | **Still present** |

---

## 1. Application Identity (name, key, version, company)

| File | Line | Current value | Category | Rename/Preserve | Dependencies affected |
|---|---|---|---|---|---|
| `version.inc` | 4 | `SLIC3R_APP_NAME "DMAG Studio"` | Application name | Already rebranded (source of truth) | Everything referencing `SLIC3R_APP_NAME` |
| `version.inc` | 5 | `SLIC3R_APP_KEY "DMAGStudio"` | Application key | Already rebranded (source of truth) | Config dir/file naming, `SLIC3R_FHS_RESOURCES`, AppImage naming |
| `version.inc` | 10 | `SoftFever_VERSION "1.0.0"` (changed from `"2.5.0-dev"` at HEAD) | Version string value | Release-numbering decision, not branding text | Version display everywhere; variable *name* `SoftFever_VERSION` is internal, preserve |
| `version.inc` | 16-19 | Duplicated `ORCA_VERSION_MINOR`/`ORCA_VERSION_PATCH` assignment lines | Bug (not branding) | Clean up — harmless but sloppy, likely leftover from the Critical Finding #9 bad-edit pass | None functional |
| `src/libslic3r/libslic3r.h` | 5 | `SLIC3R_APP_FULL_NAME "DMAG Studio"` | Application full name | Already rebranded | About dialog title, fatal-error dialog text |
| `src/libslic3r/libslic3r.h` | 6-8 | `GCODEVIEWER_APP_NAME "OrcaSlicer G-code Viewer"`, `GCODEVIEWER_APP_KEY "OrcaSlicerGcodeViewer"`, build-ID string using same | Application name (G-code viewer variant) | **Not rebranded** — rename candidate | Flows into the (currently dead, see Critical Finding #12) G-code-viewer `.rc.in` |
| `src/slic3r/GUI/GUI_App.cpp` | 2352 | `SetAppName("DMAGStudio")` | Config path (all platforms) | Rebranded, but hardcoded literal — see Critical Finding #8 | Real on-disk config dir name on Win/macOS/Linux |
| `src/slic3r/GUI/GUI_App.cpp` | 2355 | `SetAppDisplayName("DMAG Studio")` | App identity | Rebranded, but hardcoded literal — see Critical Finding #8 | wx-native dialog titles |
| `src/libslic3r/libslic3r_version.h.in` | 4-5 | `SLIC3R_APP_NAME`/`SLIC3R_APP_KEY` — templated from CMake | Application identity | Preserve — already templated | Everything downstream |
| `src/libslic3r/libslic3r_version.h.in` | 7 | `SoftFever_VERSION "@SoftFever_VERSION@"` | Version macro name | Preserve — internal build-variable name, value substituted; note CI scripts (`build_orca.yml:78`, `build_all.yml:210`, `scripts/msix/build_msix.ps1:25-31`) parse this exact literal name via regex/grep — renaming the *variable name* (not its value) would break those scripts | None if only the value changes |
| `src/libslic3r/libslic3r_version.h.in` | 13 | `ORCA_CHECK_GCODE_PLACEHOLDERS` | Internal macro name | Preserve — internal, not user-visible | None |
| `src/dev-utils/platform/msw/OrcaSlicer.rc.in` | 9 | `VALUE "CompanyName", "SoftFever"` | Company name | Rename candidate | Cosmetic — exe Properties dialog |
| `src/dev-utils/platform/msw/OrcaSlicer.rc.in` | 15 | `VALUE "LegalCopyright", ""` | Copyright string | Currently empty — decide DMAG copyright text | None |
| `src/dev-utils/platform/osx/Info.plist.in` | 8 | `"...Copyright(C) 2026 OrcaSlicer Pte Ltd..."` | Company/copyright | **Rename — see Critical Finding #4** (now also inconsistent with the fixed Windows/Linux About dialog text) | About panel / Finder Get Info |
| `CMakeLists.txt` | 120-123 | Option descriptions: `"Compile DMAG Studio with..."` | Cosmetic help text | Already rebranded (changed this pass, was "OrcaSlicer") | `cmake -LH` output only |
| `CMakeLists.txt` | 149 | `FATAL_ERROR "DMAG Studio only supports..."` | Error message | Already rebranded (changed this pass) | None |
| `CMakeLists.txt` | 159 | `CMAKE_XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER "com.dmagstudio.DMAGStudio"` | macOS bundle ID | **New this pass — see Critical Finding #10**, now disagrees with `Info.plist.in:16` | Xcode build, macOS app identity |
| `CMakeLists.txt` | 529 | `message("DMAG Studio will be built with a Shiny invasive profiler")` | Build log message | Already rebranded | None |
| `CMakeLists.txt` | 932 | `CPACK_PACKAGE_VENDOR "SoftFever"` | Company/vendor name | **Not rebranded** — rename candidate | Installer + file-properties "Publisher" field |
| `SECURITY.md` | 9 | Contact email `softfeverever@gmail.com` | Company/contact | Rename — process decision, not just text | External-facing security contact |
| `.github/workflows/publish_release.yml` | 9 | `RELEASE_PUBLISHER` repo variable `"SoftFever"` | Company/release-gating | Rename — business decision on who can publish | Release-publish permission check |
| `.github/workflows/winget_updater.yml` | 11 | `identifier: SoftFever.OrcaSlicer` | Winget package identifier | Rename only via an actual new winget registration (external, not a text edit) | Publishes updates under SoftFever's existing winget listing if left as-is |

---

## 2. In-Flight Working-Tree Changes (uncommitted)

`git status` shows ~23 files modified but not committed. This section summarizes what's actually different from HEAD, so the branding work already underway isn't duplicated or reverted by mistake.

| File | What changed | Assessment |
|---|---|---|
| `AGENTS.md` | Rewritten to formally document the rebrand, adds the "Rebranding" section quoted in this session's system context | Meta-doc, not user-facing — fine |
| `version.inc` | App name/key already rebranded (pre-existing); version bumped to `1.0.0`; **new** duplicate `ORCA_VERSION_MINOR/PATCH` lines (cleanup needed, see §1) | Mostly fine, minor cleanup needed |
| `CMakeLists.txt` | Help text/error messages rebranded; **new** Xcode bundle-ID attribute changed without updating `Info.plist.in` (Critical Finding #10); CPACK installer block (name/vendor/URLs, lines 931-960) still **unchanged**, still all-Orca | Partially done — installer identity is the largest remaining gap |
| `build_release_vs.bat` | VS-version detection simplified, hardcoded `VS_VERSION=2026` | Tooling change, not branding |
| `src/OrcaSlicer.cpp`, `BaseException.cpp`, `bbs_3mf.cpp`, `PlaceholderParser.cpp`, `PresetBundle.cpp`, `PrintApply.cpp`, `PrintBase.cpp`, `utils.cpp`, `GUI_App.cpp`, `TroubleshootDialog.cpp`, `NetworkTestDialog.cpp`, `Plater.cpp`, `Http.cpp`, `PresetUpdater.cpp`, `GCodeViewer.cpp` | Fixing the invalid `DMAG 3D_VERSION` macro token → `SLIC3R_VERSION` (Critical Finding #9) | Bugfix, correctly restores the real macro; verify no stragglers remain uncommitted |
| `src/slic3r/GUI/AboutDialog.cpp` | Logo bitmap `"OrcaSlicer_about"/"OrcaSlicer_about_dark"` → `"studio_logo"`; copyright text rebranded to `"Copyright © 2026 DMAG Studio. All Rights Reserved."`; `orcaslicer.com` link removed (tagline text substituted instead of a DMAG URL) | Rebranded, but see Critical Finding #4 for the macOS-side inconsistency this creates |
| `resources/web/homepage/index.html` | Orca Cloud / Bambu Cloud login UI section replaced with a static DMAG Studio splash using `studio_logo.svg`; `OrcaCloud` shortcut button removed | Rebranded; note `js/home.js` still calls now-dead-DOM-ID functions (`SetOrcaLoginInfo` etc.) — harmless (no-op), not a build break |
| `resources/web/homepage/js/home.js` | Login-info fetch calls commented out to match the HTML change; IPC command name strings (`orca_userlogin`, `studio_bambu_userlogin`, etc.) left **unchanged** | Correct — those are likely backend↔webview IPC contract strings, not display text; preserve unless the C++ side sending them is also renamed |
| `resources/web/homepage/css/home.css` | Brand accent color changed from teal (`#009688`/`#BFE1DE`) to green (`#00B050`/`#DFF5E5`/`#EAF9EE`); `#LeftBoard` visibility toggled | Cosmetic, consistent with the homepage rebrand |
| `resources/images/OrcaSlicer.ico` | Binary content changed (154KB → 410KB); **filename unchanged** | Icon artwork updated in place; the filename itself is still a rename candidate (see §8) |

---

## 3. Windows Platform

| File | Line | Current value | Category | Rename/Preserve | Dependencies affected |
|---|---|---|---|---|---|
| `src/dev-utils/platform/msw/OrcaSlicer.rc.in` | 10,12,14 | `@SLIC3R_APP_NAME@` (→ "DMAG Studio") | Win resource/version-info | Already rebranded via macro | None |
| `src/dev-utils/platform/msw/OrcaSlicer.rc.in` | 16 | `VALUE "OriginalFilename", "orca-slicer.exe"` | Win resource/version-info | Preserve — matches `OUTPUT_NAME "orca-slicer"` (`src/CMakeLists.txt:134,189`) | Must stay in sync if binary is ever renamed |
| `src/dev-utils/platform/msw/OrcaSlicer.rc.in` | 24 | `2 ICON "@SLIC3R_RESOURCES_DIR@/images/OrcaSlicer.ico"` | Win resource/icon | Preserve path or rename with asset | Confirmed the referenced file exists (content just changed, see §2) |
| `src/dev-utils/platform/msw/OrcaSlicer.rc.in` | 25 | `1 24 "OrcaSlicer.manifest"` | Win resource/manifest | Preserve filename (matches `src/CMakeLists.txt:119`'s generated `.manifest`) | Build breaks if mismatched |
| `src/dev-utils/platform/msw/OrcaSlicer-gcodeviewer.rc.in` | whole file | Not referenced by any `configure_file()` in `src/CMakeLists.txt`; icon it points at doesn't exist | Windows resource file | **Dead file — see Critical Finding #12.** Renaming its strings accomplishes nothing until wired up or deleted | None currently (zero build dependency) |
| `src/dev-utils/platform/msw/OrcaSlicer.manifest.in` | 3 | `assemblyIdentity name="Slic3r"` | Win manifest | Rename — cosmetic, not runtime-validated | None |
| `src/dev-utils/platform/msw/OrcaSlicer.manifest.in` | 4 | `<description>Perl</description>` | Win manifest | **Rename — see Critical Finding #7** | None |
| `scripts/msix/AppxManifest.xml` | 17,43 | `<DisplayName>OrcaSlicer</DisplayName>` (×2) | Windows installer/MSIX | Rename candidate | Store/sideload listing name |
| `scripts/msix/AppxManifest.xml` | 20-28 | `%APPDATA%\OrcaSlicer` exclusion path | Windows installer/MSIX, config path | **Fix — see Critical Finding #2** | AppData virtualization behavior |
| `scripts/msix/AppxManifest.xml` | 41,43 | `Application Id="OrcaSlicer" Executable="orca-slicer.exe"` | Windows installer/MSIX | `Executable`: preserve (matches real binary). `Id`/`DisplayName`: rename | Must track `OUTPUT_NAME` |
| `scripts/msix/AppxManifest.xml` | 50 | `uap:FileTypeAssociation Name="orcaslicer-models"` | File association group ID | Preserve or rename freely — not user-visible | None significant |
| `scripts/msix/AppxManifest.xml` | 60 | `rescap3:MigrationProgId = "Orca.Slicer.1"` | Registry/compat identifier | **Preserve** — must match classic-installer ProgID (`GUI_App.cpp:9235`, confirmed unchanged this pass) | Breaks migration of file-type ownership from NSIS install if changed alone |
| `scripts/msix/AppxManifest.xml` | 65 | `uap:Protocol Name="orcaslicer"` | Protocol handler | **Preserve as a pair** with `associate_url(L"orcaslicer")` (`GUI_App.cpp:2883,8051`, unchanged) and macOS `CFBundleURLSchemes` | Breaks in-app deep-link/downloader protocol if only one side changes |
| `scripts/msix/build_msix.ps1` | 11-12 | Defaults `$InstallDir = "build/OrcaSlicer"`, `$OutputPath = "build/OrcaSlicer_Windows_MSIX.msix"` | MSIX packaging default | Rename candidate — cosmetic script defaults | None |
| `scripts/msix/build_msix.ps1` | 17 | `$IdentityName = "OrcaSlicer.OrcaSlicer"` | MSIX packaging default | Rename if a real DMAG Store identity exists; else just a script default | Must match Store-registered identity if ever published |
| `scripts/msix/build_msix.ps1` | 18 | `$Publisher = "CN=38F7EA55-C73B-4072-B3B2-C8E0EA15BB82"` | MSIX signing cert subject | Preserve unless DMAG owns its own Store publisher cert | Signing/publishing breaks otherwise |
| `scripts/msix/build_msix.ps1` | 19 | `$PublisherDisplayName = "OrcaSlicer"` | MSIX identity | Rename candidate | Cosmetic |
| `scripts/msix/generate_assets.ps1` | 2,19 | Path `resources\images\OrcaSlicer_gradient_circle.svg` | Icon source path | Preserve or rename with asset (§8) | Script breaks if SVG renamed without updating this |
| `src/slic3r/GUI/GUI_App.cpp` | 9235 | `prog_id = L" Orca.Slicer.1"` | Registry ProgID (file association) | **Preserve or rename as a pair** with MSIX `MigrationProgId` above | Old installs' associations orphaned if changed alone |
| `src/slic3r/GUI/GUI_App.cpp` | 9236 | `prog_desc = L"OrcaSlicer"` | Registry description | Rename — cosmetic, shown in "Open With" | None functional |
| `src/slic3r/GUI/GUI_App.cpp` | 2883, 8051 | `associate_url(L"orcaslicer")` | Registry URL protocol | **Preserve or rename as a pair** with MSIX/macOS protocol entries | Deep-link breaks if only one side changes |
| `src/libslic3r/AppConfig.cpp` | 1731,1735 | `SLIC3R_APP_KEY ".conf"/".ini"` | Config filename | Already rebranded → `DMAGStudio.ini`/`.conf` | Consistent with `SetAppName` |
| `src/slic3r/GUI/wxMediaCtrl2.cpp` | 321,346-350,359,394 | `CLSID_BAMBU_SOURCE`, `HKCR\bambu`, `gstbambusrc.h`/`gst_bambu_last_error` | Registry + GStreamer plugin (COM media source) | **Preserve** — functional native-interop dependency (network camera view), not branding | Video playback breaks if renamed without rebuilding the vendored plugin |
| `src/libslic3r/Emboss.cpp` | 847,916 | `RegOpenKeyEx(HKEY_LOCAL_MACHINE, fontRegistryPath, ...)` | Registry (system fonts, unrelated) | Out of scope — not app-specific | None |
| `src/CMakeLists.txt` | 2 | `project(OrcaSlicer-native)` | CMake sub-project name | Preserve — internal/IDE-only | None |
| `src/CMakeLists.txt` | 97-113 | `OrcaSlicer_profile_validator`, `MACOSX_BUNDLE_BUNDLE_NAME "OrcaSlicer Profile Validator"` | Dev tool target | Preserve — internal dev/CI tool, not shipped | None |
| `src/CMakeLists.txt` | 118-119 | `configure_file(...OrcaSlicer.rc.in...)`, `configure_file(...OrcaSlicer.manifest.in...)` | Build wiring | Confirms only `OrcaSlicer.rc.in` (not the gcodeviewer variant) is actually built | See Critical Finding #12 |
| `src/CMakeLists.txt` | 122,124 | `add_library(OrcaSlicer SHARED...)` / `add_executable(OrcaSlicer...)` | Main target name | Low priority — internal artifact name | `OrcaSlicer.dll` filename on disk |
| `src/CMakeLists.txt` | 134,189 | `OUTPUT_NAME "orca-slicer"` | Compiled binary filename | Highest-leverage single rename — desktop files/AppImage/MSIX/registry ProgID all reference it | Coordinated rename across §3/§4/§5, not a single edit |
| `src/CMakeLists.txt` | 259 | `MACOSX_BUNDLE_BUNDLE_NAME "OrcaSlicer"` | macOS bundle display name | Rename candidate (see §4) | `.app` name in Finder/Dock |

---

## 4. macOS Platform

| File | Line | Current value | Category | Rename/Preserve | Dependencies affected |
|---|---|---|---|---|---|
| `src/dev-utils/platform/osx/Info.plist.in` | 6,12 | `CFBundleExecutable`/`CFBundleName` = `@SLIC3R_APP_KEY@` | Bundle/Info.plist | Preserve — already templated | Executable name inside `.app`, name under Dock icon |
| `src/dev-utils/platform/osx/Info.plist.in` | 8 | `CFBundleGetInfoString` = `"...Copyright(C) 2026 OrcaSlicer Pte Ltd..."` | Copyright | **Rename — see Critical Finding #4** | About panel / Get Info |
| `src/dev-utils/platform/osx/Info.plist.in` | 10,65,82,98,116 | `CFBundleIconFile`/`CFBundleTypeIconFile` = `images/OrcaSlicer.icns`, `images/stl.icns`, `images/gcode.icns` | Bundle/Info.plist | Rename with actual icon assets (§8) | Dock icon, Finder file-type icons |
| `src/dev-utils/platform/osx/Info.plist.in` | 14 | `CFBundleShortVersionString = "@SLIC3R_APP_NAME@ @SLIC3R_BUILD_ID@"` | Bundle/Info.plist | Preserve — already templated | Finder/About version display |
| `src/dev-utils/platform/osx/Info.plist.in` | 16 | `CFBundleIdentifier = com.orcaslicer.OrcaSlicer` | Bundle identity | **Preserve unless a deliberate re-identification is planned** — see Critical Finding #10 for the new inconsistency with `CMakeLists.txt:159` | Keychain items, TCC (camera/files) grants, Launch Services associations, code-signing identity |
| `src/dev-utils/platform/osx/Info.plist.in` | 31,34-35 | `CFBundleURLName = "orcasliceropen url"`, schemes `orcasliceropen`, `orcaslicer` | URL scheme | Rename only paired with `register_mac_deep_link_handler()` (`GUI_App.cpp:2637`, unchanged) | Deep-link handling |
| `src/dev-utils/platform/osx/Info.plist.in` | 39-125 | `CFBundleDocumentTypes` referencing `OrcaSlicer.icns`, `stl.icns`, `gcode.icns` | Bundle/Info.plist | Preserve or rename together with assets | Same `.icns` assets |
| `src/dev-utils/platform/osx/entitlements.plist` | — | No branding strings (only `com.apple.security.cs.disable-library-validation` for a 3Dconnexion driver) | Entitlements | N/A | None |
| `resources/Icon.icns` | — | Root-level macOS app icon (separate from `resources/images/OrcaSlicer.icns`) | Icon asset | Confirm which of the two `.icns` files is actually consumed by the bundle build before renaming either — no direct code/script reference to the root-level file was found this pass | Packaging script that copies the icon into the `.app` |
| `build_release_macos.sh` | 151,178,190,230-315 | `OrcaSlicer.app`, `OrcaSlicer_dep`, `OrcaSlicer_profile_validator.app` (~20 occurrences) | Packaging script | Rename as a batch, paired with `MACOSX_BUNDLE_*` CMake properties (§3) | Universal-binary lipo steps, CI scripts referencing exact paths |
| `build_release_macos.sh` | 200-201 | `-DORCA_TOOLS=ON`, `${ORCA_UPDATER_SIG_KEY...}` | CMake build-flag name | Preserve — internal identifier, not user-visible | CMake config |
| `src/slic3r/GUI/GUI_App.cpp` | 2635-2637 | Comment + `register_mac_deep_link_handler()` for `orcaslicer://` | URL scheme (code) | Rename only if the scheme itself is renamed (paired with Info.plist) | Must stay consistent with `CFBundleURLSchemes` |

---

## 5. Linux Platform

| File | Line | Current value | Category | Rename/Preserve | Dependencies affected |
|---|---|---|---|---|---|
| `src/dev-utils/platform/unix/com.orcaslicer.OrcaSlicer.desktop` | filename | `com.orcaslicer.OrcaSlicer.desktop` | Desktop entry app ID | Preserve unless a full app-ID migration is planned | MimeType handler registration, app-menu identity |
| same | 2 | `Name=OrcaSlicer` | Desktop entry | Rename (cosmetic) | None |
| same | 4 | `Icon=OrcaSlicer` | Desktop entry | Rename only in lockstep with the actual icon file (§8) | Icon lookup breaks if mismatched |
| same | 5 | `Exec=orca-slicer %U` | Desktop entry | Preserve unless the binary itself is renamed | Must match `OUTPUT_NAME` in `src/CMakeLists.txt` |
| same | 10 | `MimeType: ...x-scheme-handler/orcaslicer;...` | Desktop entry (URL scheme) | Preserve — must match the same scheme used on macOS/Windows | Custom-protocol links break if only one platform changes |
| same | 14 | `StartupWMClass=orca-slicer` | Desktop entry | Preserve unless binary/window class also renamed | Taskbar/dock grouping |
| `src/dev-utils/platform/unix/build_appimage.sh.in` | 7 | `APP_IMAGE="@SLIC3R_APP_KEY@_Linux_V...AppImage"` | Packaging script | Auto-follows `SLIC3R_APP_KEY` (already `DMAGStudio`) | Already effectively rebranded |
| same | 19-21 | `resources/images/@SLIC3R_APP_KEY@_192px.png` | Packaging script | **Broken — see Critical Finding #13** | AppImage build will fail unless a renamed copy exists |
| same | 22,24,26 | `com.orcaslicer.@SLIC3R_APP_KEY@.desktop`, `Name=@SLIC3R_APP_KEY@`, `Icon=@SLIC3R_APP_KEY@` | Packaging script | Preserve app-ID prefix unless a full ID migration is planned | Inconsistent with the static `.desktop` file (`com.orcaslicer.OrcaSlicer` vs. generated `com.orcaslicer.DMAGStudio`) |
| same | 38-41 | References fixed name `com.orcaslicer.@SLIC3R_APP_KEY@.metainfo.xml` | Packaging script | **Broken — see Critical Finding #13** | Source file shipped is actually `com.orcaslicer.OrcaSlicer.metainfo.xml` (no substitution) — this `cp` will fail |
| `src/dev-utils/platform/unix/build_linux_image.sh.in` | 148,245 | `PRIVATE_LIB_DIR=".../orca-runtime"` | Internal path | Preserve — not user-visible | None |
| same | 151 | `BUNDLE_DESKTOP_STACK="${ORCA_BUNDLE_DESKTOP_STACK:-0}"` | Env var name | Preserve — internal build flag | None |
| same | 316 | Cache dir `${XDG_CACHE_HOME}/@SLIC3R_APP_KEY@` | Config/cache path | Auto-follows `SLIC3R_APP_KEY` | None blocking |
| same | 389 | `${ORCA_SKIP_APPIMAGE_AUDIT}` | Env var name | Preserve — internal build flag | None |
| `scripts/flatpak/com.orcaslicer.OrcaSlicer.yml` | 1 | `app-id: com.orcaslicer.OrcaSlicer` | Flatpak manifest | Preserve unless doing a full Flathub re-listing (new app-id = new submission, breaks existing installs/updates) | Flathub distribution identity, D-Bus name reservations |
| same | 9 | `rename-icon: OrcaSlicer` | Flatpak manifest | Must match actual shipped icon name (§8) | Icon install |
| same | 34 | `--filesystem=~/.var/app/io.github.softfever.OrcaSlicer:ro` (legacy migration grant) | Flatpak manifest | **Preserve exactly** — must match the string `GUI_App.cpp:409` is trying (and failing) to use, see Critical Finding #1 | Legacy config/cache migration |
| same | 36-37 | `--talk-name`/`--own-name = com.orcaslicer.OrcaSlicer.InstanceCheck.*` | Flatpak manifest (D-Bus name) | Preserve — must match `InstanceCheck.cpp`'s actual D-Bus name | Single-instance IPC breaks if changed without matching code |
| same | 136-138,239,263 | Dependency URLs: `github.com/SoftFever/Orca-deps-wxWidgets`, `SoftFever/OrcaSlicer_deps`, `SoftFever/Orca-deps-libnoise`, `SoftFever/orca_deps` | Third-party dependency reference | Preserve — external, load-bearing for the build | Build breaks if renamed without a matching upstream mirror |
| same | 326 | Flatpak build module name `- name: OrcaSlicer` | Internal manifest label | Cosmetic-safe to rename | None |
| same | 340 | `--target OrcaSlicer` | CMake target name reference | Preserve unless target renamed in `src/CMakeLists.txt` | Build breaks if only one side renamed |
| same | 348 | `install ... resources/images/OrcaSlicer.svg` | Post-install step | Tied to actual icon filename (§8) | Breaks if SVG renamed without updating this line |
| same | 358-359 | `install -Dm644 -t /app/share/fonts/OrcaSlicer/ ...` | Internal install path | Cosmetic | None |
| `scripts/flatpak/com.orcaslicer.OrcaSlicer.metainfo.xml` | 3-4 | `<id>com.orcaslicer.OrcaSlicer</id>`, `<launchable>` referencing the `.desktop` filename | AppStream metadata | Preserve — tied to app-id/desktop-file linkage | Flathub/AppStream catalog identity |
| same | 5 | `<name>OrcaSlicer</name>` | AppStream metadata | Rename (cosmetic, shown in software centers) | None |
| same | 7-8 | `<developer id="com.orcaslicer"><name>SoftFever</name></developer>` | Company/developer name | Rename if DMAG Studio is now the maintaining entity (business decision) | AppStream/Flathub developer verification ties to this ID |
| same | 10-14,27,31,49,55,59 | URLs: `orcaslicer.com`, wiki, GitHub issues/vcs-browser, `ko-fi.com/SoftFever`, release/screenshot links tagged `v2.3.2`/`nightly-builds` | URLs | Preserve until DMAG has equivalent live pages/screenshots/releases hosted; renaming prematurely breaks software-center listings | Dead links otherwise |
| same | 43-46 | `<branding><color .../></branding>` `#009688`/`#00695C` teal | Brand color | Rename if DMAG has a different brand color (note: web homepage was just rebranded to green, see §2 — consider matching) | Cosmetic, GNOME Software theming only |
| `scripts/linux.d/{arch,cachyos,clear-linux-os,debian,fedora,gentoo,suse}/` | — | Per-distro packaging docs referencing "OrcaSlicer" repeatedly | Documentation | Not itemized — low branding risk, cosmetic only |

---

## 6. CMake / Installer (NSIS, MSIX, WiX/Inno Setup)

| File | Line | Current value | Category | Rename/Preserve | Dependencies affected |
|---|---|---|---|---|---|
| `CMakeLists.txt` (root) | 62 | `project(DMAGStudio)` | CMake project name | Already rebranded | None |
| `CMakeLists.txt` | 898 | `SLIC3R_APP_CMD "orca-slicer"` | Linux launch command | Rename candidate, paired with the compiled binary name | AppImage build script, desktop `Exec=`, docs |
| `CMakeLists.txt` | 911 | `SLIC3R_FHS_RESOURCES ".../DMAGStudio"` | Linux FHS resource path | Already rebranded — inconsistent with the still-unrebranded desktop file/icon names installed alongside it | Linux FHS install layout |
| `CMakeLists.txt` | 915,924 | Installs `com.orcaslicer.OrcaSlicer.desktop` | Desktop file install (see §5) | Rename candidate | Flatpak/AppImage app-ID consistency |
| `CMakeLists.txt` | 917-919 | Installs `OrcaSlicer_${SIZE}px.png` renamed to `OrcaSlicer.png` | Linux icon install (see §8) | Rename candidate | Icon theme lookup by name |
| `CMakeLists.txt` | 931 | `CPACK_PACKAGE_NAME "OrcaSlicer"` | Installer identity | **Not rebranded** — rename candidate | Feeds `CPACK_PACKAGE_INSTALL_DIRECTORY` (949), Add/Remove Programs entry |
| `CMakeLists.txt` | 932 | `CPACK_PACKAGE_VENDOR "SoftFever"` | Company name | **Not rebranded** — rename candidate | Installer + file-properties "Publisher" |
| `CMakeLists.txt` | 936 | `CPACK_PACKAGE_FILE_NAME "OrcaSlicer_Windows_Installer_V..."` | Installer filename | Rename candidate — must stay paired with `publish_release.yml`'s glob patterns (§9) | CI/release workflows referencing this filename pattern |
| `CMakeLists.txt` | 947 | `CPACK_PACKAGE_DESCRIPTION_SUMMARY "Orca Slicer is an open source slicer..."` | Installer description | Rename candidate | None |
| `CMakeLists.txt` | 948 | `CPACK_PACKAGE_HOMEPAGE_URL "https://github.com/OrcaSlicer/OrcaSlicer"` | Package metadata URL | Rename if DMAG has its own repo; else preserve pointing upstream | Possibly duplicated by About-dialog/update-checker links |
| `CMakeLists.txt` | 949 | `CPACK_PACKAGE_INSTALL_DIRECTORY ${CPACK_PACKAGE_NAME}` | Install path | Derived from 931 | Existing installs at `Program Files\OrcaSlicer` won't auto-migrate if renamed |
| `CMakeLists.txt` | 950-953 | `OrcaSlicer.ico`, `$INSTDIR\orca-slicer.exe` | NSIS icon + exe path | Rename in sync with actual icon/exe filenames | Icon asset, `OUTPUT_NAME` |
| `CMakeLists.txt` | 955 | `CPACK_PACKAGE_INSTALL_REGISTRY_KEY "OrcaSlicer"` | Windows uninstall registry key | Rename candidate, **needs a migration plan** — old installs won't be found/cleanly upgraded under a new key otherwise | Programs & Features, silent-upgrade detection |
| `CMakeLists.txt` | 959 | `CPACK_PACKAGE_EXECUTABLES "orca-slicer;OrcaSlicer"` | Start-menu shortcut target/label | Label renames freely; target must match real exe basename | `OUTPUT_NAME` |
| `CMakeLists.txt` | 960 | `CPACK_CREATE_DESKTOP_LINKS "orca-slicer"` | Desktop shortcut | Preserve — must match exe basename | Same |
| `CMakeLists.txt` | 963 | `CPACK_WIX_UPGRADE_GUID "058245e8-..."` | WiX GUID | **Vestigial** — set but unused, generator is NSIS not WIX | None currently |
| `CMakeLists.txt` | 964 | `CPACK_GENERATOR NSIS` | Installer generator | Confirms NSIS is the only generator in active use | — |
| `deps/CMakeLists.txt` | 6,12-13,41,60 | `project(OrcaSlicer-deps)`, comments "OrcaSlicer dependencies", `OrcaSlicer_dep` folder refs | Deps sub-build | Preserve — internal, never user-visible | Must stay in sync with CI's `OrcaSlicer_dep` artifact naming if renamed (§9) |
| `tests/catch2/CMakeLists.txt` | 37,227 | `project(Catch2...)`, Catch2's own `CPACK_PACKAGE_CONTACT` | Vendored third-party | Preserve — not DMAG's code | None |
| `deps_src/mcut/CMakeLists.txt` | 39,334-341 | Commented-out/unused `CPACK_COMPONENT_*`/`CPACK_GENERATOR "WIX"` | Vendored, disabled | Preserve — unused, unrelated | None |
| `src/slic3r/GeneratedConfig.hpp.in` | 1-5 | Only `ORCA_UPDATER_SIG_KEY_B64`/`_AVAILABLE` | Generated header | Confirms no app name/key baked into generated code here | — |

**Inno Setup / WiX confirmation**: **not in active use.** Confirmed this pass — no `.iss` or `.wxs` files exist anywhere in the source tree outside `deps/`/`deps_src/`/`build*`. The only hits are the vestigial `CPACK_WIX_UPGRADE_GUID` above and `CPACK_INNOSETUP_ARCHITECTURE` (a CMake default appearing only in generated, non-source-controlled `CPackConfig.cmake`). The active/only generator is `CPACK_GENERATOR NSIS`.

---

## 7. CI/CD Workflows (GitHub Actions)

Not covered by the prior (2026-07-10) audit pass — new section.

| File | Line | Current value | Category | Rename/Preserve | Dependencies affected |
|---|---|---|---|---|---|
| `.github/workflows/build_orca.yml` | 23,78,151,157-249 | `name: Build OrcaSlicer`, parses `SoftFever_VERSION`, dozens of `OrcaSlicer*`/`OrcaSlicer_profile_validator*` artifact/bundle names | CI build script | Rename candidate — high edit volume, cosmetic artifact naming | Downstream `publish_release.yml` filename globs must match |
| `.github/workflows/build_orca.yml` | 185 | `if: github.repository == 'OrcaSlicer/OrcaSlicer' && ...` | CI conditional gate | **Functional bug on a fork — see Critical Finding #6** | macOS codesign/notarize step silently skipped |
| `.github/workflows/build_all.yml` | 72,90,107,118,193,261 | `github.repository == 'OrcaSlicer/OrcaSlicer'` (6 occurrences) gating scheduled builds, macOS notarize, flatpak nightly release upload | CI conditional gate | **Functional bug on a fork — see Critical Finding #6** | Nightly flatpak releases silently never publish |
| `.github/workflows/build_all.yml` | 68,94,110,121,129 | `vars.SELF_HOSTED && 'orca-lnx-server'/'orca-win-server'/'orca-macos-arm64'` | CI self-hosted runner labels | Preserve or rename depending on whether DMAG owns runners under these labels | CI fails to find matching runners otherwise |
| `.github/workflows/build_all.yml` | 241,245-246,251 | `scripts/flatpak/com.orcaslicer.OrcaSlicer.yml` (sed-patched at build time) | CI build script | Preserve path — tied to actual manifest filename (§5) | Flatpak build breaks if manifest renamed without updating this |
| `.github/workflows/build_all.yml` | 259,264,266-267 | `upload_url: https://uploads.github.com/repos/OrcaSlicer/OrcaSlicer/releases/137995723/assets` | CI release-asset upload | **Hardcoded to upstream's specific release ID** — will fail or misdirect on a DMAG-owned repo | Nightly flatpak asset upload |
| `.github/workflows/build_check_cache.yml` | 41,44 | `OrcaSlicer_dep` cache-folder name, `cache-orcaslicer_deps-build` cache key | CI cache naming | Rename candidate — must stay consistent with `build_deps.yml` | Cache-hit consistency between workflows |
| `.github/workflows/build_deps.yml` | 156,170,178-195,198 | `OrcaSlicer_dep`, `OrcaSlicer_dep_ubuntu/mac/win64` artifact names, `name: Build OrcaSlicer` | CI deps build | Rename candidate | Paired with `build_orca.yml`/`build_check_cache.yml` naming |
| `.github/workflows/doxygen-docs.yml` | 18 | `if: github.repository == 'OrcaSlicer/OrcaSlicer' && github.ref == 'refs/heads/main'` | CI conditional gate | **Functional — internal docs deploy silently skipped on a fork, see Critical Finding #6** | Doc generation/deploy |
| `.github/workflows/doxygen-docs.yml` | 73 | `rclone sync internal_docs/ cloudflare:orcaslicer-internals` | CI deploy target | Preserve unless DMAG owns this Cloudflare bucket | Internal docs hosting (already gated off per above) |
| `.github/workflows/publish_release.yml` | 9 | `RELEASE_PUBLISHER` repo variable `"SoftFever"` | CI release gating | Rename — business decision (see §1) | Release publish permission check |
| `.github/workflows/publish_release.yml` | 78-81,96-111 | Glob patterns `OrcaSlicer_Windows_V*`, `OrcaSlicer_Mac_universal_*`, `OrcaSlicer_Linux_ubuntu_*`, `OrcaSlicer-Linux-flatpak_*`, `OrcaSlicer_Windows_*_portable` | CI release packaging | Rename as a batch — must exactly match `build_orca.yml`/CMake `CPACK_PACKAGE_FILE_NAME` | Breaks release asset collection if only some renamed |
| `.github/workflows/winget_updater.yml` | 11 | `identifier: SoftFever.OrcaSlicer` | Winget package identifier | See §1 — external registration required, not a text edit | Publishes under SoftFever's existing winget package if left as-is |

---

## 8. Icons, Logos, Splash Screen, About Dialog Assets

`resources/images/` contains **1086** SVG/PNG/ICO/ICNS files total; **25** contain "OrcaSlicer"/"Orca"/"Bambu"/"Prusa"/"SoftFever" in the filename (down from a prior count of ~27 — `OrcaSlicer_about_dark.svg` no longer exists) — the rest are generic UI glyphs, out of branding scope.

| File | Category | Rename/Preserve | Call site(s) | Dependencies |
|---|---|---|---|---|
| `resources/images/OrcaSlicer_128px.png` | Taskbar/window icon | Rename | `MainFrame.cpp:270,4384` (`Slic3r::var(...)`) | Window/taskbar icon |
| `resources/images/OrcaSlicer-mac_256px.ico` | Taskbar icon (macOS) | Rename | `MainFrame.cpp:397` — also sets tooltip text literal `"OrcaSlicer"` in the same call | Tray icon + tooltip |
| `resources/images/OrcaSlicerTitle.ico` | Dialog title icon | Rename (one asset, 3 call sites) | `DeviceErrorDialog.cpp:28`, `SafetyOptionsDialog.cpp:28`, `SyncAmsInfoDialog.cpp:659` | Dialog icons |
| `resources/images/OrcaSlicerTitle.png` | — | N/A | No code reference found | Dead/unused asset |
| `resources/images/OrcaSlicer_horizontal_dark.svg` / `_light.svg` | Logo asset (dialog header) | Rename (keep dark/light pair) | `TroubleshootDialog.cpp:130` (extension resolved by `ScalableBitmap`) — this file also has unrelated hardcoded `github.com/OrcaSlicer/OrcaSlicer` URLs at lines 142, 251 and folder-name checks at 698, 715, 724, 733 | TroubleshootDialog header |
| `resources/images/OrcaSlicer_192px.png` | About-dialog asset | Rename | `AboutDialog.cpp:21` (via `Slic3r::var`, though `AboutDialog.cpp` now primarily uses `studio_logo.svg` per §2); `SendSystemInfoDialog.cpp:636` (**hand-built HTML `<img>` src, not resolved via `Slic3r::var()`** — must be edited literally) | About dialog, system-info report HTML |
| `resources/images/OrcaSlicer_192px_transparent.png` | Wizard background | Rename | `ConfigWizard.cpp:1487` | Config wizard background |
| `resources/images/OrcaSlicer_192px_grayscale.png` | Message-dialog logo | Rename | `MsgDialog.cpp:369` | Message dialog logo |
| `resources/images/studio_logo.svg` | About-dialog logo | **Preserve** — already generically named; now the primary About-dialog asset per §2 | `AboutDialog.cpp:233`, `resources/web/homepage/index.html:28` | About dialog, homepage |
| `resources/images/splash_logo.svg` / `splash_logo_dark.svg` | Splash screen | **Preserve filename** (generic) — artwork content not visually inspected this pass; verify it isn't still the Orca whale logo | `GUI_App.cpp:310` (`load_svg(dark_mode ? "splash_logo_dark" : "splash_logo", ...)`) | Startup splash |
| `resources/images/OrcaSlicer.ico` | App icon (installer/bundle, Windows) | Rename with care — referenced from `.rc.in`, root `CMakeLists.txt` NSIS block | `OrcaSlicer.rc.in:24`, `CMakeLists.txt:950`; also `DesktopIntegrationDialog.cpp:319`, `GUI_App.cpp:8510` (incidental log/comment mentions) | Windows exe/installer icon. **Binary content just changed in the working tree (§2), filename still unrebranded** |
| `resources/images/OrcaSlicer.icns` | App icon (macOS bundle) | Rename with care | `Info.plist.in:10,65,82,99` | macOS bundle/Finder icons |
| `resources/images/OrcaSlicer.png` | App icon (Linux hicolor theme) | Rename with care | `CMakeLists.txt:918` (installed `RENAME OrcaSlicer.png`); `DesktopIntegrationDialog.cpp:293,296,308` (runtime desktop-integration copy) | Linux icon-theme lookup, runtime copy |
| `resources/images/OrcaSlicer.svg` | Flatpak scalable icon | Rename with care | `scripts/flatpak/com.orcaslicer.OrcaSlicer.yml:348` | Flatpak icon install |
| `resources/Icon.icns` (root) | macOS app icon, second location | Confirm which of the two `.icns` files is actually live before renaming either | No direct code/script reference found | Possibly stale/duplicate of `resources/images/OrcaSlicer.icns` |
| `resources/images/gcode.icns`, `stl.icns` | File-type icons (macOS Finder) | Rename together with `Info.plist.in`'s `CFBundleDocumentTypes` | `Info.plist.in:65,82,99,116` | Finder file-type icon display |
| `resources/images/OrcaSlicer_gradient_circle.svg` | MSIX tile source art | Rename with care | `scripts/msix/generate_assets.ps1:2,19` | MSIX asset generation |
| `resources/images/BambuStudioBlack.svg` | Vendor-brand icon swap (third-party) | **Preserve** — not DMAG branding, dark-mode icon substitution for the Bambu Lab filament vendor logo | `PresetComboBoxes.cpp:1309` | Filament preset UI, Bambu-branded filaments only |
| `resources/images/orca_bed_pct_left.svg` | Bed-shape texture asset | **Preserve** — generic texture-part identifier, not a branding string | `PartPlate.cpp:6427` | Bed texture rendering |

**Not code-referenced, filename-only matches** (likely dead/legacy, safe to rename or prune after a final confirm): `OrcaSlicer_154.png`, `OrcaSlicer_154_title.png`, `OrcaSlicer_32px.png`, `OrcaSlicer_64.png`, `OrcaSlicer_about.svg`, `OrcaSlicer_gradient.svg`, `OrcaSlicer_gradient_narrow.svg`, `OrcaSlicer_gray.svg`, `OrcaSlicer-mac_128px.png`.

**`branding/` staging directory** (`branding/icons/`, `branding/logo/`, `branding/splash/`, `branding/installer/`): **confirmed still completely empty** and unreferenced anywhere in the build — a repo-wide grep for the literal fragment `branding/` across `src/`, `resources/`, `scripts/`, and `CMakeLists.txt` returns no hits. This looks like a staging area created for the rebrand but never populated or wired into the build.

Other assets, preserve as-is (not DMAG/Orca branding): `resources/web/elegoolink/lan_service_web/favicon.ico` (third-party vendored Elegoo web asset).

---

## 9. Documentation, URLs, GitHub Links, Help Menu

| File | Line | Current value | Category | Rename/Preserve | Dependencies affected |
|---|---|---|---|---|---|
| `README.md` | 19,39,52-79,174 (13 occurrences) | `https://www.DMAG Studio.com/*` | URL/link | **Fix — see Critical Finding #3** (broken hostname, not just a rename choice) | Every doc/wiki link |
| `SECURITY.md` | 3,21,42,47 | "At OrcaSlicer, we are committed...", "OrcaSlicer will confirm...", "security of OrcaSlicer" (×2) | Documentation | Rename | None structural |
| `SECURITY.md` | 9 | Contact email `softfeverever@gmail.com` | Documentation/contact | Rename — process decision | External security-report routing |
| `.github/ISSUE_TEMPLATE/bug_report.yml` | 8,11,19,33,34 | "Thank you for using Orca Slicer...", link to `github.com/OrcaSlicer/OrcaSlicer/issues`, "OrcaSlicer Version", "About Orca Slicer" | Documentation/URL | Rename | Misdirects bug reports to upstream repo if unfixed |
| `.github/ISSUE_TEMPLATE/bug_report.yml` | 74 | Placeholder text mentions "Prusa MK4/Bambu Lab X1..." | Documentation example text | **Preserve** — describes real third-party printers | None |
| `.github/ISSUE_TEMPLATE/bug_report.yml` | 112-114 | Log paths naming `OrcaSlicer` folder | Documentation | **Fix — see Critical Finding #5** | Points users to the wrong config folder |
| `.github/ISSUE_TEMPLATE/bug_report.yml` | 115 | "Help → Show Configuration Folder" | Documentation | Preserve — accurate | None |
| `.github/ISSUE_TEMPLATE/feature_request.yml` | 2,11 | "...make Orca Slicer even better!", link to `github.com/OrcaSlicer/OrcaSlicer/discussions/...` | Documentation/URL | Rename | Same repo-URL concern |
| `.github/ISSUE_TEMPLATE/config.yml` | 7 | `url: https://github.com/OrcaSlicer/OrcaSlicer/discussions` | URL | Rename | Same |
| `.github/pull_request_template.md` | 27 | `https://www.orcaslicer.com/wiki/how_to_download_pr_artifacts` | Documentation/URL | Rename — **new finding, the prior audit incorrectly reported no matches here** | Contributor-facing link |
| `src/slic3r/GUI/MainFrame.cpp` | 2607,3237 | `_L("&About %s")` with `SLIC3R_APP_FULL_NAME` | Help menu | Preserve — already dynamic/rebranded | None |
| `src/slic3r/GUI/MainFrame.cpp` | 2593 (commented out, dead code) | `_L("Report a bug of OrcaSlicer")` | Help menu | Rename if ever re-enabled | Inactive |
| `src/slic3r/GUI/MainFrame.cpp` | 2571,2598 | "Show Configuration Folder", "Check for Updates" | Help menu | Preserve — generic text | Tied to `data_dir()` / update-checker URL |
| `src/OrcaSlicer.cpp` | 7275 | `"Usage: orca-slicer [OPTIONS] ..."` | CLI help text | Rename only if the binary is also renamed | Would otherwise make `--help` inconsistent with the real exe name |
| `src/slic3r/GUI/Plater.cpp` | 6134 | `"BambuStudio Project"` dialog title string | Compat/cosmetic | **Preserve** — describes the actual foreign file format being loaded, not this app's own branding | None |
| Various source comment headers (e.g. `GUI_App.cpp`, `Print.cpp`, `Preset.cpp`) | — | Upstream GitHub issue links (`github.com/prusa3d/PrusaSlicer/issues/...`) documenting *why* a workaround exists | Documentation (developer-facing) | **Preserve** — provenance/attribution comments, not user-facing branding; rewriting destroys the historical trail | None |
| `GEMINI.md`, `ROO.md` (root, untracked) | 1,3 | "Project Name: DMAG Studio", "fork of OrcaSlicer" + rebranding rules restated (Gemini/Roo Code equivalents of `AGENTS.md`) | AI-agent instruction files | N/A — not user-facing branding surface, informational only | None |
| `localization/i18n/*/*.po`, `resources/i18n/` | — | OrcaSlicer references inside translated strings/headers | Documentation (bulk) | Out of scope for this pass — would need a dedicated localization audit | — |

---

## 10. Update Checker

| File | Line | Current value | Category | Rename/Preserve | Dependencies affected |
|---|---|---|---|---|---|
| `src/libslic3r/AppConfig.cpp` | 43 | `VERSION_CHECK_URL = "https://check-version.orcaslicer.com/latest"` | Update checker | **Functional decision required — see Critical Finding #11** | DMAG Studio reports upstream OrcaSlicer's release as "latest" unless repointed |
| `src/libslic3r/AppConfig.cpp` | 44 | `PROFILE_UPDATE_URL = "https://check-version.orcaslicer.com/profile"` | Update checker (profile sync) | **Functional decision required — see Critical Finding #11**, missed by the prior audit pass | Profile auto-update pulls from upstream OrcaSlicer's server |
| `src/libslic3r/AppConfig.cpp` | 1745,1750 | Return these URLs unless overridden by user settings | Update checker | Preserve logic; only the URL constants are branding-relevant | Same as above |
| `src/slic3r/GUI/MainFrame.cpp` | 2598 | "Check for Updates" menu item | Help menu | Preserve text | Wired to the URLs above |

---

## 11. Crash Reporter

| File | Line | Current value | Category | Rename/Preserve | Dependencies affected |
|---|---|---|---|---|---|
| `src/dev-utils/BaseException.cpp` | 41 (comment) | "Output app build info in crash log so we could look for the correct PDB files" | Crash reporter | Preserve — no literal branding string | Log folder comes from `data_dir()`, already rebranded |
| `src/dev-utils/BaseException.cpp` (line ~42, working tree) | 42 | `DMAG 3D_VERSION` → `SLIC3R_VERSION` (see Critical Finding #9) | Crash log header | Bugfix, correctly restores the real macro | Crash log correctness |
| `src/dev-utils/BaseException.h` | — | No branding strings found | Crash reporter | N/A | — |
| `src/dev-utils/BaseException.cpp`/`.h` (`CBaseException`) | — | Crash log folder via `set_log_folder(data_dir())` | Crash reporter | Already inherits the rebranded config dir | None additional found |
| Windows-specific crash paths (`StackWalker.cpp` etc.) | — | Only generic Win32 `dbghelp.h` usage, no product strings | Crash reporter | N/A | None |

---

## 12. Telemetry

No DMAG-specific telemetry exists. The only telemetry-shaped code is inherited from the Bambu cloud-agent integration and is explicitly **disabled** for the Orca/DMAG cloud path:

| File | Line | Current value | Category | Rename/Preserve | Dependencies affected |
|---|---|---|---|---|---|
| `src/slic3r/Utils/ICloudServiceAgent.hpp` | 27,380,385,395 | Telemetry interface doc-comments (enable/disable, delete files, set headers) | Telemetry | Preserve — upstream-inherited plumbing | Bambu cloud integration only |
| `src/slic3r/Utils/BBLCloudServiceAgent.cpp` | 709,735 | `// Analytics & Tracking`, `track_event(...)` | Telemetry | Preserve | Bambu network plugin only |
| `src/slic3r/Utils/NetworkAgent.cpp` | 588 | `// Orca cloud has no telemetry; the only cloud agent that tracks events is BBL.` | Telemetry | Preserve — deliberate, accurate | None |
| `src/slic3r/GUI/GUI_App.cpp` | 3439,3457,5157 | Comments: "Orca cloud has no telemetry" | Telemetry | Preserve — deliberate | None |

---

## 13. Config / Cache Directories (cross-platform summary)

| Platform | Path | Status |
|---|---|---|
| Windows | `%APPDATA%\DMAGStudio` | Correct — driven by `SetAppName("DMAGStudio")` (`GUI_App.cpp:2352`) |
| macOS | `~/Library/Application Support/DMAGStudio` | Correct — same call, wx resolves per-platform |
| Linux | `~/.config/DMAGStudio` | Correct — same call |
| Windows (MSIX) | AppData exclusion still says `OrcaSlicer` | **Bug — see Critical Finding #2** |
| Linux (Flatpak legacy migration) | Tries to match `io.github.DMAG 3D.OrcaSlicer` | **Bug — see Critical Finding #1** |
| GitHub issue template | Tells users logs are under `OrcaSlicer` folder | **Bug — see Critical Finding #5** |

The underlying mechanism (`GUI_App.cpp:2352,2355`) is correct today but hardcoded rather than macro-driven (Critical Finding #8) — the three "bug" rows above are all *downstream* documents/manifests that weren't updated when the folder name changed, i.e. drift of exactly the kind that hardcoding invites.

---

## 14. Compatibility Identifiers — Must Preserve

These are branding-adjacent strings that must **not** be renamed as part of any cosmetic rebrand, because they're read/written by external files, other installs, or paired platform manifests:

| Identifier | Where | Why it must be preserved |
|---|---|---|
| `"PrusaSlicer"` / `"PrusaSlicer-"` substring checks | `src/libslic3r/Format/3mf.cpp:330,1858` | Detects/flags 3MF files produced by PrusaSlicer for compat warnings (painted-support/seam/MM 3MF version gating) |
| `Metadata/Prusa_Slicer_layer_config_ranges.xml`, `Metadata/Prusa_Slicer_custom_gcode_per_print_z.xml` | `3mf.cpp:76,79,2415` | Literal in-archive filenames read/written inside every 3MF project file — must match exactly for round-trip compat with existing project files |
| `EProducer::OrcaSlicer` mapped from `SLIC3R_APP_NAME`, `"generated by OrcaSlicer"`, `"generated by BambuStudio"`, `"BambuStudio"` | `src/libslic3r/GCode/GCodeProcessor.cpp:1625-1628` (`GCodeProcessor::Producers` table) | G-code producer-sniffing — matching these literal strings in imported G-code drives compat parsing (`process_bambuslicer_tags`, thumbnail/time-estimate handling). Commented-out legacy entries for `Slic3rPE`/`Slic3r`/`SuperSlicer`/`Cura`/`Simplify3D`/`CraftWare`/`ideaMaker`/`KissSlicer` exist as dead code — same rule applies if re-enabled |
| `"OrcaSlicer-Version"` XML tag (`ORCASLICER_TAG`) | `bbs_3mf.cpp` (confirmed unchanged in this pass's diff of the file) | 3MF compat metadata key — correctly left untouched by the in-flight `DMAG 3D_VERSION` bugfix (§2) |
| Windows registry ProgID `Orca.Slicer.1` | `GUI_App.cpp:9235`, MSIX `MigrationProgId` (`AppxManifest.xml:60`) | Paired identifiers — old-install file-association migration breaks if only one changes |
| URL protocol `orcaslicer` | `GUI_App.cpp:2883,8051` (Win), `AppxManifest.xml:65` (MSIX), `Info.plist.in:31-36` (macOS), `.desktop:10` (Linux) | Four-way paired identifier across all platforms — deep links break if any one diverges |
| Flatpak legacy app ID `io.github.softfever.OrcaSlicer` | `scripts/flatpak/com.orcaslicer.OrcaSlicer.yml:34` (correct) vs. `GUI_App.cpp:409` (currently wrong, see Critical Finding #1) | Must match exactly for legacy-data migration to work at all |
| macOS `CFBundleIdentifier` `com.orcaslicer.OrcaSlicer` | `Info.plist.in:16` | Changing it makes macOS treat the app as new — loses keychain/TCC/preferences continuity. Currently disagreeing with `CMakeLists.txt:159`, see Critical Finding #10 |
| Bambu COM CLSID (`CLSID_BAMBU_SOURCE`) and GStreamer plugin symbols (`gstbambusrc.h`, `gst_bambu_last_error`) | `src/slic3r/GUI/wxMediaCtrl2.cpp:321,346-350,359,394` | Functional native-interop registration for network camera view, not cosmetic branding |
| Flatpak app-id `com.orcaslicer.OrcaSlicer` (current, active) | `scripts/flatpak/com.orcaslicer.OrcaSlicer.yml:1` | Renaming = new Flathub listing, breaks existing users' installs/updates |
| `orca_version` query parameter name | `src/slic3r/Utils/PresetUpdater.cpp:668` | Likely a backend-expected query-param name for the profile-update endpoint — preserve the param name even if its value now derives from `SLIC3R_VERSION` |
| Homepage IPC command strings (`orca_userlogin`, `studio_bambu_userlogin`, `SetOrcaLoginInfo`, etc.) | `resources/web/homepage/js/home.js` | Backend↔webview IPC contract — preserve unless the C++ side sending these exact command strings is also renamed |

---

## 15. Preset / Vendor Profile Names — Scope Note

`resources/profiles/` contains **66** top-level vendor JSON files (`BBL.json`, `Creality.json`, `Prusa.json`, `Anycubic.json`, `Voron.json`, `UltiMaker.json`, `Raise3D.json`, `Artillery.json`, `Anker.json`, `Afinia.json`, `Flashforge.json`, `Qidi.json`, `Snapmaker.json`, `Sovol.json`, and more, plus `Custom.json`/`blacklist.json` as non-vendor utility files). **These represent real third-party printer manufacturers and must be preserved as-is.** They are not DMAG Studio's own branding — renaming or altering them would break:

1. The `inherits` chain within each vendor's printer/filament/process profiles.
2. Existing users' printer selections stored by vendor name in `config.ini`/`AppConfig`.
3. `PresetBundle`'s system-preset lookup, which keys presets by `(vendor, type, name)`.

Two files are the exception — they aren't third-party manufacturer names, they're Orca's own curated content bundles, and so **are** legitimate rename candidates (each has a matching data subdirectory: `OrcaArena/`, `OrcaFilamentLibrary/`):

- `resources/profiles/OrcaArena.json`
- `resources/profiles/OrcaFilamentLibrary.json`

---

## Appendix — items flagged as too voluminous to itemize line-by-line

- `resources/i18n/`, `localization/i18n/*.po` — translated UI strings and `.po` file headers containing "OrcaSlicer"; excluded from this pass (bulk localization content, would need its own dedicated audit).
- `scripts/linux.d/{arch,cachyos,clear-linux-os,debian,fedora,gentoo,suse}/` — per-distro packaging notes referencing "OrcaSlicer" as prose/package names; low branding risk.
- Numerous source files with developer-facing comment-header URLs (e.g. `github.com/prusa3d/PrusaSlicer/issues/...`) documenting historical workarounds — preserve, these are provenance trails not user-facing branding.
- `.doxygen` config file matched a branding grep but wasn't opened in this pass — likely references the project name for doc generation; low priority.

## Appendix — prior analysis cross-reference

This report supersedes the 2026-07-10 `BRANDING_MAP.md` pass. Every section of that pass was re-verified against the current repository state; drift found this time is called out inline above (most significantly: the in-flight `DMAG 3D_VERSION` macro bugfix across ~15 files, the new macOS bundle-identifier mismatch, the CI workflows that silently no-op release/notarization steps on a fork, a second broken update-checker URL, and a previously-missed match in `pull_request_template.md`). It also folds in the rebranding rules captured in `AGENTS.md`/`CLAUDE.md` (rename only user-visible branding; never rename compatibility identifiers). No source files were modified and nothing was built in the course of producing this document.
